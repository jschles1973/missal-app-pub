"""Task 1.6a: the modern Mass readings (stand-ins from Douay-Rheims and the Vulgate)."""
import datetime as dt
import os
import unittest

from missal_content import calendar_of, lectionary as L

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCES = os.path.join(HERE, "..", "sources")


class Citations(unittest.TestCase):
    def test_verses_and_chapters(self):
        self.assertEqual(L.parse("Mk 1:14-16"), ("Mk", [(1, 14), (1, 15), (1, 16)]))
        self.assertEqual(L.parse("1 Sm 9:1-2, 4; 10:1a")[1], [(9, 1), (9, 2), (9, 4), (10, 1)])
        self.assertEqual(L.parse("Phlm 9-10")[1], [(1, 9), (1, 10)])  # a book of one chapter
        verses = L.parse("Gn 1:30—2:2")[1]
        self.assertEqual(verses[0], (1, 30))
        self.assertEqual(verses[-2:], [(2, 1), (2, 2)])

    def test_vulgate_numbers(self):
        # NAB Is 9:1 ("The people who walked in darkness") is Vulgate Is 9:2.
        self.assertEqual(L.vulgate("Is", 9, 1), (9, 2))
        self.assertEqual(L.vulgate("Is", 8, 23), (9, 1))
        self.assertEqual(L.vulgate("Jl", 3, 1), (2, 28))
        self.assertEqual(L.vulgate("Mk", 1, 14), (1, 14))
        self.assertEqual(L.vulgate("Ps", 23, 1), (22, 1))
        self.assertEqual(L.vulgate("Ps", 10, 1), (9, 22))
        self.assertEqual(L.vulgate("Ps", 116, 12), (115, 3))
        self.assertEqual(L.vulgate("Ps", 147, 12), (147, 1))
        self.assertEqual(L.vulgate("Est", "C", 12), (14, 1))
        self.assertEqual(L.parse("Est C:12, 14-16")[1], [("C", 12), ("C", 14), ("C", 15), ("C", 16)])

    def test_text(self):
        b = L.Bible(os.path.join(SOURCES, "douay-rheims", "douay-rheims.json"),
                    os.path.join(SOURCES, "vulgate", "vulgate.json"))
        la, en, missing = b.passage("Is 9:1")
        self.assertTrue(en.startswith("The people that walked in darkness"), en)
        self.assertTrue(la.startswith("Populus qui ambulabat"), la)
        self.assertEqual(missing, [])

    def bible(self):
        return L.Bible(os.path.join(SOURCES, "douay-rheims", "douay-rheims.json"),
                       os.path.join(SOURCES, "vulgate", "vulgate.json"),
                       (os.path.join(SOURCES, "douay-rheims-drbo", "DR-Drbo.json"),
                        os.path.join(SOURCES, "clementine-vulgate")))

    def test_psalms(self):
        la, en, missing = self.bible().passage("Ps 116:12-13")
        self.assertTrue(en.startswith("What shall I render to the Lord"), en)
        self.assertTrue(la.startswith("Quid retribuam Domino"), la)
        la, en, missing = self.bible().passage("Ps 147:12")
        self.assertTrue(en.startswith("Praise the Lord, O Jerusalem"), en)
        self.assertEqual(missing, [])

    def test_from_the_fallback_bibles(self):
        """Esther's prayer (Lent, Thursday of week 1) and Malachi 4 are not in the main JSON."""
        la, en, missing = self.bible().passage("Est C:12, 14-16, 23-25")
        self.assertTrue(en.startswith("Queen Esther also"), en)
        self.assertTrue(la.startswith("Esther quoque regina"), la)
        la, en, missing = self.bible().passage("Mal 3:19-20a")
        self.assertTrue(en.startswith("For behold the day shall come"), en)
        self.assertEqual(missing, [])


class EveryDate(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.table = L.load_table()

    def test_the_app_years_have_every_set(self):
        """2025 to 2030 (the app shows last year to next year): no date without readings."""
        gaps = [r["date"] for r in calendar_of.days(dt.date(2025, 1, 1), dt.date(2030, 12, 31))
                if not L.lookup(self.table, r["readings_id"], r["sunday_cycle"], r["weekday_cycle"])]
        self.assertEqual(gaps, [])

    def test_every_date_2000_2100(self):
        """No gaps (a gap would show a note instead; see reports/propers.txt)."""
        gaps = {r["readings_id"] for r in calendar_of.days(dt.date(2000, 1, 1), dt.date(2100, 12, 31))
                if not L.lookup(self.table, r["readings_id"], r["sunday_cycle"], r["weekday_cycle"])}
        self.assertEqual(gaps, set())

    def test_memorials_read_the_weekday(self):
        r = {x["date"]: x for x in calendar_of.days(dt.date(2026, 1, 26), dt.date(2026, 1, 27))}
        self.assertEqual(r["2026-01-26"]["celebration_id"], "of.sanct.01-26")
        self.assertEqual(r["2026-01-26"]["readings_id"], "of.temp.ot3-1")
        self.assertEqual(self.table["of.temp.ot3-1/II"]["cites"], ["2 Sm 5:1-7, 10", "Mk 3:22-30"])

    def test_a_weekday_that_follows_the_sunday_cycle(self):
        # Monday of the 4th week of Easter: Jn 10:11-18 in Year A (Jn 10:1-10 was Sunday's).
        k = L.lookup(self.table, "of.temp.easter4-1", "A", "II")
        self.assertEqual(self.table[k]["cites"][-1], "Jn 10:11-18")
        k = L.lookup(self.table, "of.temp.easter4-1", "B", "I")
        self.assertEqual(self.table[k]["cites"][-1], "Jn 10:1-10")

    def test_every_set_has_a_psalm(self):
        self.assertEqual([k for k, e in self.table.items() if not e.get("psalm")], [])

    def test_palm_sunday_has_the_procession_gospel(self):
        self.assertEqual(L.slot_names("of.temp.palm", 4)[0], "procession_gospel")
        self.assertEqual(len(self.table["of.temp.palm/A"]["cites"]), 4)


if __name__ == "__main__":
    unittest.main()


class LicensedPsalms(unittest.TestCase):
    def test_file_names(self):
        from missal_content import lectionary_licensed as LL
        self.assertEqual(LL.key_of("SOT 4, C.txt"), ("of.temp.ot4-0", ["C"]))
        self.assertEqual(LL.key_of("SOt 25, A.txt"), ("of.temp.ot25-0", ["A"]))
        self.assertEqual(LL.key_of("Epiphany, ABC.txt"), ("of.temp.epiphany", []))
        self.assertEqual(LL.key_of("Immaculate Conception.txt"), ("of.sanct.12-08", []))

    def test_refrain_over_two_lines(self):
        from missal_content import lectionary_licensed as LL
        refrain, stanzas = LL.parse("R. Lord, make us turn to you;\nand we shall be saved.\nO shepherd,\nhearken.\n"
                                    "R. Lord, make us turn to you;\nand we shall be saved.\nRouse your power.\n"
                                    "R. Lord, make us turn to you;\nand we shall be saved.\n")
        self.assertEqual(refrain, "Lord, make us turn to you; and we shall be saved.")
        self.assertEqual(stanzas, [["O shepherd,", "hearken."], ["Rouse your power."]])
