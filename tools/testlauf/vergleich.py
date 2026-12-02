#!/usr/bin/env python3
"""Paarweiser Vorher-/Nachher-Vergleich zweier Testlauf-Ergebnisse (tools/testlauf.sh --aus=…).

Aufruf: python3 tools/testlauf/vergleich.py vorher.jsonl nachher.jsonl [--md=bericht.md] [--streng] [--wiederholbar]
Gepaart wird je identischem Szenario und Seed (Modus, Schwierigkeit, Aufstieg, Bot-Stufe/Skill, Checkpoint, Extra, Seed).
Je Szenario: Paare, Ende vorher → nachher, Differenz der erreichten Welle (Median, Mittel mit 90-%-Bootstrap-Intervall,
Spannweite), besser/gleich/schlechter und Differenz der Leben am Ende. Urteil „besser“/„schlechter“ nur, wenn das
Intervall die Null nicht enthält; sonst „unklar“ mit Vorschlag, welche Seeds nachgeladen werden (szenarien.json).

Ausgewiesen statt still verworfen: Abbrüche (kein Ergebnis), doppelte Läufe, Läufe ohne Partner auf der anderen
Seite, abweichendes Tempo oder Tickrate. Haben beide Seiten denselben Stand (rev, daten, code, bot), ist es eine
Wiederholbarkeitsprüfung: jedes Paar müsste dann exakt gleich ausgehen; Abweichungen werden gezählt.
Exit 0; mit --streng Exit 1 bei Abbrüchen, Doppelten, fehlenden Partnern oder verschiedenen Tickraten.
--wiederholbar verlangt zusätzlich denselben Stand und exakt gleiche Simulationswerte (ohne Laufmetadaten).
Bei B3 zählt zuerst weniger Durchbruch, danach weniger gegnerische HP beim Austritt. Bot-Stufen sind keine gemessene
menschliche Spielstärke.
"""
import json
import random
import statistics
import sys
from collections import defaultdict
from pathlib import Path

FELDER_STAND = ("rev", "rev_dirty", "daten", "code", "bot")
LAUF_METADATEN = set(FELDER_STAND) | {"log", "label", "echtzeit_s", "szenario"}
B3_STAND = ("b3_catalog", "b3_runner", "b3_catalog_version")
LAUF_METADATEN.update(B3_STAND)


def spielergebnis(r):
    """Alle Simulationswerte vergleichen, nicht nur gerundete Welle/Leben; Laufzeit und Dateipfad sind verschieden."""
    return {k: v for k, v in r.items() if k not in LAUF_METADATEN}


def fortschritt(r):
    if r.get("b3"):
        # Ein Durchbruch wiegt mehr als jede mögliche HP-Differenz derselben Welle.
        return -float(r["leaks"]) + 0.5 * (1.0 - float(r["leak_hp"]) / float(r["hp_total"]))
    return int(r["welle"]) + (0.5 if ende(r) == "sieg" else 0)


def bot(r):
    t = f"Skill {r['skill']:g}" if "skill" in r else f"Stufe {r.get('stufe', '?')}"
    if r.get("checkpoint"):
        t += f" ab W{r['checkpoint']}"
    return t


def szen(r):
    a = int(r.get("aufstieg", 0))
    return (r["modus"], r.get("schwierigkeit", "mittel") + (f" +{a}" if a else ""), bot(r), r.get("extra", ""))


def lesen(pfad):
    runs, doppelt = {}, []
    for l in Path(pfad).read_text(encoding="utf-8").splitlines():
        if not l.strip():
            continue
        r = json.loads(l)
        k = szen(r) + (int(r["seed"]),)
        if k in runs:
            doppelt.append(k)
        runs[k] = r
    staende = sorted({tuple(str(r.get(f, "?")) for f in FELDER_STAND) for r in runs.values()})
    return runs, doppelt, staende


def ende(r):
    return r.get("ende") or ("sieg" if r.get("sieg") else "niederlage")


def bootstrap(d, n=2000):
    """90-%-Intervall des Mittelwerts (fester Zufall, damit der Bericht reproduzierbar ist)."""
    if len(d) < 2:
        return (d[0], d[0]) if d else (0, 0)
    rng = random.Random(12345)
    m = sorted(statistics.fmean(rng.choices(d, k=len(d))) for _ in range(n))
    return m[int(0.05 * n)], m[int(0.95 * n) - 1]


