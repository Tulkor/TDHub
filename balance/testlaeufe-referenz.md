
# Standardreferenz auf Main – 2. Dezember 2026

Spielstand: `origin/main`, Revision `8e808caa23eeb9cf29426e92edffc80982ff9496`. Testwerkzeuge aus Codex-Commit `1a32f278c4` darübergelegt (`tools/testlauf/`, `tools/testlauf.sh`); deshalb steht in den Rohdaten ausdrücklich `rev_dirty=true`. Spielcode, Daten, Szenen und Projektkonfiguration wurden im Referenzordner nicht verändert.

Fingerabdrücke: Daten `cb71a848f3`, Code `d9463327ff`, Bots `f27af01381`. Godot 4.3 stable, Headless, Dummy-Audio, feste 60 Hz. Szenario `standard`: sieben Modi × Bot-Stufen 2/4 × Seeds 1–8, Mittel, Aufstieg 0, Tempo 4.

**112 vollständige, eindeutige Partien: 0 Siege, 112 reguläre Niederlagen, 0 Zeitlimits, 0 Abbrüche.** Rohdaten: [testlaeufe-referenz.jsonl](testlaeufe-referenz.jsonl). Tabellen mit `tools/testlauf/auswerten.py balance/testlaeufe-referenz.jsonl --md=balance/testlaeufe-referenz.md` erzeugt; dieser Methodenkopf wurde ergänzt.

Dies ist eine Bot-Referenz, keine Freigabe der Spielbalance. Insbesondere sind die Bezeichnungen „Solide“ und „Sehr gut“ Werkzeugnamen, keine kalibrierten menschlichen Fähigkeitsstufen. Ein höherer Stufenname garantiert nicht mehr Fortschritt. Einordnung und nächste Prüfaufgaben: [Übergabe an Claude](../docs/balance/b1-b3-uebergabe.md).

### GemTD

| Schwierigkeit | Bot | Gruppe | Läufe | Ende S/N/Z/A | Welle (Median, Q1–Q3, min–max) | Erste knappe Welle | Puffer | Leben am Ende (Ø) | Teuerste Wellen (verlorene Leben gesamt) |
|---|---|---|---:|---|---|---:|---:|---:|---|
| Mittel | 2 Solide |  | 8 | 0/8/0/0 | 17.5 (12–18.75, 11–20) von 50 | 4.5 | 10 | 0 von 50 | W11: 66, W9: 51, W17: 45, W16: 35 · nach Typ: Boden 265, Flieger 93, Masse 55 |
| Mittel | 4 Sehr gut |  | 8 | 0/8/0/0 | 17 (17–19.25, 17–21) von 50 | 3 | 14 | 0 von 50 | W15: 120, W17: 110, W19: 80, W13: 52 · nach Typ: Boden 389, Masse 21, Flieger 6 |

### eeveTD

| Schwierigkeit | Bot | Gruppe | Läufe | Ende S/N/Z/A | Welle (Median, Q1–Q3, min–max) | Erste knappe Welle | Puffer | Leben am Ende (Ø) | Teuerste Wellen (verlorene Leben gesamt) |
|---|---|---|---:|---|---|---:|---:|---:|---|
| Mittel | 2 Solide |  | 8 | 0/8/0/0 | 5 (4.25–6, 4–7) von 57 | 2 | 2.5 | 0 von 50 | W5: 206, W4: 181, W3: 120, W2: 60 · nach Typ: Boss 255, Boden 244, Flieger 88, Masse 41 |
| Mittel | 4 Sehr gut |  | 8 | 0/8/0/0 | 6 (5.25–8, 4–9) von 57 | 4.5 | 1.5 | 0 von 50 | W6: 213, W5: 150, W8: 111, W4: 109 · nach Typ: Boss 447, Boden 144, Masse 79 |

### Shopping Maul

