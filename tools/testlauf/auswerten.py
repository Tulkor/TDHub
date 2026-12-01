#!/usr/bin/env python3
"""Wertet die Testläufe aus (tools/testlauf.sh): je Modus, Schwierigkeit (+Aufstieg) und Bot-Stufe/Skill Siege, erreichte
Welle, wo Leben verloren gehen und wie knapp es vorher war (messung.gd: Weg-Anteil des vordersten Gegners je Welle).
Aufruf: python3 tools/testlauf/auswerten.py [ergebnisse.jsonl] [--md=datei.md] [--gruppe=rasse|filiale] [--knapp=0.9]
Spalte „Erste knappe Welle“: erste Welle, in der ein Gegner mindestens --knapp des Wegs schaffte (Median der Läufe);
„Puffer“: wie viele Wellen zwischen der ersten knappen Welle und dem Ende lagen (klein = kippt plötzlich).
„Ende S/N/Z/A“: Sieg, reguläre Niederlage, Zeitlimit (Bot-Grenze, Partie lief noch), Abbruch (kein Ergebnis). Abbrüche
zählen nicht in Wellen und Leben; doppelte Läufe (gleiches Szenario, Seed und Stand) werden gemeldet, nur der letzte zählt.
Welle als Median mit Quartilen (Q1–Q3) und min–max."""
import json, sys, statistics
from collections import defaultdict

STUFEN = {1: "Gelegenheit", 2: "Solide", 3: "Gut", 4: "Sehr gut"}
REIHE = {"einfach": 0, "mittel": 1, "schwer": 2}


def schwierigkeit(r):
    a = int(r.get("aufstieg", 0))
    return r.get("schwierigkeit", "mittel").capitalize() + (f" +{a}" if a else "")


def diff_key(r):
    return (REIHE.get(r.get("schwierigkeit", "mittel"), 1), int(r.get("aufstieg", 0)))


def erste_knappe(r, grenze):
    for i, k in enumerate(r.get("knapp", [])):
        if float(k) >= grenze:
            return i + 1
    return None
NAMEN = {"gemtd": "GemTD", "eevetd": "eeveTD", "shoppingmaul": "Shopping Maul", "randgruppen": "Randgruppen TD", "youtd": "YouTD",
         "survivors": "Tower Survivors", "bollwerk": "Bollwerk"}


def bot_name(r):
    """Spalte Bot: feste Stufe, Spielstärke (--skill) und ggf. Checkpoint."""
    t = f"Skill {r['skill']:g}" if "skill" in r else f"{r['stufe']} {STUFEN.get(r['stufe'], '')}"
    if r.get("checkpoint"):
        t += f" ab W{r['checkpoint']}"
    return t


def bot_key(r):
    return (1 if "skill" in r else 0, float(r.get("skill", r.get("stufe", 0))), int(r.get("checkpoint", 0)))


