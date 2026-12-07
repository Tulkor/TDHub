#!/usr/bin/env python3
"""B3-Pilot, --stufe2 oder --stufe3: Slow/AoE und festes Spiral-Maze, acht Seeds.

python3 tools/b3_szenarien.py --stufe2 [--szenarien=S01,S08,S03,S04,S06] [--seeds=1,2,3,4,5,6,7,8]
                            [--jobs=2] [--aus=balance/b3.jsonl] [--md=balance/b3.md]
python3 tools/b3_szenarien.py --stufe3 --layouts=maze [--szenarien=S01,S01b,S03]
Ohne Stufenflag bleibt die ursprüngliche Pilotmatrix erhalten. Vorher importieren; GODOT setzen.
"""
import argparse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
import copy
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import threading

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/testlauf"))
import protokoll
from b3_bericht import bericht
from b3_layout import MAZE, layout_fuer, maze_pruefen

CATALOG = "docs/balance/b3-szenarien.json"
CATALOG_INPUTS = (CATALOG, MAZE)
RUNNER = ("tools/b3_szenarien.py", "tools/testlauf/b3.gd", "tools/testlauf/b3.tscn",
          "tools/testlauf/b3_bericht.py", "tools/testlauf/b3_layout.py", "tools/testlauf/b3_tower.gd", "tools/testlauf/protokoll.py")
PILOT = ("S01", "S02", "S05", "S08")
STUFE2 = ("S01", "S08", "S03", "S04", "S06")
STUFE3 = ("S01", "S01b", "S03")


def fingerabdruck(paths):
    h = hashlib.sha256()
    for path in sorted(paths):
        h.update(path.encode() + b"\0" + (ROOT / path).read_bytes().replace(b"\r\n", b"\n") + b"\0")
    return h.hexdigest()


def katalog_pruefen(catalog, ids):
    if "maze" in catalog["layouts"]:
        maze_pruefen(catalog, ROOT)
    for s in catalog["scenarios"]:
        if s["id"] not in ids or "recipe" not in s:
            continue
        tower, tier = s["recipe"].split(":")
        definition = json.loads((ROOT / "data/towers" / (tower + ".json")).read_text(encoding="utf-8"))
        recipe = Counter("%s:%s" % (r["tower"], r["tier"]) for r in definition["recipe"])
        common = Counter(s["variants"]["crafted"].values()) - Counter({s["recipe"]: 1})
        if int(tier) != 0 or recipe != Counter(s["ingredients"]) or (
                Counter(s["variants"]["ingredients"].values()) != common + recipe):
            raise ValueError("Zutateninventar passt nicht zum Rezept: " + s["id"])


