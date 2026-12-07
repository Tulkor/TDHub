# B3 Stufe 3 – Spiral-Maze, Slow und Flächenschaden

Stand: 7. Dezember 2026. Eigener Worktree `TDHub-codex-aufgaben`, Branch `codex/b3-stufe3`, Basis `62eb130` auf `claude/balance-testlaeufe`. Messstand: `1f48c2c`. Keine Änderungen an Spielcode, Spieldaten, Claudes Arbeitsordnern oder PR 148; kein Build und kein Merge.

## Auftrag und Matrix

S01b ergänzt zwei bedingte Auswahlfragen: Rubin 2 + Saphir 2 gegen zwei Rubine 2, und Topas 2 + Saphir 2 gegen zwei Topase 2. Die jeweilige Slow-Kontrolle entfernt ausschließlich Slow vom Saphir. S01 mit Aquamarin und S03 mit Rezept/Zutaten werden ebenfalls im Maze untersucht. Beide Gegnerprofile, beide Platzierungen bei den Slow-Fällen und acht Seeds bleiben erhalten.

| Teil | S01 | S01b Rubin/Topas | S03 | Summe |
|---|---:|---:|---:|---:|
| Spiral-Maze zuerst | 96 | 192 | 48 | 336 |
| Gerade und Ecke als Vergleich | 192 | 384 | 96 | 672 |

**Abgeschlossen:** 1008/1008 eindeutige Läufe, 126 Kombinationen mit jeweils Seeds 1–8. Keine technischen Fehler, Zeitlimits oder verletzten Fixture-Prüfungen; 16 Läufe ohne Durchbruch, 992 mit mindestens einem. Alle 336 Maze-Läufe bestätigen die vollständige native Wegfolge mit 344 Feldern.

## Maze und Belegung

![Vorlage mit reservierten Mittelfeldplätzen](../../balance/b3-stufe3-maze-plan.png)

Das vorgegebene 35×34-Raster hat 200 2×2-Wandsteine und eine enge Doppelspirale. Die statische Prüfung und Godots echte Wegfindung müssen denselben geordneten Weg mit allen **344 Feldern** liefern. Es wird nicht nur die Weglänge verglichen.

Die vier vorgegebenen Mittelfeldplätze bleiben bei D0 `[16,15]`, D1 `[18,15]`, D2 `[16,17]`, D3 `[18,17]`. Die Grafik zeigt Plätze, keine zusätzliche Tower-Belegung: S01/S01b behalten zwei Tower je Variante; freie Plätze bleiben Steine. Bei S03/S04 belegen I0 und I1 die Plätze D2/D3, I2 ersetzt den vorhandenen Innenwandstein `[17,20]`. Damit bleibt die komplette blockierte 2×2-Fläche zwischen Zutaten- und Rezeptvariante gleich. S04 wurde zusätzlich mit einem Seed auf seinen neun Maze-Kombinationen geprüft; es gehört nicht zur vollständigen Stufe-3-Matrix.

Reichweiten stehen in Welt-Einheiten, eine Rasterzelle ist 0,5 Welt-Einheiten breit. Die geometrische Abdeckung wird deshalb je Tower gemessen: `range_world` und `ground_path_cells_in_range`. Die Angabe von ungefähr 36 Wegfeldern in einem Umkreis von sechs Rasterfeldern ist kein allgemeiner Wert für alle Tower oder alle Platzierungen.

## Neue Messgrößen

- `attacks`: Produktions-`_attack`-Aufrufe, bei Multishot mehrere primäre Einzelschüsse pro Feuerzyklus.
- `attack_cycles`: tatsächliche Feuerzyklen. `damaged_targets_per_cycle` zählt je Zyklus unterschiedliche Gegner mit positivem HP-Verlust über `_hit`; wiederholte Treffer desselben Gegners werden nicht mehrfach als unterschiedliche Ziele gezählt. Mittelwerte entstehen über tatsächliche Zyklen, nicht über nominelle Zielzahlen.
- Ruby-Splash und Topas-Multishot laufen über diesen unmittelbaren Schadenspfad. Andere Schadenspfade sind über `hit_metric_supported` gekennzeichnet. S01b prüft unterstützte Trefferpfade, keine Treffer außerhalb eines Zyklus und die maximal mögliche Zielzahl. Topas 2 bleibt auf fünf Ziele begrenzt; Splash kann mehr Gegner treffen.
- `range_entries`: Eintritte werden vor allen Towerangriffen eines Takts protokolliert, mit stabiler Spawnnummer, Zeit, Erst-/Wiedereintritt und Zahl weiterer Gegner in Reichweite. Godot-Instanz-IDs werden nicht gespeichert.
- `nearest_world`: kleinster Luftlinienabstand zu einem anderen lebenden zielbaren Gegner. `nearest_path_gap`: kleinster Unterschied der zurückgelegten Wegstrecke. Die beiden Minima können zu unterschiedlichen Nachbarn gehören. Ein alleinstehender Gegner liefert `null`, keine künstliche Null.

