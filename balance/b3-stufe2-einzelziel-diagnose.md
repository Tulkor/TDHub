# B3 Messung

Stand: `{"rev": "520c55f9fa", "rev_dirty": false, "daten": "cb71a848f3", "code": "d9463327ff", "bot": "01c245e4e9", "b3_catalog": "93e18dab921f0287e729fe5ac937c5e1774f6e47a42867bd3b75e2daddc93921", "b3_runner": "3b4ecd576f6c4fe794f6046f1206f82e11ce0480aec9a904a4cc01076b8da76d", "b3_catalog_version": 2, "b3_diagnostic": "single_sparse_count_1_seed_1"}`

Echte Kampfmethoden, feste 60-Hz-Schritte. Zielsekunden sind summierte lebende Gegnersekunden in Reichweite.
D0/D1 behalten ihre Rolle; beim Platztausch werden ihre Koordinaten getauscht. Keine Balancefreigabe.

| Szenario/Fall | Layout/Plätze | Profil | Variante | n | Durchbrüche Median | Austritts-HP | Schaden D* | Schaden Quellen |
|---|---|---|---|---:|---:|---:|---:|---:|
| S01/0 | straight/original | diagnostic_sparse_count_1 | control_0 | 1 | 1 | 589.19 | 210.81 | -0.00 |
| S01/0 | straight/original | diagnostic_sparse_count_1 | support | 1 | 1 | 551.77 | 248.23 | -0.00 |
| S01/0 | straight/swapped_D0_D1 | diagnostic_sparse_count_1 | control_0 | 1 | 1 | 590.79 | 209.21 | -0.00 |
| S01/0 | straight/swapped_D0_D1 | diagnostic_sparse_count_1 | support | 1 | 1 | 552.16 | 247.84 | 0.00 |

## Einzelne Tower

Je Zelle: Schaden / Angriffe / Gegnersekunden / aktive Sekunden mit mindestens einem Ziel (Median). Weitere Quellen und Boni vollständig in JSONL.

| Szenario/Fall | Layout/Plätze | Profil | Variante | D0 | D1 |
|---|---|---|---|---|---|
| S01/0 | straight/original | diagnostic_sparse_count_1 | control_0 | 93.70 / 5 / 2.233 / 2.233 | 117.11 / 6 / 5.583 / 5.583 |
| S01/0 | straight/original | diagnostic_sparse_count_1 | support | 114.03 / 6 / 2.800 / 2.800 | 134.19 / 7 / 6.967 / 6.967 |
| S01/0 | straight/swapped_D0_D1 | diagnostic_sparse_count_1 | control_0 | 97.44 / 5 / 2.233 / 2.233 | 111.76 / 6 / 5.583 / 5.583 |
| S01/0 | straight/swapped_D0_D1 | diagnostic_sparse_count_1 | support | 114.94 / 6 / 2.800 / 2.800 | 132.90 / 7 / 6.983 / 6.983 |

## Gepaarte Kontraste

Median [min; max] der Differenzen je identischem Seed. Keine Signifikanzbehauptung.

| Szenario/Fall | Layout/Plätze | Profil | Kontrast | n | Δ Gesamtschaden | Δ D0-Angriffe | Δ D0-Gegnersekunden | Δ D0-aktive Sekunden |
|---|---|---|---|---:|---|---|---|---|
| S01/0 | straight/original | diagnostic_sparse_count_1 | support − control_0 | 1 | +37.414 [+37.414; +37.414] | +1.000 [+1.000; +1.000] | +0.567 [+0.567; +0.567] | +0.567 [+0.567; +0.567] |
| S01/0 | straight/swapped_D0_D1 | diagnostic_sparse_count_1 | support − control_0 | 1 | +38.631 [+38.631; +38.631] | +1.000 [+1.000; +1.000] | +0.567 [+0.567; +0.567] | +0.567 [+0.567; +0.567] |

## S06: getrennte Ratenprobe und Wechselwirkung

Ratenprobe: ein unbewegliches Ziel mit 1 Milliarde HP, 30 Sekunden, keine Kills. Separater Spielknoten vor der Welle; danach neu aufgebaut und neu geseedet.
Nominale Empfängerrate: (1 + Tempo) × (1 + Schaden); beide Auren 1,56. Endlicher Team-Schaden muss nicht um 56 % steigen.

| Profil | Variante | n | D0 nomineller Faktor | D0 Probe-Angriffe | D0 Probe-DPS | D1 Probe-DPS |
|---|---|---:|---:|---:|---:|---:|

Technische Fehler/Zeitlimits: 0; geschrieben 4 von 4 Läufen.
