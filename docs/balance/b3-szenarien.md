# B3 Szenarien für Unterstützung und Kombinationen

Stand: 1. Dezember 2026. Auftrag von Lukas an Codex: B3 im eigenen Arbeitsordner ausarbeiten und Claudes Dateien unangetastet lassen.

## Zweck und Übergabegrenze

Diese Spezifikation bewertet den Nutzen von Slow, Tempo, Schaden, Rüstungssenkung und wirtschaftlicher Unterstützung in vollständigen Builds. Sie ergänzt die reine Einzel-Tower-Schadensmessung. Der zugehörige [Szenarienkatalog](b3-szenarien.json) enthält konkrete Tower, Gegnerprofile, Aufstellungen und Vergleichsvarianten.

Der Katalog wurde zunächst als Implementierungsentwurf angelegt (Datenprüfung auf Commit `205f7a5`). Claude hat anschließend B2-Messung und die erste B3-Anbindung ausdrücklich an Codex übergeben. Die Implementierung baut im eigenen Arbeitsordner auf `origin/claude/balance-testlaeufe` auf; Claudes Arbeitsordner und PR 148 bleiben unverändert.

Erste ausführbare Teilmenge: `python3 tools/b3_szenarien.py`, mit `GODOT` auf die ausführbare Datei gesetzt und vorherigem Ressourcenimport. Unterstützt sind S01, S02, S05 und S08 auf der Geraden; pro Szenario das erste Gegnerprofil, bei S08 beide Tempoprofile. Acht Seeds sind Standard. Vertauschte Plätze, äußere Reichweitenkontrollen und andere Layouts bleiben spätere Erweiterungen. Beispiel: `python3 tools/b3_szenarien.py --seeds=1 --aus=balance/b3-pilot.jsonl --md=balance/b3-pilot.md`.

Die Teilmenge verwendet die echten Tower-, Gegner-, Spawn- und Aura-Methoden in festen 60-Hz-Schritten. Gegnerprofile gelten als endgültige Versuchsparameter; deshalb werden ihre HP/Rüstung nicht zusätzlich mit einer regulären Schwierigkeitsstufe multipliziert (Ergebniskennzeichnung `fixture`). Stufen- und Kill-Boni sind pro Towerinstanz eingefroren. Es entstehen keine normalen Spielstände oder Profilbelohnungen. Rohdaten laufen über B2 `protokoll.py`; zwei Entwicklungsstände lassen sich mit `tools/testlauf/vergleich.py vorher.jsonl nachher.jsonl --streng` vergleichen. Der B3-Zielwert gewichtet weniger Durchbrüche vor geringeren Austritts-HP.

Die vorgeschlagenen Gegnerwerte sind feste Startparameter, keine validierten Schwierigkeitsziele. Es werden keine Towerwerte geändert und keine Siege oder Nutzenschwellen vorweggenommen.

## Ausführbare Stufe 2

Nach Claudes Review ergänzt `--stufe2` die Matrix: S01/S08 auf Gerade und Ecke mit beiden Profilen und mit ursprünglichen sowie vertauschten D0/D1-Plätzen; S03 auf Gerade/Ecke mit Boss/dichter Welle; S04 mit Rüstung 0/2/12; S06 mit Boss/dichter Welle und vier Aura-Zuständen. Acht Seeds ergeben 552 Wellenläufe in 69 Kombinationen.

Aufruf: `python3 tools/b3_szenarien.py --stufe2 --jobs=3 --aus=balance/b3-stufe2-messung.jsonl --md=balance/b3-stufe2-messung.md`. `--szenarien=S03,S04,S06` begrenzt auf ausgewählte Fälle. Die Rezepte werden gegen die echten Tower-Daten geprüft. Die Zutaten bleiben im Zutaten-Build vollständig erhalten; künstliche Fähigkeitskontrollen sind gesonderte Varianten.

Beim Platztausch bleiben D0 = Aquamarin und D1 = Saphir einschließlich der Slow-Kontrolle gleich; nur die Koordinaten wechseln. Die echte Wegfindung muss sämtliche Layout-Wegpunkte mit der festgelegten Rasterlänge durchlaufen. Ergebniszeilen speichern den tatsächlich berechneten Pfad, das vollständige Gegnerprofil und Towerpositionen.