Abstände sind in Welt-Einheiten. Nachbargänge der Spirale können räumlich nahe liegen, während die Gegner entlang des Wegs weit auseinanderliegen. Ersteintritte und alle Eintritte werden getrennt ausgewertet. Für gepaarte NN-Kontraste werden nur in beiden Varianten beobachtete Ersteintritte derselben Spawnnummer verglichen. Durch Kills fehlende Eintritte bleiben fehlend; die Auswahl beobachteter Gegner darf nicht als vollständige Population interpretiert werden.

`target_seconds` bleiben summierte Gegnersekunden und `has_target_seconds` die Zeit mit mindestens einem erreichbaren Ziel. Durchbrüche haben Vorrang vor Rest-HP, Schaden und Effizienzgrößen. Eine größere Zahl getroffener Gegner ist kein Ersatz für diese Wertung; etwa Rubins Splash-Sekundärtreffer haben einen anderen Schadensfaktor als der Primärtreffer.

## Messbefunde

### Vollständiger Maze-Teil

Alle 336 Läufe sind technisch fehlerfrei; 16 enden ohne Durchbruch, 320 mit mindestens einem. Die folgenden Werte sind Mediane gepaarter Differenzen über acht Seeds. Weniger Durchbrüche hat Vorrang, danach geringere Austritts-HP. Schadenswerte und Trefferzahl erklären Teilwirkungen, ersetzen diese Wertung aber nicht.

| Maze, Support minus gleicher Build ohne Slow | Δ Durchbrüche | Δ Team-Schaden | Δ D0-Zyklen | Δ Gegner/Zyklus D0 |
|---|---:|---:|---:|---:|
| Rubin, original, dense | +3 | +2569,273 | +2 | +9,631 |
| Rubin, vertauscht, dense | +3 | +2290,417 | 0 | +9,419 |
| Rubin, original, sparse | +1 | +622,927 | 0 | +1,946 |
| Rubin, vertauscht, sparse | +1 | +612,086 | 0 | +1,964 |
| Topas, original, dense | +2 | −4,921 | −2 | +0,136 |
| Topas, vertauscht, dense | +2 | −99,498 | −2 | −0,170 |
| Topas, original, sparse | +1 | −21,748 | −1 | −0,046 |
| Topas, vertauscht, sparse | +1 | −23,319 | −1 | −0,017 |

Slow erhöht bei Rubin die tatsächliche Zahl beschädigter Gegner pro Zyklus stark. Trotzdem entkommen in diesen Wellen mehr Gegner. Der höhere Gesamtschaden genügt damit nicht für eine bessere Durchbruchswertung. Wie sich Schaden und Zielwechsel auf einzelne Gegner verteilen, muss für eine vollständige Erklärung separat aufgezeichnet werden; aus den Summen allein folgt diese Ursache noch nicht.

Die Auswahlfrage ist eine andere Kontrolle: Gegen zwei Rubine hat Rubin + Saphir im dichten Maze-Profil im Median sechs zusätzliche Durchbrüche, obwohl mehr effektiver Schaden entsteht. Topas + Saphir hat gegen zwei Topase gleich viele Durchbrüche, aber weniger Schaden. Diese bedingten Aufstellungen sind keine allgemeine Rangliste für Slow oder Tower. Bei der Auswahl eines anderen Towers ändern sich auch Eigenschaden und Reichweite; allein die Fähigkeit wird nur durch `control_0` isoliert.

S03 im Maze: Beim zähen Einzelziel ist das Rezept gegenüber den vollständigen Zutaten um 6734,910 Team-Schaden schwächer (gleiche Durchbruchszahl). Gegen seine eigene Kontrolle ohne Schadensaura gewinnt es dagegen 1757,084 Schaden. In der dichten Welle töten Zutaten und Rezept in jeweils allen acht Seeds sämtliche Gegner; effektiver Schaden und Durchbrüche sind dort gesättigt. Ohne Schadensaura bleibt im Median ein zusätzlicher Durchbruch. Der Nutzen der Aura ist also von der Frage zu trennen, ob das Rezept die aufgegebenen Zutaten schlägt. Die spätere Nutzung frei werdender Towerplätze ist hier nicht bewertet.

### Gerade und Ecke als Vergleich

Beim dichten Rubin-Profil bleibt die Durchbruchszahl mit und ohne Slow auf Gerade und Ecke gleich. Der mediane Schadensgewinn beträgt auf der Geraden +93,782 (original) bzw. +193,238 (Platztausch), an der Ecke +137,719 bzw. +223,049. Die zusätzlich beschädigten Gegner pro Zyklus sind +1,889/+3,667 auf der Geraden und +2,667/+4,000 an der Ecke. Das unterscheidet sich deutlich von +3 Durchbrüchen und den größeren Treffer-/Schadensgewinnen im Maze. Weder Weglänge noch Gesamtschaden allein übertragen eine Aussage zwischen Layouts.

