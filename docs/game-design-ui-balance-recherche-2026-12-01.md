# Vorschläge für Game Design UI und Balancing

Stand: 1. Dezember 2026. Autor: Codex. Übergabe an Claude auf Wunsch von Lukas.

Fortschreibung vom 2. Dezember: B1/B2-Nachmessung und der erste ausführbare B3-Pilot sind separat in [B1–B3-Übergabe](balance/b1-b3-uebergabe.md) dokumentiert. Die Bestandsaufnahme und Quellenbewertung unten beziehen sich weiterhin auf die hier bezeichneten ursprünglichen Stände. Das Recherche-Dokument wurde aus Codex-Commit `205f7a5` in diesen Übergabebranch aufgenommen, ohne dessen Effekte-Branch zu übernehmen.

TD Hub besitzt bereits viele der recherchierten Funktionen. Der größte zusätzliche Nutzen liegt in einem spielbaren Einstieg, nachvollziehbaren Entscheidungen und Balance-Messungen, die vollständige Builds einschließlich Unterstützung bewerten. Dieses Dokument bündelt sämtliche Vorschläge aus der Recherche und ordnet sie nach vorhandenem Stand, sinnvoller Erweiterung und überprüfbarem Ergebnis.

**Aktueller Versionshinweis:** Der ursprüngliche Vergleich bleibt historisch. Die korrigierte gemeinsame Basis, ihre Commit-IDs und aktuelle Bilder aller Modi stehen unten unter „Vollständiger Versionsabgleich“. Der anschließende Kartentest dokumentiert die behobenen Bollwerk-Übergänge.

## Geltungsbereich und geprüfte Stände

Abgrenzung nach Lukas' Rückmeldung: Größere Geschosse und sichtbare Bodentreffer sind bereits fertig und keine offenen Umsetzungsvorschläge. PR 148 bleibt außerhalb dieser Arbeit; die Hinweise zur Effektlesbarkeit unten sind weiterführende Prüfungen.

- `TDHub`: Code- und Dokumentationsprüfung auf Basis von `codex/art-pass-a2`, Ausgangscommit `11bfb05`. Der Dokumentationsbranch baut darauf auf.
- `TDHub-testlauf2`: separater lokaler Stand mit erweiterten Testlauf-Werkzeugen. Seine Funktionen sind nicht automatisch im Ordner `TDHub` vorhanden. Vor Übernahme Herkunft, Aktualität und Verträglichkeit mit dem Zielbranch prüfen.
- `TDHub-leistung`: zusätzlich nach vorhandenen Balance-Werkzeugen durchsucht.
- `../testlauf-matrix/`: historische Ergebnisse vom 25. November 2026, keine aktuelle Balance-Freigabe.

Die Lücken beziehen sich auf die untersuchten Dateien. Vor Implementierung auf dem dann aktuellen Arbeitsstand erneut prüfen. Es wurden Quellen, Code und vorhandene Ergebnisdateien ausgewertet; keine neuen Spielsimulationen oder vollständigen UI-Prüfungen durchgeführt. Die Umsetzungsvorschläge sind Ableitungen aus dem Quellenvergleich, keine bereits bestätigten Verbesserungen des Spielgefühls.

## Vorhandene Funktionen und korrigierte Annahmen

| Funktion | Nachgewiesener Stand | Konsequenz für die Planung |
|---|---|---|
| Wellenvorschau | `scripts/game/hud.gd`, `set_waves`: Typ, Details, Zustände und Warnungen. | Vorhandene Vorschau erweitern, kein neues Parallelsystem. |
| Luftabwehrwarnung | `scripts/game/game.gd`, `wave_warning` und `air_warning`: fehlende Luftangriffe und geringe Flugwegabdeckung. | Weitere Bedrohungshinweise müssen zusätzlichen Informationswert liefern. |
| Upgrade-Vergleich | `hud.gd`, `_diff_tooltip`: alt → neu einschließlich Fähigkeitsänderungen; ausdrücklich Grundwerte ohne Aura- und Kill-Bonus. | Früherer Vorschlag eines erstmaligen Upgrade-Vergleichs ist überholt. |
| Rezeptbuch | `scripts/ui/recipe_book.gd`: Suche, Filter und Pins; `hud.gd`, `_refresh_used_in`: Verwendungen ausgewählter Zutaten. | Umgekehrte Rezeptsuche ist bereits vorhanden. |
| Rückgängig | F1-Hilfe nennt Strg+Z für den zuletzt gesetzten Gem. | Kein allgemeines Undo als neue Lücke behaupten; andere Aktionen separat bewerten. |
| Run-History | `scripts/ui/run_history_panel.gd` und Spielzusammenfassungen, darunter Auswertung nach Wellentyp. | Ursachen und Verlauf ergänzen, nicht die History neu bauen. |
| Bollwerk-Gegnerkunde | `scripts/heroes/hd_hud.gd`, `show_bestiary`: Fraktionen, Rollen, Konterhinweise und Fähigkeitsnamen. | Verlinkte Detailansicht und aktuelle Werte sind mögliche Ergänzungen. |
| Bollwerk-Fähigkeiten | Rangtabellen, Mana, Cooldown und Aufwertungsanzeige; dokumentiert in `docs/claude/heroes.md`. | Bestehende Tooltip- und UI-Bausteine weiterverwenden. |
| Kampf-Telegraphen | Vorhandene Warnformen und Treffergeometrien, sichere Zwischenräume; siehe `docs/claude/heroes.md`. | Lesbarkeit bei überlagerten Effekten überprüfen. |
| Maul-Sandbox | `scripts/maul/maul_setup.gd` und `maul_game.gd`: freigeschaltete Inhalte, Durchbrüche ohne Lebensverlust, keine neuen XP. | Übungsangebote unterscheiden: vorhandene Sandbox versus gezielter Build-Vergleich. |
| Anzeige und Bedienung | UI-Skalierung, HUD-Breite, Grafikstufen, Tempo und verschiedene Modus-Themes. | Zugänglichkeit anhand konkreter Situationen prüfen; keine pauschale Neugestaltung. |

## Game Design und Lernen

### G1 Spielbare Einführung je Modus

**Priorität hoch.** Eine zusammenhängende Folge spielbarer Lernaufgaben mit Erfolgsbedingungen wurde nicht gefunden. Hilfe, Tooltips und Sandbox erfüllen andere Aufgaben.

Als erste kleine Umsetzung eine ungefähr fünfminütige GemTD-Lernkarte erstellen: Gems setzen, einen behalten, kombinieren und ein erstes Rezept verfolgen. Jeden Schritt erst einführen, wenn er gebraucht wird; Versuchsmöglichkeiten ohne vollständigen Neustart anbieten. Erfahrene Spieler müssen die Einführung überspringen und später wiederholen können.

