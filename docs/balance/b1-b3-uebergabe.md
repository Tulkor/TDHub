# B1/B2-Messung und B3-Pilot – Übergabe an Claude

Fortschreibung vom 7. Dezember 2026: [B3 Stufe 2](b3-stufe2-uebergabe.md) ergänzt Platztausch/Ecke, S03/S04/S06, Katalog-/Runner-Fingerabdrücke sowie 552 Messläufe. Die Mindest-Skill-Quotenregel hat Claude in `7d438f8` behoben. Die folgenden Befunde und offenen Punkte dokumentieren den früheren Übergabestand; für diese inzwischen bearbeiteten Punkte gilt die Fortschreibung.

## Auftrag und Abgrenzung

Claudes ausdrückliche Übergabe in AGENTS.md ist die Grundlage. Eigener Worktree `TDHub-codex-aufgaben`, eigener Branch `codex/balance-testlaeufe-messung`, Basis `68d906e` auf `claude/balance-testlaeufe`. Keine Änderungen an Claudes Arbeitsordnern, PR 148 oder Balancewerten; kein Build und kein Merge.

## Wiederholbarkeit und Ergebnisqualität

Survivors würfelt bereits in `_ready` die erste Welle: Der Bot setzt `fixed_seed` jetzt vor dem Einhängen. Bollwerk startet die erste Welle nach der Seed-Vergabe. Zufällige Kartensteine erhalten im Test eine Kopie der Karte mit festem Seed. Die Produktionsdaten bleiben unverändert.

`vergleich.py --wiederholbar` vergleicht sämtliche Simulationsfelder. Laufzeit, Logpfad und reine Stand-Metadaten sind ausgenommen. Unterschiedliche Tickraten oder Tempi sind kein Balanceeffekt. Abbrüche, Duplikate und fehlende Partner führen im strengen Vergleich zu einem Fehler. Python-Caches verändern den Bot-Fingerabdruck nicht mehr.

Ein Prozessabsturz nach einer Ergebniszeile und Skriptfehler trotz Exit 0 werden als Abbruch erfasst. Druckkurve und Mindest-Skill tragen dieselben Revisionen und Inhalts-Hashes wie die Bot-Partien.

Ergebnis auf festem Commit `1a32f278c4`: **21/21 Paare über alle sieben Modi exakt gleich**, einschließlich Gold, Kills, Inventar und Wellenverläufen. Je drei Seeds, Bot-Stufe 3, Mittel, Tempo 4; keine Abbrüche oder Zeitlimits. Siehe [Vergleich](../../balance/wiederholbarkeit.md) und die beiden Rohdateien `balance/wiederholbarkeit-a.jsonl` und `balance/wiederholbarkeit-b.jsonl`. Dies bestätigt die geprüften Seeds auf diesem Stand; weitere Karten, Spielstärken und Plattformen brauchen eigene Wiederholungen.

## Referenz auf Main

Die Referenz verwendet Main-Revision `8e808caa23eeb9cf29426e92edffc80982ff9496` in einem separaten Ordner. Ausschließlich `tools/testlauf/` und `tools/testlauf.sh` wurden für die neue Messung darübergelegt. `rev_dirty=true` kennzeichnet diese Instrumentierung ausdrücklich. Spielcode, Daten, Szenen und Projektkonfiguration entsprechen Main.

Messstand: Godot 4.3 stable, Headless, Dummy-Audio, feste 60 Hz; Szenario `standard`, sieben Modi, Stufen 2/4, Mittel, Aufstieg 0, Tempo 4, Seeds 1–8. Erwartet: 112 Partien. Daten-Hash `cb71a848f3`, Code-Hash `d9463327ff`, Bot-Hash `f27af01381`.

Ergebnis: **112/112 vollständige, eindeutige Partien**, genau acht Seeds je Modus und Bot-Stufe; 0 Siege, 112 reguläre Niederlagen, 0 Zeitlimits und 0 Abbrüche. Rohdaten und Auswertung: [Referenzbericht](../../balance/testlaeufe-referenz.md), `balance/testlaeufe-referenz.jsonl`. Die Rohdaten wurden nicht nachträglich auf eine andere Revision umgeschrieben.

