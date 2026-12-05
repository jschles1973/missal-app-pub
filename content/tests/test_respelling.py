"""Latin respelling rules (rules/latin_respelling.yaml, task 11.1): the file loads and is complete."""
import json
import os
import tempfile
import unittest

from missal_content import respelling


class Respelling(unittest.TestCase):
    def test_file_has_no_errors(self):
        self.assertEqual(respelling.errors(respelling.load()), [])

    def test_three_voice_languages(self):
        self.assertEqual(sorted(respelling.load()["languages"]), ["ca", "es", "ro"])

    def test_bad_pattern_is_reported(self):
        data = {"church_latin": [["(", "x"]], "languages": {"ca": {"name": "Catalan"}}}
        found = respelling.errors(data)
        self.assertTrue(any("pattern" in e for e in found))
        self.assertTrue(any("no endings" in e for e in found))

    def test_written_json_matches_yaml(self):
        with tempfile.TemporaryDirectory() as d:
            respelling.write(d)
            with open(os.path.join(d, respelling.FILE), encoding="utf-8") as f:
                self.assertEqual(json.load(f), respelling.load())


if __name__ == "__main__":
    unittest.main()