Zusätzlich zu `target_seconds` (aufsummierte lebende Gegnersekunden) wird `has_target_seconds` gemessen: Zeit, in der mindestens ein gültiges Ziel in Reichweite ist. Mehr gleichzeitig überlappende Gegnersekunden garantieren keine zusätzlichen Schüsse. Angriffe und Schaden jedes Towers bleiben separat auslesbar.

S06 erhält pro Lauf eine getrennte 30-Sekunden-Ratenprobe an einem unbeweglichen Ziel mit einer Milliarde HP, ohne Kills. Danach wird der gesamte Spielknoten entfernt und die Welle mit neuem Seed und neuen Towern aufgebaut. Nominale Empfängerwerte prüfen 1,20 × 1,30 = 1,56; beobachtete Angriffe/DPS und die endliche Wechselwirkung werden zusätzlich gemessen. Keine Forderung nach exakt +56 Prozent effektivem Team-Schaden.

`b3_catalog` ist der SHA-256-Fingerabdruck der JSON-Spezifikation; `b3_runner` erfasst Starter, GDScript-Fixture, Szene, Bericht und Protokoll. Zeilenenden werden normalisiert, `b3_catalog_version` mitgespeichert. `vergleich.py --streng` lehnt unterschiedliche oder unvollständige Katalogstände ab, sobald B3-Fingerabdrücke vorliegen; `--wiederholbar` verlangt außerdem identische Runner. Alte Pilotdateien ohne diese Felder bleiben untereinander lesbar.

## Ausführbare Stufe 3: Spiral-Maze und Slow mit AoE

`--stufe3` führt S01, S01b und S03 aus. Hauptaufbau ist `docs/balance/b3-maze.json`: 35 × 34 Rasterfelder, 200 vorgegebene 2×2-Steine und vier mittige Plätze D0–D3. Der tatsächlich berechnete Weg muss allen 344 Feldern aus `weg` in derselben Reihenfolge entsprechen. Python prüft die Geometrie vorab, Godot prüft den Produktionspfad nach `_update_paths`.

S01/S01b behalten zwei Tower je Vergleich. Freie mittige Plätze bleiben feste Steine. Bei S03/S04 werden die beiden anderen mittigen Plätze als I0/I1 benutzt; I2 ersetzt den vorhandenen Innenwandstein bei `[17,20]`. Die komplette belegte 2×2-Fläche bleibt zwischen Zutaten- und Rezeptvariante gleich. S04 ist per expliziter Szenarienauswahl strukturell unterstützt, gehört nicht zur Standardmatrix der Stufe 3.

Zuerst messen: `python3 tools/b3_szenarien.py --stufe3 --layouts=maze --jobs=4 --aus=balance/b3-stufe3-maze.jsonl --md=balance/b3-stufe3-maze.md`. Dies sind 336 Läufe. Danach liefern `--layouts=straight,corner` weitere 672 Vergleichsläufe. Beide Teile verwenden acht Seeds, beide Profile und für S01/S01b beide Platzierungen; die Rezeptfrage S03 behält dieselben gemeinsamen Empfänger. Pilot und Stufe 2 behalten ihre bisherigen Matrizen.

S01b untersucht Rubin 2 mit Saphir 2 gegen zwei Rubine 2 und gegen denselben Unterstützungs-Build ohne Slow; Fall 1 verwendet entsprechend Topas 2. Neu beobachtet werden Schusszyklen, primäre `_attack`-Aufrufe und unterschiedliche Gegner mit positivem HP-Verlust über `_hit` pro Zyklus. Ein Topas-Zyklus kann mehrere Einzelschüsse enthalten; Splash zählt zusätzliche tatsächlich beschädigte Gegner, nicht nur nominelle Zielzahlen. Nicht abgedeckte Schadenspfade sind gekennzeichnet; S01b verlangt vollständig unterstützte unmittelbare Treffer.

Eintritte werden vor allen Towerangriffen eines Takts erfasst. Ersteintritte und Wiedereintritte haben getrennte Kennzeichnung und stabile Spawnnummern. Pro Eintritt werden der nächste lebende zielbare Gegner nach Luftlinie und die kleinste Lücke entlang des Laufwegs gemessen, jeweils in Welt-Einheiten. Ein isolierter Gegner erhält keinen künstlichen Abstand null. Über benachbarte Maze-Gänge können kleine Luftlinienabstände bei großen Pfadlücken entstehen. Gepaarte Abstandskontraste verwenden dieselben beobachteten Gegner beider Varianten; durch Kills fehlende Eintritte werden nicht erfunden.