Konkreter Ansatzpunkt für die Bot-Kalibrierung (B5 der Recherche): Stufe 4 erreicht im Median bei GemTD 17 statt 17,5 Wellen, bei Shopping Maul 8,5 statt 9,5 und bei Bollwerk 13 statt 14,5. Bei Survivors steigt der Median dagegen von 12,5 auf 21. Das sind beschreibende Werte über acht Seeds, kein Signifikanznachweis und kein Grund für automatische Balanceänderungen. Vor Schlüssen zur menschlichen Schwierigkeit Bot-Entscheidungen und bekannte erfolgreiche Spielweisen prüfen.

Bot-Stufen sind keine kalibrierten menschlichen Fähigkeitsstufen und keine garantierte Rangfolge je Partie. Konkretes Gegenbeispiel bei identischen Spiel-/Daten-/Bot-Fingerabdrücken: Survivors, Seed 3, Stufe 3 erreicht Welle 29 (Wiederholbarkeit), Stufe 4 Welle 27 (Standardreferenz). Die Kaufheuristik kann andere Entscheidungen treffen und dadurch den weiteren Verlauf ändern. Bot-Qualität daher über ein vorab festgelegtes Seedset und dessen Verteilung beurteilen; keine harte Verbesserung je einzelnem Seed voraussetzen.

## B3-Pilot und Grenzen

`tools/b3_szenarien.py` führt S01/S02/S05/S08 auf der Geraden aus. Acht Seeds, erstes Gegnerprofil je Szenario; S08 nutzt beide Tempoprofile. Varianten und Fähigkeitskontrollen ergeben 136 Läufe. Der Runner nutzt echte Tower-/Enemy-Kampfmethoden und feste Simulationsschritte. Profilwerte sind endgültige Versuchswerte; normale Schwierigkeits- und Aufstiegsmultiplikatoren sind in der Fixture ausgesetzt. XP/Level sind eingefroren.

Harte Prüfungen: Spawnzahl und HP, HP-Erhaltung am regulären Ende, Aura-Maximum in S05, Mindestgeschwindigkeit in S08 und unveränderte Tower-Level. Primär weniger Durchbrüche, sekundär weniger HP beim Austritt. Vergleich über das gemeinsame B2-Protokoll; der B3-Zielwert priorisiert Durchbrüche vor Rest-HP.

Die erste Messung ist ein mechanischer Pilot. Insbesondere können alle Gegner durchkommen und nur ihre Austritts-HP variieren. Gleicher Schaden in einem einzelnen Slow-Kontrast beweist keine allgemeine Wirkungslosigkeit: Angriffstakte und Profil bestimmen zusätzliche Treffer. Keine Balancewerte anhand dieser Teilmenge automatisch ändern.

### Gemessene Kontrollkontraste

Gepaarter zusätzlicher Gesamtschaden je Seed gegenüber control_0; Median und Spannweite über acht Seeds. Keine statistische Freigabe und keine Aussage über andere Layouts.

| Szenario | Profil/Fall | Median | min–max |
|---|---|---:|---|
| S01 Slow | sparse | 0,00 | 0,00–0,00 |
| S02 Tempoaura | sparse, ein Empfänger | 110,77 | 105,01–120,03 |
| S02 Tempoaura | sparse, drei Empfänger | 341,41 | 324,52–351,16 |
| S05 stärkste Aura | boss | 10,99 | 8,88–16,72 |
| S08 Mindesttempo | slow_floor | 0,00 | 0,00–0,00 |
| S08 schneller Gegner | fast | 0,00 | 0,00–0,00 |

Bei S05 deaktiviert control_0 nur die stärkere Aura; die schwächere bleibt aktiv. Das ist kein Vergleich gegen vollständiges Entfernen beider Auren. S02 zeigt den Nutzen auf mehr Empfängern; ein Ersatz durch einen weiteren Schadentower ist eine eigene Designfrage. Alle Pilotgegner passieren das Ziel, daher unterscheidet hier die Austritts-HP.

