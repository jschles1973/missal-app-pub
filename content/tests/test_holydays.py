"""US holy days of obligation (task 2.3). Run with `make test`."""
import datetime as dt
import unittest

from missal_content import calendar_of, holydays as H


def of(y, m, d):
    r = calendar_of.days(dt.date(y, m, d), dt.date(y, m, d))
    return H.flag(r)[0]["holy_day"]


class HolyDays(unittest.TestCase):
    def test_lifted_on_saturday_and_monday(self):
        # Jan 1: Saturday in 2022, Monday in 2024, Thursday in 2026.
        self.assertEqual(H.holy_day(dt.date(2022, 1, 1), "OF"), "lifted")
        self.assertEqual(H.holy_day(dt.date(2024, 1, 1), "TLM"), "lifted")
        self.assertEqual(H.holy_day(dt.date(2026, 1, 1), "OF"), "obligation")
        # Aug 15: Saturday in 2026, Monday in 2022, Friday in 2025.
        self.assertEqual(H.holy_day(dt.date(2026, 8, 15), "OF"), "lifted")
        self.assertEqual(H.holy_day(dt.date(2022, 8, 15), "TLM"), "lifted")
        self.assertEqual(H.holy_day(dt.date(2025, 8, 15), "OF"), "obligation")
        # Nov 1: Saturday in 2025, Monday in 2027, Sunday in 2026.
        self.assertEqual(H.holy_day(dt.date(2025, 11, 1), "OF"), "lifted")
        self.assertEqual(H.holy_day(dt.date(2027, 11, 1), "TLM"), "lifted")
        self.assertEqual(H.holy_day(dt.date(2026, 11, 1), "OF"), "obligation")

    def test_christmas_and_immaculate_conception_always_bind(self):
        self.assertEqual(H.holy_day(dt.date(2027, 12, 25), "OF"), "obligation")   # Saturday
        self.assertEqual(H.holy_day(dt.date(2025, 12, 8), "OF"), "obligation")    # Monday
        self.assertEqual(H.holy_day(dt.date(2029, 12, 8), "TLM"), "obligation")   # Saturday

    def test_immaculate_conception_on_a_sunday(self):
        # Modern Mass moves the solemnity to Monday without obligation; 1962 keeps Sunday.
        self.assertIsNone(of(2024, 12, 8))
        self.assertEqual(of(2024, 12, 9), "lifted")
        self.assertEqual(H.holy_day(dt.date(2024, 12, 8), "TLM"), "obligation")

    def test_ascension_on_sunday(self):
        self.assertEqual(of(2026, 5, 17), "obligation")
        self.assertIsNone(of(2026, 5, 14))
        self.assertIsNone(H.holy_day(dt.date(2026, 5, 14), "TLM"))   # 1962 Thursday

    def test_all_souls_is_not_a_holy_day(self):
        self.assertIsNone(of(2026, 11, 2))


if __name__ == "__main__":
    unittest.main()
