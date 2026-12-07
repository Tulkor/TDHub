# B3 Stufe 2 – Übergabe an Claude

Fortsetzung mit Spiral-Maze und Slow bei Splash/Multishot: [Übergabe Stufe 3](b3-stufe3-uebergabe.md).

Messungen vom 2. Dezember 2026; nach der Pause geprüft und am 7. Dezember 2026 dokumentiert. Eigener Worktree `TDHub-codex-aufgaben`, Branch `codex/b3-stufe2`, Basis `8b9ebb2` auf `claude/balance-testlaeufe`. Umsetzung und Messstand: `520c55f9fa1607e45cd8bc751a722fa6a508afd4`.

## Auftrag und Umfang

Alle drei übergebenen Punkte sind umgesetzt: S01/S08 mit Platztausch und Ecke, S03/S04/S06 mit ihren Kontrollvarianten sowie getrennte Katalog-/Runner-Fingerabdrücke. Keine Änderungen an Spielcode, Spieldaten, Szenen, Projektkonfiguration, Claudes Arbeitsordnern oder PR 148. Kein Build und kein Merge.

Die Fixture nutzt echte Kampf-, Aura-, Spawn- und Wegfindungsmethoden in festen 60-Hz-Schritten. Gegnerprofile sind endgültige Versuchswerte; normale Schwierigkeits-/Aufstiegsmultiplikatoren bleiben ausgesetzt. XP/Level sind eingefroren. Wirtschaft und das vollständige Spielen einer Partie werden nicht simuliert.

| Szenario | Geprüfte Faktoren | Wellenläufe |
|---|---|---:|
| S01 | Gerade/Ecke × ursprüngliche/vertauschte Plätze × sparse/dense × drei Varianten × acht Seeds | 192 |
| S08 | Gerade/Ecke × beide Platzierungen × slow_floor/fast × zwei Varianten × acht Seeds | 128 |
| S03 | Gerade/Ecke × boss/dense × Zutaten/Rezept/Rezept ohne Schadensaura × acht Seeds | 96 |
| S04 | Gerade × armor0/armor2/armor12 × Zutaten/Rezept/Rezept ohne Rüstungssenkung × acht Seeds | 72 |
| S06 | Gerade × boss/dense × vier Aura-Zustände × acht Seeds | 64 |

**552 eindeutige Läufe in 69 Kombinationen, alle mit Seeds 1–8; keine technischen Fehler und keine Zeitlimits.** Mindestens ein Gegner entkommt in jeder Welle. Die Protokoll-Endeart `niederlage` bezeichnet hier diesen Fixture-Ausgang, keine normale Spielerpartie. Die künstlichen Startleben sind keine Balanceempfehlung.

## S01/S08: Slow, Position und überlappende Zielzeiten

D0 bleibt der Aquamarin, D1 der Saphir. Beim Platztausch wechseln die Koordinaten; die Slow-Kontrolle bleibt am Saphir. Gerade und Ecke werden über die echte Wegfindung berechnet und auf alle Wegpunkte sowie die vorgesehene Rasterlänge geprüft. Der tatsächliche Pfad wird mitgeschrieben.

`attacks` zählt Produktions-`_attack`-Aufrufe je Tower. `target_seconds` summiert lebende Gegnersekunden in Reichweite; gleichzeitig erreichbare Gegner zählen mehrfach. `has_target_seconds` misst dagegen die Zeit mit mindestens einem gültigen Ziel. Die zweite Größe ist für zusätzliche Angriffsgelegenheiten ebenfalls wichtig; selbst sie garantiert bei einer Abklingzeit keinen zusätzlichen Angriff.

**Die Hypothese „Platztausch erzeugt zusätzliche Aquamarin-Angriffe“ bestätigt sich in den beiden vorgegebenen Wellenprofilen nicht.** S01 auf der Geraden unvertauscht: unveränderte Angriffszahl. Mit vertauschten Plätzen sowie in beiden Eckaufstellungen: jeweils ein Aquamarin-Angriff weniger, bei allen acht Seeds. Gleichzeitig steigen die summierten Gegnersekunden, während die aktive Zeit mit mindestens einem Ziel sinkt. Beispiel Gerade/vertauscht/sparse: +1,700 Gegnersekunden, −0,567 aktive Sekunden, −1 Angriff.

Bei S08 bleiben an der Mindestgeschwindigkeit sämtliche Kontrollunterschiede null. Mit schnellen Gegnern ergeben sich auf Gerade/vertauscht ebenfalls −1 Aquamarin-Angriff, in den anderen Aufstellungen keine zusätzlichen Aquamarin-Angriffe. Kleine Schadensunterschiede ohne zusätzliche Aquamarin-Angriffe sind keine eigenständige Aussage über den Nutzen von Slow.

### Gezielte Einzelgegner-Diagnose