def stand_txt(s):
    return "rev %s%s, daten %s, code %s, bot %s" % (s[0], "+lokal" if s[1] == "True" else "", s[2], s[3], s[4])


def main():
    pos = [a for a in sys.argv[1:] if not a.startswith("--")]
    opt = dict(a[2:].split("=", 1) if "=" in a else (a[2:], "1") for a in sys.argv[1:] if a.startswith("--"))
    if len(pos) != 2:
        print(__doc__)
        sys.exit(1)
    a, dop_a, st_a = lesen(pos[0])
    b, dop_b, st_b = lesen(pos[1])
    b3_only = bool(a or b) and all(r.get("b3") for r in [*a.values(), *b.values()] if ende(r) != "abbruch")
    gleich_stand = st_a == st_b and len(st_a) == 1
    b3_a = {tuple(str(r.get(f, "?")) for f in B3_STAND) for r in a.values() if r.get("b3")}
    b3_b = {tuple(str(r.get(f, "?")) for f in B3_STAND) for r in b.values() if r.get("b3")}
    b3_hashes = any(r.get("b3_catalog") for r in [*a.values(), *b.values()])
    if b3_hashes:
        gleich_stand = gleich_stand and b3_a == b3_b
    out = ["# Testlauf-Vergleich" + (" (Wiederholbarkeit: gleicher Stand)" if gleich_stand else ""), ""]
    out.append("- Vorher: `%s`, %d Läufe; %s" % (pos[0], len(a), "; ".join(stand_txt(s) for s in st_a)))
    out.append("- Nachher: `%s`, %d Läufe; %s" % (pos[1], len(b), "; ".join(stand_txt(s) for s in st_b)))
    probleme = 0
    if b3_hashes:
        for name, hashes in (("vorher", b3_a), ("nachher", b3_b)):
            out.append(f"- B3 {name}: " + "; ".join(f"Katalog {h[0]}, Runner {h[1]}, Version {h[2]}" for h in sorted(hashes)))
            if len(hashes) != 1 or any("?" in h for h in hashes):
                probleme += 1
                out.append(f"- **Achtung:** {name}: B3-Fingerabdrücke fehlen oder sind gemischt.")
        if {h[0] for h in b3_a} != {h[0] for h in b3_b}:
            probleme += 1
            out.append("- **Achtung:** B3-Katalog verschieden; kein unveränderter Versuchsplan.")
    for name, st in (("vorher", st_a), ("nachher", st_b)):
        if len(st) > 1:
            probleme += 1
            out.append(f"- **Achtung:** {name} enthält {len(st)} verschiedene Stände.")
    for name, dop in (("vorher", dop_a), ("nachher", dop_b)):
        if dop:
            probleme += len(dop)
            out.append(f"- **Doppelt ({name}, letzter zählt):** " + ", ".join(f"{k[0]} {k[1]} {k[2]} Seed {k[4]}" for k in dop))
    nur_a = sorted(set(a) - set(b))
    nur_b = sorted(set(b) - set(a))
    if nur_a or nur_b:
        probleme += len(nur_a) + len(nur_b)
        out.append("- **Ohne Partner:** " + ", ".join(
            [f"{k[0]} {k[1]} {k[2]} Seed {k[4]} nur vorher" for k in nur_a] +
            [f"{k[0]} {k[1]} {k[2]} Seed {k[4]} nur nachher" for k in nur_b]))
    abbr = [(n, k, r) for n, d in (("vorher", a), ("nachher", b)) for k, r in d.items() if ende(r) == "abbruch"]
    if abbr:
        probleme += len(abbr)
        out.append("- **Abbrüche (nicht verglichen):** " + ", ".join(
            f"{k[0]} {k[2]} Seed {k[4]} {n} ({r.get('grund', '?')})" for n, k, r in abbr))
    gruppen = defaultdict(list)
    abweichend = 0
    for k in sorted(set(a) & set(b)):
        ra, rb = a[k], b[k]
        if ende(ra) == "abbruch" or ende(rb) == "abbruch":
            continue
        if ra.get("tempo") != rb.get("tempo") or ra.get("tickrate", 60) != rb.get("tickrate", 60):
            probleme += 1
            out.append(f"- **Achtung:** {k[0]} {k[2]} Seed {k[4]}: Tempo/Tickrate verschieden "
                       f"({ra.get('tempo')}/{ra.get('tickrate', 60)} gegen {rb.get('tempo')}/{rb.get('tickrate', 60)})")
            continue
        gruppen[k[:4]].append((k[4], ra, rb))
        if spielergebnis(ra) != spielergebnis(rb):
            abweichend += 1
            if opt.get("wiederholbar"):
                felder = sorted(k for k in set(ra) | set(rb)
                                if k not in LAUF_METADATEN and ra.get(k) != rb.get(k))
                out.append(f"- **Abweichung:** {k[0]} {k[2]} Seed {k[4]}: " + ", ".join(felder))
    if gleich_stand:
        n = sum(len(v) for v in gruppen.values())
        out.append(f"- **Wiederholbarkeit:** {n - abweichend} von {n} Paaren exakt gleich"
                   + (" (nicht deterministisch, Unterschiede unten sind Streuung)" if abweichend else ""))
    out += ["", "| Modus | Schwierigkeit | Bot | Extra | Paare | Ende vorher → nachher (S/N/Z) | Δ Welle Median | "
            "Δ Welle Ø [90 %] | Δ min–max | besser/gleich/schlechter | Δ Leben Ø | Urteil |",
            "|---|---|---|---|---:|---|---:|---|---|---|---:|---|"]
    nachladen = []
    for g in sorted(gruppen):
        ps = gruppen[g]
        dw = [fortschritt(rb) - fortschritt(ra) for _, ra, rb in ps]
        dl = [float(rb["leben"]) / max(float(rb.get("leben_start", 1)), 1e-9) * 100 -
              float(ra["leben"]) / max(float(ra.get("leben_start", 1)), 1e-9) * 100 for _, ra, rb in ps]
        en = lambda i: "/".join(str(sum(1 for p in ps if ende(p[i]) == e)) for e in ("sieg", "niederlage", "zeitlimit"))
        lo, hi = bootstrap(dw)
        bs = (sum(1 for d in dw if d > 0), sum(1 for d in dw if d == 0), sum(1 for d in dw if d < 0))
        if lo > 0:
            urteil = "besser"
        elif hi < 0:
            urteil = "schlechter"
        elif all(d == 0 for d in dw):
            urteil = "gleich"
        else:
            urteil = "unklar"
            nachladen.append(g)
        out.append(f"| {g[0]} | {g[1]} | {g[2]} | {g[3]} | {len(ps)} | {en(1)} → {en(2)} | {statistics.median(dw):+g} | "
                   f"{statistics.fmean(dw):+.2f} [{lo:+.2f}, {hi:+.2f}] | {min(dw):+g} bis {max(dw):+g} | "
                   f"{bs[0]}/{bs[1]}/{bs[2]} | {statistics.fmean(dl):+.1f} % | {urteil} |")
    out.append("")
    out.append("Δ Welle: erreichte Welle nachher minus vorher je Seed, ein Sieg zählt +0,5. Δ Leben in Prozent der Startleben.")
    if nachladen:
        out.append("")
        out.append("Unklar (Streuung größer als Effekt), mehr Seeds nachladen, z. B. `seeds_nachladen` aus "
                   "tools/testlauf/szenarien.json für beide Stände: " +
                   ", ".join(f"{g[0]} {g[1]} {g[2]}" for g in nachladen))
    text = "\n".join(out)
    if b3_only:
        text = text.replace("Δ Welle", "Δ B3-Zielwert")
        text = text.replace("erreichte Welle nachher minus vorher je Seed, ein Sieg zählt +0,5.",
                            "weniger Durchbrüche zuerst, danach geringere Austritts-HP; "
                            "Zielwert = -Durchbrüche + 0,5 × (1 - Austritts-HP / Gesamt-HP).")
    print(text)
    if opt.get("md"):
        open(opt["md"], "w", encoding="utf-8").write(text + "\n")
    if opt.get("wiederholbar") and (abweichend or not gleich_stand or not gruppen):
        probleme += 1
    if (opt.get("streng") or opt.get("wiederholbar")) and probleme:
        sys.exit(1)


if __name__ == "__main__":
    main()