Ab Katalogversion 3 umfasst `b3_catalog` sowohl den JSON-Katalog als auch die maßgebliche Maze-Datei. Der Runner-Fingerabdruck erfasst zusätzlich Layoutprüfung und Tower-Beobachter. Die Diagrammdatei `balance/b3-stufe3-maze-plan.png` zeigt die vorgegebene Geometrie und reservierte Plätze, keine zusätzliche Tower-Belegung.

## Drei verschiedene Vergleichsfragen

Die folgenden Vergleichsfragen gelten für alle ausführbaren Stufen. Ohne Stufenflag bleibt die erste Pilotmatrix bestehen.

| Vergleich | Fragestellung | Zulässige Aussage |
|---|---|---|
| Bedingte Auswahl | Zwei Aufstellungen mit gleicher Zahl an Behalten-Entscheidungen und denselben angebotenen Qualitätsstufen. | Welcher Build ist bei diesem konkreten Angebot sinnvoller? Keine Aussage über die allgemeine Fundwahrscheinlichkeit. |
| Gemeinsames Zutateninventar | Zutaten behalten oder aus exakt denselben Zutaten ein Rezept herstellen. Andere Tower und Ressourcen bleiben gleich. | Welche Gelegenheit wird durch die Kombination aufgegeben und was gewinnt der Build? |
| Kontrollmessung | Derselbe Build mit und ohne eine genau bezeichnete Unterstützungswirkung. | Welchen Beitrag liefert diese Wirkung in diesem Aufbau? Der künstlich abgeschwächte Build ist keine kaufbare Alternative. |

Gleich viele Tower sind in GemTD nicht automatisch gleich teuer. Gold allein bildet Zutaten, Qualität und benötigte Runden nicht ab. Deshalb dürfen die drei Vergleichsarten nicht zu einer einzigen Rangliste vermischt werden.

## Feste Versuchsbedingungen

### Geometrie und Einheiten

Der Katalog verwendet ein synthetisches freies Brett mit 80 × 64 Rasterzellen. `Board3D.CELL` ist derzeit 0,5. Pfadpunkte sind Zellmittelpunkte; Toweranker belegen die echte 2 × 2-Fläche. Reichweiten und Geschwindigkeiten stehen in logischen Welteinheiten, nicht Rasterzellen. `Enemy`-Kommentare allein sind kein zuverlässiger Ersatz für die tatsächliche Umrechnung.

Alle Varianten eines Vergleichs erhalten denselben Pfad. Unbenutzte Towerplätze bleiben als gleich große unbewegliche Steine vorhanden. Der spätere Adapter muss die echte Wegfindung beziehungsweise den fest vorgegebenen Testpfad prüfen; keine Tower dürfen den Weg überschneiden. Koordinaten und Blocker werden im Ergebnis gespeichert.

| Layout | Zellpunkte des Pfads | Zweck |
|---|---|---|
| Gerade | (4,20) → (72,20) | Einmalige Begegnung und klare Reichweitenfenster. |
| Ecke | (4,20) → (44,20) → (44,44) → (72,44) | Unterschied zwischen langer Geraden und Ecke. |
| Rückweg | (4,20) → (52,20) → (52,28) → (4,28) → (4,36) → (72,36) | Wiederkontakt, Giftlaufzeit und erneuerte Kontrolle. |

Boden und Luft verwenden für einen kontrollierten Vergleich zunächst denselben expliziten Pfad. Das isoliert Zielbarkeit und Unterstützung. Ein realer Luftweg wird später als zusätzlicher Integrationsfall aufgenommen; ein Flieger wird nicht automatisch entlang des Bodenlabyrinths geprüft.

### Gegner und Ablauf

Gegnerprofile im Katalog basieren auf vorhandenen IDs (`rockmen`, `bat`) mit expliziten Überschreibungen. Rüstungsart, numerische Rüstung, Schadenstabelle und Zauberfaktor werden getrennt protokolliert. Keine ungenannten Regenerationen, Schilde, Unverwundbarkeit oder Zufallsfähigkeiten hinzufügen.

Lockere und dichte Bodenwelle besitzen jeweils 8000 Gesamt-HP. Gegneranzahl, Einzel-HP und Spawnabstand unterscheiden sich trotzdem gemeinsam; der Vergleich prüft zwei Zusammensetzungen und isoliert nicht ausschließlich den Spawnabstand. Für eine reine Dichtekontrolle zusätzlich dieselben zehn Gegner mit je 800 HP einmal im Abstand 1,5 und einmal 0,15 Sekunden starten.