Bei den dichten S01b-Fällen bleibt der gepaarte Luftlinienabstand beim **Ersteintritt** im Median unverändert (Δ 0,000). Das ist kein Beweis gegen spätere Gruppierung: Eine Eintrittsmessung kann der späteren Slow-Wirkung vorausgehen; die Spirale erlaubt außerdem Wiedereintritte. Der Bericht weist alle Eintritte zusätzlich aus; für eine kausale Erklärung der späteren Treffergruppen wäre eine Messung zum jeweiligen Feuerzeitpunkt nötig. Die neuen Eintrittsmessungen beantworten die Eintrittsfrage, nicht automatisch die gesamte Slow-Wirkung.

Vollständige Tabellen mit allen Profilen, Platzierungen, Varianten und Seed-Spannen: [Maze](../../balance/b3-stufe3-maze.md) und [Gerade/Ecke](../../balance/b3-stufe3-vergleichslayouts.md).

## Herkunft und Prüfungen

Messstand `1f48c2cf16`, `rev_dirty=false`; Daten `cb71a848f3`, Spielcode `d9463327ff`, Bots `afb7f2e7e8`.

- Katalog: `157400b9c3218dc969d350e16dde39db44bf7cef8d86492b5776d213e8526d65`.
- Runner: `efd4a04cde960ab12adab1f61ec80ff684b5564ed2b06115a8db8fbcd7e34d9a`.

**126/126 unabhängige Wiederholungspaare exakt gleich**, einschließlich neuer Tower- und Eintrittsmessungen, auf identischem Code-/Daten-/Bot-/Katalog-/Runner-Stand. [Vergleich](../../balance/b3-stufe3-wiederholbarkeit.md), [Seed-1-Teilmenge](../../balance/b3-stufe3-vergleich-a.jsonl), [unabhängige Wiederholung](../../balance/b3-stufe3-wiederholung.jsonl).

**17/17 ursprüngliche Pilotfälle behalten ihre bisherigen Kampfwerte exakt.** Neue Felder und unterschiedliche Metadaten sind bei dieser Kompatibilitätsprüfung ausgenommen; [geprüfte Felder und Rohdaten](../../balance/b3-stufe3-pilot-kontrolle.md).

Die abschließende Datenprüfung bestätigt eindeutige Laufidentitäten, vollständige Seed-Gruppen, unveränderte Quell-Fingerabdrücke, gültige Spawnnummern statt Godot-Instanz-IDs sowie unterstützte Trefferpfade und Zielzahlgrenzen in S01b. Rohdaten: [Maze](../../balance/b3-stufe3-maze.jsonl) und [Gerade/Ecke](../../balance/b3-stufe3-vergleichslayouts.jsonl).

Reproduktion nach Import mit gesetztem `GODOT`:

```sh
python3 tools/b3_szenarien.py --stufe3 --layouts=maze --jobs=4 --aus=balance/b3-stufe3-maze.jsonl --md=balance/b3-stufe3-maze.md
python3 tools/b3_szenarien.py --stufe3 --layouts=straight,corner --jobs=4 --aus=balance/b3-stufe3-vergleichslayouts.jsonl --md=balance/b3-stufe3-vergleichslayouts.md
```

Für die unabhängige Wiederholung dieselbe Matrix mit `--seeds=1 --jobs=1` ausführen und ihre 126 Fälle mit der Seed-1-Teilmenge über `vergleich.py --wiederholbar` vergleichen.

Die Katalogversion ist 3. `b3_catalog` erfasst den Katalog und die maßgebliche `docs/balance/b3-maze.json`; der Katalog muss mit deren Geometrie übereinstimmen. `b3_runner` erfasst Starter, Fixture, Szene, Bericht, Protokoll, Layoutprüfung und Tower-Beobachter. Beide Fingerabdrücke normalisieren Zeilenenden. Spielcode und Spieldaten besitzen zusätzlich die gemeinsamen Inhalts-Hashes.

Vor der Vollmessung wurden 42 Maze-Kombinationen, 84 Gerade-/Ecke-Kombinationen und neun zusätzliche Maze-Zutatenfälle S04 mit je einem Seed headless geprüft. Alle waren technisch fehlerfrei. 14 B3-Python-Prüfungen und 15 Protokoll-/Vergleichstests grün. Der gezielte `tools/vor_pr.sh --ohne-merge` mit `TEST_BASIS=origin/claude/balance-testlaeufe` meldet BEREIT. Nach dem Code-Commit folgen nur Messdaten und Dokumentation.

