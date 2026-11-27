"""The 1962 Prefaces (Ordo/Prefationes.txt). Run with `make test`."""
import os
import unittest

from missal_content import build, tlm_prefaces, tlm_propers

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "sources", build.PROPERS_ROOT)


def line(cel):
    return cel["variants"][0]["slots"][0]["items"][0]


class Prefaces(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.cels, _ = tlm_propers.build(ROOT)
        used = {v["preface"] for c in cls.cels for v in c["variants"]}
        cls.prefaces, cls.keys = tlm_prefaces.build(ROOT, used)
        cls.by_id = {c["id"]: c for c in cls.prefaces}

    def test_every_proper_variant_has_its_preface(self):
        for c in self.cels:
            for v in c["variants"]:
                key = self.keys.get(v["preface"], v["preface"])
                self.assertIn(f"tlm.prefatio.{key}", self.by_id, c["id"])

    def test_the_common_prefaces_are_all_there(self):
        for name in ("Communis", "Trinitate", "Nat", "Epi", "Quad", "Quad5", "Pasch", "Asc",
                     "Spiritu", "Maria", "Joseph", "Apostolis", "Defunctorum"):
            it = line(self.by_id[f"tlm.prefatio.{name}"])
            self.assertTrue(it["la"].startswith("Vere dignum"), name)
            self.assertTrue(it["en"].startswith("It is truly"), name)
            self.assertNotIn("*", it["la"] + it["en"], name)
            self.assertEqual((it["who"], it["voice"]), ("P", "aloud"))

    def test_the_feast_word_is_filled_in(self):
        it = line(self.by_id["tlm.prefatio.Maria-nativitate"])
        self.assertIn("Et te in Nativitáte beátæ Maríæ", it["la"])
        self.assertIn("in the Nativity of the Blessed Mary", it["en"])
        it = line(self.by_id["tlm.prefatio.Maria-conceptione-immaculata"])
        self.assertIn("in Conceptióne immaculáta beátæ", it["la"])

    def test_easter_keeps_the_everyday_words(self):
        it = line(self.by_id["tlm.prefatio.Pasch"])
        self.assertIn("sed in hoc potíssimum gloriósius", it["la"])
        self.assertNotIn("nocte", it["la"])
        self.assertIn("especially in this season when Christ", it["en"])


if __name__ == "__main__":
    unittest.main()