| Schwierigkeit | Bot | Gruppe | Läufe | Ende S/N/Z/A | Welle (Median, Q1–Q3, min–max) | Erste knappe Welle | Puffer | Leben am Ende (Ø) | Teuerste Wellen (verlorene Leben gesamt) |
|---|---|---|---:|---|---|---:|---:|---:|---|
| Mittel | 2 Solide |  | 8 | 0/8/0/0 | 9.5 (6.5–10, 5–11) von 50 | 8 | 0.5 | 0 von 150 | W8: 470, W10: 420, W5: 166, W6: 134 · nach Typ: ground 624, boss 420, air 166 |
| Mittel | 4 Sehr gut |  | 8 | 0/8/0/0 | 8.5 (7.25–10, 5–11) von 50 | 7.5 | 0.5 | 0 von 150 | W8: 380, W9: 193, W11: 150, W5: 150 · nach Typ: ground 942, air 150, boss 113 |

### Randgruppen TD

| Schwierigkeit | Bot | Gruppe | Läufe | Ende S/N/Z/A | Welle (Median, Q1–Q3, min–max) | Erste knappe Welle | Puffer | Leben am Ende (Ø) | Teuerste Wellen (verlorene Leben gesamt) |
|---|---|---|---:|---|---|---:|---:|---:|---|
| Mittel | 2 Solide |  | 8 | 0/8/0/0 | 3.5 (2.25–4, 2–4) von 35 | 2 | 1 | 0 von 25 | W3: 90, W2: 60, W4: 28, W1: 22 · nach Typ: Boden 200 |
| Mittel | 4 Sehr gut |  | 8 | 0/8/0/0 | 4 (3–4, 3–4) von 35 | 2 | 1.5 | 0 von 25 | W3: 102, W2: 48, W4: 42, W1: 8 · nach Typ: Boden 200 |

### YouTD

| Schwierigkeit | Bot | Gruppe | Läufe | Ende S/N/Z/A | Welle (Median, Q1–Q3, min–max) | Erste knappe Welle | Puffer | Leben am Ende (Ø) | Teuerste Wellen (verlorene Leben gesamt) |
|---|---|---|---:|---|---|---:|---:|---:|---|
| Mittel | 2 Solide |  | 8 | 0/8/0/0 | 27.5 (23–30.25, 14–34) von 120 | 8 | 18.5 | 0 von 100 | W21: 80.7, W26: 78.4, W18: 74.7, W22: 72.4 |
| Mittel | 4 Sehr gut |  | 8 | 0/8/0/0 | 31.5 (23.25–51.5, 13–58) von 120 | 8 | 23.5 | 0 von 100 | W18: 59.1, W22: 58.1, W21: 55.4, W23: 47.8 |

### Tower Survivors

| Schwierigkeit | Bot | Gruppe | Läufe | Ende S/N/Z/A | Welle (Median, Q1–Q3, min–max) | Erste knappe Welle | Puffer | Leben am Ende (Ø) | Teuerste Wellen (verlorene Leben gesamt) |
|---|---|---|---:|---|---|---:|---:|---:|---|
| Mittel | 2 Solide |  | 8 | 0/8/0/0 | 12.5 (11–22.25, 9–25) von 30 | – | – | 0 von 600 | W10: 1391.6, W11: 785, W23: 642.2, W8: 579 |
| Mittel | 4 Sehr gut |  | 8 | 0/8/0/0 | 21 (21–25.75, 21–27) von 30 | – | – | 0 von 1240 | W21: 5406.4, W20: 1845.6, W26: 1119.2, W27: 655.7 |

### Bollwerk

| Schwierigkeit | Bot | Gruppe | Läufe | Ende S/N/Z/A | Welle (Median, Q1–Q3, min–max) | Erste knappe Welle | Puffer | Leben am Ende (Ø) | Teuerste Wellen (verlorene Leben gesamt) |
|---|---|---|---:|---|---|---:|---:|---:|---|
| Mittel | 2 Solide |  | 8 | 0/8/0/0 | 14.5 (12.5–18.25, 12–22) von 40 | – | – | 0 von 30 | W12: 55, W11: 39, W14: 19, W15: 17 |
| Mittel | 4 Sehr gut |  | 8 | 0/8/0/0 | 13 (12–18.75, 11–21) von 40 | – | – | 0 von 30 | W11: 62, W12: 35, W10: 32, W14: 22 |