Wegen dieses Befunds wurden zusätzlich vier Fälle mit Seed 1 ausgeführt: Gerade, beide Platzierungen, mit/ohne Slow. Gegenüber dem sparse-Profil wurde **nur die Gegnerzahl von zehn auf eins geändert**; HP, Tempo, Intervall und Towerwerte bleiben gleich. Diese Diagnose gehört nicht zur 552er-Matrix und ist keine Untersuchung mit acht Seeds.

Hier bringt Slow bei beiden Platzierungen einen zusätzlichen Aquamarin-Angriff und +0,567 aktive Zielsekunden. Der Mechanismus kann also zusätzliche Angriffe ermöglichen. Platzierung allein erklärt die Ergebnisse der vollständigen Wellen nicht; die zeitliche Überlappung mehrerer Gegner muss mitbetrachtet werden. Daraus folgt keine allgemeine Auf- oder Abwertung von Slow.

Rohdaten und Auswertung: [Einzelziel-Diagnose](../../balance/b3-stufe2-einzelziel-diagnose.md), `balance/b3-stufe2-einzelziel-diagnose.jsonl`. Die vier vollständigen Eingaben liegen unter `balance/b3-stufe2-diagnose-inputs/`; z. B. direkt mit Godot headless, Dummy-Audio, fester 60-Hz-Bildrate und `--spec=res://balance/b3-stufe2-diagnose-inputs/original-support.json` an `res://tools/testlauf/b3.tscn` übergeben. Die Eingaben dokumentieren den ausdrücklich bezeichneten Profil-Override außerhalb der normalen Katalogmatrix.

## S03/S04: Rezeptnutzen von aufgegebenen Zutaten trennen

Die Zutateninventare werden gegen die echten Rezeptdefinitionen geprüft. Die Zutatenvariante behält ihre eigenen Fähigkeiten: insbesondere die Tempoaura von Opal 4. In der Rezept-Kontrolle bleibt der Eigenschaden des fertigen Towers erhalten. Die Auswertung trennt gemeinsame D*-Empfänger und übrige Quellen.

Die folgenden Werte sind Mediane **gepaarter Differenzen je Seed**, keine Differenzen zweier Mediane. Weniger Durchbrüche hat Vorrang vor mehr Schaden. Es sind beschreibende Messungen über acht Seeds, keine Signifikanznachweise.

| Vergleich: Rezept minus Zutaten | Δ Durchbrüche | Δ Team-Schaden | Δ gemeinsame Empfänger |
|---|---:|---:|---:|
| S03 Gerade, boss | 0 | −854,314 | +62,883 |
| S03 Gerade, dense | +3 | −1334,207 | +67,575 |
| S03 Ecke, boss | 0 | −1139,882 | −4,310 |
| S03 Ecke, dense | +3 | −1675,475 | −64,235 |
| S04 Gerade, armor0 | −1 | +4598,457 | +608,320 |
| S04 Gerade, armor2 | −1,5 | +4247,817 | +610,650 |
| S04 Gerade, armor12 | −1 | +2523,984 | +287,599 |

S03 zeigt einen echten Nutzen der Schadensaura im fertigen Build: Gegen seine eigene Kontrolle steigt der Team-Schaden im Median je nach Aufbau um 371,316 bis 613,049. Trotzdem ist der Rezept-Build in diesen Fällen schlechter als das vollständige Zutateninventar. Aura-Nutzen und Vorteil des Rezepts sind verschiedene Fragen; die Aufstellung mit zwei gemeinsamen Empfängern ist keine allgemeine Rezept-Rangliste.

S04 zeigt Nutzen der Rüstungssenkung auch bei Ausgangsrüstung null. Die gemessenen Minimalwerte sind −5, −3 und 7 bei Ausgangsrüstung 0, 2 und 12. Gegen die eigene Kontrolle steigt der Team-Schaden im Median um 1516,663 / 1447,783 / 666,972. Der gesamte Vorteil gegenüber Zutaten darf nicht allein der Rüstungssenkung zugeschrieben werden: Gold hat eigenen Schaden und Krit, die beiden Amethyste können die Bodengegner nicht angreifen. Die gemeinsamen Empfänger stehen deshalb separat im Bericht.

## S06: Ratenprobe und endliche Wechselwirkung

Jeder der 64 Wellenläufe hat eine getrennte stationäre Ratenprobe ohne Kills. Danach werden Spielknoten und Tower vollständig neu angelegt und neu geseedet. Die Probe benutzt ein Ziel mit einer Milliarde HP und ein mindestens 30 Sekunden langes Messfenster, beendet auf einem 60-Hz-Schritt. Tatsächlich protokolliert: 30,016667 Sekunden einschließlich 0,5 Sekunden bis zum ersten Spawn; aktive Zielzeit 29,516667 Sekunden. Probe-DPS wird durch die tatsächlich gemessene Fensterlänge geteilt.

