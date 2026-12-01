#!/usr/bin/env python3
"""B3-Pilot mit S01/S02/S05/S08, Geraden und acht Seeds.

python3 tools/b3_szenarien.py [--szenarien=S01,S02,S05,S08] [--seeds=1,2,3,4,5,6,7,8]
                            [--jobs=2] [--aus=balance/b3.jsonl] [--md=balance/b3.md]
Vorher Ressourcen importieren (tools/godot_import.sh). GODOT bestimmt die ausführbare Datei.
Ergebnisse laufen über B2 protokoll.py; zwei Stände mit testlauf/vergleich.py vergleichen.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import copy
import json
import os
from pathlib import Path
import statistics
import subprocess
import sys
import threading

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/testlauf"))
import protokoll


def faelle(catalog, ids, seeds):
    for s in catalog["scenarios"]:
        if s["id"] not in ids:
            continue
        profiles = s["profiles"] if s["id"] == "S08" else s["profiles"][:1]
        for case_index, case in enumerate(s.get("cases", [s])):
            variants = [(n, build, {}) for n, build in case["variants"].items()]
            for index, ab in enumerate(case.get("ablations", s.get("ablations", []))):
                variants.append((ab.get("name", "control_%d" % index),
                                 case["variants"][ab["base"]], ab["remove"]))
            for profile in profiles:
                for variant, build, remove in variants:
                    for seed in seeds:
                        yield {"scenario": s["id"], "case": case_index, "variant": variant,
                               "build": copy.deepcopy(build), "remove": copy.deepcopy(remove),
                               "profile_name": profile, "profile": catalog["enemy_profiles"][profile],
                               "layout": catalog["layouts"]["straight"], "seed": seed}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--szenarien", default="S01,S02,S05,S08")
    parser.add_argument("--seeds", default="1,2,3,4,5,6,7,8")
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--aus", default="balance/b3.jsonl")
    parser.add_argument("--md", default="balance/b3.md")
    args = parser.parse_args()
    ids, seeds = args.szenarien.split(","), [int(s) for s in args.seeds.split(",")]
    if set(ids) - {"S01", "S02", "S05", "S08"} or len(seeds) != len(set(seeds)) or args.jobs < 1:
        parser.error("Nur S01/S02/S05/S08, eindeutige Seeds und jobs >= 1 sind unterstützt")
    catalog = json.loads((ROOT / "docs/balance/b3-szenarien.json").read_text(encoding="utf-8"))
    out = Path(args.aus).resolve()
    if out.exists():
        parser.error("Ergebnisdatei existiert bereits; für einen neuen Lauf einen neuen Namen verwenden")
    out.parent.mkdir(parents=True, exist_ok=True)
    logs = ROOT / ".godot/b3" / out.stem
    logs.mkdir(parents=True, exist_ok=True)
    meta = protokoll.meta()
    lock = threading.Lock()
    godot = os.environ.get("GODOT", "godot")

    def run(spec):
        tag = "{scenario}_{case}_{profile_name}_{variant}_{seed}".format(**spec)
        config, log = logs / (tag + ".json"), logs / (tag + ".log")
        config.write_text(json.dumps(spec), encoding="utf-8")
        cmd = [godot, "--headless", "--audio-driver", "Dummy", "--fixed-fps", "60", "--path", str(ROOT),
               "res://tools/testlauf/b3.tscn", "--", "--spec=" + str(config)]
        with log.open("w", encoding="utf-8") as f:
            try:
                code = subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, timeout=180).returncode
            except subprocess.TimeoutExpired:
                code = 124
        p = {"modus": "gemtd", "seed": spec["seed"], "art": "stufe", "wert": 0,
             "schwierigkeit": "mittel", "aufstieg": 0, "tempo": 1,
             "extra": "B3:{scenario}:{case}:{profile_name}:{variant}".format(**spec)}
        with lock:
            protokoll.zeile(str(log), code, json.dumps(meta), json.dumps(p), str(out))

    cases = list(faelle(catalog, ids, seeds))
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        list(pool.map(run, cases))
    runs = [json.loads(l) for l in out.read_text(encoding="utf-8").splitlines()]
    failures = [r for r in runs if r["ende"] == "abbruch" or r.get("validation_errors")]
    lines = ["# B3 Pilotmessung", "", "Stand: `%s`" % json.dumps(meta, ensure_ascii=False), "",
             "Gerade, erste Profile je Szenario; S08 mit beiden Tempoprofilen. Echte Kampfmethoden, feste 60-Hz-Schritte.",
             "Keine Freigabe allgemeiner Balancewerte. Zeitlimit und Abbruch sind keine normalen Niederlagen.", "",
             "| Szenario | Fall | Profil | Variante | Läufe | Durchbrüche Median | Austritts-HP Median | Schaden Median |",
             "|---|---:|---|---|---:|---:|---:|---:|"]
    keys = sorted({(r["scenario"], r["case"], r["profile"], r["variant"]) for r in runs if r.get("b3")})
    for key in keys:
        rs = [r for r in runs if r.get("b3") and (r["scenario"], r["case"], r["profile"], r["variant"]) == key]
        if any(r["ende"] == "zeitlimit" for r in rs):
            failures.extend(r for r in rs if r["ende"] == "zeitlimit")
            continue
        med = lambda field: statistics.median(r[field] for r in rs)
        lines.append("| %s | %d | %s | %s | %d | %g | %.2f | %.2f |" %
                     (*key, len(rs), med("leaks"), med("leak_hp"), med("damage")))
    lines += ["", "Technische Fehler/Zeitlimits: %d von %d Läufen." % (len(failures), len(cases))]
    target = Path(args.md)
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("B3: %d Läufe, %d Fehler/Zeitlimits; Bericht %s" % (len(cases), len(failures), target))
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