- 60 Simulationsschritte pro Sekunde, zunächst Tempo 1; später einmalig Gleichheit zu Tempo 4 prüfen.
- Normale Zufallschancen erhalten. Insbesondere keine Krit- oder Stunchance auf 100 Prozent setzen.
- Erste Reihe: Seeds 1 bis 8. Bei unklaren Unterschieden vorab festgelegte Seeds 9 bis 32 ergänzen; kein Nachladen nur für erwünschte Ergebnisse.
- Seedgleichheit bedeutet gleiche Ausgangszufälligkeit, nicht automatisch identische Kritfolgen: andere Angriffsanzahlen verbrauchen andere Zufallszahlen. B2 muss die verwendeten Zufallsquellen und Streams dokumentieren.
- Vor dem ersten Spawn Tower setzen, Bonuszustände leeren und Auren regulär aktualisieren. Identische Anfangs-Cooldowns und Einfügereihenfolge verwenden; bei knappem Ergebnis zusätzlich Reihenfolge umkehren.
- Reine Kampffälle: ohne Roguelike, Items, dauerhaften Profilbonus, laufende Aufwertungen und Kampfprogression. Der Adapter muss das Einfrieren von Level-/Kill-Boni tatsächlich gewährleisten und protokollieren.
- Wirtschaftsfälle: Fortschritt ausdrücklich eingeschaltet; gleicher Ausgangsstand. Unterschiedliche spätere Entwicklung ist das gewünschte Ergebnis.
- Ende erst nach letztem Kill oder Durchbruch. Zeitlimit und technischer Abbruch sind eigene Ergebnisarten und keine normalen Niederlagen.

### Kontrollmessungen ohne globale Datenänderung

Für Kontrollen nur eine tiefe Kopie der effektiven Werte der bezeichneten Instanz verändern. `Database.towers`, Modus-Basiswerte und die Originaldateien bleiben unverändert. Native Fähigkeiten, Items und Effect-Scripts dürfen keine scheinbar entfernte Wirkung erneut hinzufügen.

Der Katalog bezeichnet entfernte Fähigkeitstypen, keine bereits existierende Runner-API. Ein zukünftiger Adapter muss diese Kontrollfunktion implementieren. Falls ein Effekt mehrere Wirkungen koppelt, ist eine vollständige Entfernung keine isolierte Messung eines Einzelanteils. Dann die Kontrollfrage enger benennen oder den Fall als nicht unterstützt ausweisen.

## Szenarien

### S01 Slow gegen zusätzlichen Schaden

**Bedingte Auswahl:** `aquamarine:2 + aquamarine:2` gegen `aquamarine:2 + sapphire:2`. Ein gemeinsamer erster Gem, danach ein festes Angebot mit Aquamarin und Saphir auf derselben Qualitätsstufe. Es wird nicht behauptet, beide Sorten seien in beliebigen echten Partien gleich verfügbar.

Gerade und Ecke; lockere und dichte Bodenwelle. Die Plätze von Schadentower und Unterstützer einmal tauschen. Zusätzlich derselbe Saphir-Build ohne `slow`, während sein eigener Angriff erhalten bleibt.

Messen: Durchbrüche, HP beim tatsächlichen Austritt, Schaden des Aquamarins, Zahl seiner Angriffe und Zeit lebender Gegner in seiner Reichweite. Hypothese: Slow kann zusätzliche Angriffsgelegenheiten schaffen. Er muss den zweiten Aquamarin nicht in jedem Fall schlagen.

### S01b Slow mit Splash oder Multishot

Die ergänzende Frage S01b steht im Katalog vor S02: Slow mit Rubin-Splash beziehungsweise Topas-Multishot, jeweils mit eigenem Schadentower als gleicher zweiter Wahl und einer isolierten Slow-Kontrolle. Die Stufe-3-Messung trennt dabei tatsächliche Mehrfachtreffer, Zielzeit und Abstände; mehr nominelle Gegnerzeit allein ist kein Nutzennachweis.

### S02 Tempoaura und Zahl der Empfänger

