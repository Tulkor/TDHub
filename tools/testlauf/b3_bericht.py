"""Deskriptive B3-Auswertung mit gepaarten Differenzen je Seed."""
from collections import defaultdict
import json
import statistics


def gruppe(r):
    return r["scenario"], r["case"], r["layout_name"], r["permutation"], r["profile"]


def empfaenger(r, field):
    return sum(t[field] for slot, t in r["towers"].items() if slot.startswith("D"))


def kontraste(index, a, b, metric):
    return [metric(r) - metric(index[b, seed]) for (variant, seed), r in sorted(index.items())
            if variant == a and (b, seed) in index]


def bereich(values):
    return "%+.3f [%+.3f; %+.3f]" % (statistics.median(values), min(values), max(values))


def bericht(runs, meta, expected):
    good = [r for r in runs if r.get("b3") and r["ende"] not in ("abbruch", "zeitlimit") and not r.get("validation_errors")]
    failures = len(runs) - len(good)
    lines = ["# B3 Messung", "", "Stand: `%s`" % json.dumps(meta, ensure_ascii=False), "",
             "Echte Kampfmethoden, feste 60-Hz-Schritte. Zielsekunden sind summierte lebende Gegnersekunden in Reichweite.",
             "D0/D1 behalten ihre Rolle; beim Platztausch werden ihre Koordinaten getauscht. Keine Balancefreigabe.", "",
             "| Szenario/Fall | Layout/Plätze | Profil | Variante | n | Durchbrüche Median | Austritts-HP | Schaden D* | Schaden Quellen |",
             "|---|---|---|---|---:|---:|---:|---:|---:|"]
    groups, by_case = defaultdict(list), defaultdict(dict)
    for r in good:
        groups[gruppe(r) + (r["variant"],)].append(r)
        by_case[gruppe(r)][r["variant"], r["seed"]] = r
    med = statistics.median
    for (s, c, layout, pos, p, v), rs in sorted(groups.items()):
        lines.append("| %s/%d | %s/%s | %s | %s | %d | %g | %.2f | %.2f | %.2f |" %
                     (s, c, layout, pos, p, v, len(rs), med(r["leaks"] for r in rs), med(r["leak_hp"] for r in rs),
                      med(empfaenger(r, "damage") for r in rs), med(r["damage"] - empfaenger(r, "damage") for r in rs)))
    lines += ["", "## Einzelne Tower", "", "Je Zelle: Schaden / Angriffe / Gegnersekunden / aktive Sekunden mit mindestens einem Ziel (Median). Weitere Quellen und Boni vollständig in JSONL.", "",
              "| Szenario/Fall | Layout/Plätze | Profil | Variante | D0 | D1 |", "|---|---|---|---|---|---|"]
    for (s, c, layout, pos, p, v), rs in sorted(groups.items()):
        cells = ["%.2f / %g / %.3f / %.3f" % tuple(med(r["towers"][slot][f] for r in rs)
                 for f in ("damage", "attacks", "target_seconds", "has_target_seconds")) if slot in rs[0]["towers"] else "–" for slot in ("D0", "D1")]
        lines.append("| %s/%d | %s/%s | %s | %s | %s | %s |" % (s, c, layout, pos, p, v, *cells))
    lines += ["", "## Gepaarte Kontraste", "", "Median [min; max] der Differenzen je identischem Seed. Keine Signifikanzbehauptung.", "",
              "| Szenario/Fall | Layout/Plätze | Profil | Kontrast | n | Δ Gesamtschaden | Δ D0-Angriffe | Δ D0-Gegnersekunden | Δ D0-aktive Sekunden |",
              "|---|---|---|---|---:|---|---|---|---|"]
    for (s, c, layout, pos, p), index in sorted(by_case.items()):
        pairs = [("support" if s in ("S01", "S02") else "full" if s in ("S05", "S08") else "crafted", "control_0")]
        if s in ("S03", "S04"):
            pairs.append(("crafted", "ingredients"))
        if s == "S06":
            pairs = [("both", "neither"), ("speed_only", "neither"), ("damage_only", "neither")]
        for a, b in pairs:
            ds = [kontraste(index, a, b, metric) for metric in (lambda r: r["damage"],
                  lambda r: r["towers"]["D0"]["attacks"], lambda r: r["towers"]["D0"]["target_seconds"],
                  lambda r: r["towers"]["D0"]["has_target_seconds"])]
            if ds[0]:
                lines.append("| %s/%d | %s/%s | %s | %s − %s | %d | %s | %s | %s | %s |" %
                             (s, c, layout, pos, p, a, b, len(ds[0]), *map(bereich, ds)))
    lines += ["", "## S06: getrennte Ratenprobe und Wechselwirkung", "",
              "Ratenprobe: ein unbewegliches Ziel mit 1 Milliarde HP, 30 Sekunden, keine Kills. Separater Spielknoten vor der Welle; danach neu aufgebaut und neu geseedet.",
              "Nominale Empfängerrate: (1 + Tempo) × (1 + Schaden); beide Auren 1,56. Endlicher Team-Schaden muss nicht um 56 % steigen.", "",
              "| Profil | Variante | n | D0 nomineller Faktor | D0 Probe-Angriffe | D0 Probe-DPS | D1 Probe-DPS |",
              "|---|---|---:|---:|---:|---:|---:|"]
    for key, rs in sorted(groups.items()):
        if key[0] != "S06":
            continue
        probes = [r["rate_probe"] for r in rs]
        lines.append("| %s | %s | %d | %.3f | %g | %.2f | %.2f |" %
                     (key[4], key[5], len(rs), med(r["towers"]["D0"]["nominal_rate_ratio"] for r in probes),
                      med(r["towers"]["D0"]["attacks"] for r in probes),
                      med(r["towers"]["D0"]["damage"] / r["sim_seconds"] for r in probes),
                      med(r["towers"]["D1"]["damage"] / r["sim_seconds"] for r in probes)))
    for key, index in sorted(by_case.items()):
        if key[0] != "S06":
            continue
        seeds = [sd for v, sd in index if v == "both" and all((n, sd) in index for n in ("speed_only", "damage_only", "neither"))]
        for name, metric in (("Empfänger", lambda r: empfaenger(r, "damage")), ("Team", lambda r: r["damage"])):
            ds = [metric(index["both", sd]) - metric(index["speed_only", sd]) - metric(index["damage_only", sd]) + metric(index["neither", sd]) for sd in seeds]
            if ds:
                lines.append("\nS06 %s, %s: beide − Tempo − Schaden + ohne = %s, n=%d." % (key[4], name, bereich(ds), len(ds)))
    lines += ["", "Technische Fehler/Zeitlimits: %d; geschrieben %d von %d Läufen." % (failures, len(runs), expected)]
    return "\n".join(lines) + "\n", bool(failures or len(runs) != expected)