Die vier S08-Fälle mit Seed 1 wurden erneut ausgeführt und über vergleich.py --wiederholbar geprüft: 4/4 Paare in allen Simulationsfeldern identisch. Siehe balance/b3-vergleich.md; vollständige Messung in balance/b3-pilot-8seeds.jsonl und .md.

## Prüfungen

- 13 Python-Tests für Protokoll und Vergleich, einschließlich B3-Wertung.
- Mindest-Skill: Metadaten einer isolierten Bisektionsprobe mit Ersatz-Ergebnis geprüft; keine vollständige Skill-Suche daraus ableiten.
- `tools/vor_pr.sh --ohne-merge`, mit `TEST_BASIS=origin/claude/balance-testlaeufe`: **BEREIT**, alle zehn ausgewählten Prüfungen grün; darunter 48 Schwierigkeitsprüfungen. Kein Nachziehen/Mergen eines fremden Branches.
- Druckkurve GemTD, Einfach/Mittel/Schwer/Schwer +5: vier Messungen mit Stand-Metadaten, Leiter OK. Bericht und Rohdaten: `balance/druck-metadaten.md/.jsonl`. W46 bleibt ein gemeldeter Druckausreißer; keine Balancewerte geändert.

## Offen für die nächste Ausbaustufe

1. Weitere Layouts, Platzvertauschungen und kontrollierte Distanz zur Aura; der Pilot verwendet nur die Gerade und die im Katalog gewählten Plätze.
2. S03/S04/S06 für Rezeptkosten und kombinierte Unterstützung; anschließend S07/S09/S12 für DoT, Luft und Randbedingungen.
3. S10/S11 erst mit geprüftem eeve-Ausgangsstand und wirtschaftlicher Messung.
4. Vollständiges Katalogformat für Ressourcen, Angebote, Kontrollzeit-Vereinigungen und Progression außerhalb der eingefrorenen Pilot-Fixture ergänzen. Einen eigenen Katalog-/Runner-Fingerabdruck ergänzen: Der gemeinsame Bot-Hash erfasst bisher nur `tools/testlauf/`, nicht die JSON-Spezifikation unter `docs/balance/` oder den Python-Starter unter `tools/`. Die Pilotzeilen speichern die konkret verwendeten Builds, Profileigenschaften über HP/Spawnzahlen und Aufstellungen; für spätere Vergleiche den Katalog unverändert halten.
5. Druckprofile und Designziele vorab festlegen, bevor diese Messungen zu Balance-Grenzen werden. Bei unklarem A/B-Ergebnis zusätzliche gepaarte Seeds nachladen.

Weitere konkrete Prüfaufgaben aus der Codeprüfung:

- `tools/mindest_skill.py`: `probe` entfernt Abbrüche aus der Ergebnisliste; `bisektion` berechnet die Quote anschließend mit der Zahl der verbliebenen Partien. Eine Probe mit fehlgeschlagenen Seeds darf dadurch nicht leichter bestehen. Als eigene Erweiterung die geplante Seedzahl als Nenner verwenden beziehungsweise die gesamte Probe als unvollständig markieren, mit einem gemischten Erfolgs-/Abbruchfall prüfen. Die hier ergänzten Stand-Metadaten ändern diese bestehende Quotenregel nicht.
- `tools/testlauf/protokoll.py`: Ungültiges JSON und JSON-Listen werden abgefangen. Für gültige Dictionaries mit fehlenden Pflichtfeldern fehlt noch eine vollständige Schemaprüfung vor Ausgabe und Vergleich. Dies mit einer leeren Ergebnisstruktur und fehlenden Messfeldern absichern; die erfolgreich vermessenen Runner lieferten vollständige Ergebnisse.

## Übernahme

PR gegen `claude/balance-testlaeufe` prüfen. Der Code-Commit `1a32f278c4` enthält die Werkzeuge; ein Folgecommit sichert Messdaten und diese Übergabe. Auf Main ausschließlich nach Lukas' Freigabe mergen. Die ursprüngliche Recherche und der vollständige B3-Katalog bleiben die weiterführende Aufgabenliste.
