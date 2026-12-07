"""B3-Versuchsplan, Rezeptinventare, Quellenidentität und gepaarte Auswertung."""
from collections import Counter
from contextlib import redirect_stderr
import copy
import importlib.util
import io
import json
from pathlib import Path
import tempfile
import subprocess
import threading
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("b3_szenarien", ROOT / "tools/b3_szenarien.py")
b3 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(b3)
from b3_bericht import bericht, kontraste, entry_distance, paired_entry_distance, aoe_bericht
from b3_layout import layout_fuer, rasterweg, maze_pruefen
from b3_lauf import lauf


class BalanceB3Test(unittest.TestCase):
    def setUp(self):
        self.catalog = json.loads((ROOT / b3.CATALOG).read_text(encoding="utf-8"))

    def test_stufe2_deckt_geplante_faktoren_ohne_doppelte_ab(self):
        cases = list(b3.faelle(self.catalog, b3.STUFE2, range(1, 9), True))
        self.assertEqual(Counter(c["scenario"] for c in cases),
                         {"S01": 192, "S08": 128, "S03": 96, "S04": 72, "S06": 64})
        keys = {(c["scenario"], c["case"], c["layout_name"], c["permutation"],
                 c["profile_name"], c["variant"], c["seed"]) for c in cases}
        self.assertEqual(len(keys), 552)

    def test_pilot_bleibt_136_faelle(self):
        self.assertEqual(len(list(b3.faelle(self.catalog, b3.PILOT, range(1, 9)))), 136)

    def test_cli_weist_doppelte_und_leere_auswahlen_vor_prozessstart_ab(self):
        for option in ("--szenarien=S01,S01", "--layouts=maze,maze", "--seeds=1,01",
                       "--seeds=", "--seeds=1,x", "--szenarien=S01,", "--layouts=,"):
            with self.subTest(option=option), redirect_stderr(io.StringIO()), patch.object(b3, "lauf") as run:
                with self.assertRaises(SystemExit) as error:
                    b3.main([option])
                self.assertEqual(error.exception.code, 2)
                run.assert_not_called()

    def test_cli_schuetzt_rohdaten_vor_bericht_mit_identischem_pfad(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "messung.jsonl"
            errors = io.StringIO()
            with redirect_stderr(errors), patch.object(b3, "lauf") as run:
                with self.assertRaises(SystemExit):
                    b3.main(["--aus=" + str(out), "--md=" + str(out.parent / "." / out.name)])
                run.assert_not_called()
            self.assertIn("unterschiedliche Dateipfade", errors.getvalue())
            self.assertFalse(out.exists())
            out.write_text("Referenz", encoding="utf-8")
            with redirect_stderr(io.StringIO()), patch.object(b3, "lauf") as run:
                with self.assertRaises(SystemExit):
                    b3.main(["--aus=" + str(out), "--md=" + str(out.parent / "." / out.name)])
                run.assert_not_called()
            self.assertEqual(out.read_text(encoding="utf-8"), "Referenz")

    def test_cli_behaelt_defaults_und_normalisiert_auswahl(self):
        _, args = b3.argumente([])
        self.assertEqual(args.szenarien, list(b3.PILOT))
        self.assertEqual(args.seeds, list(range(1, 9)))
        _, args = b3.argumente(["--stufe3", "--szenarien= S01b , S03 ", "--seeds= 2, 1"])
        self.assertEqual(args.szenarien, ["S01b", "S03"])
        self.assertEqual(args.seeds, [2, 1])

    def test_cli_schuetzt_bestehenden_bericht_und_jsonl_ziel(self):
        with tempfile.TemporaryDirectory() as tmp:
            existing = Path(tmp) / "historisch.md"
            existing.write_text("Referenz", encoding="utf-8")
            for target in (existing, Path(tmp) / "neu.JSONL"):
                errors = io.StringIO()
                with self.subTest(target=target), redirect_stderr(errors), patch.object(b3, "lauf") as run:
                    with self.assertRaises(SystemExit) as error:
                        b3.main(["--aus=" + str(Path(tmp) / "roh.jsonl"), "--md=" + str(target)])
                    self.assertEqual(error.exception.code, 2)
                    run.assert_not_called()
                self.assertIn("neue Datei", errors.getvalue())
            self.assertEqual(existing.read_text(encoding="utf-8"), "Referenz")
            self.assertFalse((Path(tmp) / "neu.JSONL").exists())

    def test_gleiche_dateinamen_in_anderen_ordnern_haben_getrennte_logs(self):
        with tempfile.TemporaryDirectory() as tmp:
            first = Path(tmp) / "a" / "messung.jsonl"
            second = Path(tmp) / "b" / "messung.jsonl"
            self.assertNotEqual(b3.logordner(first), b3.logordner(second))
            self.assertEqual(b3.logordner(first), b3.logordner(first.parent / "." / first.name))

    def test_inzwischen_angelegter_bericht_wird_nicht_ueberschrieben(self):
        with tempfile.TemporaryDirectory() as tmp:
            out, target = Path(tmp) / "roh.jsonl", Path(tmp) / "bericht.md"

            def execute(spec, **kwargs):
                kwargs["out"].write_text("{}\n", encoding="utf-8")

            def report(*args):
                target.write_text("Anderer Bericht", encoding="utf-8")
                return "Neuer Bericht", False

            errors = io.StringIO()
            with redirect_stderr(errors), patch.object(b3, "faelle", return_value=[{}]), \
                    patch.object(b3, "lauf", side_effect=execute), patch.object(b3, "bericht", side_effect=report):
                with self.assertRaises(SystemExit) as error:
                    b3.main(["--aus=" + str(out), "--md=" + str(target)])
                self.assertEqual(error.exception.code, 2)
            self.assertIn("inzwischen angelegt", errors.getvalue())
            self.assertEqual(target.read_text(encoding="utf-8"), "Anderer Bericht")
            self.assertEqual(out.read_text(encoding="utf-8"), "{}\n")

    def test_einzellauf_protokolliert_timeout_und_behaelt_pilot_identitaet(self):
        for stage in (1, 3):
            spec = next(b3.faelle(self.catalog, ["S01"], [1], stufe3=stage == 3))
            with self.subTest(stage=stage), tempfile.TemporaryDirectory() as tmp:
                with patch("b3_lauf.subprocess.run") as process, patch("b3_lauf.protokoll.zeile") as write:
                    process.side_effect = subprocess.TimeoutExpired("godot", 180)
                    lauf(spec, root=ROOT, godot="godot-test", logs=Path(tmp), meta={"rev": "test"},
                         out=Path(tmp) / "out.jsonl", lock=threading.Lock())
                    self.assertEqual(write.call_args.args[1], 124)
                    params = json.loads(write.call_args.args[3])
                    expected = "B3:S01:0:sparse:damage" + (":maze:original" if stage == 3 else "")
                    self.assertEqual(params["extra"], expected)
                    command = process.call_args.args[0]
                    self.assertEqual(command[0], "godot-test")
                    self.assertEqual(command[command.index("--path") + 1], str(ROOT))
                    config = next(Path(tmp).glob("S01*.json"))
                    self.assertEqual(json.loads(config.read_text(encoding="utf-8")), spec)

    def test_stufe3_matrix_und_maze_prioritaet(self):
        cases = list(b3.faelle(self.catalog, b3.STUFE3, range(1, 9), stufe3=True))
        self.assertEqual(Counter(c["scenario"] for c in cases), {"S01": 288, "S01b": 576, "S03": 144})
        maze = [c for c in cases if c["layout_name"] == "maze"]
        self.assertEqual(len(maze), 336)
        self.assertEqual(cases[0]["layout_name"], "maze")
        keys = {(c["scenario"], c["case"], c["layout_name"], c["permutation"], c["profile_name"], c["variant"], c["seed"]) for c in cases}
        self.assertEqual(len(keys), 1008)
        selected = list(b3.faelle(self.catalog, b3.STUFE3, [1], stufe3=True, layouts_filter=["maze"]))
        self.assertEqual(len(selected), 42)

    def test_maze_ist_vollstaendig_und_geometrisch_unveraendert(self):
        maze_pruefen(self.catalog, ROOT)
        original = self.catalog["layouts"]["maze"]
        self.assertEqual(len(rasterweg(original)), 344)
        self.assertEqual(original["slots"], {"D0": [16, 15], "D1": [18, 15], "D2": [16, 17], "D3": [18, 17]})
        occupied = lambda m: {(x + dx, y + dy) for x, y in m.get("rocks", []) + list(m["slots"].values()) for dx in (0, 1) for dy in (0, 1)}
        for scenario in ("S03", "S04"):
            layout = layout_fuer(self.catalog, "maze", scenario)
            self.assertEqual(occupied(layout), occupied(original))
            self.assertEqual(rasterweg(layout), original["weg"])
            self.assertEqual(layout["slots"]["I2"], [17, 20])
            self.assertEqual(len(layout["slots"]), 5)
        self.assertEqual(len(original["slots"]), 4)

    def test_maze_quelle_und_katalog_duerfen_nicht_auseinanderlaufen(self):
        self.catalog["layouts"]["maze"]["weg"][1] = [99, 99]
        with self.assertRaisesRegex(ValueError, "Maze-Datei"):
            maze_pruefen(self.catalog, ROOT)

    def test_aoe_vergleiche_behalten_towerzahl_und_slow_kontrolle(self):
        cases = list(b3.faelle(self.catalog, ["S01b"], [1], stufe3=True))
        for c in cases:
            self.assertEqual(len(c["build"]), 2)
            self.assertIn(c["build"]["D0"], ("ruby:2", "topaz:2"))
            if c["variant"] == "control_0":
                self.assertEqual(c["build"]["D1"], "sapphire:2")
                self.assertEqual(c["remove"], {"D1": ["slow"]})

    def test_eintrittsabstaende_trennen_einzelgegner_und_wiedereintritt(self):
        isolated = {"range_entries": [{"first": True, "nearest_world": None}]}
        self.assertIsNone(entry_distance(isolated))
        entries = {"range_entries": [{"first": True, "nearest_world": 0.5, "nearest_path_gap": 100},
                                     {"first": False, "nearest_world": 0.1, "nearest_path_gap": 0.2}]}
        self.assertEqual(entry_distance(entries), 0.5)
        self.assertAlmostEqual(entry_distance(entries, first=False), 0.3)
        self.assertEqual(entry_distance(entries, "nearest_path_gap"), 100)

    def test_multishot_bericht_zeigt_ziele_pro_zyklus_statt_pro_einzelschuss(self):
        t = {"tower": "topaz:2", "attack_cycles": 3, "attacks": 15, "mean_damaged_targets_per_cycle": 5,
             "hit_metric_supported": True, "range_entries": []}
        r = {"leaks": 0, "towers": {"D0": t}}
        key = ("S01b", 1, "maze", "original", "dense")
        groups = {key + ("support",): [r]}
        index = {key: {("support", 1): r, ("control_0", 1): r, ("damage", 1): r}}
        text = "\n".join(aoe_bericht(groups, index))
        self.assertIn("| 3 | 15 | 5.000 (1/1)", text)
        self.assertIn("– (0/1)", text)

    def test_paarung_der_abstaende_verwendet_gleiche_gegner(self):
        a = {"range_entries": [{"spawn": 1, "first": True, "nearest_world": 1.0},
                               {"spawn": 2, "first": True, "nearest_world": 100.0}]}
        b = {"range_entries": [{"spawn": 1, "first": True, "nearest_world": 0.2},
                               {"spawn": 3, "first": True, "nearest_world": 0.4}]}
        distance, n = paired_entry_distance(a, b)
        self.assertAlmostEqual(distance, 0.8)
        self.assertEqual(n, 1)

    def test_platztausch_belaesst_rollen_und_kontrolle_am_selben_tower(self):
        before = copy.deepcopy(self.catalog)
        cases = list(b3.faelle(self.catalog, ["S01"], [1], True))
        c = next(c for c in cases if c["layout_name"] == "straight" and c["permutation"] != "original" and c["variant"] == "control_0")
        self.assertEqual(c["build"], {"D0": "aquamarine:2", "D1": "sapphire:2"})
        self.assertEqual(c["remove"], {"D1": ["slow"]})
        self.assertEqual(c["layout"]["slots"]["D1"], [24, 16])
        c["profile"]["hp"] = -1
        self.assertEqual(self.catalog, before)

    def test_rezepte_gegen_echte_daten_und_falsche_inventare(self):
        b3.katalog_pruefen(self.catalog, ["S03", "S04"])
        s = next(s for s in self.catalog["scenarios"] if s["id"] == "S03")
        s["ingredients"].append("opal:4")
        with self.assertRaises(ValueError):
            b3.katalog_pruefen(self.catalog, ["S03"])

    def test_fingerabdruck_normalisiert_zeilenenden_und_erfasst_quellenaenderung(self):
        with tempfile.TemporaryDirectory() as tmp, patch.object(b3, "ROOT", Path(tmp)):
            p = Path(tmp) / "runner.py"
            p.write_bytes(b"first\nsecond\n")
            h = b3.fingerabdruck(["runner.py"])
            p.write_bytes(b"first\r\nsecond\r\n")
            self.assertEqual(h, b3.fingerabdruck(["runner.py"]))
            p.write_bytes(b"changed\n")
            self.assertNotEqual(h, b3.fingerabdruck(["runner.py"]))

    def test_kontraste_sind_nach_seed_gepaart(self):
        index = {("a", 2): {"damage": 100}, ("a", 1): {"damage": 10},
                 ("b", 1): {"damage": 2}, ("b", 2): {"damage": 95}}
        self.assertEqual(kontraste(index, "a", "b", lambda r: r["damage"]), [8, 5])

    def test_abbruch_und_fehlende_zeile_keine_erfolgreiche_messung(self):
        text, failed = bericht([{"ende": "abbruch"}], {}, 1)
        self.assertTrue(failed)
        self.assertIn("Technische Fehler/Zeitlimits: 1", text)
        self.assertTrue(bericht([], {}, 1)[1])


if __name__ == "__main__":
    unittest.main()
