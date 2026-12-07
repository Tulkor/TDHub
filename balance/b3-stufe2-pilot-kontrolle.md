# Kontrolle der ursprünglichen B3-Pilotmatrix

17 Varianten mit Seed 1 wurden mit dem neuen Runner auf Commit `520c55f9fa` erneut ausgeführt und gegen die entsprechenden Zeilen aus `balance/b3-pilot-8seeds.jsonl` auf Commit `1a32f278c4` geprüft. Es handelt sich um die ursprüngliche Gerade und die damaligen Profile, nicht um die neue Stufe-2-Matrix.

**17/17 Kombinationen unverändert** in folgenden gemeinsamen Feldern:

- Gesamtschaden, Durchbrüche, Austritts-HP und Gesamt-HP.
- Summierte Slow-Zeit und simulierte Endzeit.
- Je Tower: Schaden, `_attack`-Aufrufe, `target_seconds`, Tempoaura-Bonus und Level.

Die neuen Messfelder und die Herkunftsmetadaten wurden nicht künstlich gleichgesetzt. Der neue Katalog-/Runner-Fingerabdruck verhindert zu Recht, dass dieser Vergleich verschiedener Werkzeugstände als Wiederholbarkeit desselben Stands ausgegeben wird.

Neue Rohdaten: [b3-stufe2-pilot-kontrolle.jsonl](b3-stufe2-pilot-kontrolle.jsonl). Ursprüngliche Rohdaten: [b3-pilot-8seeds.jsonl](b3-pilot-8seeds.jsonl). Der neue Aufruf verwendete `tools/b3_szenarien.py --seeds=1 --jobs=1`, ohne `--stufe2`.