Die nominalen Empfängerfaktoren stimmen: ohne Aura 1,00; nur Tempo 1,20; nur Schaden 1,30; beide 1,56. Beobachtete Angriffe/DPS sind zusätzlich gespeichert; wegen endlicher Fenster, diskreter Angriffe und Schadenswürfen wird kein exakt 56 Prozent höherer effektiver Schaden erzwungen.

In der echten endlichen Welle ist die gepaarte Wechselwirkung `beide − Tempo − Schaden + ohne` positiv:

| Profil | Gemeinsame Empfänger: Median [min; max] | Team: Median [min; max] |
|---|---|---|
| boss | 43,534 [38,130; 49,402] | 43,534 [38,130; 49,402] |
| dense | 112,563 [63,283; 159,517] | 107,483 [63,283; 166,368] |

Das ist ein Befund für diese Aufstellungen und Druckprofile, kein universeller Synergiefaktor.

## Herkunft und Wiederholbarkeit

- Messstand `520c55f9fa`, `rev_dirty=false`; Daten `cb71a848f3`, Spielcode `d9463327ff`, Bots `01c245e4e9`.
- Katalogversion 2; SHA-256 `93e18dab921f0287e729fe5ac937c5e1774f6e47a42867bd3b75e2daddc93921`.
- Runner-SHA-256 `3b4ecd576f6c4fe794f6046f1206f82e11ce0480aec9a904a4cc01076b8da76d`; erfasst Starter, GDScript, Szene, Bericht und Protokoll, mit normalisierten Zeilenenden.
- `vergleich.py --streng` lehnt wechselnde/unvollständige Katalog-Fingerabdrücke ab, sobald diese vorhanden sind. `--wiederholbar` verlangt zusätzlich denselben Runner. Die alten Pilotdateien ohne B3-Fingerabdruck bleiben untereinander lesbar.
- **69/69 unabhängig wiederholte Kombinationen mit Seed 1 exakt gleich**, einschließlich neu gemessener Felder und S06-Ratenproben: [Wiederholbarkeit](../../balance/b3-stufe2-wiederholbarkeit.md).
- **17/17 alte Pilotkombinationen mit Seed 1 unveränderte Kampfwerte** gegenüber der ursprünglichen Messung: [Pilot-Kontrolle](../../balance/b3-stufe2-pilot-kontrolle.md). Das ist eine Kontrolle der angegebenen gemeinsamen Felder über verschiedene Runner-Versionen, keine Gleichheit aller Metadaten.

## Dateien und Prüfungen

Die vollständige [Messung](../../balance/b3-stufe2-messung.md) enthält Aufstellungen, Ergebnisse, einzelne Tower und gepaarte Kontraste; Rohdaten in `balance/b3-stufe2-messung.jsonl`. Der Aufruf war `python3 tools/b3_szenarien.py --stufe2 --jobs=3 --aus=balance/b3-stufe2-messung.jsonl --md=balance/b3-stufe2-messung.md`, mit Godot 4.3 stable, Headless und Dummy-Audio. Ein erneuter Lauf braucht neue Ausgabedateinamen; vorhandene Messungen werden nicht überschrieben.

Sieben B3-Python-Prüfungen und 15 Protokoll-/Vergleichstests grün. `tools/vor_pr.sh --ohne-merge` mit `TEST_BASIS=origin/claude/balance-testlaeufe`: BEREIT auf dem eingefrorenen Code-Stand vom 2. Dezember. Nach der Pause wurden Quellen-Hashes, Vollständigkeit, Wiederholungen und Pilot-Kampfwerte nochmals aus den gespeicherten Dateien geprüft; die Spielsimulationen wurden nicht unnötig wiederholt. Danach kamen nur Messdaten und Dokumentation hinzu.

## Offen und nächste sinnvolle Schritte

1. Rezeptnutzen mit weiteren Empfängerzahlen und Aufstellungen untersuchen; die Kosten der aufgegebenen Zutaten weiterhin vollständig berücksichtigen.
2. Zusätzliche räumliche Kontrollen für S02/S05 sowie S07/S09/S12 ergänzen. S10/S11 brauchen weiterhin einen geprüften eeve-Ausgangsstand und wirtschaftliche Messung.
3. Druckprofile und Designziele vor Balance-Grenzen festlegen; endliche Wellen, Zielüberlappung und Abklingzeiten getrennt vom nominalen Effekt bewerten.
4. Die vollständige Pflichtfeldprüfung von Ergebnis-Dictionaries bleibt offen. Die Mindest-Skill-Abbruchquote aus der früheren Übergabe hat Claude bereits in `7d438f8` behoben und ist keine erneut offene Aufgabe dieses PRs.