Danach kurze Aufgaben für Slow plus Schaden, Luftabwehr und sinnvollen Labyrinthbau ergänzen. Für Bollwerk eine Fähigkeit, Ausweichen, Unterbrechen und den Einkauf nacheinander vermitteln. Nicht alle Systeme gleichzeitig erklären.

**Prüfbares Ergebnis:** Neue Spieler lösen die nächste vergleichbare Aufgabe ohne Hilfestellung. Automatische Tests prüfen Zustandswechsel und Erfolgsbedingungen; die Verständlichkeit benötigt Beobachtung neuer Spieler. Quellen: Q1, Q3, Q10.

### G2 Rollen und sinnvolle Alternativen belegen

**Priorität hoch, abhängig von B3.** Für Tower, Items und Helden festhalten, in welcher Situation sie besonders nützlich sind und welche Schwäche den Vorteil ausgleicht. Gegenbeispiele und Vergleichs-Builds gehören dazu.

Vorhandene Rollenbeschreibungen und Mechaniken verwenden. Für jede wichtige Alternative mindestens ein passendes Szenario definieren: Einzelziel, dichte Gruppe, Luft, langer Weg, Unterstützung oder Wirtschaft. Eine niedrige Auswahlrate allein rechtfertigt keinen Buff. Unterstützer dürfen in einer reinen Schadensliste schwach aussehen und trotzdem wertvoll sein.

**Prüfbares Ergebnis:** Die gewählten Referenzszenarien zeigen unterschiedliche Stärken; eine Alternative ist nicht bei gleichem Aufwand überall schlechter. Quellen: Q2, Q3, Q4, Q5.

### G3 Gezieltes Übungsfeld für Builds

**Priorität mittel.** Maul-Sandbox und vorhandene Debug-Werkzeuge als Ausgangspunkt nutzen. Eine spielerfreundliche Oberfläche für ausgewählte Gegner, feste Budgets und wiederholbare Wellen wäre eine Ergänzung.

Vergleichbare Builds gegen dieselbe Gegnergruppe ausprobieren, auf Ausgangszustand zurücksetzen und Schaden, Durchbrüche sowie Kontrollwirkung anzeigen. Für GemTD Zutaten und Aufbaufortschritt berücksichtigen. Lernhilfe und Entwicklerwerkzeuge sollen dieselbe Simulation verwenden.

**Prüfbares Ergebnis:** Zwei Varianten lassen sich unter identischen Bedingungen wiederholen; Übungsergebnisse verändern keine normalen Rekorde oder Fortschrittsbelohnungen. Quellen: Q1, Q4, Q12.

### G4 Optionale Hilfe und zusätzliche Herausforderungen

**Priorität später, nach Festlegung der Schwierigkeitsziele.** Hades zeigt eine mögliche Trennung von regulärer Schwierigkeit, optionaler Unterstützung und zusätzlichen Herausforderungen. Ein entsprechendes Angebot könnte frustrierte Spieler unterstützen und erfahrenen Spielern gezielte Modifikatoren geben.

Vorher vorhandene Schwierigkeiten, Aufstiege, Roguelike-Boni und Sandbox-Angebote abgleichen. Eine Unterstützung wäre ausdrücklich wählbar und sichtbar; nicht aus Bot-Niederlagen automatisch eine versteckte Erleichterung ableiten. Regeln für Koop und Wertungen klar festlegen.

**Prüfbares Ergebnis:** Spieler verstehen die Wirkung der Wahl und können sie von regulären Herausforderungen unterscheiden. Quelle: Q13.

## UI und Informationsvermittlung

### U1 Aktuelle Wirkung und Upgrade-Folgen erklären

**Priorität hoch.** Den bestehenden Grundwertevergleich um eine optionale Aufschlüsselung ergänzen: Grundwert, Tempo, Aura, Kill-Bonus, weitere Modifikatoren und resultierender Wert. Grundwerte und aktuelle Wirkung klar benennen.

Gegnerabhängige Angaben brauchen ein explizites Bezugsziel mit Rüstung, Widerständen und Luft-/Bodenstatus. Bei Fläche, Sprüngen und Procs keine scheinbar exakte universelle DPS-Zahl erfinden. Schadensintervalle, tatsächliche Auslösechance und Messsituation sichtbar machen. Fachbegriffe wie Unterbrechung oder Durchdringung direkt erklären.

**Prüfbares Ergebnis:** Angezeigte Werte stimmen mit der Simulation für ein definiertes Ziel überein; das Hinzufügen oder Entfernen eines Bonus aktualisiert die Anzeige. Quellen: Q2, Q5, Q8.

### U2 Verknüpftes Nachschlagewerk

**Priorität mittel.** Rezeptbuch und Gegnerkunde verbinden und um Statuswirkungen, Items, Voraussetzungen und weiterführende Verwendungen ergänzen. Direkt vom ausgewählten Spielobjekt zum passenden Eintrag springen; Suche und Zurück-/Vorwärts-Navigation anbieten.

Aus vorhandenen Daten erzeugen, damit Regelbeschreibungen nicht an mehreren Stellen auseinanderlaufen. Für Bollwerk kann ein Gegner-Eintrag Fähigkeiten, Telegraphen, Konter und ausgewählte Werte erklären. Aktuelle instanzabhängige Werte von allgemeinen Katalogwerten unterscheiden.

**Prüfbares Ergebnis:** Von einer Zutat zum Rezept und wieder zurück navigieren, ohne die vorherige Auswahl zu verlieren; Verweise bleiben bei Datenänderungen gültig. Quellen: Q7, Q9.

### U3 Welleninformationen gezielt vertiefen

**Priorität mittel.** Die bestehende Vorschau und Luftwarnung um relevante Fähigkeiten, Widerstände, Eintrittsstellen und erklärbare Gegenmaßnahmen ergänzen, soweit diese noch nicht im jeweiligen Modus angezeigt werden.

Zunächst tatsächliche Informationen über kommende Gegner zeigen. Warnungen über den eigenen Build nur aus verlässlichen Daten ableiten. Keine garantierte Niederlage oder optimale Kaufempfehlung aus einer groben DPS-Schätzung behaupten. Zufällige Gem-Angebote als Teil der Modusidentität erhalten.

**Prüfbares Ergebnis:** Die Vorschau entspricht der erzeugten Welle; konkrete Warnungen sind begründet und verschwinden, wenn ihre Ursache behoben ist. Quellen: Q2, Q6.

### U4 Kampfzeichen unter Last lesbar halten

**Priorität hoch für Bollwerk.** Vorhandene Telegraphen und Elementeffekte unter vielen Gegnern, mehreren Helden und überlappenden Effekten vergleichen. Bosswarnungen, unterbrechbare Angriffe, Heilflächen und sichere Bereiche sollen erkennbar bleiben.