## Grenzen und nächste Aufgaben

Claudes [Review von PR #156](https://github.com/Tulkor/TDHub/pull/156#issuecomment-7493125314) bestätigt das unveränderte Messverhalten. Die konkreten Dateibefunde sind korrigiert: Berichtsziele müssen neu sein und dürfen keine JSONL-Dateien sein; exklusives Anlegen verhindert auch ein Überschreiben zwischen Prüfung und Schreiben. Logordner erhalten einen Hash des aufgelösten Ausgabepfads. Drei zusätzliche Regressionen prüfen Dateischutz, zwischenzeitlich angelegte Berichte und die Trennung gleichnamiger Ausgaben (21 B3- und 15 Protokoll-Prüfungen grün); 17 Pilotfälle behalten sämtliche Simulationsfelder. Der PR soll nach Integration des Balance-Branches auf `main` zielen.

Weitere Vorschläge aus dem Review bleiben eigene Folgearbeiten: Szenario-Konfiguration (`placements`, `contrasts`, `expect`, Standardauswahl) im Katalog bündeln; Simulation als `_simulate()` abtrennen; doppelte `map_id`-Berechnung und den Rezeptprüfungs-Wrapper bereinigen. Das unbenutzte Spec-Feld `stufe2` erst mit bewusst neuer Plan-/Runner-Identität entfernen. Diese Erweiterungen sind nicht Teil der Dateischutz-Korrektur.

Nachtrag zur Wartbarkeit (7. Dezember 2026): Auf Branch `codex/b3-refactor` sind Versuchsplanung und Ausführung getrennt, Fixture-Phasen als eigene Funktionen benannt und die Seed-Paarung sowie der optionale Ratenbericht zentralisiert. Die historischen Messdateien bleiben unverändert. Der Vorher-/Nachher-Abgleich ergibt 1696 identische Versuchspläne, identische vollständige Berichte für Stufe 2 und 3, 126/126 identische Stufe-3-Simulationen und 69/69 Stufe-2-Fälle mit identischen bisherigen Simulationsfeldern einschließlich Ratenprobe. Der Runner-Fingerabdruck ändert sich durch die neue Struktur und erfasst auch `b3_plan.py`; dies ist ein Refactoring, keine neue Balance-Messreihe.

Fortsetzung in [PR #156](https://github.com/Tulkor/TDHub/pull/156): Die Einzelausführung liegt in `b3_lauf.py` mit expliziten Abhängigkeiten und unveränderter Timeout-/Protokollbehandlung; das Modul ist ebenfalls im Runner-Hash erfasst. Der CLI-Starter weist leere/doppelte Auswahllisten und identische Rohdaten-/Berichtspfade vor dem Prozessstart ab. Damit können doppelt angegebene Szenarien keine gemeinsamen Logdateien parallel verwenden und der Bericht kann nicht mehr die gerade erzeugten Rohdaten unter demselben Pfad überschreiben. Vier zusätzliche Python-Tests sichern Eingaben, Defaults, Dateischutz und Timeout ab (18 B3- plus 15 Protokoll-Prüfungen grün). Nach dieser Auslagerung wurden nochmals 126 Stufe-3- und 17 Pilotfälle headless geprüft: alle Simulationsfelder einschließlich der Protokollschlüssel exakt wie in den Referenzdaten. Gezielter Vor-PR-Check erneut BEREIT.

1. Beobachtungen zu mehr Treffern und zugleich mehr Durchbrüchen über individuelle Rest-HP und Trefferverläufe aufschlüsseln. Die vorhandenen Summen und Eintrittsabstände allein beweisen noch keine vollständige Ursache.
2. Sättigung beachten: Wenn alle Gegner sterben, ist der effektive Schaden durch die gespawnten HP begrenzt. Vorab festgelegte Druckstufen oder Reservemessungen für beide Varianten gemeinsam ergänzen; keine Profile nachträglich so ändern, dass ein gewünschtes Ergebnis entsteht.
3. Die Auswahlfragen gelten für die festgelegten Tower-Angebote und Aufstellungen. Verfügbarkeit, Wirtschaft und menschliche Entscheidungen einer vollständigen Partie werden nicht simuliert.
4. Weitere Empfängerzahlen/Rezeptaufstellungen, räumliche Aura-Kontrollen und die noch offenen B3-Szenarien bleiben weitere Aufgaben. Keine allgemeine Balancefreigabe aus dieser Matrix ableiten.
5. Die native Beschleunigung außerhalb der Towerabdeckung bleibt aktiv und wird als `idle_speed_factor` mitgeschrieben. Belegung, Reichweiten und Laufweg können deshalb auch die zeitliche Überlappung beeinflussen. Die Weglänge allein bestimmt weder aktive Zielzeit noch Schusszahl.