**Bedingte Auswahl:** Ein beziehungsweise drei Aquamarine plus ein weiterer Aquamarin gegen dieselben Empfänger plus `opal:2`. Der Opal sitzt im Unterstützerplatz; alle Empfänger liegen innerhalb seiner Aura. Kontrolle mit deaktivierter `speed_aura` bei unverändertem Opal-Angriff.

Gerade, lockere Bodenwelle und zähes Einzelziel. Wirkung für einen und drei Empfänger getrennt zeigen. Zusätzlich denselben Build mit Opal außerhalb der Aura-Reichweite prüfen.

Mechanische Erwartung: Opal 2 liefert aktuell +20 Prozent Tempo an andere Tower, nicht an sich selbst. Kontinuierliche Rate und diskrete Trefferzahl sind verschieden; auf einer endlichen Welle sind nicht exakt 20 Prozent mehr effektiver Schaden zu verlangen.

### S03 Schadensaura gegen behaltene Zutaten

**Gemeinsames Inventar:** Zwei `aquamarine:4` plus `opal:4`, `diamond:3`, `aquamarine:2` gegen dieselben beiden Empfänger plus `black_opal:0`. Die drei Zutatenplätze bleiben in beiden Fällen als Blocker erhalten; der Schwarze Opal belegt einen davon. Rezept gemäß `data/towers/black_opal.json` prüfen.

Gerade und Ecke; Einzelziel und dichte Welle. Kontrolle des fertigen Builds ohne `damage_aura`.

Wichtig: Die Zutatenvariante besitzt selbst eine Tempoaura durch Opal 4. Das ist ein echter aufgegebener Nutzen und darf nicht entfernt werden, um das Rezept besser aussehen zu lassen. Die Kontrollmessung isoliert dagegen ausschließlich die Schadensaura des fertigen Builds.

### S04 Rüstungssenkung und tatsächlicher Empfängerschaden

**Gemeinsames Inventar:** Zwei `diamond:4` plus `amethyst:4`, `amethyst:3`, `diamond:1` gegen dieselben zwei Diamanten plus `gold:0`. Gold 0 senkt aktuell Rüstung um 5 für 5 Sekunden. Kontrolle ohne `armor_reduce`, Krit und Eigenschaden unverändert.

Gerade; numerische Rüstung 0 und 12 bei gleicher Rüstungsart. Zweiter Kontrollpunkt: Rüstung 2, sodass die Senkung unter null führt. Nicht erwarten, dass Rüstungssenkung bei null Rüstung nutzlos ist: Negative Rüstung erhöht im aktuellen Code den Schaden.

Schaden der beiden gemeinsamen Diamanten getrennt vom Gold-Tower ausweisen. Die beiden Amethyste können in der Bodenvariante nicht angreifen; das ist Teil dieses bedingten Inventarvergleichs und keine generelle Abwertung der Zutaten.

### S05 Doppelte Auren und räumliche Abdeckung

**Kontrollmessung:** Drei `aquamarine:2`, ein `opal:2` und ein `opal:1`. Beide Opale reichen an dieselben Empfänger. Varianten: beide Auren, nur die stärkere, nur die schwächere, keine Aura.

Prüfen: Empfängerbonus ist das Maximum (+20 beziehungsweise +15 Prozent), niemals +35 Prozent. Der stärkste Opal verstärkt sich nicht selbst; die Opale können einander verstärken. Deshalb muss die ganze Aufstellung bei Entfernung der schwächeren Aura nicht identischen Gesamtschaden behalten.

Zusätzlich einen Empfänger nur in Reichweite des schwächeren Opals stellen. Damit wird geprüft, ob ein zweiter Aura-Tower durch Abdeckung nützlich sein kann, obwohl gleiche Auren nicht addiert werden.

### S06 Tempo und Schadensaura gemeinsam

**Kontrollmessung:** Zwei `aquamarine:4`, `opal:2`, `black_opal:0`. Vier Zustände desselben Builds: keine Aura, nur Tempo, nur Schaden, beide. Alle eigenen Angriffe bleiben erhalten.

An einem separaten, zähen Messziel ohne Kills die Empfängerwerte prüfen: +20 Prozent Tempo und +30 Prozent Schaden ergeben bei unverändertem Grundangriff eine kontinuierliche Rate von 1,2 × 1,3 = 1,56. Das ist eine Erwartung an die Empfängerwerte, keine Forderung nach exakt +56 Prozent effektivem Team-Schaden.

