"""Brief red text (rules/brief_rubrics.yaml): short, attached to real rubrics, stored in the packs."""
import json
import os
import sqlite3
import unittest

from missal_content import brief_rubrics

HERE = os.path.dirname(os.path.abspath(__file__))
PACKS = os.path.join(HERE, "..", "..", "app", "assets", "packs")


class BriefRubrics(unittest.TestCase):
    def setUp(self):
        self.lines, self.texts = brief_rubrics.load()

    def test_every_brief_form_is_short_and_one_line(self):
        for k, v in {**self.lines, **self.texts}.items():
            self.assertIsInstance(v, str, k)
            self.assertLessEqual(len(v), brief_rubrics.LIMIT, k)
            self.assertNotIn("\n", v, k)

    def test_every_line_id_is_a_rubric(self):
        with open(os.path.join(HERE, "..", "ids.lock.json"), encoding="utf-8") as f:
            lock = json.load(f)
        for k in self.lines:
            self.assertIn(k, lock)
            self.assertEqual(lock[k]["kind"], "rub:", k)

    def test_lookup_hide_and_missing(self):
        it = {"id": "x", "en": "Bible text (New American Bible, revised edition): the Lectionary's "
                               "wording may differ slightly, and verse parts are given whole."}
        self.assertEqual(brief_rubrics.brief(it, self.lines, self.texts), "")
        self.assertIsNone(brief_rubrics.brief({"id": "y", "en": "Unknown."}, self.lines, self.texts))
        self.assertEqual(brief_rubrics.brief({"id": "of.ord.sanctus.002", "en": "Kneel."},
                                             self.lines, self.texts), "Kneel.")

    @unittest.skipUnless(os.path.exists(os.path.join(PACKS, "core.sqlite")), "packs not built")
    def test_the_packs_carry_the_brief_forms(self):
        db = sqlite3.connect(os.path.join(PACKS, "core.sqlite"))
        row = db.execute("SELECT brief FROM item WHERE id = 'tlm.ord.collect.004'").fetchone()
        self.assertEqual(row[0], "")
        row = db.execute("SELECT brief FROM item WHERE id = 'tlm.ord.gloria.001'").fetchone()
        self.assertEqual(row[0], "Gloria (not in Advent or Lent).")


if __name__ == "__main__":
    unittest.main()