Eine feste Hierarchie für Wichtigkeit sowie Formen, Bewegung und Klang festlegen. Elementzugehörigkeit zusätzlich zur Farbe vermitteln. Im Zweifel unwichtige dekorative Effekte reduzieren. Bestehende Arbeiten aus `docs/art-pass.md` und `docs/art-a2-ergebnis.md` berücksichtigen; keine bereits erledigten Art-Pass-Aufgaben neu anlegen.

**Prüfbares Ergebnis:** Warnbereich und tatsächliche Treffergeometrie stimmen überein; wichtige Signale bleiben in definierten Kampfszenen erkennbar. Funktionsprüfung, GPU-Aufnahmen und Spielbeobachtung erfüllen verschiedene Zwecke. Quellen: Q14, Q15.

### U5 Lesbarkeit und redundante Kennzeichnung

**Priorität mittel.** Mana- und Cooldown-Zahlen, deaktivierte Knöpfe, kleine Tooltip-Texte und Schrift auf Leder, Metall oder transparenten Flächen prüfen. Mehrere Auflösungen und UI-Größen berücksichtigen.

Rezeptzustände und andere wichtige Informationen mit Symbol oder Text zusätzlich zur Farbe vermitteln. Vorhandene Kennzeichnungen zuerst prüfen. Fokus, Fehlzustand, Auswahl und Hauptaktion müssen unterscheidbar bleiben. Modus-Themes und den vorhandenen UI-Baukasten erhalten. Eingabe- und Konfigurationslücken anhand konkreter Bedienwege feststellen, nicht pauschal behaupten.

**Prüfbares Ergebnis:** Wesentliche Zustände sind ohne Farberkennung verständlich; Text und Interaktionen bleiben bei unterstützten Skalierungen nutzbar. Quellen: Q11, Q12.

### U6 Run-Auswertung als Hilfe für den nächsten Versuch

**Priorität mittel.** Die vorhandene History um nachvollziehbare Verläufe und Ursachen ergänzen: größte Verluste, durchgebrochene Gegner, aktive Verteidigung, verfügbare Ressourcen und Änderungen vor einer kritischen Welle.

Schaden, Unterstützung und Kontrollwirkung getrennt ausweisen. Automatische Verbesserungstipps erst hinzufügen, wenn die Daten die Aussage tragen. Zunächst belegte Beobachtungen zeigen, beispielsweise fehlende Luftangriffe bei einer Flugwelle.

**Prüfbares Ergebnis:** Ein auffälliger Verlust lässt sich einer Welle und dem damaligen Zustand zuordnen. Quellen: Q2, Q16; gemeinsame Datengrundlage mit B2 und B3.

### U7 Kontextbezogene Hilfe und Beobachtung ohne Kamerasprung

**Priorität mittel bis später.** Kurze Hilfen nach relevanten Ereignissen freischalten, Lernfortschritt speichern und Erklärungen erneut zugänglich machen. Beispiele: erstes verfügbares Rezept, erste Luftwelle oder erster unterbrechbarer Angriff.

Für große Karten und Koop prüfen, ob bestehende Minimap und Warnungen genügen. Falls konkrete Orientierungsprobleme bleiben, angepinnte Orte, kurze Vorschauen oder direkte Sprungziele ergänzen. Nicht jede Kartenbewegung durch ein weiteres Fenster ersetzen.

**Prüfbares Ergebnis:** Hilfe erscheint im passenden Kontext, ist abschaltbar und wiederauffindbar; Ortsinformationen erhalten den Bezug zur aktuellen Aufgabe. Quellen: Q9, Q10.

## Balancing Test Suite

### Vorhandene Prüfungen und ihre Aussagekraft

| Werkzeug | Nachweis | Grenze |
|---|---|---|
| `tests/lib/tower_probe.gd`, `tests/towers_*_test.gd` | Tower und Fähigkeiten wirken; Auren erreichen einen Helfer. | Festgehaltene Gegner und teilweise auf 100 Prozent gesetzte Chancen prüfen Funktion, nicht reale Balance. |
| `tests/balance_test.gd` | Einzel-Gems an Ecke und Gerade, standardmäßig Welle 1, zehn Wiederholungen; Towerstufe und Welle als Parameter. | Messausgabe ohne automatische Balance-Grenzwerte. |
| `tests/late_balance_test.gd` | Einzel-Tower gegen späte normale Wellen sowie synthetische Masse-/Boss-Szenarien, optional mehrere Fallenüberquerungen. | Unterstützungsnutzen von Tempo-/Schadensauren und Slow wird nicht als Teamnutzen erfasst; feste Platzierung. |
| `tools/balance_bericht.py` | Endstufenvergleich gegen Boden, Masse, Boss und Luft; Git-Vergleich möglich. | Schadensrangfolge; Utility wird benannt, aber nicht als zusätzlicher Teamnutzen gemessen. |
| `TDHub/tools/testlauf/` | Ganze Botpartien für fünf TD-Modi, Seeds und vier Bot-Stufen. | Eingeschränkte Strategien und überwiegend feste Standard-Schwierigkeiten. |
| `TDHub-testlauf2/tools/testlauf/` | Sieben Modi einschließlich Bollwerk und Survivors; Schwierigkeiten, Aufstiege, Skill, Checkpoints, Knappheit, Ressourcenverlauf. | Nicht durchgängig dieselben Messgrößen; Bollwerk und Survivors sind von der gemeinsamen Wellenmessung ausgenommen. |
| `TDHub-testlauf2/tools/testlauf/druck.gd` und `druck_auswerten.py` | Gegnerdruck über echte Spawn-Funktionen; Schwierigkeitsleiter mit Fehler-Exit; Ausreißer gleicher Wellenart. | Bewertet primär die Gegnerseite. Maul wird bei der Druckkurve mit neutralem Jahresergebnis gerechnet. |
| Bollwerk-Funktionstests | Rezepte, Itemeffekte, Kampfmechaniken, Gegnerfähigkeiten, Koop-Zustände. | Vollständige Funktionsabdeckung belegt keine Langzeitbalance über 40 Wellen. |

### Historische Ergebnisse richtig einordnen

`../testlauf-matrix/matrix.jsonl` enthält 160 Läufe vom 25. November 2026: je 32 für GemTD, eeveTD, Shopping Maul, Randgruppen und YouTD, mit Seeds 1 und 2. Kein Lauf gewinnt. Die höchsten erreichten Wellen sind 23, 9, 17, 5 und 52 in dieser Reihenfolge.

Diese Ergebnisse begründen einen Bedarf an besserer Endspielabdeckung und Bot-Kalibrierung. Sie beweisen nicht, dass die aktuelle Spielversion zu schwer ist. Die Berichte sind historisch, pro Kombination liegen nur wenige Seeds vor und Bots beherrschen nicht zwingend erfolgreiche menschliche Strategien.

### B1 Vorhandene Werkzeuge konsolidieren

