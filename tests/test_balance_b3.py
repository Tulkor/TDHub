"""B3-Versuchsplan, Rezeptinventare, Quellenidentität und gepaarte Auswertung."""
from collections import Counter
import copy
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("b3_szenarien", ROOT / "tools/b3_szenarien.py")
b3 = importlib.util.module_from_spec(spec)
spec.loader.exec_module(b3)
from b3_bericht import bericht, kontraste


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
