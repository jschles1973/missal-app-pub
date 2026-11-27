"""Task 2.2 (modern Mass): every date Nov 30, 2025 to Dec 31, 2028 against the US calendar.

Golden file from tools/usccb_golden.py; deliberate differences in README.md."""
import datetime as dt
import os
import re
import unittest

import yaml

from missal_content import calendar_of, holydays

HERE = os.path.dirname(os.path.abspath(__file__))
GOLDEN = yaml.safe_load(open(os.path.join(HERE, "golden", "usccb_calendar.yaml"), encoding="utf-8"))
PRINTED = {"Solemnity", "Feast", "Memorial"}
# Where the USCCB PDF itself is inconsistent with its other years.
SLIPS = {"2028-04-16": "rank"}  # Easter Sunday printed without "Solemnity" (2026 and 2027 have it)
STOP = set("the of and saint saints st sts blessed bl in on day lord usa his her".split())


def words(t):
    return {w for w in re.findall(r"[a-zà-ÿ]+", t.lower()) if w not in STOP and len(w) > 2}


class Usccb(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        first, last = min(GOLDEN), max(GOLDEN)
        cls.rows = holydays.flag(calendar_of.days(dt.date.fromisoformat(first), dt.date.fromisoformat(last)))

    def test_every_date(self):
        problems = []
        for r in self.rows:
            rank, colors, title, options, holy, cycle = GOLDEN[r["date"]]
            sunday = dt.date.fromisoformat(r["date"]).weekday() == 6
            ours = r["rank"] if r["rank"] in PRINTED else ""
            if ours != rank and SLIPS.get(r["date"]) != "rank":
                problems.append(f"{r['date']} rank: ours {r['rank']}, USCCB {rank or 'none'} ({title})")
            if r["color"] not in re.split(r" or ", colors.split("/")[0]):
                problems.append(f"{r['date']} color: ours {r['color']}, USCCB {colors} ({title})")
            if rank and not words(r["title_en"]) & words(title):
                problems.append(f"{r['date']} title: ours {r['title_en']!r}, USCCB {title!r}")
            printed = [o for o in options if o != "BVM"]
            if len(printed) != len(r["options"]):
                problems.append(f"{r['date']} options: ours {r['options']}, USCCB {printed}")
            if holy != (r["holy_day"] or "") and not (sunday and not holy and r["holy_day"] == "obligation"):
                problems.append(f"{r['date']} holy day: ours {r['holy_day']!r}, USCCB {holy!r}")
            if cycle != r["sunday_cycle"] + r["weekday_cycle"]:
                problems.append(f"{r['date']} cycles: ours {r['sunday_cycle']}{r['weekday_cycle']}, USCCB {cycle}")
        self.assertEqual(problems, [])

    def test_golden_file_covers_three_years(self):
        self.assertEqual(min(GOLDEN), "2025-11-30")
        self.assertEqual(max(GOLDEN), "2028-12-31")
        self.assertEqual(len(GOLDEN), (dt.date(2028, 12, 31) - dt.date(2025, 11, 30)).days + 1)


if __name__ == "__main__":
    unittest.main()
