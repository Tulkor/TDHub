# Netcode: Bestandsaufnahme und Vorschläge (2026-12-07)

Stand: `origin/main` 78935d4, Branch `claude/netcode-verbessern`. Paket 1 ist umgesetzt (Lukas: „weiter“, 2026-12-07), Details in `docs/claude/netz.md`.

## Wie der Netcode heute arbeitet

- **Host rechnet alles** (Koop `scripts/systems/coop/coop_sync.gd`, Maul `scripts/maul/maul_sync.gd`, Zuschauen `scripts/net/net_sync.gd`). Mitspieler schicken nur Befehle (`game.submit` → Host) und zeigen den Stand an (`game.mirror`).
- **Feldstand** (Tower, Steine, Spieler, Phase …) als ganzes Dictionary, reliable. Geprüft alle 50 ms per Hash, gesendet bei Änderung, sonst jede Sekunde.
- **Gegner und Schüsse** 15-mal pro Sekunde als komplette Liste (13 Werte je Gegner), `unreliable_ordered`.
- **Darstellung beim Mitspieler**: Extrapolation (Dead Reckoning) auf der Wegstrecke `traveled` (`enemy.gd → _remote_step`, `remote_advance`). Paketalter über einen geschätzten Uhrenabstand (`remote_field.gd → packet_age`, Minimum aller Laufzeiten, auf 0,5 s begrenzt). Abweichung > 1,5 Towerbreiten wird hart gesetzt, sonst weich nachgezogen.
- **Relay** (`scripts/net/relay_peer.gd`, `tools/relay/relay.py`): alles über eine TCP-Verbindung. Auch „unreliable“ Pakete kommen dadurch alle und in Reihenfolge an.

## Befund: der Netz-Test

`tests/net_test.gd` misst „Korrektursprünge“ beim Zuschauer. Auf Lukas' PC fiel er heute **3 von 3 Mal ohne Zusatzlast** durch, mit Sprüngen von 3,6 bis 4,5 Towerbreiten (Grenze 0,3).

Mit Messausgaben eingegrenzt (danach zurückgenommen), Beispiel Gegner 1, Host-Tempo 2×, auf freiem Stück 8× schneller (rund 33 Felder pro Sekunde):

| Host sendet | Strecke | Client empfängt | Strecke | Client zeigte |
|---|---|---|---|---|
| 4992 ms | 1,95 | 4009 ms | 1,95 | 1,95 |
| 5069 ms | 4,18 | – (verloren) | | |
| 5131 ms | 6,52 | – (verloren) | | |
| 5209 ms | 8,95 | 4169 ms | 8,95 | **13,45** → Sprung 4,3 zurück |

Ursachen:
1. Der Client rechnet Paketalter und eigene Bildzeit aufeinander und läuft so bei hohem Tempo weit voraus. Jede Fehlschätzung von 0,1 s sind bei 33 Feldern pro Sekunde 3 Towerbreiten.
2. Zwischenpakete fehlen: ENet verwirft unzuverlässige Pakete absichtlich (Paketdrossel nach Laufzeitschwankung), `unreliable_ordered` verwirft zusätzlich verspätete. Mit Extrapolation wird jede Lücke zum Sprung.
3. Das Alter hängt an der Wanduhr (`Time.get_ticks_msec`), nicht an der Spielzeit des Hosts. Bildaussetzer und Tempowechsel verfälschen es.

Unter Volllast (viele Godot-Prozesse) wird das häufiger, deshalb die Beobachtung „schwankt unter Volllast“. Der Fehler ist aber auch ohne Last sichtbar und betrifft echte Spiele.

