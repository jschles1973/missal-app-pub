"""The Latin voices' word lists (R20.3, task M20): same sounds as the lists Jason approved by ear."""
import os
import unittest

import yaml

from missal_content import latin_words as lw
from missal_content.church_latin import word_to_ipa

HERE = os.path.dirname(os.path.abspath(__file__))
PRAYERS = os.path.join(HERE, "..", "prayers", "prayers.yaml")


def texts():
    with open(PRAYERS, encoding="utf-8") as f:
        return lw.latin_texts(yaml.safe_load(f)["prayers"])


class LatinWords(unittest.TestCase):
    def test_pater_noster_matches_the_approved_beelink_list(self):
        words, _ = lw.kokoro_list(texts(), lw.load_fixes())
        with open(os.path.join(HERE, "golden", "latin_words_pater_noster.txt"), encoding="utf-8") as f:
            approved = dict(line.rstrip("\n").split(" ", 1) for line in f if line.strip())
        self.assertEqual({k: " ".join(words[k]) for k in approved}, approved)

    def test_no_word_is_read_two_ways(self):
        self.assertEqual(lw.kokoro_list(texts(), lw.load_fixes())[1], [])

    def test_every_word_has_sounds_for_both_engines(self):
        words, _ = lw.kokoro_list(texts(), lw.load_fixes())
        sounds = lw.piper_map(texts())
        for t in texts():
            for w in lw.WORD.findall(t):
                self.assertIn(lw.plain(w), words)
                self.assertIn(w.lower(), sounds)

    def test_tuum_fix_is_for_kokoro_only(self):
        words, _ = lw.kokoro_list(["regnum tuum"], lw.load_fixes())
        self.assertEqual(words["tuum"], "t ˈ u w u m".split())
        self.assertEqual(lw.piper_map(["regnum tuum"])["tuum"], "tˈuˌum")

    def test_ae_is_a_clear_e_and_affricates_are_one_symbol(self):
        self.assertEqual(lw.plain("Cælis"), "caelis")
        self.assertEqual(lw.sounds("cælis"), "tʃˈelis")
        self.assertEqual(lw.tokens("tʃˈelis"), ["ʧ", "ˈ", "e", "l", "i", "s"])

    def test_a_symbol_kokoro_lacks_is_an_error(self):
        self.assertEqual(lw.errors({"x": ["a", "ʧ"]}, {"a", "ʧ"}), [])
        self.assertEqual(len(lw.errors({"x": ["a", "q"]}, {"a"})), 1)
        self.assertEqual(lw.errors({"x": ["q"]}, None), [])

    def test_rules_keep_their_beelink_results(self):
        self.assertEqual(word_to_ipa("sanctificétur", full=1), "sˌanktifitʃˈɛtuɾ")
