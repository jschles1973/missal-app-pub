"""The Solemn Blessings import (roman_missal/blessings.py, R3.25). Run with `make test`.
Unit tests use made-up words; the real Missal check runs only when `make fetch` has run."""
import os
import unittest

from missal_content import roman_missal as rm
from missal_content.roman_missal import blessings

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCE = os.path.join(HERE, "..", "sources", rm.FILE)

MADE_UP = """SOLEMN BLESSINGS
1. Advent
May the light keep you.
R. Amen.
676 THE ORDER OF MASS
And may the blessing of almighty God, the Father, and the Son, ¥ and the Holy
Spirit, come down on you and remain with you for ever.
R. Amen.
II. ON FEASTS
2. The Nativity of the Lord
May the * child bless you.
R. Amen.
PRAYERS OVER THE PEOPLE""".splitlines()


class Parsing(unittest.TestCase):
    def test_numbers_titles_and_parts(self):
        got = blessings.read(MADE_UP)
        self.assertEqual([(n, t) for n, t, _ in got], [(1, "Advent"), (2, "The Nativity of the Lord")])
        self.assertEqual(got[0][2], ["May the light keep you.", blessings.FINAL])
        self.assertEqual(got[1][2], ["May the ✠ child bless you."])

    def test_no_section_means_no_blessings(self):
        self.assertEqual(blessings.read(["Collect", "R. Amen."]), [])

    def test_forms_only_for_blessings_with_a_rule(self):
        dv = [dict(t="line", who="P", en="The Lord be with you."), dict(t="line", who="℟", en="And with your spirit.")]
        amen = dict(t="line", who="℟", en="Amen.")
        out = blessings.forms(blessings.read(MADE_UP), dv, amen, {2: {}})
        self.assertEqual([s["name"] for s in out], ["Blessing~Nativity of the Lord: Solemn Blessing#solemn-2"])
        self.assertEqual([i["who"] for i in out[0]["items"]], ["P", "℟", "D", "P", "℟"])


@unittest.skipUnless(os.path.exists(SOURCE), "the Roman Missal is not fetched (make fetch)")
class RealMissal(unittest.TestCase):
    def test_all_twenty_end_with_the_blessing_of_almighty_god(self):
        with open(SOURCE, encoding="utf-8") as f:
            got = blessings.read(f.read().splitlines())
        self.assertEqual([n for n, _, _ in got], list(range(1, 21)))
        for n, title, parts in got:
            self.assertEqual(parts[-1], blessings.FINAL, title)
            self.assertGreaterEqual(len(parts), 2, title)


if __name__ == "__main__":
    unittest.main()
