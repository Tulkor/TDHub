"""Deskriptive B3-Auswertung mit gepaarten Differenzen je Seed."""
from collections import defaultdict
import json
import statistics


def gruppe(r):
    return r["scenario"], r["case"], r["layout_name"], r["permutation"], r["profile"]


def empfaenger(r, field):
    return sum(t[field] for slot, t in r["towers"].items() if slot.startswith("D"))


def paare(index, a, b):
    """Nur gleiche Seeds beider Varianten, in stabiler Reihenfolge."""
    return [(r, index[b, seed]) for (variant, seed), r in sorted(index.items())
            if variant == a and (b, seed) in index]


def kontraste(index, a, b, metric):
    return [metric(x) - metric(y) for x, y in paare(index, a, b)]


def bereich(values):
    return "%+.3f [%+.3f; %+.3f]" % (statistics.median(values), min(values), max(values))


def entry_distance(tower, key="nearest_world", first=True):
    values = [e[key] for e in tower.get("range_entries", [])
              if (not first or e["first"]) and e.get(key) is not None]
    return statistics.median(values) if values else None


def paired_entry_distance(a, b):
    def firsts(t):
        return {e["spawn"]: e["nearest_world"] for e in t.get("range_entries", [])
                if e["first"] and e.get("nearest_world") is not None}
    x, y = firsts(a), firsts(b)
    differences = [x[k] - y[k] for k in sorted(x.keys() & y.keys())]
    return (statistics.median(differences) if differences else None), len(differences)


def aoe_bericht(groups, by_case):
    selected = {k: rs for k, rs in groups.items() if k[0] == "S01b"}
    if not selected:
        return []
    med = statistics.median

    def summary(values):
        valid = [v for v in values if v is not None]
        return ("%.3f (%d/%d)" % (med(valid), len(valid), len(values))) if valid else "– (0/%d)" % len(values)

    lines = ["", "## Splash/Multishot und Eintrittsabstände", "",
             "Schusszyklus = ein Produktions-Feuervorgang, _attack = ein primärer Einzelschuss. Treffer zählen unterschiedliche Gegner mit positivem HP-Verlust über _hit je Zyklus, nicht nominelle Zielzahlen.",
             "NN: nächster lebender zielbarer Gegner, Abstände in Welt-Einheiten. Pfadlücke ist das kleinste |traveled_i − traveled_j|. Median je Lauf, dann Median über Seeds; (n/N) bezeichnet gültige Laufwerte. Ein einzelner Gegner liefert keinen Abstandswert statt einer künstlichen Null.",
             "Eintrittsmessung vor allen Towerangriffen eines Takts; Ersteintritte und Wiedereintritte getrennt. Maze-Nachbargänge können kleine Luftlinienabstände bei großer Pfadlücke erzeugen.", "",
             "| Fall / D0 | Layout/Plätze | Profil | Variante | Zyklen | Einzelschüsse | Gegner/Zyklus | NN zuerst | NN alle Eintritte | Pfadlücke zuerst |",
             "|---|---|---|---|---:|---:|---|---|---|---|"]
    for (s, c, layout, pos, p, v), rs in sorted(selected.items()):
        ts = [r["towers"]["D0"] for r in rs]
        hits = [t["mean_damaged_targets_per_cycle"] if t["attack_cycles"] > 0 and t["hit_metric_supported"] else None for t in ts]
        lines.append("| %s/%d %s | %s/%s | %s | %s | %g | %g | %s | %s | %s | %s |" %
                     (s, c, ts[0]["tower"], layout, pos, p, v, med(t["attack_cycles"] for t in ts),
                      med(t["attacks"] for t in ts), summary(hits), summary([entry_distance(t) for t in ts]),
                      summary([entry_distance(t, first=False) for t in ts]), summary([entry_distance(t, "nearest_path_gap") for t in ts])))
    lines += ["", "### Gepaarte AoE-Kontraste", "",
              "Median [min; max] der Differenzen pro Seed. NN-Differenzen verwenden nur in beiden Varianten beobachtete Ersteintritte derselben Spawnnummer. Das bleibt eine Teilmenge überlebender Gegner, keine Aussage über nie beobachtete Eintritte.", "",
              "| Fall | Layout/Plätze | Profil | Kontrast | Δ Durchbrüche | Δ D0-Zyklen | Δ Gegner/Zyklus | Δ NN-Ersteintritt |",
              "|---|---|---|---|---|---|---|---|"]
    for (s, c, layout, pos, p), index in sorted(by_case.items()):
        if s != "S01b":
            continue
        for b in ("control_0", "damage"):
            pairs = paare(index, "support", b)
            if not pairs:
                continue
            diffs = [[a["leaks"] - z["leaks"] for a, z in pairs],
                     [a["towers"]["D0"]["attack_cycles"] - z["towers"]["D0"]["attack_cycles"] for a, z in pairs]]
            hitdiff, nndiff = [], []
            for a, z in pairs:
                ta, tz = a["towers"]["D0"], z["towers"]["D0"]
                if ta["attack_cycles"] > 0 and tz["attack_cycles"] > 0:
                    hitdiff.append(ta["mean_damaged_targets_per_cycle"] - tz["mean_damaged_targets_per_cycle"])
                distance, _ = paired_entry_distance(ta, tz)
                if distance is not None:
                    nndiff.append(distance)
            cells = [bereich(d) for d in diffs] + [bereich(hitdiff) if hitdiff else "–",
                     (bereich(nndiff) + " (n=%d)" % len(nndiff)) if nndiff else "– (n=0)"]
            lines.append("| %s/%d | %s/%s | %s | support − %s | %s | %s | %s | %s |" % (s, c, layout, pos, p, b, *cells))
    return lines