**Priorität zuerst.** Die Erweiterungen aus `TDHub-testlauf2` mit dem Zielbranch vergleichen und passende Teile in den bestehenden Ablauf übernehmen. Herkunft und Verträglichkeit prüfen. Schwierigkeit, Aufstieg, Skill, Checkpoints und Druckkurven nicht erneut entwickeln.

**Fertig, wenn:** Ein dokumentierter Einstieg die vorhandenen Szenarien startet, die Parameter reproduzierbar setzt und die Ergebnisse konsistent auswertet. Keine parallelen Testlauf-Sammlungen aufbauen.

### B2 Reproduzierbare Vergleichsläufe und Ergebnisqualität

**Priorität hoch.** Gemeinsame Szenarien und Seed-Listen für Vorher-/Nachher-Vergleiche festlegen. Zufallsquellen erfassen und Wiederholbarkeit prüfen; die beiden Einzel-Tower-Balance-Szenen besitzen derzeit keinen expliziten Seed-Parameter.

Ergebnisse um Code-Revision beziehungsweise Datenfingerabdruck, Bot-Version, Modus, Karte, Schwierigkeit, Aufstieg, Seed, Tempo, Tickrate und relevante Fortschrittswerte ergänzen. Sieg, reguläre Niederlage, Zeitlimit und technischen Abbruch trennen. Fehlende, doppelte oder unvollständige Messreihen dürfen nicht still als normale Niederlagen behandelt werden.

Auswertungen sollen Änderungen pro identischem Szenario und Seed zeigen. Verteilungen und Unsicherheit neben Mittelwerten ausgeben; zusätzliche Seeds bei instabilen Befunden gezielt nachladen. Eine Bot-Stufe ist keine empirisch bestätigte menschliche Spielstärke.

**Fertig, wenn:** Dieselbe Ausgangskonfiguration ist wiederholbar; zwei Entwicklungsstände lassen sich paarweise vergleichen und fehlerhafte Läufe bleiben erkennbar.

### B3 Unterstützung und Kombinationen messen

**Priorität hoch.** Gleichwertige vollständige Builds vergleichen: zwei Schadentower gegen Schaden plus Slow, Aura oder Rüstungsreduktion. Gegnerdichte, Wegform, Flugstrecke und Position kontrollieren. Für GemTD neben Gold auch Zutaten, Seltenheit und Aufbauzeit berücksichtigen.

Erfassen: Durchbrüche, verbleibende Gegnerleben, effektiver Schaden, Kontrollzeit, zusätzliche Angriffszeit, Heilung beziehungsweise Schutz und Ressourcen. Unterstützungsnutzen über die Differenz zum Vergleichs-Build bestimmen; dieselbe zusätzliche Leistung nicht mehreren Quellen vollständig zurechnen.

**Fertig, wenn:** Unterstützer lassen sich unter definierten Bedingungen quantitativ bewerten und ein echter Vorteil aus Zusammenspiel ist von einer bloßen Schadensverschiebung unterscheidbar. Quellen: Q3, Q4, Q5.

### B4 Endspiel und wirtschaftlich erreichbare Builds

**Priorität hoch.** Vorhandene Checkpoints für mittlere und späte Wellen verwenden. Mehrere plausible Build-Richtungen und erfolgreiche Referenzverläufe aufnehmen. Checkpoints müssen zum Datenstand passen; gespeicherte Werte aus alten Balance-Ständen können einen Vorher-/Nachher-Vergleich verfälschen.

Ganze Partien prüfen zusätzlich, ob ein Build rechtzeitig finanzierbar und zusammensetzbar ist. Frühe Zinsen, Einkauf, Rezepte und Wechselkosten einbeziehen. Ein durch Debug erzeugter Endstufen-Tower ersetzt keinen Nachweis seiner Erreichbarkeit.

**Fertig, wenn:** Jede relevante Spielphase ist abgedeckt, auch wenn ein allgemeiner Bot vorher scheitert; mindestens einige überprüfte vollständige Referenzverläufe verbinden Wirtschaft und Kampfstärke.

### B5 Bots und Strategien kalibrieren

**Priorität hoch.** Fähigkeiten der Bots je Modus dokumentieren und mit bekannten erfolgreichen Spielweisen vergleichen. Der grobe Stärke-Schätzer in `tools/testlauf/wert.gd` verwendet pauschale Aufschläge für Slow, Auren und andere Effekte. Eine vom Schätzer schlecht bewertete Fähigkeit kann dadurch im Botspiel unterrepräsentiert sein.

Mehrere Strategien statt nur derselben Entscheidungslogik mit unterschiedlicher Fehlerrate verwenden. Schwache Ergebnisse zunächst auf fehlende Spielmechaniken, ungeeignete Kaufentscheidungen und Platzierung prüfen. GemTD-Stufe 4 ist laut erweitertem Runner nicht durchgängig stärker als Stufe 3; die Stufennamen nicht als Qualitätsnachweis verwenden.

**Fertig, wenn:** Referenz-Bots erfüllen definierte Aufgaben, ihre Grenzen stehen im Bericht, und Balancing-Änderungen werden nicht allein durch Bot-Schwächen motiviert.

### B6 Bollwerk und Koop vollständig abdecken

**Priorität hoch für Bollwerk.** Alle 24 definierten Helden explizit mit denselben Seeds prüfen. Der Standard in `TDHub-testlauf2/tools/testlauf/bot_bollwerk.gd` rotiert nur zwischen Torvik, Unrat, Vesna und Zix; weitere Helden sind über `--held` gezielt anwählbar. Held und Seed als unabhängige Parameter behandeln.

Pro Held mehrere Ausrüstungsrichtungen, aktive Items, Meisterschaften, Szepter und relevante Fortschrittsstände einbeziehen. Bot-Kompetenz für das jeweilige Kit zunächst prüfen. Für Bollwerk und Survivors passende Messgrößen ergänzen, da der Runner beide aus der gemeinsamen Wellenmessung ausschließt.

Ausgewählte Koop-Gruppen mit zwei und vier Spielern vergleichen, einschließlich Unterstützung, Heilung und Gegner-Skalierung. Netz-Funktionstests und Koop-Balance getrennt bewerten. Nicht sofort sämtliche Kombinationen aus allen Helden und Items simulieren; risikoreiche Paarungen gezielt auswählen.

**Fertig, wenn:** Alle Helden erscheinen in der Abdeckungsmatrix; Unterschiede zwischen Solo und Koop lassen sich anhand vergleichbarer Szenarien erklären.

### B7 Balance-Regressionsprüfungen gezielt einbinden

**Priorität nach B2 bis B4.** Die Balance-Szenen geben derzeit Messwerte aus und beenden sich regulär; eine grüne Ausführung bedeutet nicht automatisch gute Balance. Die erweiterte Druckauswertung besitzt dagegen bereits eine harte Prüfung der Schwierigkeitsreihenfolge.

