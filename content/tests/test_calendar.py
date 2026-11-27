"""The 1962 calendar (task 2.1). Run with `make test`."""
import datetime as dt
import os
import unittest

from missal_content import build, calendar1962 as C
from missal_content.do_data import Library

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCES = os.path.join(HERE, "..", "sources")
LIB = Library(os.path.join(SOURCES, build.PROPERS_ROOT))


def day(y, m, d):
    return C.days(LIB, dt.date(y, m, d), dt.date(y, m, d))[0]


class Dates(unittest.TestCase):
    def test_easter(self):
        self.assertEqual(C.easter(2025), dt.date(2025, 4, 20))
        self.assertEqual(C.easter(2027), dt.date(2027, 3, 28))
        self.assertEqual(C.easter(2038), dt.date(2038, 4, 25))

    def test_week_names(self):
        self.assertEqual(C.getweek(dt.date(2025, 12, 7)), "Adv2")
        self.assertEqual(C.getweek(dt.date(2025, 4, 20)), "Pasc0")
        self.assertEqual(C.getweek(dt.date(2026, 1, 4)), "Nat04")

    def test_leap_year_saints_shift(self):
        self.assertEqual(C.sday(dt.date(2024, 2, 24)), "02-29")
        self.assertEqual(C.sday(dt.date(2024, 2, 25)), "02-24")
        self.assertEqual(C.sday(dt.date(2025, 2, 24)), "02-24")


class TrickyDays(unittest.TestCase):
    """The cases task 2.1 names, and more; numbers cite the 1960 General Rubrics."""

    def check(self, date, cid, rank=None, color=None):
        r = day(*date)
        self.assertEqual(r["celebration_id"], cid, r)
        if rank:
            self.assertEqual(r["rank"], rank, r)
        if color:
            self.assertEqual(r["color"], color, r)
        return r

    def test_annunciation_2027_moves_after_the_easter_octave(self):
        # no. 96a: to the Monday after Low Sunday
        self.check((2027, 3, 25), "tlm.temp.quad6-4")  # Holy Thursday
        self.check((2027, 4, 5), "tlm.sanct.03-25", "I class", "white")

    def test_all_souls_on_a_sunday_moves_to_monday(self):
        # no. 96b
        self.check((2025, 11, 2), "tlm.temp.pent21-0")
        self.check((2025, 11, 3), "tlm.sanct.11-03sec", "I class", "black")

    def test_holy_family_and_holy_name(self):
        # no. 17a-b: Holy Name on the Sunday from Jan 2 to 5, else Jan 2; Holy Family on Epiphany I
        self.check((2026, 1, 11), "tlm.temp.epi1-0")   # Sunday after Epiphany
        self.check((2026, 1, 4), "tlm.temp.nat2-0")    # Sunday between Jan 2 and 5
        self.check((2023, 1, 2), "tlm.temp.nat2-0")    # no such Sunday: Jan 2

    def test_immaculate_conception_beats_the_advent_sunday(self):
        # no. 15
        r = day(2024, 12, 8)
        self.assertEqual(r["celebration_id"], "tlm.sanct.12-08")
        self.assertEqual(r["commemoration"], "tlm.temp.adv2-0")

    def test_september_ember_days(self):
        self.check((2025, 9, 24), "tlm.temp.093-3", "II class", "violet")
        self.check((2025, 9, 27), "tlm.temp.093-6")

    def test_christ_the_king_and_seasons(self):
        self.check((2025, 10, 26), "tlm.sanct.10-dur", "I class")
        self.check((2025, 12, 14), "tlm.temp.adv3-0", color="rose")
        self.check((2025, 4, 18), "tlm.temp.quad6-5", color="black")
        self.check((2025, 6, 8), "tlm.temp.pasc7-0", color="red")

    def test_christmas_offers_three_masses(self):
        self.check((2025, 12, 25), "tlm.sanct.12-25.m1", "I class")

    def test_our_lady_on_saturday(self):
        self.check((2025, 9, 13), "tlm.comm.c10", "IV class")

    def test_us_feast_over_the_missal_saint(self):
        # The US calendar: St Frances Cabrini, with St Didacus commemorated (NC.txt).
        r = self.check((2025, 11, 13), "tlm.sanct.11-13n", "III class")
        self.assertEqual(r["commemoration"], "tlm.sanct.11-13")


class Pack(unittest.TestCase):
    def test_every_day_has_its_propers(self):
        days, cels, _ = build.calendar_and_propers(SOURCES)
        n = (dt.date(2100, 12, 31) - dt.date(2000, 1, 1)).days + 1
        for form in ("TLM", "OF"):
            self.assertEqual(sum(d["form"] == form for d in days), n, form)
        self.assertEqual(build.validate_calendar(days, cels), [])


if __name__ == "__main__":
    unittest.main()
