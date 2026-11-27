"""All 1962 Propers (task 1.4). Run with `make test`."""
import os
import unittest

from missal_content import build, ids, propers, tlm_propers

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "sources", build.PROPERS_ROOT)


def text(cel, slot, variant=0, lang="la"):
    v = cel["variants"][variant]
    s = next(s for s in v["slots"] if s["name"] == slot)
    return " ".join(i[lang] for i in s["items"] if i["t"] == "line")


class Propers(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.cels, cls.report = tlm_propers.build(ROOT)
        cls.by_id = {c["id"]: c for c in cls.cels}

    def test_every_celebration_has_its_propers(self):
        self.assertGreater(len(self.cels), 600)
        self.assertEqual(build.validate([], self.cels), [])
        for c in self.cels:
            for v in c["variants"]:
                names = {s["name"] for s in v["slots"]}
                self.assertEqual(set(propers.REQUIRED) - names, set(), c["id"])
                self.assertTrue(v["preface"], c["id"])

    def test_known_days(self):
        dec8 = self.by_id["tlm.sanct.12-08"]
        self.assertIn("Gaudens gaudébo", text(dec8, "introitus"))
        self.assertIn("Tota pulchra es", text(dec8, "graduale"))
        easter = self.by_id["tlm.temp.pasc0-0"]
        self.assertIn("Víctimæ pascháli", text(easter, "sequentia"))
        self.assertEqual(easter["variants"][0]["preface"], "Pasch")
        for m in ("m1", "m2", "m3"):  # Christmas: three Masses
            self.assertIn(f"tlm.sanct.12-25.{m}", self.by_id)
        self.assertIn("tlm.sanct.01-00", self.by_id)  # Holy Name, a movable date

    def test_seasonal_variants(self):
        # Feb 2 can fall before or after Septuagesima: Alleluia or Tract.
        feb2 = self.by_id["tlm.sanct.02-02"]
        grads = [" ".join(v["seasons"]) + ": " + text(feb2, "graduale", i)
                 for i, v in enumerate(feb2["variants"])]
        self.assertTrue(any("Septuagesimæ" in g and "Allelúja" not in g for g in grads), grads)
        self.assertTrue(any("post Epiphaniam" in g and "Allelúja" in g for g in grads), grads)

    def test_ids_shared_across_variants_and_stable(self):
        a = ids.assign(tlm_propers.id_masses(self.cels), {})
        again, _ = tlm_propers.build(ROOT)
        self.assertEqual(ids.assign(tlm_propers.id_masses(again), a), a)
        feb2 = self.by_id["tlm.sanct.02-02"]
        intro = [[i["id"] for s in v["slots"] if s["name"] == "introitus" for i in s["items"]]
                 for v in feb2["variants"]]
        self.assertTrue(all(x == intro[0] for x in intro), "same Introit, same IDs in every variant")

    def test_report_lists_texts_to_check(self):
        self.assertTrue(all(r.startswith(("joined", "no-en")) for r in self.report))
        self.assertLess(len(self.report), 300)


if __name__ == "__main__":
    unittest.main()