def faelle(catalog, ids, seeds, stufe2=False, stufe3=False, layouts_filter=None):
    for s in catalog["scenarios"]:
        if s["id"] not in ids:
            continue
        profiles = s["profiles"] if stufe2 or stufe3 or s["id"] == "S08" else s["profiles"][:1]
        layouts = s.get("layouts_stage3", s["layouts"]) if stufe3 else s["layouts"] if stufe2 else ["straight"]
        if layouts_filter is not None:
            layouts = [name for name in layouts if name in layouts_filter]
        placements = ("original", "swapped_D0_D1") if (stufe2 or stufe3) and s["id"] in ("S01", "S01b", "S08") else ("original",)
        for case_index, case in enumerate(s.get("cases", [s])):
            variants = [(n, build, {}) for n, build in case["variants"].items()]
            for index, ab in enumerate(case.get("ablations", s.get("ablations", []))):
                variants.append((ab.get("name", "control_%d" % index),
                                 case["variants"][ab["base"]], ab["remove"]))
            for layout_name in layouts:
                for placement in placements:
                    layout = layout_fuer(catalog, layout_name, s["id"])
                    if placement != "original":
                        layout["slots"]["D0"], layout["slots"]["D1"] = layout["slots"]["D1"], layout["slots"]["D0"]
                    for profile in profiles:
                        for variant, build, remove in variants:
                            for seed in seeds:
                                yield {"scenario": s["id"], "case": case_index, "variant": variant,
                                       "build": copy.deepcopy(build), "remove": copy.deepcopy(remove),
                                       "profile_name": profile, "profile": copy.deepcopy(catalog["enemy_profiles"][profile]),
                                       "layout_name": layout_name, "permutation": placement,
                                       "layout": copy.deepcopy(layout), "seed": seed,
                                       "comparison": s["comparison"], "recipe": s.get("recipe", ""),
                                       "ingredients": s.get("ingredients", []), "stufe2": stufe2,
                                       "stage": 3 if stufe3 else 2 if stufe2 else 1,
                                       "case_label": case.get("damage_tower", "")}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    stage = parser.add_mutually_exclusive_group()
    stage.add_argument("--stufe2", action="store_true")
    stage.add_argument("--stufe3", action="store_true")
    parser.add_argument("--layouts", help="z. B. maze oder straight,corner")
    parser.add_argument("--szenarien")
    parser.add_argument("--seeds", default="1,2,3,4,5,6,7,8")
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--aus", default="balance/b3.jsonl")
    parser.add_argument("--md", default="balance/b3.md")
    args = parser.parse_args()
    default_ids = STUFE3 if args.stufe3 else STUFE2 if args.stufe2 else PILOT
    ids = args.szenarien.split(",") if args.szenarien else list(default_ids)
    seeds = [int(s) for s in args.seeds.split(",")]
    allowed = (*STUFE3, "S04") if args.stufe3 else default_ids
    if not ids or set(ids) - set(allowed) or len(seeds) != len(set(seeds)) or args.jobs < 1:
        parser.error("Unbekannte Szenarien, doppelte Seeds oder jobs < 1")
    catalog = json.loads((ROOT / CATALOG).read_text(encoding="utf-8"))
    katalog_pruefen(catalog, ids)
    layouts_filter = args.layouts.split(",") if args.layouts else None
    if layouts_filter and set(layouts_filter) - set(catalog["layouts"]):
        parser.error("Unbekanntes Layout")
    out = Path(args.aus).resolve()
    if out.exists():
        parser.error("Ergebnisdatei existiert bereits; für einen neuen Lauf einen neuen Namen verwenden")
    out.parent.mkdir(parents=True, exist_ok=True)
    logs = ROOT / ".godot/b3" / out.stem
    logs.mkdir(parents=True, exist_ok=True)
    meta = dict(protokoll.meta(), b3_catalog=fingerabdruck(CATALOG_INPUTS),
                b3_runner=fingerabdruck(RUNNER), b3_catalog_version=catalog["version"])
    lock = threading.Lock()
    godot = os.environ.get("GODOT", "godot")

    def run(spec):
        tag = "{scenario}_{case}_{layout_name}_{permutation}_{profile_name}_{variant}_{seed}".format(**spec)
        config, log = logs / (tag + ".json"), logs / (tag + ".log")
        config.write_text(json.dumps(spec), encoding="utf-8")
        cmd = [godot, "--headless", "--audio-driver", "Dummy", "--fixed-fps", "60", "--path", str(ROOT),
               "res://tools/testlauf/b3.tscn", "--", "--spec=" + str(config)]
        with log.open("w", encoding="utf-8") as f:
            try:
                code = subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, timeout=180).returncode
            except subprocess.TimeoutExpired:
                code = 124
        suffix = ":{layout_name}:{permutation}".format(**spec) if args.stufe2 or args.stufe3 else ""
        p = {"modus": "gemtd", "seed": spec["seed"], "art": "stufe", "wert": 0,
             "schwierigkeit": "mittel", "aufstieg": 0, "tempo": 1,
             "extra": "B3:{scenario}:{case}:{profile_name}:{variant}".format(**spec) + suffix}
        with lock:
            protokoll.zeile(str(log), code, json.dumps(meta), json.dumps(p), str(out))

    cases = list(faelle(catalog, ids, seeds, args.stufe2, args.stufe3, layouts_filter))
    if not cases:
        parser.error("Keine Kombination für diese Auswahl")
    print("B3: %d Fälle; Katalog %s, Runner %s" % (len(cases), meta["b3_catalog"][:12], meta["b3_runner"][:12]), flush=True)
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        list(pool.map(run, cases))
    runs = [json.loads(l) for l in out.read_text(encoding="utf-8").splitlines()]
    text, failed = bericht(runs, meta, len(cases))
    target = Path(args.md)
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(text, encoding="utf-8")
    print("B3: %d Läufe, %s; Bericht %s" % (len(runs), "FEHLER" if failed else "OK", target))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
