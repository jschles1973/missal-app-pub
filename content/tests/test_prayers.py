"""Prayers pack (task 1.7) and the size check (task 1.9). Run with `make test`."""
import os
import tempfile
import unittest

from missal_content import build

# R7.4: the prayers the Library must have, by id in prayers/prayers.yaml.
REQUIRED = ["sign", "pater", "ave", "gloria", "credo", "contrition", "salve", "michael", "fatima",
            "rosaryclose", "memorare", "angelus", "regina", "angel", "anima", "gracebefore",
            "graceafter", "requiem", "veni", "morning", "acts"]


class Prayers(unittest.TestCase):
    def test_every_required_prayer_is_present_with_a_source(self):
        ps = {p["id"]: p for p in build.prayers()}
        for pid in REQUIRED:
            self.assertIn(pid, ps)
            self.assertTrue(ps[pid]["source"], pid)
        self.assertEqual(build.validate_prayers(list(ps.values())), [])

    def test_a_prayer_without_a_source_fails(self):
        ps = build.prayers()
        ps[0]["source"] = ""
        self.assertTrue(build.validate_prayers(ps))


class Size(unittest.TestCase):
    def test_over_the_limit_fails(self):
        with tempfile.NamedTemporaryFile() as f:
            f.write(b"x" * 2048)
            f.flush()
            self.assertIsNone(build.check_size([f.name], limit=4096))
            self.assertIn("over the", build.check_size([f.name], limit=1024))


if __name__ == "__main__":
    unittest.main()