In der echten endlichen Welle zusätzlich Wechselwirkung auswerten: `D_beide - D_tempo - D_schaden + D_ohne`. Dieses Ergebnis ist abhängig von Geometrie, Sättigung, Zielwahl und Eigenschaden; es wird nicht als universeller Synergiefaktor verwendet.

### S07 Giftlaufzeit und Slow

**Kontrollmessung:** `emerald:2 + aquamarine:2`. Varianten: vollständig, nur Gift entfernt, nur Slow entfernt, beide entfernt. Andere Angriffe und Werte unverändert.

Gerade und Rückweg; identische Gegnerwelle. Tatsächlichen Giftschaden getrennt von Direktschaden ausweisen. Nach Verlassen der Tower-Reichweite bis zum Austritt beziehungsweise Tod weiter simulieren. Letzter Gift-Tick, Restdauer und wiederholte Anwendung werden erfasst.

Keine Summe nomineller Gift-DPS über alle Treffer bilden: `Enemy.apply_poison` verwendet aktuell den stärksten laufenden Giftwert und die längste Dauer, nicht unbegrenzt additive Stapel.

### S08 Slow an der Mindestgeschwindigkeit

**Kontrollmessung:** Ein Aquamarin und ein Saphir wie S01. Gegner einmal mit Tempo 3,44 und einmal 1,72; `min_slowed_speed` bleibt 1,72. Varianten mit und ohne Slow.

Mechanische Erwartung: In der langsamen Kontrollgruppe darf Slow die Bewegung nicht unter 1,72 senken. Ein Slow-Symbol oder eine verlängerte Statusdauer ist noch kein Beleg für zusätzliche Verweildauer. Im schnellen Fall muss der tatsächliche Bewegungsverlauf zur konfigurierten Senkung und zum Mindesttempo passen.

### S09 Luftabwehr und gleiche Ausgangsbedingungen

**Bedingte Auswahl:** Zwei `amethyst:2` gegen `amethyst:2 + opal:2`, danach `amethyst:2 + sapphire:2` als getrennte Auswahlfrage. Gemeinsame erste Wahl Amethyst, passende zweite Angebote im Katalog festlegen.

Flugwelle auf expliziter gerader Flugroute, danach eine Bodenwelle als Zielbarkeitskontrolle. Opal und Saphir dürfen selbst beide Zielarten treffen. Der Amethyst darf in der Bodenwelle keinen Schaden verursachen.

Dieser Fall prüft Unterstützung vorhandener Luftabwehr. Eine fehlende eigene Luftwaffe wird nicht durch eine Tempoaura erfunden. Ergebnisse nicht mit Bodenlabyrinth-Messungen vermischen.

### S10 Kopfgeld über mehrere Wellen

**Kontrollmessung in eeveTD:** `eeve_gold_mine:0 + eeve_orb_of_life:0 + eeve_stone_of_wisdom:0`, einmal vollständig und einmal nur ohne `bounty_aura` der Goldmine. Zunächst fünf identische, im Katalog definierte Wellen ohne Ausgaben; danach eine zweite Reihe mit derselben deterministischen Einkaufspolitik in beiden Varianten.

Der echte Ausgangsstand muss Barrikaden, gesamte Upgrade-Kette, Gold, Holz, Food und Elementvoraussetzungen enthalten. `eeve.cost` ist kein pauschaler Gesamtpreis der fertigen Einheit. Deshalb wird hier derselbe Build kontrolliert und kein vermeintlich gleich teurer Ersatz erfunden.

Erfassen: Empfänger des letzten Treffers, tatsächliche Kopfgeldzahlung und Rundung, zusätzliches Gold, Ausgaben, erste abweichende Kaufentscheidung und spätere Durchbrüche. Ohne Ausgaben darf mehr Gold nicht als bereits gewonnener Kampfschaden ausgewiesen werden.

### S11 Erfahrungsaura und spätere Wirkung

**Kontrollmessung:** Derselbe eeve-Build wie S10, einmal mit und einmal ohne `xp_aura` des Steins der Weisheit; übrige Auren aktiv. Fünf feste Wellen, keine Käufe, echte Kampfprogression.

Erfassen: XP und Level pro Tower nach jeder Welle, Anteil der Kills, Zeitpunkt eines Levelwechsels und daraus resultierender Schaden. Kopfgeld- und XP-Auren wirken im aktuellen gemeinsamen Code auch auf ihren eigenen Tower; keine fremde Selbstbuff-Regel aus Tempo-/Schadensauren übernehmen.

