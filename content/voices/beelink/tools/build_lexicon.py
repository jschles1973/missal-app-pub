"""Turn Latin words into a sherpa-onnx Kokoro lexicon (word + space-separated model tokens)."""
import re, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from church_latin import word_to_ipa

MULTI = {"tʃ": "ʧ", "dʒ": "ʤ", "ts": "ʦ", "dz": "ʣ"}  # Kokoro's single-symbol affricates

def ipa_tokens(ipa):
    out, i = [], 0
    while i < len(ipa):
        two = ipa[i:i+2]
        if two in MULTI:
            out.append(MULTI[two]); i += 2
        else:
            out.append(ipa[i]); i += 1
    return out

import unicodedata

def key(w):
    """The plain spelling the app's text uses: no accents, ae/oe instead of ligatures."""
    w = unicodedata.normalize("NFD", w.lower())
    w = "".join(c for c in w if unicodedata.category(c) != "Mn")
    return w.replace("æ", "ae").replace("œ", "oe")

def words(text):
    """Accented source words (Liber Usualis style: Dóminus, cælis) keyed by plain spelling."""
    found = {}
    for w in re.findall(r"[^\W\d_]+", text):
        lw = w.lower().replace("ae", "æ").replace("oe", "œ") if "ae" in w.lower() or "oe" in w.lower() else w.lower()
        found.setdefault(key(w), lw)
    return sorted(found.items())

if __name__ == "__main__":
    text, out = open(sys.argv[1]).read(), sys.argv[2]
    with open(out, "w") as f:
        for k, w in words(text):
            ipa = word_to_ipa(w, full=1)  # full=1: hiatus vowels (tu-um, ti-a) keep their own beat
            if "æ" in w or "œ" in w:
                ipa = ipa.replace("ɛ", "e")  # ae = clear "ay/eh", not the "el" of elbow (Jason, 2026-12-05)
            f.write(k + " " + " ".join(ipa_tokens(ipa)) + "\n")
    print(open(out).read())
