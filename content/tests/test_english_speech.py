"""English phone-voice settings (rules/english_speech.yaml, R7.10): the file loads and is complete."""
import json
import os
import tempfile
import unittest

from missal_content import english_speech


class EnglishSpeech(unittest.TestCase):
    def test_file_has_no_errors(self):
        self.assertEqual(english_speech.errors(english_speech.load()), [])

    def test_a_man_and_a_woman(self):
        self.assertEqual([v["id"] for v in english_speech.load()["voices"]], ["man", "woman"])

    def test_online_voice_and_bad_pause_are_reported(self):
        data = {"voices": [{"id": "a", "label": "A", "name": "en-us-x-iom-network"}],
                "pauses_ms": {"sentence": -1, "line": 500}, "words": {"Blessed": "x"}}
        found = english_speech.errors(data)
        self.assertTrue(any("offline" in e for e in found))
        self.assertTrue(any("pause sentence" in e for e in found))
        self.assertTrue(any("lower-case" in e for e in found))

    def test_written_json_matches_yaml(self):
        with tempfile.TemporaryDirectory() as d:
            english_speech.write(d)
            with open(os.path.join(d, english_speech.FILE), encoding="utf-8") as f:
                self.assertEqual(json.load(f), english_speech.load())


if __name__ == "__main__":
    unittest.main()
