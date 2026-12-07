#!/usr/bin/env python3
"""B3-Pilot, --stufe2 oder --stufe3: Slow/AoE und festes Spiral-Maze, acht Seeds.

python3 tools/b3_szenarien.py --stufe2 [--szenarien=S01,S08,S03,S04,S06] [--seeds=1,2,3,4,5,6,7,8]
                            [--jobs=2] [--aus=balance/b3.jsonl] [--md=balance/b3.md]
python3 tools/b3_szenarien.py --stufe3 --layouts=maze [--szenarien=S01,S01b,S03]
Ohne Stufenflag bleibt die ursprüngliche Pilotmatrix erhalten. Vorher importieren; GODOT setzen.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
from functools import partial
import hashlib
import json
import os
from pathlib import Path
import sys
import threading

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/testlauf"))
import protokoll
from b3_bericht import bericht
from b3_lauf import lauf
from b3_layout import MAZE
from b3_plan import faelle, katalog_pruefen as pruefe_katalog

CATALOG = "docs/balance/b3-szenarien.json"
CATALOG_INPUTS = (CATALOG, MAZE)
RUNNER = (
    "tools/b3_szenarien.py",
    "tools/testlauf/b3.gd",
    "tools/testlauf/b3.tscn",
    "tools/testlauf/b3_bericht.py",
    "tools/testlauf/b3_layout.py",
    "tools/testlauf/b3_plan.py",
    "tools/testlauf/b3_lauf.py",
    "tools/testlauf/b3_tower.gd",
    "tools/testlauf/protokoll.py",
)
PILOT = ("S01", "S02", "S05", "S08")
STUFE2 = ("S01", "S08", "S03", "S04", "S06")
STUFE3 = ("S01", "S01b", "S03")


def fingerabdruck(paths):
    h = hashlib.sha256()
    for path in sorted(paths):
        h.update(path.encode() + b"\0" + (ROOT / path).read_bytes().replace(b"\r\n", b"\n") + b"\0")
    return h.hexdigest()


def katalog_pruefen(catalog, ids):
    pruefe_katalog(catalog, ids, ROOT)


def logordner(out):
    """Gleiche Dateinamen in verschiedenen Zielordnern getrennt halten."""
    identity = hashlib.sha256(str(out.resolve()).encode()).hexdigest()[:16]
    return ROOT / ".godot/b3" / (out.stem + "-" + identity)


def liste(text, convert=str):
    """Nichtleere, eindeutige Kommandozeilen-Auswahl mit klaren Fehlern."""
    try:
        parts = [part.strip() for part in text.split(",")]
        if not all(parts):
            raise ValueError("leerer Eintrag")
        values = [convert(part) for part in parts]
    except ValueError as error:
        raise argparse.ArgumentTypeError("Ungültige Liste: " + str(error)) from error
    if len(values) != len(set(values)):
        raise argparse.ArgumentTypeError("Doppelte Einträge sind nicht erlaubt")
    return values


def argumente(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    stage = parser.add_mutually_exclusive_group()
    stage.add_argument("--stufe2", action="store_true")
    stage.add_argument("--stufe3", action="store_true")
    parser.add_argument("--layouts", type=liste, help="z. B. maze oder straight,corner")
    parser.add_argument("--szenarien", type=liste)
    parser.add_argument("--seeds", type=lambda text: liste(text, int), default="1,2,3,4,5,6,7,8")
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--aus", default="balance/b3.jsonl")
    parser.add_argument("--md", default="balance/b3.md")
    args = parser.parse_args(argv)
    default_ids = STUFE3 if args.stufe3 else STUFE2 if args.stufe2 else PILOT
    ids = args.szenarien if args.szenarien else list(default_ids)
    allowed = (*STUFE3, "S04") if args.stufe3 else default_ids
    if not ids or set(ids) - set(allowed) or args.jobs < 1:
        parser.error("Unbekannte Szenarien oder jobs < 1")
    args.szenarien = ids
    if Path(args.aus).resolve() == Path(args.md).resolve():
        parser.error("Rohdaten und Bericht benötigen unterschiedliche Dateipfade")
    target = Path(args.md)
    if target.exists() or target.suffix.lower() == ".jsonl":
        parser.error("Bericht benötigt eine neue Datei und darf keine JSONL-Datei sein")
    return parser, args


def main(argv=None):
    parser, args = argumente(argv)
    ids, seeds = args.szenarien, args.seeds
    catalog = json.loads((ROOT / CATALOG).read_text(encoding="utf-8"))
    katalog_pruefen(catalog, ids)
    layouts_filter = args.layouts
    if layouts_filter and set(layouts_filter) - set(catalog["layouts"]):
        parser.error("Unbekanntes Layout")
    out = Path(args.aus).resolve()
    if out.exists():
        parser.error("Ergebnisdatei existiert bereits; für einen neuen Lauf einen neuen Namen verwenden")
    out.parent.mkdir(parents=True, exist_ok=True)
    logs = logordner(out)
    logs.mkdir(parents=True, exist_ok=True)
    meta = dict(protokoll.meta(), b3_catalog=fingerabdruck(CATALOG_INPUTS),
                b3_runner=fingerabdruck(RUNNER), b3_catalog_version=catalog["version"])
    cases = list(faelle(catalog, ids, seeds, args.stufe2, args.stufe3, layouts_filter))
    if not cases:
        parser.error("Keine Kombination für diese Auswahl")
    print("B3: %d Fälle; Katalog %s, Runner %s" % (len(cases), meta["b3_catalog"][:12], meta["b3_runner"][:12]), flush=True)
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        run = partial(lauf, root=ROOT, godot=os.environ.get("GODOT", "godot"), logs=logs,
                      meta=meta, out=out, lock=threading.Lock())
        list(pool.map(run, cases))
    runs = [json.loads(l) for l in out.read_text(encoding="utf-8").splitlines()]
    text, failed = bericht(runs, meta, len(cases))
    target = Path(args.md)
    target.parent.mkdir(parents=True, exist_ok=True)
    try:
        with target.open("x", encoding="utf-8") as report:
            report.write(text)
    except FileExistsError:
        parser.error("Berichtsdatei wurde inzwischen angelegt; Rohdaten bleiben erhalten")
    print("B3: %d Läufe, %s; Bericht %s" % (len(runs), "FEHLER" if failed else "OK", target))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
