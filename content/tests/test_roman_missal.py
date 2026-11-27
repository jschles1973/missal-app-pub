"""The Roman Missal import (missal_content/roman_missal/). Run with `make test`.

The unit tests use small made-up texts. The checks on the real Missal run only when
`make fetch` has downloaded its text layer (it is never committed)."""
import datetime as dt
import os
import unittest

from missal_content import build, calendar_of, roman_missal as rm

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCE = os.path.join(HERE, "..", "sources", rm.FILE)


class Parsing(unittest.TestCase):
    def test_headings_and_rubrics_that_start_like_them(self):
        self.assertTrue(rm.heading("Entrance Antiphon"))
        self.assertTrue(rm.heading("75. Communion Antiphon"))
        self.assertTrue(rm.heading("Collect"))
        self.assertIsNone(rm.heading("Collect is said with the long conclusion."))
        self.assertIsNone(rm.heading("Prayer over the Offerings may be said"))

    def test_citations(self):
        self.assertEqual(rm.clean_cite("Cf.1 Jn 4:16"), "Cf. 1 Jn 4: 16")
        self.assertEqual(rm.clean_cite("Is 61:10"), "Is 61: 10")
        self.assertEqual(rm.clean_cite("Cf. 2 Tm 4: 8"), "Cf. 2 Tm 4: 8")
        self.assertIsNone(rm.clean_cite("iFe22"))  # garbled: typed in roman_missal.yaml instead

    def test_drop_capitals_and_misread_words(self):
        self.assertEqual(rm.fix_text("tis truly right and just", {}), "It is truly right and just")
        self.assertEqual(rm.fix_text("IL ord, we pray", {}), "Lord, we pray")
        self.assertEqual(rm.fix_text("that we may pattake", {"pattake": "partake"}), "that we may partake")

    def test_preface_titles_with_misread_numerals(self):
        self.assertEqual(rm._preface_title("PREFACE Il OF ADVENT"), "Preface II of Advent")
        self.assertEqual(rm._preface_title("PREFACE | OF LENT"), "Preface I of Lent")

    def test_preface_paragraphs(self):
        body = [rm.Line(1, "It is truly right and just,", 1, 0), rm.Line(2, "always and everywhere.", 1, 0),
                rm.Line(3, "For he came.", 1, 1), rm.Line(4, "and he will come again.", 1, 1)]
        self.assertEqual(rm.paragraphs(body, {}),
                         ["It is truly right and just, always and everywhere.",
                          "For he came. and he will come again."])

    def test_orations_split_before_the_conclusion(self):
        b = rm.Builder({}, {})
        p = rm.Part("collect", None, ["O God, who made us,", "grant us peace.",
                                      "Through Christ our Lord."], None, (1, 1))
        items = b.oration_items(p)
        self.assertEqual([(i["who"], i["en"]) for i in items],
                         [("P", "O God, who made us, grant us peace."), ("P", "Through Christ our Lord."),
                          ("℟", "Amen.")])


@unittest.skipUnless(os.path.exists(SOURCE), "the Roman Missal is not fetched (make fetch)")
class RealMissal(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        days = calendar_of.days(dt.date(2000, 1, 1), dt.date(2100, 12, 31))
        cls.titles = build.modern_titles(days)
        cels, cls.report = rm.build(SOURCE, cls.titles)
        cls.cels = rm.id_items(cels)
        cls.by_id = {c["id"]: c for c in cls.cels}

    def slots(self, cid, variant=0):
        return {s["name"]: s["items"] for s in self.by_id[cid]["variants"][variant]["slots"]}

    def test_coverage(self):
        # Every modern celebration has its Mass but Holy Saturday and the saints added after 2011.
        missing = {cid for cid in self.titles if "of.missal." + cid[3:] not in self.by_id}
        self.assertIn("of.temp.holy-saturday", missing)
        self.assertLessEqual(len(missing), 14, sorted(missing))

    def test_immaculate_conception(self):
        s = self.slots("of.missal.sanct.12-08")
        self.assertEqual(s["entrance"][0]["en"], "Is 61: 10")
        self.assertTrue(s["collect"][0]["en"].startswith("O God, who by the Immaculate Conception"))
        self.assertEqual(s["collect"][-1]["en"], "Amen.")
        self.assertEqual(s["preface"][0]["en"], "Preface: The mystery of Mary and the Church")
        self.assertTrue(s["preface"][1]["en"].startswith("It is truly right and just"))
        self.assertTrue(s["postcommunion"][0]["en"].startswith("May the Sacrament we have received, O Lord our God,"))

    def test_variants(self):
        self.assertEqual([v["seasons"] for v in self.by_id["of.missal.temp.christmas"]["variants"]],
                         [["vigil"], ["night"], ["dawn"], ["day"]])
        self.assertEqual([v["seasons"] for v in self.by_id["of.missal.sanct.11-02"]["variants"]],
                         [["1"], ["2"], ["3"]])

    def test_items(self):
        for c in self.cels:
            self.assertEqual(c["pack"], "of-ordinary-en")
            for v in c["variants"]:
                for s in v["slots"]:
                    self.assertIn(s["name"].split("~")[0], rm.SLOTS, c["id"])
                    self.assertTrue(any(i["t"] == "line" for i in s["items"]), (c["id"], s["name"]))
                    for i in s["items"]:
                        self.assertEqual(i["source"], "roman-missal")
                        self.assertTrue(i["en"].strip(), (c["id"], s["name"]))
                        self.assertNotIn("Gloria in excelsis", i["en"], c["id"])


if __name__ == "__main__":
    unittest.main()
