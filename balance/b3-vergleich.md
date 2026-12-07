# Testlauf-Vergleich (Wiederholbarkeit: gleicher Stand)

- Vorher: `balance/b3-vergleich-a.jsonl`, 4 Läufe; rev 1a32f278c4, daten cb71a848f3, code d9463327ff, bot f27af01381
- Nachher: `balance/b3-wiederholung.jsonl`, 4 Läufe; rev 1a32f278c4, daten cb71a848f3, code d9463327ff, bot f27af01381
- **Wiederholbarkeit:** 4 von 4 Paaren exakt gleich

| Modus | Schwierigkeit | Bot | Extra | Paare | Ende vorher → nachher (S/N/Z) | Δ B3-Zielwert Median | Δ B3-Zielwert Ø [90 %] | Δ min–max | besser/gleich/schlechter | Δ Leben Ø | Urteil |
|---|---|---|---|---:|---|---:|---|---|---|---:|---|
| gemtd | fixture | Stufe 0 | B3:S08:0:fast:control_0 | 1 | 0/1/0 → 0/1/0 | +0 | +0.00 [+0.00, +0.00] | +0 bis +0 | 0/1/0 | +0.0 % | gleich |
| gemtd | fixture | Stufe 0 | B3:S08:0:fast:full | 1 | 0/1/0 → 0/1/0 | +0 | +0.00 [+0.00, +0.00] | +0 bis +0 | 0/1/0 | +0.0 % | gleich |
| gemtd | fixture | Stufe 0 | B3:S08:0:slow_floor:control_0 | 1 | 0/1/0 → 0/1/0 | +0 | +0.00 [+0.00, +0.00] | +0 bis +0 | 0/1/0 | +0.0 % | gleich |
| gemtd | fixture | Stufe 0 | B3:S08:0:slow_floor:full | 1 | 0/1/0 → 0/1/0 | +0 | +0.00 [+0.00, +0.00] | +0 bis +0 | 0/1/0 | +0.0 % | gleich |

Δ B3-Zielwert: weniger Durchbrüche zuerst, danach geringere Austritts-HP; Zielwert = -Durchbrüche + 0,5 × (1 - Austritts-HP / Gesamt-HP). Δ Leben in Prozent der Startleben.