def main():
    pfad = "/tmp/gemtd-testlauf/ergebnisse.jsonl"
    md = None
    gruppe = None
    grenze = 0.9
    for a in sys.argv[1:]:
        if a.startswith("--knapp="):
            grenze = float(a[8:])
            continue
        if a.startswith("--md="):
            md = a[5:]
        elif a.startswith("--gruppe="):
            gruppe = a[9:]
        else:
            pfad = a
    alle = [json.loads(l) for l in open(pfad, encoding="utf-8") if l.strip()]
    runs, doppelt = [], 0
    gesehen = {}
    for r in alle:
        k = (r["modus"], diff_key(r), bot_key(r), r.get("extra", ""), r.get("seed"), r.get("rev"), r.get("daten"),
             r.get("bot"), r.get("label", ""))
        if k in gesehen:
            doppelt += 1
            runs[gesehen[k]] = r
        else:
            gesehen[k] = len(runs)
            runs.append(r)
    out = []
    staende = sorted({(r.get("rev", "?"), r.get("daten", "?"), r.get("bot", "?")) for r in runs})
    if len(staende) > 1:
        out.append("**Achtung:** %d verschiedene Stände in einer Auswertung (rev/daten/bot): %s. Für Vergleiche "
                   "tools/testlauf/vergleich.py nutzen." % (len(staende), "; ".join("/".join(s) for s in staende)))
    if doppelt:
        out.append("**Achtung:** %d doppelte Läufe (gleiches Szenario, Seed und Stand), nur der jeweils letzte zählt." % doppelt)
    abbruch = [r for r in runs if r.get("ende") == "abbruch"]
    if abbruch:
        out.append("**Abbrüche ohne Ergebnis (%d):** %s" % (len(abbruch), ", ".join(
            "%s %s Seed %s (%s)" % (r["modus"], bot_name(r), r["seed"], r.get("grund", "?")) for r in abbruch)))
    by = defaultdict(list)
    for r in runs:
        key = (r["modus"], diff_key(r), bot_key(r), r.get(gruppe, "") if gruppe else "")
        by[key].append(r)
    for modus in NAMEN:
        keys = sorted(k for k in by if k[0] == modus)
        if not keys:
            continue
        out.append(f"\n### {NAMEN[modus]}\n")
        out.append("| Schwierigkeit | Bot | Gruppe | Läufe | Ende S/N/Z/A | Welle (Median, Q1–Q3, min–max) | Erste knappe Welle | "
                   "Puffer | Leben am Ende (Ø) | Teuerste Wellen (verlorene Leben gesamt) |")
        out.append("|---|---|---|---:|---|---|---:|---:|---:|---|")
        for k in keys:
            alle_k = by[k]
            rs = [r for r in alle_k if r.get("ende") != "abbruch"]
            enden = "/".join(str(sum(1 for r in alle_k if r.get("ende", "sieg" if r.get("sieg") else "niederlage") == e))
                             for e in ("sieg", "niederlage", "zeitlimit", "abbruch"))
            if not rs:
                out.append(f"| {schwierigkeit(alle_k[0])} | {bot_name(alle_k[0])} | {k[3]} | {len(alle_k)} | {enden} | – | – | – | – | – |")
                continue
            wellen = [r["welle"] for r in rs]
            loss = defaultdict(float)
            by_type = defaultdict(float)
            for r in rs:
                typen = r.get("typen", [])
                for i, v in enumerate(r.get("verluste", [])):
                    loss[i] += float(v)
                    if i < len(typen) and float(v) > 0:
                        by_type[str(typen[i])] += float(v)
            top = sorted(((v, i) for i, v in loss.items() if v > 0), reverse=True)[:4]
            tt = ", ".join(f"W{i + 1}: {v:g}" for v, i in top)
            if by_type:
                tt += " · nach Typ: " + ", ".join(f"{t} {v:g}" for t, v in sorted(by_type.items(), key=lambda x: -x[1]))
            ek = [e for e in (erste_knappe(r, grenze) for r in rs) if e is not None]
            ek_txt = f"{statistics.median(ek):g}" if ek else "–"
            puffer = [r["welle"] - e for r, e in ((r, erste_knappe(r, grenze)) for r in rs) if e is not None]
            pf_txt = f"{statistics.median(puffer):g}" if puffer else "–"
            q = statistics.quantiles(wellen, n=4) if len(wellen) > 1 else [wellen[0]] * 3
            out.append(f"| {schwierigkeit(rs[0])} | {bot_name(rs[0])} | {k[3]} | {len(alle_k)} | {enden} | "
                       f"{statistics.median(wellen):g} ({q[0]:g}–{q[2]:g}, {min(wellen)}–{max(wellen)}) von {rs[0]['wellen']} | "
                       f"{ek_txt} | {pf_txt} | "
                       f"{statistics.mean(float(r['leben']) for r in rs):.0f} von {rs[0]['leben_start']} | {tt} |")
    text = "\n".join(out)
    print(text)
    if md:
        open(md, "w").write(text + "\n")


if __name__ == "__main__":
    main()
