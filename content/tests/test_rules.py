"""Tagging rules and hand corrections in YAML (task 1.5). Run with `make test`."""
import os
import unittest

from missal_content import build, rules, tlm_dec08

HERE = os.path.dirname(os.path.abspath(__file__))
DO = os.path.join(HERE, "..", "sources", "divinum-officium")


def find(mass, section, starts):
    sec = next(s for s in mass["sections"] if s["name"] == section)
    return next(i for i in sec["items"] if (i.get("la") or "").startswith(starts))


class Rules(unittest.TestCase):
    def test_every_rule_matches_something(self):
        report = []
        build.masses(os.path.join(HERE, "..", "sources"), report)
        self.assertIn("Rules that matched nothing: none", report)

    def test_coverage_reports_the_whole_ordinary(self):
        report = []
        ms = build.masses(os.path.join(HERE, "..", "sources"), report)
        tlm = ms[0]["data"]
        for sec in tlm["sections"]:
            self.assertTrue(any(r.startswith(sec["name"] + " |") for r in report), sec["name"])

    def test_a_yaml_correction_takes_effect(self):
        r = rules.Rules("tlm")
        r.data["corrections"].append({"when": {"section": "credo", "starts": "Credo in unum Deum"},
                                      "set": {"pos": "gospel"}})
        mass = {"sections": tlm_dec08.build(DO, r)["sections"]}
        self.assertEqual(find(mass, "Credo", "Credo in unum Deum")["pos"], "gospel")

    def test_a_voice_rule_takes_effect(self):
        r = rules.Rules("tlm")
        r.data["voice"].append({"when": {"section": "kyrie"}, "set": "sung"})
        mass = tlm_dec08.build(DO, r)
        r.tag_voice(mass)
        self.assertEqual(find(mass, "Kyrie", "Kýrie")["voice"], "sung")

    def test_unknown_condition_is_an_error(self):
        r = rules.Rules("tlm")
        with self.assertRaises(ValueError):
            r.matches({"colour": "red"}, {"la": "x"}, "Kyrie")


if __name__ == "__main__":
    unittest.main()
