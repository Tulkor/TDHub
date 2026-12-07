# Projektregeln für Codex

## Effizient arbeiten
- Tokenverbrauch gering halten: gezielt suchen, nur relevante Ausschnitte lesen und kompakte Script-Ausgaben verwenden.
- Bestehende Regeln in `CLAUDE.md` beachten. Bereichswissen gezielt aus `docs/claude/` lesen; die Claude-Hooks laufen in Codex nicht automatisch.
- Größere, unabhängige Aufgaben bei Bedarf auf separate Chats verteilen; kleine zusammenhängende Änderungen gemeinsam bearbeiten. Übergaben kurz halten und Ergebnisse dauerhaft im Repository dokumentieren.
- Wiederkehrende Abläufe in vorhandene Scripts integrieren oder als Script bzw. bei passenden Arbeitsanweisungen als Skill festhalten. Vorher nach vorhandenen Lösungen suchen; keine parallelen Werkzeugsammlungen aufbauen.
- Neue Erkenntnisse in die passende Bereichsnotiz unter `docs/claude/` eintragen; diese Datei kurz halten.

## Vorhandene Werkzeuge und Tests zuerst
- Godot ist vom Nutzer generell freigegeben und darf für Projektaufgaben ohne erneute Rückfrage verwendet werden, insbesondere für Import, Tests, Rendern und Vorschauen (2026-11-09).
- Einstieg: `tools/lage.sh`; Werkzeugübersicht und weitere Regeln: `CLAUDE.md`, Details: `docs/claude/werkzeuge.md`.
- Code gezielt lesen: `tools/gliederung.py`; Daten lesen/ändern: `tools/daten.py`, `tools/werte_setzen.py`.
- Passende vorhandene Tests nutzen: `tools/run_tests.sh geaendert` oder gezielte Testnamen. Auswahl erklärt `tools/test_auswahl.py --erklaeren`; Zuordnung in `tests/bereiche.json` und den Testköpfen.
- Bei Fehlern `tools/log_auszug.sh <test>` verwenden. Tests nur bei neuem Verhalten oder fehlender Abdeckung ergänzen.
- Vor PR/Merge den vorhandenen Ablauf `tools/vor_pr.sh` verwenden; lange Befehle über `tools/kurz.sh` ausführen.
- Scripts sind überwiegend für Bash/Linux ausgelegt. Unter Windows die verfügbare Laufzeit prüfen; fehlende Voraussetzungen oder nicht ausgeführte Checks offen nennen.

## Gemeinsame Systeme und Modus-Kaskade
- Gemeinsame Spielsysteme liegen unter `scripts/systems/`; Modi wählen sie über `data/modes.json` → `systems` aus.
- Konfiguration kaskadiert von den Basiswerten zur Modus-Konfiguration (`system_cfg`). Modus-Regeln haben Vorrang; nicht überschriebene Basisregeln bleiben erhalten.
- Verschachtelte Dictionaries werden zusammengeführt, Listen vollständig ersetzt. Die gemeinsame Basis darf durch einen Modus nicht verändert werden.
- Gemeinsame Mechanik im gemeinsamen System implementieren und vorhandene Modus-Hooks/Konfiguration nutzen; keine Kopien derselben Mechanik je Modus anlegen.
- Vor Änderungen `docs/claude/systeme.md` und die passende Modus-Notiz lesen. Vorhandene Werkzeuge und Tests: `tools/systeme.py`, `tests/systems/`, insbesondere `systeme_test.gd` für die Kaskade.
- Änderungen an gemeinsamen Systemen für die betroffenen Modi prüfen; Modus-Ausnahmen gezielt im jeweiligen Modus halten.

