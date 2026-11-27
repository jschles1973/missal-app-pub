"""The modern US calendar (task 2.1). Run with `make test`."""
import datetime as dt
import unittest

from missal_content import calendar_of as O

CAL = O.CalendarOF()


def day(y, m, d):
    return O.days(dt.date(y, m, d), dt.date(y, m, d), CAL)[0]


class TrickyDays(unittest.TestCase):
    def check(self, date, cid, rank=None, color=None, options=None):
        r = day(*date)
        self.assertEqual(r["celebration_id"], cid, r)
        if rank:
            self.assertEqual(r["rank"], rank, r)
        if color:
            self.assertEqual(r["color"], color, r)
        if options is not None:
            self.assertEqual(r["options"], options, r)

    def test_epiphany_and_baptism_in_the_us(self):
        self.check((2026, 1, 4), "of.temp.epiphany", "Solemnity")   # Sunday from Jan 2 to 8
        self.check((2026, 1, 11), "of.temp.baptism", "Feast")       # the next Sunday
        self.check((2024, 1, 7), "of.temp.epiphany")
        self.check((2024, 1, 8), "of.temp.baptism")                 # Epiphany on Jan 7: Monday
        self.check((2025, 1, 6), "of.temp.epiphany-1", "Weekday", options=["of.sanct.01-06"])

    def test_annunciation_2027_moves_after_the_easter_octave(self):
        self.check((2027, 3, 25), "of.temp.holy-thursday", "Triduum")
        self.check((2027, 4, 5), "of.sanct.03-25", "Solemnity", "white")

    def test_st_joseph_in_holy_week_moves_before_palm_sunday(self):
        self.check((2035, 3, 19), "of.temp.holy-1")       # Monday of Holy Week
        self.check((2035, 3, 17), "of.sanct.03-19")       # the Saturday before Palm Sunday

    def test_holy_family(self):
        self.check((2026, 12, 27), "of.temp.holy-family")   # the Sunday in the Octave
        self.check((2022, 12, 30), "of.temp.holy-family")   # Christmas on a Sunday: Dec 30
        self.check((2026, 12, 26), "of.sanct.12-26", "Feast", "red")

    def test_advent_weekdays_in_late_november(self):
        # Advent begins Nov 28, 2027: Nov 29 is a Monday of Advent, not "December 29"
        self.check((2027, 11, 29), "of.temp.adv1-1")
        self.check((2027, 12, 17), "of.temp.dec17")

    def test_all_souls_is_kept_even_on_a_sunday(self):
        self.check((2025, 11, 2), "of.sanct.11-02", "Commemoration")
        self.check((2026, 11, 2), "of.sanct.11-02", "Commemoration")

    def test_immaculate_conception_on_an_advent_sunday_moves_to_monday(self):
        self.check((2024, 12, 8), "of.temp.adv2-0", "Sunday")
        self.check((2024, 12, 9), "of.sanct.12-08", "Solemnity")

    def test_john_the_baptist_on_the_sacred_heart_moves_a_day_earlier(self):
        self.check((2022, 6, 24), "of.temp.sacred-heart")
        self.check((2022, 6, 23), "of.sanct.06-24")

    def test_ascension_and_corpus_christi_on_sundays(self):
        self.check((2026, 5, 14), "of.sanct.05-14", "Feast")   # Thursday: St Matthias, not Ascension
        self.check((2026, 5, 17), "of.temp.ascension", "Solemnity")
        self.check((2026, 6, 7), "of.temp.corpus-christi")

    def test_memorials(self):
        # Lent: a memorial may only be commemorated.
        self.check((2025, 3, 7), "of.temp.ash-5", "Weekday", "violet", ["of.sanct.03-07"])
        # Two obligatory memorials on one day are both optional.
        self.check((2025, 6, 28), "of.temp.ot12-6", options=["of.sanct.06-28", "of.sanct.immaculate-heart"])
        # Mary, Mother of the Church prevails.
        self.check((2025, 6, 9), "of.sanct.mary-mother-church", "Memorial")
        # Feasts of the Lord replace an Ordinary Time Sunday; Guadalupe yields to Advent.
        self.check((2026, 8, 6), "of.sanct.08-06", "Feast")
        self.check((2027, 12, 12), "of.temp.adv3-0", "Sunday", "rose")

    def test_us_particulars(self):
        self.check((2023, 1, 23), "of.sanct.01-22", "Day of Prayer", "violet", ["of.sanct.01-23a", "of.sanct.01-23b"])
        self.check((2026, 1, 22), "of.sanct.01-22", "Day of Prayer")
        self.check((2026, 11, 26), "of.temp.ot34-4", options=["of.sanct.thanksgiving"])

    def test_cycles(self):
        self.assertEqual(O.cycles(dt.date(2026, 11, 2)), ("A", "II"))
        self.assertEqual(O.cycles(dt.date(2026, 11, 29)), ("B", "I"))   # 1st Sunday of Advent
        self.assertEqual(O.cycles(dt.date(2025, 6, 1)), ("C", "I"))

    def test_week_numbers_meet_at_christ_the_king(self):
        self.check((2026, 11, 22), "of.temp.christ-king")
        self.check((2026, 11, 28), "of.temp.ot34-6")
        self.check((2026, 2, 17), "of.temp.ot6-2")     # the day before Ash Wednesday

    def test_every_date_has_one_title_per_id(self):
        rows = O.days(dt.date(2000, 1, 1), dt.date(2100, 12, 31), CAL)
        titles = {}
        for r in rows:
            titles.setdefault(r["celebration_id"], set()).add(r["title_en"])
        self.assertEqual([k for k, v in titles.items() if len(v) > 1], [])
        self.assertEqual(len(rows), (dt.date(2101, 1, 1) - dt.date(2000, 1, 1)).days)


if __name__ == "__main__":
    unittest.main()
