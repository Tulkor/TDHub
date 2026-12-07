"""Einzelne B3-Godot-Prozesse starten und ihr Ergebnis serialisiert protokollieren."""
import json
import subprocess

import protokoll


def lauf(spec, *, root, godot, logs, meta, out, lock):
    tag = "{scenario}_{case}_{layout_name}_{permutation}_{profile_name}_{variant}_{seed}".format(**spec)
    config, log = logs / (tag + ".json"), logs / (tag + ".log")
    config.write_text(json.dumps(spec), encoding="utf-8")
    cmd = [godot, "--headless", "--audio-driver", "Dummy", "--fixed-fps", "60", "--path", str(root),
           "res://tools/testlauf/b3.tscn", "--", "--spec=" + str(config)]
    with log.open("w", encoding="utf-8") as f:
        try:
            code = subprocess.run(cmd, stdout=f, stderr=subprocess.STDOUT, timeout=180).returncode
        except subprocess.TimeoutExpired:
            code = 124
    suffix = ":{layout_name}:{permutation}".format(**spec) if spec["stage"] >= 2 else ""
    p = {"modus": "gemtd", "seed": spec["seed"], "art": "stufe", "wert": 0,
         "schwierigkeit": "mittel", "aufstieg": 0, "tempo": 1,
         "extra": "B3:{scenario}:{case}:{profile_name}:{variant}".format(**spec) + suffix}
    with lock:
        protokoll.zeile(str(log), code, json.dumps(meta), json.dumps(p), str(out))
