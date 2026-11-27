"""Task 2.2 (1962): every fixed date against the 1962 Missal's Calendarium, 2000-2100.

Golden file typed from the Calendarium; what is checked is in README.md."""
import collections
import datetime as dt
import os
import unittest

import yaml

from missal_content import build, calendar1962 as C
from missal_content.do_data import Library

HERE = os.path.dirname(os.path.abspath(__file__))
GOLDEN = yaml.safe_load(open(os.path.join(HERE, "golden", "calendarium_1962.yaml"), encoding="utf-8"))
CLASS = {1: "I class", 2: "II class", 3: "III class"}

# Where the date's Mass comes from another file than Sancti/MM-DD.
FILES = {
    "08-08": "Sancti/08-09",             # St John Vianney keeps DO's old file name
    "12-28": "Tempora/Nat28", "12-29": "Tempora/Nat29",   # the Octave days are Tempora files
    "12-30": "Tempora/Nat30", "12-31": "Tempora/Nat31",
}
# St Peter's or St Paul's commemoration is inside the Mass's prayers (Rubricae generales 110).
INSEPARABLE = {"01-25", "06-30", "02-22"}
# Lenten ferias outrank III class feasts (no. 25a); Divinum Officium keeps Jan 7-12 as Sancti.
LENT = {"03-10", "03-12", "03-17", "03-18", "03-21", "03-24", "03-27", "03-28"}
FERIA_FILES = {"01-11"}
# US calendar (Jason, 2026-11-02): date -> 1962 saint it makes a commemoration; see README.md.
US = {
    "04-28": "Sancti/04-28", "05-13": "Sancti/05-13", "05-21": None, "05-22": None,
    "06-03": None, "06-22": "Sancti/06-22", "07-06": None, "07-09": None,
    "07-24": "Sancti/07-24r", "08-09": "Sancti/08-09t", "09-09": "Sancti/09-09",
    "09-20": "Sancti/09-20", "09-23": "Sancti/09-23", "09-26": "Sancti/09-26",
    "10-25": "Sancti/10-25", "11-03": None, "11-13": "Sancti/11-13", "12-09": None, "12-12": None,
}


def is_file(got, want):
    """The file or a variant of it, but not the US feast on the same date (Sancti/11-13n)."""
    got = got or ""
    return got.startswith(want) and not got[len(want):].startswith("n")


def _rows():
    lib = Library(os.path.join(HERE, "..", "sources", build.PROPERS_ROOT))
    by = collections.defaultdict(list)
    for r in C.days(lib, dt.date(2000, 1, 1), dt.date(2100, 12, 31)):
        by[r["date"][5:]].append(r)
    return by


class Calendarium(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.by = _rows()

    def test_every_fixed_date(self):
        problems = []
        for md, (cls_, title, comms) in GOLDEN.items():
            rows = self.by[md]
            f = FILES.get(md, f"Sancti/{md}")
            own = [r for r in rows if is_file(r["file"], f)]
            if cls_ == "c" or md in LENT or US.get(md):
                if md in FERIA_FILES:
                    own = [r for r in own if r["rank"] != "IV class"]
                commemorated = [r for r in rows if is_file(r["commemoration_file"], f"Sancti/{md}")
                                or is_file(r["file"], f"Sancti/{md}")]
                if own:
                    problems.append(f"{md} {title}: printed as a commemoration, kept as {own[0]['rank']}")
                elif not commemorated:
                    problems.append(f"{md} {title}: never commemorated")
                continue
            if not own:
                problems.append(f"{md} {title}: never kept")
                continue
            ranks = collections.Counter(r["rank"] for r in own)
            if ranks.most_common(1)[0][0] != CLASS[cls_]:
                problems.append(f"{md} {title}: {dict(ranks)}, printed {CLASS[cls_]}")
            if comms and md not in INSEPARABLE and md not in US and not any(r["commemoration"] for r in own):
                problems.append(f"{md} {title}: printed with a commemoration, never has one")
        self.assertEqual(problems, [])

    def test_us_feasts(self):
        problems = []
        for md, displaced in US.items():
            own = [r for r in self.by[md] if r["file"] == f"Sancti/{md}n"]
            if not own:
                problems.append(f"{md}: US feast never kept")
                continue
            if {r["rank"] for r in own} != {"III class"}:
                problems.append(f"{md}: {collections.Counter(r['rank'] for r in own)}")
            if displaced and any(r["commemoration_file"] != displaced for r in own):
                problems.append(f"{md}: {displaced} not always commemorated")
        self.assertEqual(problems, [])

    def test_golden_file_covers_the_year(self):
        self.assertEqual(len(GOLDEN), 275)
        self.assertIn("12-31", GOLDEN)


if __name__ == "__main__":
    unittest.main()