Weitere Funde im Code:
- `relay_peer.gd`: Nagle ist nicht ausgeschaltet (`StreamPeerTCP.set_no_delay` fehlt). Kleine Pakete können dadurch gebündelt und verzögert werden.
- `relay_peer.gd → _send` nutzt `put_data`, das blockiert, bis alles gesendet ist. Bei verstopfter Leitung friert dann das Spiel des Hosts ein.
- Über das Relay kommen alle alten Gegnerpakete nach einem Stau gesammelt an und werden alle verarbeitet, obwohl nur das neueste zählt.
- Bandbreite wächst linear mit der Gegnerzahl (ganze Liste 15-mal pro Sekunde, Variant-kodiert). Bei Massenwellen über TCP-Relay ist das der Engpass.
- Mitspieler-Befehle warten einen ganzen Hin- und Rückweg, bevor etwas zu sehen ist (keine lokale Vorschau).
- Der Relay `schulak.synology.me:24565` war heute von diesem PC aus nicht erreichbar (TCP-Verbindung schlug fehl); RTT konnte ich deshalb nicht messen.

## Vorschläge, priorisiert

### Paket 1: Gegner flüssig (empfohlen, zuerst)

| # | Vorschlag | Quelle | Nutzen | Aufwand |
|---|---|---|---|---|
| 1a | **Snapshot-Interpolation statt Extrapolation**: Client puffert Pakete und zeigt Gegner etwa 2 Pakete (~130–150 ms) in der Vergangenheit, linear zwischen zwei bekannten Ständen auf der Wegstrecke. Nur wenn der Puffer leer läuft, kurz mit `remote_advance` weiter. Abspieluhr läuft sanft schneller oder langsamer, statt zu springen (Zeitdehnung wie bei Overwatch). | Gaffer „Snapshot Interpolation“, Valve „Source Multiplayer Networking“ (100 ms Interpolation), Overwatch GDC 2017 | Behebt die gemessenen Sprünge, verlorene Pakete werden übersprungen statt sichtbar. Für ein TD ist 0,15 s Anzeigeverzögerung unsichtbar. | mittel-klein: `enemy.gd`, `remote_field.gd`, Paketkopf in `net_sync`/`coop_sync`/`maul_sync` |
| 1b | **Zeitstempel in Host-Spielzeit** (fortlaufende Simulationszeit) statt Wanduhr. | Gaffer „State Synchronization“ | Tempo 1×–8× und Bildaussetzer des Hosts werden korrekt eingerechnet. | klein, gehört zu 1a |
| 1c | **Relay: Nagle aus** (`set_no_delay(true)`), **nicht blockierend senden** (`put_partial_data` mit eigenem Puffer), **alte Gegnerpakete verwerfen** (pro Bild nur das neueste). | Godot-Doku StreamPeerTCP/StreamPeer | Weniger Verzögerung und kein Einfrieren des Hosts bei schlechter Leitung. | klein |
| 1d | **Netz-Test robuster und schärfer**: Messung in Spielzeit, dazu ein Lauf mit künstlicher Verzögerung, Schwankung und Paketverlust (einstellbar im Test). | Gaffer (Tests mit simuliertem Verlust) | Der Test prüft echte Netzbedingungen und schwankt nicht mehr mit der Rechnerlast. | klein |

### Paket 2: Bandbreite und Gefühl

| # | Vorschlag | Quelle | Nutzen | Aufwand |
|---|---|---|---|---|
| 2a | **Gegner als Kurven statt Abzüge**: ein Gegner auf festem Weg ist „Strecke über Zeit“. Gesendet wird nur, wenn sich das Tempo ändert (Spawn, Slow, Stun, Boost-Grenze, Tod) plus Lebenspunkte. Ohne Änderung kostet ein Gegner nichts. | Planetary Annihilation „ChronoCam“ (Forrest Smith) | Massenwellen kosten einen Bruchteil, perfekt flüssig, nebenbei Grundlage für Wiederholungen. | mittel |
| 2b | **Kompakter kodieren**: Lebenspunkte quantisiert und nur bei Änderung, binäres Paket statt Variant-Dictionary. | Gaffer „Snapshot Compression“ | Weniger Bytes über das Relay. | klein bis mittel |
| 2c | **Sofortige lokale Vorschau für Befehle**: gesetzter Gem/Stein erscheint beim Mitspieler sofort als Vorschau, der Host bestätigt oder verwirft. | Factorio FFF #83 / #302 „Latency Hiding“ | Bauen fühlt sich auch über das Relay direkt an. | mittel |
| 2d | **Netzanzeige** im Mehrspieler-Panel: Ping, Pakete/s, kB/s, Puffer, verlorene Pakete. | Valve `net_graph` | Probleme bei Lukas und Mitspielern sofort sichtbar. | klein |

