#!/usr/bin/env python3
"""Hilfsskript für tools/testlauf.sh: Fingerabdruck des Entwicklungsstands und eine Ergebniszeile je Lauf.

  protokoll.py meta
      JSON: rev (git, kurz), rev_dirty (ungesicherte Änderungen an Spiel, Daten oder Bots), daten / code / bot
      (Inhalts-Hashes von data/, scripts/ und tools/testlauf/, Zeilenenden normalisiert, also auf Windows und Linux gleich).
  protokoll.py zeile <log> <exitcode> <meta-json> <param-json> <aus.jsonl>
      Liest „ERGEBNIS {json}“ aus dem Log, ergänzt Meta und Parameter und hängt die Zeile an aus.jsonl an. Ohne
      Ergebnis wird trotzdem eine Zeile geschrieben (ende = abbruch, grund timeout oder absturz), damit fehlende
      Läufe in Auswertung und Vergleich sichtbar bleiben statt still zu fehlen. Gibt eine Kurzzeile aus.
  protokoll.py szenario <name>
      Gibt die Argumente des Szenarios aus tools/testlauf/szenarien.json aus (eins je Zeile), für testlauf.sh.

Ende-Arten: sieg, niederlage (Spiel regulär verloren), zeitlimit (Bot-Grenze an Spielbildern erreicht, Partie lief
noch), abbruch (kein Ergebnis: Prozess-Zeitlimit oder Absturz).
"""
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TEXT = {".json", ".txt", ".gd", ".cfg", ".csv", ".md", ".tres", ".tscn", ".gdshader", ".py", ".sh"}


def _hash(rel):
    h = hashlib.sha1()
    base = os.path.join(ROOT, rel)
    for dp, dn, fn in os.walk(base):
        dn[:] = sorted(d for d in dn if d != "__pycache__")
        for f in sorted(fn):
            if f.endswith((".import", ".uid", ".pyc", ".pyo")):
                continue
            p = os.path.join(dp, f)
            b = Path(p).read_bytes()
            if os.path.splitext(f)[1] in TEXT:
                b = b.replace(b"\r\n", b"\n")
            h.update(os.path.relpath(p, base).replace("\\", "/").encode() + b"\0" + b + b"\0")
    return h.hexdigest()[:10]


def _git(*args):
    try:
        return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True).stdout.strip()
    except OSError:
        return ""


def meta():
    dirty = _git("status", "--porcelain", "--", "data", "scripts", "scenes", "tools/testlauf")
    return {"rev": _git("rev-parse", "--short=10", "HEAD") or "?", "rev_dirty": bool(dirty),
            "daten": _hash("data"), "code": _hash("scripts"), "bot": _hash("tools/testlauf")}


def ende(d):
    if d.get("sieg"):
        return "sieg"
    if "beendet" in d:
        return "niederlage" if d["beendet"] else "zeitlimit"
    return "niederlage"


def zeile(log, code, meta_json, param_json, aus, prefix="ERGEBNIS "):
    m = json.loads(meta_json)
    p = json.loads(param_json)
    res = None
    parse_error = False
    text = Path(log).read_text(encoding="utf-8", errors="replace") if os.path.exists(log) else ""
    for line in text.splitlines():
        if line.startswith(prefix):
            try:
                res = json.loads(line[len(prefix):])
                if not isinstance(res, dict):
                    res = None
                    parse_error = True
            except json.JSONDecodeError:
                parse_error = True
            break
    script_error = any("SCRIPT ERROR" in l or "Parse Error" in l for l in text.splitlines())
    if res is None or int(code) != 0 or script_error:
        # Kein Ergebnis: trotzdem eine Zeile, damit der Lauf als fehlerhaft auffällt
        res = {"modus": p["modus"], "seed": int(p["seed"]), "schwierigkeit": p["schwierigkeit"],
               "aufstieg": int(p["aufstieg"]), "tempo": float(p["tempo"]), "sieg": False,
               "ende": "abbruch", "grund": "timeout" if int(code) == 124 else
               ("skriptfehler" if script_error else ("ungueltiges_ergebnis" if parse_error else
                ("fehlendes_ergebnis" if int(code) == 0 else "absturz"))), "exit": int(code)}
        if p["art"] == "skill":
            res["skill"] = float(p["wert"])
            res["stufe"] = 0
        else:
            res["stufe"] = int(p["wert"])
        fehler = [l for l in text.splitlines() if "SCRIPT ERROR" in l or "ERROR:" in l][:3]
        if fehler:
            res["fehler"] = fehler
    elif prefix == "ERGEBNIS ":
        res["ende"] = ende(res)
    else:
        res.setdefault("stufe", int(p["wert"]))
        res.setdefault("seed", int(p["seed"]))
    res.update({k: v for k, v in m.items()})
    for k in ("label", "szenario", "extra"):
        if p.get(k):
            res[k] = p[k]
    res["log"] = log
    with open(aus, "a", encoding="utf-8") as f:
        f.write(json.dumps(res, ensure_ascii=False) + "\n")
    a = int(res.get("aufstieg", 0))
    bot = ("Skill %g" % res["skill"]) if "skill" in res else "Stufe %d" % res["stufe"]
    diff = res.get("schwierigkeit", "mittel") + (" +%d" % a if a else "")
    if res.get("ende") == "abbruch":
        print("%-12s %-9s %-9s Seed %d: ABBRUCH (%s), Log %s" % (res["modus"], diff, bot, res["seed"], res["grund"], log))
        for l in res.get("fehler", []):
            print("    " + l)
    elif prefix == "DRUCK ":
        print("%-12s %-9s Druck/Leben %s, Stand %s" % (
            res["modus"], diff, res.get("druck_pro_leben", "?"), res.get("rev", "?")))
    else:
        print("%-12s %-9s %-9s Seed %d: %-10s Welle %d/%d, Leben %s, %ds" % (
            res["modus"], diff, bot, res["seed"], res["ende"].upper(), res["welle"], res["wellen"],
            round(float(res["leben"])), res.get("echtzeit_s", 0)))


def szenario(name):
    alle = json.load(open(os.path.join(ROOT, "tools/testlauf/szenarien.json"), encoding="utf-8"))
    if name not in alle:
        sys.exit("unbekanntes Szenario %s, vorhanden: %s" % (name, ", ".join(k for k in alle if not k.startswith("_"))))
    s = alle[name]
    for k, v in s.items():
        if k in ("beschreibung", "seeds_nachladen"):
            continue
        print("--%s=%s" % (k, v))


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "meta":
        print(json.dumps(meta()))
    elif cmd == "zeile":
        zeile(*sys.argv[2:7])
    elif cmd == "druckzeile":
        zeile(*sys.argv[2:7], prefix="DRUCK ")
    elif cmd == "szenario":
        szenario(sys.argv[2])
    else:
        print(__doc__)
        sys.exit(1)
