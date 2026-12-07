"""Python-Prüfungen für Ergebnisqualität und gepaarte Balance-Vergleiche.

Aufruf: python3 -m unittest discover -s tests -p test_balance_protokoll.py
"""
import contextlib
import importlib.util
import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]


def laden(name):
    spec = importlib.util.spec_from_file_location(name, ROOT / "tools/testlauf" / (name + ".py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


protokoll = laden("protokoll")
vergleich = laden("vergleich")
META = {"rev": "abc", "rev_dirty": False, "daten": "d", "code": "c", "bot": "b"}
PARAM = {"modus": "gemtd", "seed": "1", "schwierigkeit": "mittel", "aufstieg": "0",
         "tempo": "4", "art": "stufe", "wert": "3"}


def ergebnis(**werte):
    return dict(META, modus="gemtd", stufe=3, seed=1, schwierigkeit="mittel", aufstieg=0,
                tempo=4, tickrate=60, sieg=False, ende="niederlage", welle=10, wellen=50,
                leben=0, leben_start=50, verluste=[0, 50], **werte)


class BalanceProtokollTest(unittest.TestCase):
    def protokollzeile(self, text, code, prefix="ERGEBNIS "):
        with tempfile.TemporaryDirectory() as tmp:
            log, aus = Path(tmp) / "lauf.log", Path(tmp) / "aus.jsonl"
            log.write_text(text, encoding="utf-8")
            with contextlib.redirect_stdout(io.StringIO()):
                protokoll.zeile(str(log), code, json.dumps(META), json.dumps(PARAM), str(aus), prefix)
            return json.loads(aus.read_text(encoding="utf-8"))

    def vergleichen(self, a, b, *args):
        with tempfile.TemporaryDirectory() as tmp:
            files = [Path(tmp) / "a.jsonl", Path(tmp) / "b.jsonl"]
            for path, runs in zip(files, (a, b)):
                path.write_text("".join(json.dumps(r) + "\n" for r in runs), encoding="utf-8")
            output = io.StringIO()
            with patch("sys.argv", ["vergleich.py", *map(str, files), *args]), contextlib.redirect_stdout(output):
                try:
                    vergleich.main()
                    code = 0
                except SystemExit as exc:
                    code = exc.code
            return code, output.getvalue()

    def test_timeout_ohne_ergebnis(self):
        r = self.protokollzeile("", 124)
        self.assertEqual((r["ende"], r["grund"], r["rev"]), ("abbruch", "timeout", "abc"))

    def test_python_cache_aendert_keinen_fingerabdruck(self):
        with tempfile.TemporaryDirectory() as tmp, patch.object(protokoll, "ROOT", tmp):
            source = Path(tmp) / "bots"
            source.mkdir()
            (source / "bot.py").write_text("hello\n", encoding="utf-8")
            before = protokoll._hash("bots")
            (source / "__pycache__").mkdir()
            (source / "__pycache__/bot.pyc").write_bytes(b"cache")
            self.assertEqual(protokoll._hash("bots"), before)

    def test_absturz_nach_ergebnis(self):
        r = self.protokollzeile("ERGEBNIS " + json.dumps(ergebnis()), 1)
        self.assertEqual(r["ende"], "abbruch")

    def test_skriptfehler_trotz_exit_null(self):
        r = self.protokollzeile("SCRIPT ERROR: broken\nERGEBNIS " + json.dumps(ergebnis()), 0)
        self.assertEqual((r["ende"], r["grund"]), ("abbruch", "skriptfehler"))

    def test_kaputtes_json_wird_protokolliert(self):
        r = self.protokollzeile("ERGEBNIS {kaputt}", 0)
        self.assertEqual((r["ende"], r["grund"]), ("abbruch", "ungueltiges_ergebnis"))

    def test_regulaeres_ergebnis(self):
        r = self.protokollzeile("ERGEBNIS " + json.dumps(ergebnis()), 0)
        self.assertEqual((r["ende"], r["welle"]), ("niederlage", 10))

    def test_druck_mit_stand(self):
        r = self.protokollzeile('DRUCK {"modus":"gemtd","druck_pro_leben":42}', 0, "DRUCK ")
        self.assertEqual((r["druck_pro_leben"], r["code"]), (42, "c"))

    def test_doppelte_sind_im_strengen_vergleich_fehler(self):
        code, out = self.vergleichen([ergebnis(), ergebnis()], [ergebnis()], "--streng")
        self.assertEqual(code, 1)
        self.assertIn("Doppelt", out)

    def test_fehlender_partner(self):
        r = ergebnis(); r["seed"] = 2
        code, out = self.vergleichen([ergebnis(), r], [ergebnis()], "--streng")
        self.assertEqual(code, 1)
        self.assertIn("Ohne Partner", out)

    def test_urteile(self):
        for delta, urteil in [(3, "besser"), (-3, "schlechter"), (0, "gleich")]:
            a, b = [], []
            for seed in range(1, 5):
                ra = ergebnis(); ra["seed"] = seed
                rb = dict(ra, rev="def", welle=10 + delta)
                a.append(ra); b.append(rb)
            code, out = self.vergleichen(a, b, "--streng")
            self.assertEqual(code, 0)
            self.assertIn("| " + urteil + " |", out)

    def test_wiederholbarkeit_ignoriert_nur_laufmetadaten(self):
        a = ergebnis(log="a", echtzeit_s=2)
        b = ergebnis(log="b", echtzeit_s=8)
        self.assertEqual(self.vergleichen([a], [b], "--wiederholbar")[0], 0)
        b["gold"] = 1
        code, out = self.vergleichen([a], [b], "--wiederholbar")
        self.assertEqual(code, 1)
        self.assertIn("gold", out)

    def test_tickrate_ist_keine_balanceaenderung(self):
        b = dict(ergebnis(), tickrate=30)
        self.assertEqual(self.vergleichen([ergebnis()], [b], "--streng")[0], 1)

    def test_b3_wertet_durchbrueche_vor_rest_hp(self):
        a = dict(ergebnis(), b3=True, leaks=2, leak_hp=10, hp_total=100)
        b = dict(a, rev="def", leaks=1, leak_hp=90)
        code, out = self.vergleichen([a], [b], "--streng")
        self.assertEqual(code, 0)
        self.assertIn("| besser |", out)
        self.assertIn("B3-Zielwert", out)

    def test_b3_katalogwechsel_ist_keine_balanceaenderung(self):
        a = dict(ergebnis(), b3=True, leaks=1, leak_hp=10, hp_total=100,
                 b3_catalog="k1", b3_runner="r1", b3_catalog_version=2)
        code, out = self.vergleichen([a], [dict(a, b3_catalog="k2")], "--streng")
        self.assertEqual(code, 1)
        self.assertIn("B3-Katalog verschieden", out)

    def test_b3_runnerwechsel_verhindert_falsche_wiederholbarkeit(self):
        a = dict(ergebnis(), b3=True, leaks=1, leak_hp=10, hp_total=100,
                 b3_catalog="k1", b3_runner="r1", b3_catalog_version=2)
        b = dict(a, b3_runner="r2")
        self.assertEqual(self.vergleichen([a], [b], "--wiederholbar")[0], 1)
        self.assertEqual(self.vergleichen([a], [b], "--streng")[0], 0)
        self.assertEqual(self.vergleichen([a], [dict(a)], "--wiederholbar")[0], 0)


if __name__ == "__main__":
    unittest.main()