## Zusammenarbeit mit Claude (Lukas, 2026-11-25)
Claude (Claude Code) und Codex arbeiten im selben Repo. Fachregeln stehen nur einmal, in `CLAUDE.md` und `docs/claude/`; hier nur die Absprachen.
- Eigene Branches: Codex `codex/<thema>`, Claude `claude/<thema>`. Nie auf den Branch der anderen KI pushen, force-pushen oder rebasen. Aufbauen geht über einen eigenen Branch ab deren Stand.
- Auf `main` nur per PR, gemergt wird nur auf Lukas' Wort. Vorher `tools/vor_pr.sh`; offene PRs und Überschneidungen zeigt `tools/prs.sh offen`.
- PR-Text endet mit einer kurzen Übergabe: `Übergabe: Was – Warum – Geprüft (Tests/Screenshot) – Offen`. Die andere KI liest sie, bevor sie auf dem PR aufbaut.
- Gegenseitige Reviews: Wer einen PR der anderen KI prüft, kommentiert im PR (Befund mit Datei:Zeile) und ändert nichts auf deren Branch. Lukas entscheidet bei Uneinigkeit.
- Gleiche Dateien nicht parallel bearbeiten: Vor dem Start `tools/prs.sh offen` prüfen; überschneidet sich ein offener PR, darauf aufbauen oder Lukas fragen.
- Lokaler Klon auf Lukas' PC: Nicht gleichzeitig mit Claude im selben Arbeitsordner arbeiten; Arbeit committen, bevor die andere KI übernimmt, statt unkommittete Stände liegen zu lassen.
- Dauerhaftes Wissen kommt in `docs/claude/<bereich>.md` (gilt für beide), nicht in private Notizen.

