"""The Latin voices' word lists for every Latin word in the Library prayers (R20.3, task M20):
latin_words.txt for Kokoro (plain spelling, then its sound tokens) and latin_sounds.json for Piper
(each spelling as written, then its sounds). Made by the Beelink recipe (build_lexicon.py, piper_samples.py)."""
import json
import os
import re
import unicodedata

import yaml

from .church_latin import word_to_ipa
from .rules import HERE

WORDS, SOUNDS = "latin_words.txt", "latin_sounds.json"
FIXES = os.path.join(HERE, "latin_word_fixes.yaml")
AFFRICATES = {"tʃ": "ʧ", "dʒ": "ʤ", "ts": "ʦ", "dz": "ʣ"}  # Kokoro's single-symbol affricates
WORD = re.compile(r"[^\W\d_]+")


def plain(word):
    """The spelling Kokoro is given: lower case, no accents, ae and oe for the ligatures."""
    w = unicodedata.normalize("NFD", word.lower())
    w = "".join(c for c in w if unicodedata.category(c) != "Mn")
    return w.replace("æ", "ae").replace("œ", "oe")


def written(word):
    """The spelling the rules read: lower case, with ae and oe as ligatures (piper_samples.py)."""
    w = word.lower()
    return w.replace("ae", "æ").replace("oe", "œ") if "ae" in w or "oe" in w else w


def sounds(word):
    """A word's sounds; full=1 keeps hiatus vowels apart, and æ/œ say a clear e (Jason, 2026-12-05)."""
    w = written(word)
    ipa = word_to_ipa(w, full=1)
    return ipa.replace("ɛ", "e") if "æ" in w or "œ" in w else ipa


def tokens(ipa):
    out, i = [], 0
    while i < len(ipa):
        if ipa[i:i + 2] in AFFRICATES:
            out.append(AFFRICATES[ipa[i:i + 2]]); i += 2
        else:
            out.append(ipa[i]); i += 1
    return out


def latin_texts(prayers):
    return [ln["la"] for p in prayers for ln in p["lines"] if ln.get("la")]


def load_fixes(path=FIXES):
    with open(path, encoding="utf-8") as f:
        return yaml.safe_load(f)["kokoro"] or {}


def kokoro_list(texts, fixes):
    """{plain spelling: tokens}; the first spelling met wins, as in build_lexicon.py; also the clashes."""
    found, clashes = {}, []
    for t in texts:
        for w in WORD.findall(t):
            k, ipa = plain(w), sounds(w)
            if k not in found:
                found[k] = ipa
            elif found[k] != ipa and k not in fixes:
                clashes.append(f"{k}: {found[k]} kept, {ipa} ({w}) read the same way")
    out = {k: tokens(v) for k, v in sorted(found.items())}
    out.update({k: v.split() for k, v in fixes.items() if k in out})
    return out, sorted(set(clashes))


def piper_map(texts):
    """{lower-case spelling as written: sounds} for the phoneme codes the Piper voices take."""
    return {w.lower(): sounds(w) for t in texts for w in sorted(WORD.findall(t))}


def errors(words, kokoro_tokens):
    """Sounds Kokoro would drop without a word (it skips symbols it lacks)."""
    if kokoro_tokens is None:
        return []
    return [f"latin word list: {k} has {t!r}, which Kokoro lacks"
            for k, ts in words.items() for t in ts if t not in kokoro_tokens]


def read_tokens(path):
    """The symbols in a sherpa-onnx tokens.txt, or None when the voices are not made yet."""
    if not os.path.exists(path):
        return None
    with open(path, encoding="utf-8") as f:
        return {line.rsplit(" ", 1)[0] for line in f.read().split("\n") if line.strip()}


def write(out, words, sound_map):
    with open(os.path.join(out, WORDS), "w", encoding="utf-8") as f:
        f.write("".join(f"{k} {' '.join(v)}\n" for k, v in words.items()))
    with open(os.path.join(out, SOUNDS), "w", encoding="utf-8") as f:
        json.dump(dict(sorted(sound_map.items())), f, ensure_ascii=False, indent=0)