Kleine ausgewählte Referenzszenarien bei betroffenen Änderungen ausführen. Eindeutige technische Regeln hart prüfen, beispielsweise gültige Daten, vollständige Ergebnisse und reproduzierbares Verhalten. Für Balancewerte konfigurierbare Zielbereiche oder Warnungen verwenden; gewünschte Schwierigkeit und erlaubte Streuung vor Grenzwerten festlegen.

Längere Matrizen separat starten. Bestehende Auswahl über `tests/bereiche.json` nutzen; keine Vollprüfung bei jeder UI- oder Textänderung. Die bisherigen bewusst ausgeschlossenen langen `fest`-Tests nicht pauschal überall aktivieren.

**Fertig, wenn:** Ein kontrollierter relevanter Eingriff wird im Vergleich sichtbar und löst die vereinbarte Warnung oder Verletzung aus; fachfremde Änderungen starten keine unnötigen Läufe.

## Dokumentation und visuelle Referenzen

### D1 Kurzes Designkonzept je Modus

**Priorität mittel.** Je Modus Kernidee, typische Spielentscheidung, beispielhaften Ablauf, gewünschtes Spielerlebnis und Grenzen festhalten. Regeln mit ihrem Zweck verbinden: Welche Verhaltensweisen entstehen, und welche Erfahrung soll daraus folgen?

Bestehende Modus-Dokumente ergänzen. Das MDA-Modell liefert dafür eine Struktur aus Mechanik, Spielverhalten und Erlebnis; der historische Diablo-Pitch ist ein Beispiel für ein kompaktes Spielkonzept. Er ist kein Bauplan für TD Hub. Quellen: Q17, Q18.

### D2 Wellen und Lernziele dokumentieren

**Priorität mittel, zusammen mit G1 und B4.** Für besondere Wellen vorgesehene Bedrohung, Spielerlektion, mögliche Gegenmaßnahmen und Referenz-Builds beschreiben. Beabsichtigte Schwierigkeitsspitzen von unbeabsichtigten Ausreißern unterscheiden.

Vorhandene Gegnerrollen und Datenformate nutzen. Ein zusätzliches Budgetfeld nur einführen, wenn es bei Entwurf oder Prüfung tatsächlich hilft. Das öffentliche Entwurfsdokument Q19 ist eine strukturelle Anregung; sein Vorproduktionsstatus liefert keinen Nachweis funktionierender Balance.

### D3 UI-Referenzen nach Aufgaben vergleichen

**Priorität bei konkreten UI-Arbeiten.** Für Shop, Inventar, Fähigkeitenbaum und Lernhilfe gezielt Referenzen vergleichen: Informationsmenge, Anordnung, Fokus, Fehlzustände und Bedienabläufe. Bestehende Modus-Stile und Bausteine erhalten.

Interface In Game ist für Screenshots und Videos nutzbar. Game UI Database wurde ebenfalls gefunden; der direkte Abruf war bei der Recherche gesperrt. Referenzsammlungen zeigen Beispiele, belegen aber nicht deren Eignung für unsere Nutzer. Quellen: Q20, Q21.

## Empfohlene Arbeitspakete für Claude

| Reihenfolge | Paket | Enthaltene Vorschläge | Abnahme |
|---|---|---|---|
| 1 | Testwerkzeuge und Vergleichbarkeit | B1, B2 | Ein gemeinsamer Ablauf, feste Ausgangsdaten, gültige und nachvollziehbare Ergebnisse. |
| 2 | Kombinationen und Endspiel | B3, B4, B5, anschließend B7 | Unterstützer und wirtschaftlich erreichbare Builds gegen Referenzen messbar. |
| 3 | Bollwerk-Abdeckung | B6, passende Teile von B3/B4 | Alle Helden und ausgewählte Koop-Gruppen mit geeigneten Bots erfasst. |
| 4 | Erste Lernkarte | G1, U7, D2 | Kurze GemTD-Einführung mit automatischen Ablaufprüfungen und Beobachtung neuer Spieler. |
| 5 | Werte und Kampfinformation | U1, U3, U4, U5 | Richtige aktuelle Werte und erkennbare Signale in definierten Spielsituationen. |
| 6 | Wissen und Rückblick | U2, U6, G3 | Nachschlagen, Ausprobieren und Auswerten verwenden konsistente Daten. |
| begleitend | Designziele und Referenzen | G2, D1, D3 | Änderungen haben einen nachvollziehbaren Zweck und Vergleichsmaßstab. |
| später | Optionale Hilfen und Herausforderungen | G4 | Erst nach Klarheit über reguläre Schwierigkeit und Fortschritt bewerten. |

Größere Pakete als getrennte Features bearbeiten. Gemeinsame Mechaniken über bestehende Systeme und Modus-Konfigurationen umsetzen. Vor Änderungen aktuelle Notizen und offene PRs prüfen; diese Übergabe ist keine Freigabe zum Merge oder zur pauschalen Balanceänderung.

## Quellen

Die folgenden Kurzfassungen beziehen sich auf die Quellen. Die Zuordnung zu TD Hub in den Abschnitten oben ist die eigene Ableitung.