def bericht(runs, meta, expected):
    good = [r for r in runs if r.get("b3") and r["ende"] not in ("abbruch", "zeitlimit") and not r.get("validation_errors")]
    failures = len(runs) - len(good)
    lines = ["# B3 Messung", "", "Stand: `%s`" % json.dumps(meta, ensure_ascii=False), "",
             "Echte Kampfmethoden, feste 60-Hz-Schritte. Zielsekunden sind summierte lebende Gegnersekunden in Reichweite.",
             "D0/D1 behalten ihre Rolle; beim Platztausch werden ihre Koordinaten getauscht. Keine Balancefreigabe.", "",
             "| Szenario/Fall | Layout/Plätze | Profil | Variante | n | Durchbrüche Median | Austritts-HP | Schaden D* | Schaden Quellen | Alles getötet |",
             "|---|---|---|---|---:|---:|---:|---:|---:|---:|"]
    groups, by_case = defaultdict(list), defaultdict(dict)
    for r in good:
        groups[gruppe(r) + (r["variant"],)].append(r)
        by_case[gruppe(r)][r["variant"], r["seed"]] = r
    med = statistics.median
    for (s, c, layout, pos, p, v), rs in sorted(groups.items()):
        lines.append("| %s/%d | %s/%s | %s | %s | %d | %g | %.2f | %.2f | %.2f | %d/%d |" %
                     (s, c, layout, pos, p, v, len(rs), med(r["leaks"] for r in rs), med(r["leak_hp"] for r in rs),
                      med(empfaenger(r, "damage") for r in rs), med(r["damage"] - empfaenger(r, "damage") for r in rs),
                      sum(r["leaks"] == 0 for r in rs), len(rs)))
    lines += ["", "## Einzelne Tower", "", "Je Zelle: Schaden / Angriffe / Gegnersekunden / aktive Sekunden mit mindestens einem Ziel (Median). Weitere Quellen und Boni vollständig in JSONL.", "",
              "| Szenario/Fall | Layout/Plätze | Profil | Variante | D0 | D1 |", "|---|---|---|---|---|---|"]
    for (s, c, layout, pos, p, v), rs in sorted(groups.items()):
        cells = ["%.2f / %g / %.3f / %.3f" % tuple(med(r["towers"][slot][f] for r in rs)
                 for f in ("damage", "attacks", "target_seconds", "has_target_seconds")) if slot in rs[0]["towers"] else "–" for slot in ("D0", "D1")]
        lines.append("| %s/%d | %s/%s | %s | %s | %s | %s |" % (s, c, layout, pos, p, v, *cells))
    lines += ["", "## Gepaarte Kontraste", "", "Median [min; max] der Differenzen je identischem Seed. Keine Signifikanzbehauptung.", "",
              "| Szenario/Fall | Layout/Plätze | Profil | Kontrast | n | Δ Durchbrüche | Δ Gesamtschaden | Δ D0-Angriffe | Δ D0-Gegnersekunden | Δ D0-aktive Sekunden |",
              "|---|---|---|---|---:|---|---|---|---|---|"]
    for (s, c, layout, pos, p), index in sorted(by_case.items()):
        pairs = [("support" if s in ("S01", "S01b", "S02") else "full" if s in ("S05", "S08") else "crafted", "control_0")]
        if s in ("S01", "S01b"):
            pairs.append(("support", "damage"))
        if s in ("S03", "S04"):
            pairs.append(("crafted", "ingredients"))
        if s == "S06":
            pairs = [("both", "neither"), ("speed_only", "neither"), ("damage_only", "neither")]
        for a, b in pairs:
            ds = [kontraste(index, a, b, metric) for metric in (lambda r: r["leaks"], lambda r: r["damage"],
                  lambda r: r["towers"]["D0"]["attacks"], lambda r: r["towers"]["D0"]["target_seconds"],
                  lambda r: r["towers"]["D0"]["has_target_seconds"])]
            if ds[0]:
                lines.append("| %s/%d | %s/%s | %s | %s − %s | %d | %s | %s | %s | %s | %s |" %
                             (s, c, layout, pos, p, a, b, len(ds[0]), *map(bereich, ds)))
    lines.extend(aoe_bericht(groups, by_case))
    lines.extend(raten_bericht(groups, by_case))
    lines += ["", "Technische Fehler/Zeitlimits: %d; geschrieben %d von %d Läufen." % (failures, len(runs), expected)]
    return "\n".join(lines) + "\n", bool(failures or len(runs) != expected)


def raten_bericht(groups, by_case):
    """Optionale S06-Ratenprobe getrennt von Wellen- und AoE-Tabellen."""
    if not any(k[0] == "S06" for k in groups):
        return []
    med = statistics.median
    lines = []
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
    return lines