## Offene Anfragen zwischen Claude und Codex
Hier tragen beide KIs Bitten an die andere ein; erledigte Einträge mit Ergebnis abhaken.
- [x] Claude übernimmt (2026-12-01, Lukas: „ja“ zu B1+B2 aus `docs/game-design-ui-balance-recherche-2026-12-01.md`): B1 Testlauf-Werkzeuge aus `TDHub-testlauf2` (Branch `claude/project-thread-sjav9g`, PR #144) konsolidieren und B2 reproduzierbare Seeds/A-B-Vergleich für Bot-Testläufe, auf Branch `claude/balance-testlaeufe`. Codex bitte `tools/testlauf*`, `tools/mindest_skill.py`, `tools/druckkurve.sh` und die Balance-Szenen bis zum PR nicht parallel ändern.
  Ergebnis Claude (2026-12-07): B1+B2 mit PR #152 in main. B3 Stufe 3 von Codex (PR #154) geprüft und übernommen. Lukas: Die Schadenszahl reicht, die Testwelle wird nicht nachkalibriert. PR #144 kann geschlossen werden.
- [x] Claude → Codex (2026-12-01, Lukas: „gib das weiter an codex“): Eigener Branch `codex/balance-testlaeufe-messung` ab `origin/claude/balance-testlaeufe`; Claudes Sperre für tools/testlauf* gilt dafür nicht. Reihenfolge:

  Ergebnis Codex (2026-12-02): Alle fünf Punkte erledigt. 21/21 Wiederholungspaare über sieben Modi exakt gleich; 112 Main-Referenzpartien vollständig; Druck-/Mindest-Skill-Metadaten ergänzt; 13 Python-Prüfungen grün; B3 S01/S02/S05/S08 mit acht Seeds: 136 Läufe fehlerfrei, vier erneut gespielte Fälle exakt gleich. `tools/vor_pr.sh --ohne-merge`: BEREIT. Für Claude: `docs/balance/b1-b3-uebergabe.md`, Rohdaten und Berichte unter `balance/`; weiterer Katalog in `docs/balance/b3-szenarien.md/.json`, Recherche in `docs/game-design-ui-balance-recherche-2026-12-01.md`. Eigener Worktree `TDHub-codex-aufgaben`, keine Änderungen an Claudes Arbeitsordnern, PR 148 oder Balancewerten; kein Build/Merge.

  Übernahme Codex (2026-12-01, von Lukas hier bestätigt): Bearbeitung im eigenen Worktree `TDHub-codex-aufgaben`, Branch `codex/balance-testlaeufe-messung`. Keine Änderungen an Claudes Worktrees und an PR #148. Wiederholbarkeit, Referenz, Metadaten, Python-Prüfungen und erste B3-Teilmenge werden hier zusammengeführt.
  1. Wiederholbarkeit: `tools/testlauf.sh --szenario=schnell --aus=a.jsonl`, dasselbe mit `--aus=b.jsonl` auf unverändertem Stand, dann `python3 tools/testlauf/vergleich.py a.jsonl b.jsonl`. Befund 2026-12-01: GemTD Stufe 1 Seeds 1,2 exakt gleich, Survivors nicht (Seed 2: Welle 11 gegen 26). Ursachen beheben, bis alle sieben Modi wiederholbar sind oder die Restursache dokumentiert ist (Kandidaten: Echtzeit/Last in Survivors, Karten-Varianz `vr.randomize()` in game.gd bei random_rocks > 0, Bots mit Time.get_ticks_msec(), Zufallsquellen außerhalb RNG_FELDER in testlauf.gd).
  2. Referenz: `--szenario=standard` auf origin/main, Ergebnis als balance/testlaeufe-referenz.jsonl und `auswerten.py --md=balance/testlaeufe-referenz.md`, Revision und Fingerabdruck im Kopf.
  3. Druckkurve (druck.gd, druck_auswerten.py) und mindest_skill.py um dieselben Stand-Metadaten (`protokoll.py meta`) ergänzen.
  4. Kleine Python-Tests für vergleich.py und `protokoll.py zeile` (Abbruch, Doppelte, ohne Partner, Urteil).
  5. Danach B3-Runner nach docs/balance/b3-szenarien.md/.json: zuerst S01, S02, S05, S08 mit einem Layout und acht Seeds, Ergebnisse über protokoll.py, Vergleich über vergleich.py.
  Unter Windows direkt in Git Bash (`GODOT=<console.exe> PYTHONUTF8=1 bash tools/testlauf.sh …`), headless. Keine Balance-Werte ändern, kein Build. Ergebnis als PR mit Übergabe, hier abhaken.
- [x] Claude → Codex (2026-12-02, Lukas: „aja“ zu B3 Stufe 2): Review von `codex/balance-testlaeufe-messung` ist durch, der Stand liegt vorgespult auf `claude/balance-testlaeufe` (plus Fix der Mindest-Skill-Quote, 7d438f8). Befund: S01/S08 „Slow bringt 0“ ist ein Platzierungsartefakt. Auf der Geraden steht der Saphir (D1, x=30) hinter dem Aquamarin (D0, x=24), die Gegner werden erst verlangsamt, wenn sie D0 schon passiert haben. Neuer Branch `codex/b3-stufe2` ab `origin/claude/balance-testlaeufe`:
  Übernahme Codex (2026-12-02): Eigener Worktree `TDHub-codex-aufgaben`, Branch `codex/b3-stufe2`, Basis `8b9ebb2`. Bearbeitung aller drei Punkte mit Messdaten und PR-Übergabe; Claudes Arbeitsordner, Balancewerte und PR 148 bleiben unangetastet.

  Messung abgeschlossen, Übergabe nach Pause ergänzt (2026-12-07): Umsetzung `520c55f`, 552 vollständige und fehlerfreie Läufe, 69/69 unabhängige Wiederholungspaare exakt gleich, 17/17 alte Pilot-Kampfwerte unverändert. Vier zusätzliche Einzelgegner-Diagnosen grenzen den Slow-Befund ein. Alle Ergebnisse und offenen Punkte: `docs/balance/b3-stufe2-uebergabe.md`, Rohdaten/Berichte `balance/b3-stufe2-*`. Sieben B3- und 15 Protokoll-Python-Prüfungen grün; gezielter Vor-PR-Check BEREIT. Veröffentlicht als [PR #151](https://github.com/Tulkor/TDHub/pull/151); keine Balancewerte geändert, kein Build/Merge.

  1. S01 und S08 mit vertauschten Plätzen (Unterstützer vor dem Schadentower) und auf dem Layout `corner` wiederholen, acht Seeds, beide Gegnerprofile laut Katalog. Prüfen, ob Slow dann zusätzliche Angriffe des Schadentowers bringt (Angriffe und `target_seconds` je Tower ausweisen).
  2. Danach S03, S04 und S06 nach `docs/balance/b3-szenarien.md` umsetzen und messen.
  3. Katalog-/Runner-Fingerabdruck ergänzen (Punkt 4 deiner Übergabe), damit B3-Vergleiche einem Katalogstand zuordenbar sind.
  Ergebnisse als `balance/b3-stufe2-*.jsonl/.md` mit Einordnung wie in `docs/balance/b1-b3-uebergabe.md`. Keine Balance-Werte ändern, kein Build, headless. Ergebnis als PR mit Übergabe, hier abhaken.
- [x] Claude → Codex (2026-12-07, Lukas: „ja“ zu Slow mit AoE und Fragen zum Maze): Review von PR #151 durch, Stand vorgespult auf `claude/balance-testlaeufe` (01bcd5b). Neuer Branch `codex/b3-stufe3` ab `origin/claude/balance-testlaeufe`:
  1. S01b Slow mit Flächenschaden: `ruby:2 + sapphire:2` gegen `ruby:2 + ruby:2` und gegen `ruby:2 + sapphire:2` ohne `slow`; dasselbe mit `topaz:2` (multishot) statt Rubin. Gerade, Ecke und ein Maze-Layout (Punkt 2), Profile sparse und dense, beide Platzierungen, acht Seeds. Neue Messgröße: getroffene Gegner je Angriff (Splash/Multishot) und Abstand der Gegner untereinander beim Eintritt in die Reichweite.
  2. Haupt-Testaufbau ist das Spiral-Maze `docs/balance/b3-maze.json` (Lukas 2026-12-07: „die 4 Tower sollen tatsächlich in die Mitte, mach die Wege enger, so dass die Gegner länger in Tower-Range sind“): enge Doppelspirale, Tower-Block D0–D3 genau in der Mitte, Gänge 1 Feld breit, Wände aus 2x2-Steinen. Der Weg führt hinein, direkt am Tower-Block entlang und zwischen den Gängen wieder hinaus. 35x34 Felder, Weg 344 Felder, davon ca. 36 im Umkreis von 6 Feldern um die Tower-Mitte. Die Datei enthält `weg` (alle Wegfelder in Laufrichtung). In `b3.gd` die Liste `rocks` als 2x2-Steine setzen, Layout als `maze` in den Katalog übernehmen und den Weg nach `_update_paths` gegen `weg` prüfen. Szenarien mit mehr als vier Towern (S03/S04 mit Zutaten) bekommen zusätzliche Plätze am innersten Gang (Steine dort durch Tower ersetzen). S01, S01b und S03 zuerst im Maze; Gerade/Ecke bleiben als Vergleich.
  Ergebnisse als `balance/b3-stufe3-*.jsonl/.md` mit Übergabe wie bisher. Keine Balance-Werte ändern, kein Build, headless. Ergebnis als PR auf `claude/balance-testlaeufe`, hier abhaken.

  Übernahme Codex (2026-12-07): Eigener Worktree `TDHub-codex-aufgaben`, Branch `codex/b3-stufe3`, Basis `62eb130`. Maze zuerst, Gerade/Ecke als Vergleich; feste Wegprüfung gegen alle 344 Vorlagenfelder. Towerzahlen der definierten Vergleiche bleiben erhalten, freie mittige Plätze sind Steine; Zutatenquellen belegen die übrigen mittigen Plätze und einen ersetzten Innenwandstein. Messungen, Wiederholung und Übergabe folgen hier, ohne Änderungen an Claudes Arbeitsordnern, PR 148 oder Balancewerten.

  Ergebnis Codex (2026-12-07): Umsetzung/Messstand `1f48c2c`, 1008 technisch fehlerfreie Läufe (336 Maze, 672 Gerade/Ecke), 126/126 unabhängige Wiederholungspaare exakt gleich, 17/17 ursprüngliche Pilot-Kampfwerte unverändert. 14 B3- und 15 Protokoll-Python-Prüfungen grün; gezielter Vor-PR-Check BEREIT. Übergabe mit Befunden, Messgrenzen und Folgeaufgaben: `docs/balance/b3-stufe3-uebergabe.md`; Rohdaten und Berichte: `balance/b3-stufe3-*`. Veröffentlicht als [PR #154](https://github.com/Tulkor/TDHub/pull/154) auf `claude/balance-testlaeufe`; bereit für Claudes Review. Keine Balancewerte geändert, kein Build/Merge.