### Paket 3: Großer Umbau (nur auf Wunsch)

| # | Vorschlag | Quelle | Nutzen | Aufwand |
|---|---|---|---|---|
| 3a | **Deterministischer Lockstep**: alle rechnen dieselbe Partie, nur Befehle reisen (zwei Takte Vorlauf), Prüfsummen erkennen Abweichungen. | „1500 Archers on a 28.8“ (Age of Empires), Gaffer „Deterministic Lockstep“, Factorio FFF #76/#147 | Fast keine Bandbreite, jeder sieht das echte Spiel statt einer Kopie, Wiederholungen. | groß: Simulation muss in festen Takten statt `_process(delta)` laufen (heute nur mit `--fixed-fps` wiederholbar, siehe B1/B2), alle Modi (YouTD, Survivors, Maul …) einzeln absichern, Abweichungen schwer zu finden. Spiel läuft so schnell wie der langsamste Rechner. |
| 3b | Fester Simulationstakt als Zwischenschritt | Gaffer „Fix Your Timestep“ | Gleiche Ergebnisse bei jedem Tempo und jeder Bildrate, hilft auch Balance-Testläufen. | mittel bis groß |

**Nicht empfohlen: Rollback (GGPO).** Gemacht für Kampfspiele mit Eingaben in jedem Bild und wenig Zustand. Ein TD hat seltene Befehle und viel Zustand; Zurückrollen von Hunderten Gegnern lohnt sich nicht.

## Empfehlung

Paket 1 komplett als ein PR (1a bis 1d), danach den Netz-Test mehrfach mit und ohne Last laufen lassen. Paket 2 danach in der Reihenfolge 2d, 2a, 2c, 2b. Paket 3 erst, wenn Lukas Wiederholungen oder sehr große Mehrspielerpartien will.

## Quellen

- Glenn Fiedler: [Snapshot Interpolation](https://gafferongames.com/post/snapshot_interpolation/), [State Synchronization](https://gafferongames.com/post/state_synchronization/), [Snapshot Compression](https://gafferongames.com/post/snapshot_compression/), [Deterministic Lockstep](https://gafferongames.com/post/deterministic_lockstep/)
- Valve: [Source Multiplayer Networking](https://developer.valvesoftware.com/wiki/Source_Multiplayer_Networking), [Interpolation](https://developer.valvesoftware.com/wiki/Interpolation)
- Bettner/Terrano: [1500 Archers on a 28.8](https://www.gamedeveloper.com/programming/1500-archers-on-a-28-8-network-programming-in-age-of-empires-and-beyond)
- Factorio: [FFF #76](https://factorio.com/blog/post/fff-76), [FFF #83 Hide the latency](https://factorio.com/blog/post/fff-83), [FFF #147](https://factorio.com/blog/post/fff-147), [FFF #302](https://factorio.com/blog/post/fff-302)
- Forrest Smith: [The Tech of Planetary Annihilation: ChronoCam](https://forrestthewoods.com/the-tech-of-planetary-annihilation-chronocam/)
- Tim Ford: [Overwatch Gameplay Architecture and Netcode, GDC 2017](https://gdcvault.com/play/1024001)
- Godot: [ENetPacketPeer (Paketdrossel)](https://docs.godotengine.org/en/4.3/classes/class_enetpacketpeer.html), [StreamPeerTCP](https://docs.godotengine.org/en/stable/classes/class_streampeertcp.html), [StreamPeer](https://docs.godotengine.org/en/stable/classes/class_streampeer.html)