Wenn fünf Wellen keine Levelgrenze überschreiten, ist das Ergebnis gültig, aber für spätere Kampfwirkung unergiebig. Den XP-Ausgangsstand für eine zweite, vorab dokumentierte Schwellenmessung festlegen; nicht nachträglich nur eine vorteilhafte Variante verlängern.

### S12 Reichweitengrenzen und Verlust der Auraquelle

**Kontrollmessung:** S02-Build. Quelle einmal bei `radius - 0,01`, einmal exakt auf dem Radius und einmal bei `radius + 0,01` relativ zu einem festen Empfänger. Dafür dürfen die Randfälle kontrollierte logische Positionen statt normaler Rasterplätze verwenden; sie sind keine spielbaren Build-Vorschläge.

Im zweiten Teil die Auraquelle zu Simulationssekunde 4 ohne Verkaufserlös entfernen und den Zustand nach dem nächsten regulären Aura-Update prüfen. Danach nicht weiter so tun, als sei die Variante budgetgleich. Quelleinfluss, Eigenschaden bis zur Entfernung und spätere Bonuswerte getrennt zeigen.

Prüfen: Reichweitengrenze entsprechend aktuellem `distance > radius`, keine veralteten Bonuswerte nach Entfernung und kein ungültiger Quellverweis. Dieser Fall liefert vor allem mechanische Absicherung für die anderen Messungen.

## Messgrößen und Auswertung

### Gemeinsames Ergebnisformat

An B2 anbinden statt ein zweites Protokollsystem einzuführen. Zusätzlich benötigt B3:

- Katalogversion, Szenario, Layout, Gegnerprofil, Variante, Seed, Permutation und Code-/Datenfingerabdruck.
- Vollständiges Inventar beziehungsweise bedingtes Angebot, Tower-IDs und Stufen, Plätze, Gold, Holz, Food, Elementstände und Start-XP.
- Endeart, gespawnte und getötete Gegner, tatsächliche Durchbrüche, HP genau beim Austritt, Rest-HP lebender Gegner bei Zeitlimit separat.
- Effektiver Direktschaden und DoT je Quelle; nominellen Schaden und Overkill nur als getrennte Zusatzgrößen.
- Angriffszahl je Empfänger, lebende Zielsekunden in Reichweite, Slow-/Stun-Zeit und Aura-Abdeckung. Überlappende Kontrollzeiten zusätzlich als Vereinigung ausweisen.
- Pro Welle tatsächliches Gold, XP und Level; im Einkaufsfall Kaufprotokoll und ungenutztes Budget.

**Primäre Wertung:** weniger Durchbrüche, danach weniger gegnerische HP beim Austritt. Unterstützungsmechanismen über ihre Kontrollmessungen erklären. Endzeit ist keine alleinige Verbesserung: Ein Slow-Build kann absichtlich länger kämpfen.

**Sättigung:** Töten beide Varianten alles, kann effektiver Schaden identisch sein. Das ist keine Wirkungslosigkeit der Unterstützung. Angriffszahlen, Reserve und eine vorher festgelegte stärkere Profilstufe auswerten. Töten beide fast nichts, eine vorher festgelegte leichtere Stufe verwenden. Druckstufen werden immer für beide Varianten gleich geändert.

Bei Fällen ohne Heilung und Beschwörung gilt am regulären Ende: Summe effektiver Schäden plus Austritts-HP entspricht den insgesamt gespawnten HP innerhalb einer kleinen numerischen Toleranz. Gift darf nicht doppelt als Direktschaden und Dot gezählt werden. Bestehende `take_raw_damage`-Rückgaben begrenzen Schaden bereits auf verbleibende HP.

### Nutzen ohne doppelte Anrechnung

Für eine Aura: zusätzlichen Schaden der gemeinsamen Empfänger zwischen vollständigem und kontrolliertem Build messen. Eigenschaden der Quelle separat halten. Für Slow: zusätzliche Angriffsgelegenheiten und Bewegungszeit messen; deren Wirkung nicht zusätzlich zum bereits enthaltenen Empfängerschaden nochmals als verursachten Gesamtschaden addieren.

Bei mehreren Unterstützern zuerst nur die einzelnen Kontraste und S06 mit vier Zuständen berichten. Keine pauschale Aufteilung desselben Nutzens auf sämtliche beteiligten Quellen. Ein späteres Zurechnungsverfahren wäre ein eigenes Auswertungsthema.

