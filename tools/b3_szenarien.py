#!/usr/bin/env python3
"""B3-Pilot oder --stufe2: Platztausch/Ecke sowie S03/S04/S06, acht Seeds.

python3 tools/b3_szenarien.py --stufe2 [--szenarien=S01,S08,S03,S04,S06] [--seeds=1,2,3,4,5,6,7,8]
                            [--jobs=2] [--aus=balance/b3.jsonl] [--md=balance/b3.md]
Ohne --stufe2 bleibt die ursprüngliche Pilotmatrix erhalten. Vorher importieren; GODOT setzen.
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

CATALOG = "docs/balance/b3-szenarien.json"
RUNNER = ("tools/b3_szenarien.py", "tools/testlauf/b3.gd", "tools/testlauf/b3.tscn",
          "tools/testlauf/b3_bericht.py", "tools/testlauf/protokoll.py")
PILOT = ("S01", "S02", "S05", "S08")
STUFE2 = ("S01", "S08", "S03", "S04", "S06")


def fingerabdruck(paths):
    h = hashlib.sha256()
    for path in sorted(paths):
        h.update(path.encode() + b"\0" + (ROOT / path).read_bytes().replace(b"\r\n", b"\n") + b"\0")
    return h.hexdigest()


def katalog_pruefen(catalog, ids):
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


def faelle(catalog, ids, seeds, stufe2=False):
    for s in catalog["scenarios"]:
        if s["id"] not in ids:
            continue
        profiles = s["profiles"] if stufe2 or s["id"] == "S08" else s["profiles"][:1]
        layouts = s["layouts"] if stufe2 else ["straight"]
        placements = ("original", "swapped_D0_D1") if stufe2 and s["id"] in ("S01", "S08") else ("original",)
        for case_index, case in enumerate(s.get("cases", [s])):
            variants = [(n, build, {}) for n, build in case["variants"].items()]
            for index, ab in enumerate(case.get("ablations", s.get("ablations", []))):
                variants.append((ab.get("name", "control_%d" % index),
                                 case["variants"][ab["base"]], ab["remove"]))
            for layout_name in layouts:
                for placement in placements:
                    layout = copy.deepcopy(catalog["layouts"][layout_name])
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
                                       "ingredients": s.get("ingredients", []), "stufe2": stufe2}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--stufe2", action="store_true")
    parser.add_argument("--szenarien")
    parser.add_argument("--seeds", default="1,2,3,4,5,6,7,8")
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--aus", default="balance/b3.jsonl")
    parser.add_argument("--md", default="balance/b3.md")
    args = parser.parse_args()
    ids = args.szenarien.split(",") if args.szenarien else list(STUFE2 if args.stufe2 else PILOT)
    seeds = [int(s) for s in args.seeds.split(",")]
    if not ids or set(ids) - set(STUFE2 if args.stufe2 else PILOT) or len(seeds) != len(set(seeds)) or args.jobs < 1:
        parser.error("Unbekannte Szenarien, doppelte Seeds oder jobs < 1")
    catalog = json.loads((ROOT / CATALOG).read_text(encoding="utf-8"))
    katalog_pruefen(catalog, ids)
    out = Path(args.aus).resolve()
    if out.exists():
        parser.error("Ergebnisdatei existiert bereits; für einen neuen Lauf einen neuen Namen verwenden")
    out.parent.mkdir(parents=True, exist_ok=True)
    logs = ROOT / ".godot/b3" / out.stem
    logs.mkdir(parents=True, exist_ok=True)
    meta = dict(protokoll.meta(), b3_catalog=fingerabdruck([CATALOG]),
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
        suffix = ":{layout_name}:{permutation}".format(**spec) if args.stufe2 else ""
        p = {"modus": "gemtd", "seed": spec["seed"], "art": "stufe", "wert": 0,
             "schwierigkeit": "mittel", "aufstieg": 0, "tempo": 1,
             "extra": "B3:{scenario}:{case}:{profile_name}:{variant}".format(**spec) + suffix}
        with lock:
            protokoll.zeile(str(log), code, json.dumps(meta), json.dumps(p), str(out))

    cases = list(faelle(catalog, ids, seeds, args.stufe2))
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