- **Q1 George Fan, Plants vs. Zombies:** [Tutorial-Folien](https://media.gdcvault.com/gdc2012/slides/Design%20Track/Fan_George_How%20I%20Got.pdf), [offizieller GDC-Vortrag](https://www.youtube.com/watch?v=fbzhHSexzpY). Handeln, sichere Versuche und zeitlich verteiltes Lernen.
- **Q2 Lars Doucet, Defender's Quest:** [Optimizing Tower Defense for Focus and Thinking](https://www.fortressofdoors.com/optimizing-tower-defense-for-focus-and-thinking-defenders-quest/). Informationen, Zeitkontrolle, Lesbarkeit und bewusste Genreentscheidungen.
- **Q3 Lars Doucet:** [Upgrades, Equipment and Skill Trees](https://www.fortressofdoors.com/upgrades-equipment-and-skill-trees/). Verständliche, unterschiedliche und abgewogene Entscheidungen.
- **Q4 Defense Grid Entwicklerblog:** [Line of Sight, Inferno und The Gun Tower](https://defense-grid.blogspot.com/). Referenztower, situationsabhängiger Nutzen und Platzierung. Der Blog enthält historische Entwicklerbeiträge; einige weiterführende alte Links sind nicht als aktuelle Dokumentation vorauszusetzen.
- **Q5 Lars Doucet, Defender's Quest 2:** [Overcoming Level Designer's Block](https://www.fortressofdoors.com/beating-level-design-block-dq2-progress-report-for-august-2021/). Rollen, Zusammenspiel und überprüfbare Lernaufgaben.
- **Q6 Matthew Davis, Subset Games:** [Into the Breach Design Postmortem](https://media.gdcvault.com/gdc2019/presentations/Into%20the%20Breach%20Postmortem%20Final.pdf). Vorhersehbare Gegneraktionen und UI als Entwurfsgrenze. Das deterministische Zugmodell ist nicht unverändert auf GemTD übertragbar.
- **Q7 Wube:** [Friday Facts 397, Factoriopedia](https://www.factorio.com/blog/post/fff-397). Verknüpfte Informationen, direkte Objektnavigation und Verlauf.
- **Q8 Wube:** [Friday Facts 426](https://www.factorio.com/blog/post/fff-426). Tatsächliche Leistung unter Modifikatoren und Trennung von Rezept und konkretem Objekt.
- **Q9 Wube:** [Friday Facts 423](https://www.factorio.com/blog/post/fff-423). Statusinformationen, Pins und Vorschauen ohne Verlust des aktuellen Kontexts.
- **Q10 Wube:** [Friday Facts 361](https://www.factorio.com/blog/post/fff-361). Kontextabhängige Hilfen und simulierte Demonstrationen.
- **Q11 Microsoft:** [Text Display](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/101), [Contrast](https://learn.microsoft.com/en-us/xbox/accessibility/xbox-accessibility-guidelines/102). Lesbarkeit und Erkennbarkeit der Oberfläche.
- **Q12 Game Accessibility Guidelines:** [Vollständige Liste](https://gameaccessibilityguidelines.com/full-list/). Konkrete Empfehlungen zu Bedienung, Farbe, Hilfe und Übung.
- **Q13 Supergiant Games:** [Hades FAQ](https://www.supergiantgames.com/blog/hades-faq/). Optionale Unterstützung, Schwierigkeitsmodifikatoren und Fortschritt.
- **Q14 Riot Games:** [Clarity in League](https://www.leagueoflegends.com/en-us/news/dev/clarity-in-league/). Wahrnehmbare Hierarchie, Silhouetten und geringe visuelle Störung.
- **Q15 Riot Games:** [Visual Effects](https://www.riotgames.com/en/artedu/visual-effects). Effekte als Vermittler von Spielwirkung und Herkunft.
- **Q16 Anthony Giovannetti, Mega Crit:** [Slay the Spire Metrics Driven Design and Balance](https://www.gdcvault.com/play/1025731). Daten und Community-Rückmeldungen gemeinsam für Balancing verwenden.
- **Q17 Robin Hunicke, Marc LeBlanc, Robert Zubek:** [MDA Paper](https://users.cs.northwestern.edu/~hunicke/pubs/MDA.pdf). Mechanik, entstehendes Spielverhalten und Spielerlebnis zusammen betrachten.
- **Q18 David Brevik:** [Original Diablo Pitch Document](https://graybeardgames.blogspot.com/2016/03/original-diablo-pitch-document.html). Vom Entwickler veröffentlichtes historisches Konzeptdokument mit verlinktem PDF.
- **Q19 Öffentliches Projekt gabe-kai/TowerDefense:** [Monster and Wave Design](https://github.com/gabe-kai/TowerDefense/blob/master/docs/monster-wave-design.md). Vorproduktionsentwurf mit Rollen, Wellenbudgets und Spielerlektionen; als Strukturbeispiel, nicht als validierter Standard verwenden.
- **Q20 Interface In Game:** [Sammlung von Spieloberflächen](https://interfaceingame.com/). Visuelle Beispiele für einzelne Bildschirmtypen und Abläufe.
- **Q21 Game UI Database:** [Referenzsammlung](https://www.gameuidatabase.com/), [Ankündigung des Erstellers Edd Coates](https://www.linkedin.com/posts/edd-coates-57049241_after-2-and-a-half-years-of-hard-work-im-activity-7216095240745615361-qwzd). Direkter Abruf der Sammlung war gesperrt; ihre Inhalte wurden nicht umfassend geprüft.

Weitere gesichtete Quellen: [Ironhide Entwickler-Q&A](https://www.ironhidegames.com/News/Details/420) zu begrenztem Bildschirmraum und Hinweisen auf bezahlbare Aktionen, [Catlike Coding Towers](https://catlikecoding.com/unity/tutorials/tower-defense/towers/) und [Scenarios](https://catlikecoding.com/unity/tutorials/tower-defense/scenarios/) als technische Tower-Defense-Reihe sowie [Chalmers Tooltips](https://gdp.cse.chalmers.se/index.php?title=Tooltips) als kurzer Designmuster-Eintrag. Daraus wurde keine zusätzliche ungeprüfte Produktlücke abgeleitet.

## Übergabe

**Was:** Vollständige Sammlung der Recherchevorschläge einschließlich Korrekturen, vorhandenem Stand, Prioritäten und Abnahmeideen.

**Warum:** Claude soll auf den vorhandenen Funktionen und Testwerkzeugen aufbauen und die nächste Arbeit nach tatsächlichen Lücken auswählen können.

**Geprüft:** Webquellen, gezielte Codelektüre in den genannten lokalen Ständen und Auswertung der historischen Matrix. Dokumentation und lokale Verweise geprüft; keine neue Laufzeit- oder Balance-Freigabe.

**Offen:** Aktuellen Zielbranch und Herkunft der Testlauf-Erweiterungen feststellen, Referenz-Builds und gewünschte Schwierigkeitsziele festlegen, anschließend ausgewählte Pakete umsetzen und gezielt prüfen.

## Vollständiger Versionsabgleich für den UI-/Art-Pass

Nach `git fetch origin` wurden alle Remote-Branches, sämtliche lokalen Worktrees und alle offenen PRs ohne Altersfilter geprüft. Der 14-Tage-Standard von `tools/prs.sh offen` blendete die tatsächlich noch offenen PRs #139–#142 und #145–#149 aus. Eine leere Ausgabe bedeutete daher nicht, dass die aktuellen Entwicklungsstände in main lagen.

| Bereich | Befund | Maßgeblicher Abgleich |
|---|---|---|
| Bollwerk | Main: 4 Helden, 30 Items, 13 Helden-/Gegner-GLBs. Vollstand: 24 Helden, 57 Items, 59 GLBs (24 Helden, 35 Gegner); Stadt, Kathedrale, Erkundung, gotische Torwerke und neuer UI-Stil. | `claude/art-pass-a2-nachbesserung` (`2bfd136`) enthält `claude/project-thread-gmxnxm` (`fdb1ee0`) vollständig. |
| Hub/GemTD | Vollstand enthält weitere UI-/Boden-/Modell- und Darstellungsarbeit; main enthält spätere Bedien- und Netzkorrekturen. | Beide Stände erhalten, keine pauschale Dateiersetzung. |
| eeveTD | Vollstand enthält gekachelten/geblockten Wald, GroundWear und Leistungsverbesserungen. | Zusätzliche Details müssen auf diesen Aufbau, nicht auf den alten Waldgenerator. |
| Shopping Maul | Die Stadtentwicklung liegt im Vollstand; main besitzt jüngere Snapshot-/Kurven-Netzänderungen und UI-Fixes. | Neuere Stadt plus main-Netzcode; Helligkeitswunsch anschließend erneut prüfen. |
| Randgruppen | Szenerie-/Batching-Unterschiede; keine neue Rasse durch bloßen Branchwechsel. | Aktuellen Szeneriepfad erhalten und neu aufnehmen. |
| YouTD | Beide Stände haben 690 Tower; Unterschiede betreffen Darstellung, Oberfläche und Integration. | Vorhandene Bibliothek prüfen, keine Behauptung, alle Modelle müssten neu gebaut werden. |
| Survivors | Vollstand hat neuere Darstellungsarbeit; main zusätzliche UI-/Ablaufkorrekturen. | Korrekturen beider Seiten behalten. |
| VFX/Sound | Main hat 5 Schusseffekte, Vollstand 12 plus Elementzuordnung, prozedurale Geometrie und vergrößerte Bodentreffer. | Neue Werkstatt und eigene Sounds auf der vollständigen Effektbibliothek aufbauen. |
| Windows-Aufnahmen | Vollstand hat bereits ein isoliertes Testprojekt, Bildschirm 2 und No-Focus vor Fenstererzeugung. | Diesen robusteren Starter behalten; den alten Starter nicht neu darüberkopieren. |

Die lokalen Claude-Arbeitsordner und die abgekoppelten Referenz-/Leistungsstände wurden nur lesend geprüft. Dort liegende Testlauf-Änderungen wurden nicht verändert und sind keine neuere Grafikbasis. `2bfd136` enthält die bekannten Leistungs- und Codex-Referenzcommits. `claude/art-pass` (`c6dee22`) hat gegenüber der gemeinsamen Linie zusätzliche Auftragsdokumentation, keinen weiteren implementierten A3-Soundstand.

Die gemeinsame Arbeitsbasis liegt lokal auf dem eigenen Branch `codex/spielstand-abgleich`: Merge `8bd318e` enthält `main` (`6f2d7bb`) und den vollständigen Grafikstand (`2bfd136`) als Eltern. Claudes Branches und Arbeitsordner wurden nicht verändert. Acht Konfliktdateien: `AGENTS.md`, `docs/claude/netz.md`, `docs/claude/werkzeuge.md`, `scripts/heroes/hd_game.gd`, `scripts/heroes/hd_hud.gd`, `scripts/net/net_panel.gd`, `tools/run_tests.sh`, `tools/test_auswahl.py`. Die Übersetzungsdatei wird durch den vorhandenen Merge-Treiber zusammengeführt.

Offene PRs bleiben offen; insbesondere #148 bleibt unangetastet. Die korrigierte Basis wird in diesem eigenen Integrationsbranch geprüft. Der bisherige Art-Pass-Entwurf bleibt auf `codex/ui-art-pass-2` bei `b14ec56` gesichert; insbesondere dessen einfache Torwerk-Änderungen dürfen die bereits vorhandenen gotischen Bauten nicht ersetzen. Historische Bilder und Testergebnisse werden nicht als Abnahme dieser neuen Basis ausgegeben.

### Arbeitsstand und Prüfung der Versionskorrektur

- **Quellen festgehalten:** [Maschinenlesbarer Abgleich](ui-art-source-versions.json) mit vollständigen Commit-IDs. Ein Branchdatum oder ein aktuelles main allein ist kein Nachweis des neuesten Spielinhalts.
- **Alle sieben Modi plus Hub neu aufgenommen:** [Bollwerk](screens/versions/bollwerk.jpg), [Hub](screens/versions/hub.jpg), [GemTD](screens/versions/gemtd.jpg), [eeveTD](screens/versions/eevetd.jpg), [Shopping Maul](screens/versions/shoppingmaul.jpg), [Randgruppen](screens/versions/randgruppen.jpg), [YouTD](screens/versions/youtd.jpg), [Survivors](screens/versions/survivors.jpg). Diese Aufnahmen zeigen die kombinierte Basis vor der Übertragung des neuen Art-Passes.
- **Laufzeit:** Godot `4.3.stable.official.77dcf97d8`, Vulkan/Forward+ auf RX 9070 XT; keine neue Engine und kein Export-Build. Sämtliche GPU-Aufnahmen bestätigen Bildschirm 2 und No-Focus bereits ab Fenstererzeugung, mit Dummy-Audio. Bei der Prozessprüfung lief keine alte interaktive Godot-Vorschau mehr.
- **Integration:** Koop-Initialisierung und neuer Bollwerk-Skin bleiben erhalten; main-Neustart und Tastaturfokus-Korrektur sind übernommen. Das Mitspielerpanel behält Ping/Datenrate. Der Teststarter kombiniert getrennte Testprofile aus main mit Dummy-Audio. Prüfregister enthält sowohl B3/Protokoll als auch Terrain/Rigging.
- **Veralteter Test:** `heroesroster` erwartete noch höchstens acht Laternen, obwohl der bereits vorhandene Grafikstand auf Wunsch vom 19.11. 14 (Niedrig: fünf) verwendet. Der Test prüft nun dieses Budget und die zugehörigen Schattenlimits 0/3/6. Die Beleuchtung selbst wurde dabei nicht geändert.
- **Künftige Lageberichte:** `tools/prs.sh offen` berücksichtigt jetzt alle Altersstufen; `--tage=N` bleibt ein optionaler Filter. `tools/lage.sh` nennt diese Daten korrekt ungemergte PR-Stände, da reine Git-Refs den Offen-/Geschlossen-Status auf GitHub nicht abbilden. Die neun tatsächlich offenen PRs wurden zusätzlich über GitHub geprüft.

Die historischen Balance-Rohdaten bleiben ihrem damaligen Fingerabdruck zugeordnet. Durch die neue gemeinsame Basis werden sie nicht nachträglich zu Balance-Nachweisen für den erweiterten Bollwerk-Kader. Eine neue 40-Wellen-Balancebewertung ist weiterhin offen.


### Prüfstatus des Integrations-PRs

[PR #164](https://github.com/Tulkor/TDHub/pull/164) ist ausdrücklich ein Entwurf. Die gezielten Integrationsprüfungen sind grün (Kader 1265, Gegnerrollen 884, Itemeffekte 697, Netzzustand 70, echtes Koop-Paar 24, Bollwerk-UI 81, Hub-UI 139, Netzwerk 26). Der vorhandene Smoke-Test setzte für jedes Geschoss ein Sprite-Sheet voraus; bei sieben vorhandenen prozeduralen Geschossen ist das falsch. Er akzeptiert jetzt deren Geometriepfad, während fehlende Sheets für texturbasierte Geschosse weiterhin Fehler sind. Eigene Effekt-Prüfungen decken den prozeduralen Pfad ab.

Der umfassende Vor-PR-Lauf wurde abgebrochen, weil ein paralleler Lauf die Standardlogs ebenfalls beschrieb. Die folgenden Prüfungen erhalten eigene Logverzeichnisse über `tools/windows.ps1 -Tool tools/kurz.sh -ToolArgs '--name=…,env,LOG_DIR=.godot/<eigener-name>,tools/run_tests.sh,…'`. Es gibt deshalb **noch keine vollständige BEREIT-/Merge-Freigabe**. Ein separat sichtbarer Befund des vollständigen Bollwerk-Stands (`heroes`: Bot weicht in einer Partie keiner Warnfläche aus) muss unabhängig vom visuellen Übergangstest eingeordnet werden; nicht durch Abschwächen der Balance-Prüfung beseitigen.


## Bollwerk: Pflaster- und Geländeübergänge auf der gesamten Hauptkarte

Lukas hat die sichtbaren Übergänge am Feste-Vorplatz markiert und eine Prüfung über die ganze Karte beauftragt. Eigener Branch `codex/bollwerk-pflaster-uebergaenge`, [Folge-PR #165](https://github.com/Tulkor/TDHub/pull/165), aufbauend auf dem Versionsabgleich aus PR #164; kein Eingriff in PR #148 oder Claudes Arbeitsordner. Code-Stand `75be1f5`.

### Ursache und Änderung

Die bisher getrennten Straßenplatten, runden Eckkappen und der Vorplatz lagen auf verschiedenen Höhen und überlagerten sich. `hd_road_paving.gd` bildet daraus eine gemeinsame, triangulierte Fläche auf 0,005 m. Der Randstein-Batch folgt ihrer wirklichen Außenkontur.

Stadtgassen werden in `hd_paving_mesh.gd` in kleinen Zellen exakt auf ihre Kontur geschnitten und von der Lane-Fläche abgezogen. Damit entfallen geratene Delaunay-Lücken und doppelte Flächen. Am Anschluss übernimmt die Gasse die Lane-Höhe und steigt außerhalb weich zum Stadtgelände. Nähe zählt beim Verbinden nicht mehr als Berührung. Frei zulaufende Gassenenden reichen nun ins Lane-Pflaster statt einen Schritt davor zu enden. Das logische Lane-Netz, Bewegung und Kollision bleiben unverändert.

Bilder des endgültigen Stands: [Feste](screens/versions/pflaster-feste.jpg), [Gasseneinmündung](screens/versions/pflaster-gassen.jpg), [ganze Hauptkarte](screens/versions/pflaster-gesamt.jpg).

### Automatische Abnahme

Der neue Test [heroes_paving_test.gd](../tests/heroes_paving_test.gd) untersucht mit einem unabhängigen Dreiecksleser die tatsächlich ausgegebenen Meshes. Er prüft Abdeckung, gemeinsame Höhe/Normale/Material, koplanare Doppelflächen, Gasseneinmündungen, annähernde Gassenenden und die Verbindung aller Stadtpflasterstücke zum Lane-Netz.

| Prüffläche | Prüfpunkte im endgültigen Stand |
|---|---:|
| Alle acht Lanes, etwa alle 0,45 m an fünf Querpositionen | 16.400 |
| Feste-Vorplatz, 28 Ringe mit je 128 Winkelpositionen | 3.584 |
| Gassen und Stadtplätze | 7.334 |
| Alle Stadtpflasterränder, etwa alle 0,4 m knapp innerhalb der Kontur | 6.445 |
| Querprofile an Gasseneinmündungen, 0,1-m-Schritte | 2.027 |
| Zusätzlich frei auf nahe Lanes zulaufende Gassenenden | 21 |
| **Summe räumlicher Prüfpunkte** | **35.811** |

Alle 33 entstandenen Stadtpflasterstücke sind verbunden. Sechs Kontrollfälle prüfen eine intakte Fläche sowie absichtliche Lücke, Höhenversatz, Doppelfläche, Materialwechsel und Normalsprung. Abdeckung/Höhe tolerieren höchstens 0,5 mm an Dreiecksrändern; der Test meldet betroffene Koordinaten und Fehlerart.

Ergebnis auf Hoch/headless und Niedrig/nativer GPU: **0 Fehler**. Die vorhandene GPU-Prüfung `heroesseams` meldet an 3.262 offenen Geländekanten keine Höhen-/Normalsprünge; der Materialvergleich besteht mit und ohne Bewuchs, ein rotes Kontrollmaterial fällt zuverlässig durch. `heroeszfight` untersucht 366.813 statische Dreiecke aus 15.987 Quellen in vier Gesamtansichten und neun Kartenkacheln: **0 instabile Pixel**. Absichtliches Z-Fighting und die Abstands-Gegenprobe werden erkannt.

Direkt betroffene Regressionen sind grün: `heroesplay` 492, `heroesexplore` 1031, dazu Skriptprüfung und Testauswahl. Auch Koop 24, Bollwerk-UI 81 und StaticMeshBatch 14 wurden auf dieser Arbeitslinie geprüft. Ein alter Aufruf der entfernten Nähe-Abfrage im Erkundungstest wurde auf echte Konturüberschneidung umgestellt und erneut grün geprüft.

[Maschinenlesbarer Prüfbeleg](ui-art-transition-tests.json) enthält Code-/Basisrevision, Stichproben, Toleranzen und GPU-Ergebnis. Dies ist eine Prüfung der Bollwerk-Hauptkarte mit endlichem Raster und Kontrollen; separate Höhlen/Endgebiete und eine allgemeine Balance-Freigabe sind damit nicht abgenommen.

### Wiederholen

- Headless: `tools/run_tests.sh heroespaving heroesplay heroesexplore` (Godot vorher über den vorhandenen Importablauf bereitstellen).
- Windows mit getrennten Logs: `tools/windows.ps1 -Godot <exe> -Python <exe> -Tool tools/kurz.sh -ToolArgs '--name=pflaster,env,LOG_DIR=.godot/pflaster-tests,tools/run_tests.sh,heroespaving,heroesplay,heroesexplore'`.
- Native Kartenprüfung: `tools/render_windows.ps1 -Godot <exe> -Scene res://tests/heroes_paving_test.tscn`, für Niedrig zusätzlich `-OptionsJson '["--niedrig"]'`.
- Material-/Geländekanten: derselbe Starter mit `-Scene res://tests/heroes_terrain_seams_test.tscn`; Tiefe/Z-Fighting mit `-Scene res://tests/heroes_z_fighting_test.tscn`.
- Berichte: `.godot/paving-seams-headless-q2.json`, `.godot/paving-seams-gpu-q0.json`, `.godot/z-fighting-report.json`. Alle nativen Prüfungen liefen mit Dummy-Audio auf Bildschirm 2 und No-Focus ab Fenstererzeugung.

Die gezielten Anschlussprüfungen sind abgeschlossen. Die umfassende Freigabe der integrierten Basis bleibt getrennt in PR #164 offen; diese grünen Grafikprüfungen ersetzen sie nicht.