## Abnahme und Laufumfang

### Statische Prüfung dieses Entwurfs

Tower-IDs, Stufen und bezeichnete Fähigkeiten gegen die Daten prüfen. Rezeptinventare für Schwarzen Opal und Gold mit den Rezeptdaten vergleichen. Pfade, Brettgrenzen, freie Towerflächen und eindeutige Szenario-IDs kontrollieren. Diese Prüfung ersetzt keine laufende Simulation.

### Spätere erste Implementierung

1. S01, S02, S05 und S08 mit einem Layout und acht Seeds umsetzen; zunächst Werte und Bewegung sowie gültige Ergebnisse prüfen.
2. S03, S04 und S06 für Rezeptkosten und kombinierte Unterstützung ergänzen.
3. S07, S09 und S12 für DoT, Luft und Randbedingungen ergänzen.
4. S10/S11 erst mit geprüftem eeve-Ausgangsstand und wirtschaftlicher Messung ausführen.

Mechanische Regeln sind harte Prüfungen. Die Frage, ob ein Unterstützer eine zusätzliche Schadenseinheit ersetzen sollte, bleibt zunächst eine gemessene Designfrage. Erst mit Referenzwerten und festgelegten Zielen Balance-Grenzen setzen. Kein Vollkartesisches Produkt aus allen Layouts, Gegnern und Builds bei jeder Änderung starten.

## Anknüpfungspunkte im bestehenden Code

| Datei | Relevanter Zusammenhang |
|---|---|
| `scripts/map/board_3d.gd` | Zellgröße und echte Towerflächen. |
| `scripts/game/game.gd`, `_update_auras` | Maximum gleicher Auren, Reichweiten, Selbstwirkung je Auratyp. |
| `scripts/game/tower.gd`, `cooldown`, `_roll_damage`, `_hit` | Angriffstempo, Direktschaden, Krit und Unterstützungs-Auslösung. |
| `scripts/game/enemy.gd` | Mindesttempo, stärkste Giftwirkung, Rüstungssenkung und effektiver Schaden. |
| `data/towers/` | Unveränderte Towerwerte, Rezepte und eeve-Voraussetzungen. |
| `tests/lib/tower_probe.gd` | Vorhandene Funktionserfassung als Referenz; Chancen für Balance nicht erzwingen. |
| `tests/late_balance_test.gd` | Vorhandene Einzel-Tower-Messung, später gezielt ergänzen statt duplizieren. |
| Claudes `tools/testlauf/protokoll.py` und `vergleich.py` | B2-Ergebnisqualität und Vorher-/Nachher-Auswertung; erst nach seiner Übergabe integrieren. |

## Übergabe an Claude

**Was:** Zwölf ursprüngliche B3-Szenarien, zusätzlich S01b für Slow mit Splash/Multishot und ein strukturierter Katalog mit echten Tower-IDs, Gegnerprofilen und Aufstellungen.

**Warum:** Unterstützer nach ihrem Beitrag im vollständigen Build bewerten und faire Auswahlvergleiche von künstlichen Kontrollmessungen unterscheiden.

**Geprüft:** Datenreferenzen und Geometrie des Entwurfs statisch; anschließend S01/S02/S05/S08 auf der Geraden mit acht Seeds: 136 Läufe ohne technische Fehler oder Zeitlimits. Vier S08-Fälle erneut gespielt und über B2 verglichen: alle Simulationsfelder identisch. Messdaten, Grenzen und nächste Aufgaben stehen in [B1–B3-Übergabe](b1-b3-uebergabe.md).

**Stufe 2:** S01/S08 mit Platztausch/Ecke sowie S03/S04/S06 gemessen: 552 fehlerfreie Läufe und 69/69 identische Wiederholungen. Befunde, Herkunft, Grenzen und weitere Aufgaben: [Übergabe Stufe 2](b3-stufe2-uebergabe.md).

**Offen:** Kalibrierung der Profile, weitere Empfängerzahlen und räumliche Kontrollen, S07/S09/S12 und der geprüfte eeve-Ausgangsstand für S10/S11. Kein Eingriff in PR 148 und keine automatische Änderung von Balancewerten.

**Stufe 3:** S01/S01b/S03 mit Spiral-Maze, Gerade und Ecke. Messgrößen, Matrix, Befunde und Prüfungen: [Übergabe Stufe 3](b3-stufe3-uebergabe.md).
