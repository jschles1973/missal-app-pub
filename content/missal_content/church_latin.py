"""Church Latin (Liber Usualis rules) to IPA, as Jason approved the Latin voices with (R20.3, task M20).
Moved unchanged from the Beelink tests (Python_test/tools/church_latin.py, sha256 2b10c22c...);
only split into two functions. Symbols follow eSpeak NG's Italian set."""
import re
import unicodedata

VOW = "aeiouyæœ"
FRONT = "eiyæœ"
FUNC = {"et", "in", "ad", "cum", "qui", "non", "sed", "ut", "sub", "est", "es", "de", "ex",
        "a", "per", "pro", "quia", "nos", "te", "me", "se", "ne", "ab", "e"}


def strip(word):
    acc, out = None, []
    for ch in word:
        d = unicodedata.normalize("NFD", ch)
        if len(d) > 1 and d[1] == "́":
            acc = len(out)
        out.append(d[0])
    return "".join(out), acc


def _vowel(w, i, ph):
    """Adds the sound of the vowel at w[i]."""
    c, n = w[i], len(w)
    nxt = lambda k: w[k] if k < n else "#"
    if c == "u" and i > 0 and w[i - 1] in "aq":
        return  # glide handled with q / au
    if c == "u" and i > 1 and w[i - 2:i] == "ng" and nxt(i + 1) in VOW:
        ph.append(("w", None)); return
    if c == "i" and i == 0 and nxt(1) in VOW and nxt(1) != "i":
        ph.append(("j", None)); return
    v = {"æ": "e", "œ": "e", "y": "i"}.get(c, c)
    ph.append((v, i))
    if c == "a" and nxt(i + 1) == "u":
        ph.append(("u", None))


def _sounds(w, acc):
    """(symbol, letter index or None for a consonant) for each sound of the plain word w."""
    ph = []
    i, n = 0, len(w)
    nxt = lambda k: w[k] if k < n else "#"
    while i < n:
        c = w[i]
        if c in VOW:
            _vowel(w, i, ph); i += 1; continue
        two = w[i:i + 2]
        if c == "h":
            i += 1; continue
        if two in ("ch", "th", "ph", "rh"):
            ph.append(({"ch": "k", "th": "t", "ph": "f", "rh": "ɾ"}[two], None)); i += 2; continue
        if two == "qu":
            ph += [("k", None), ("w", None)]; i += 2; continue
        if two == "gn":
            ph += [("ɲ", None), ("ː", None)] if i > 0 else [("ɲ", None)]; i += 2; continue
        if two == "sc" and nxt(i + 2) in FRONT:
            ph += [("ʃ", None), ("ː", None)] if i > 0 else [("ʃ", None)]; i += 2; continue
        if two == "xc" and nxt(i + 2) in FRONT:
            ph += [("k", None), ("ʃ", None)]; i += 2; continue
        if two == "cc" and nxt(i + 2) in FRONT:
            ph += [("t", None), ("ʃ", None), ("ː", None)]; i += 2; continue
        if c == "c":
            ph += [("t", None), ("ʃ", None)] if nxt(i + 1) in FRONT else [("k", None)]; i += 1; continue
        if c == "g":
            ph += [("d", None), ("ʒ", None)] if nxt(i + 1) in FRONT else [("ɡ", None)]; i += 1; continue
        if c == "t" and nxt(i + 1) == "i" and nxt(i + 2) in VOW and (i == 0 or w[i - 1] not in "stx") \
                and acc != i + 1:
            ph += [("t", None), ("s", None)]; i += 1; continue
        if c == "x":
            if i == 1 and w[0] == "e" and nxt(i + 1) in VOW:
                ph += [("ɡ", None), ("z", None)]
            else:
                ph += [("k", None), ("s", None)]
            i += 1; continue
        if c == "z":
            ph += [("d", None), ("z", None)]; i += 1; continue
        if c == "j":
            ph.append(("j", None)); i += 1; continue
        if c == "r":  # a light tap, never a rolled r (Jason, 2026-11-15)
            if not (i > 0 and w[i - 1] == "r"):
                ph.append(("ɾ", None))
            i += 1
            continue
        if c.isalpha():
            if i > 0 and w[i - 1] == c and c not in VOW:
                ph.append(("ː", None))
            else:
                ph.append((c, None))
        i += 1
    return ph


def word_to_ipa(raw, full=0, long=0):
    w, acc = strip(raw.lower())
    if w in ("mihi", "nihil"):
        w = w.replace("h", "k")
    ph = _sounds(w, acc)
    vows = [k for k, (s, li) in enumerate(ph) if li is not None]
    if not vows:
        return "".join(s for s, _ in ph)
    if acc is not None:
        stressed = next(k for k in vows if ph[k][1] == acc)
    elif len(vows) == 1:
        stressed = None if w in FUNC else vows[0]
    else:
        stressed = vows[-2]
    sec = set()
    hiat = {k for j, k in enumerate(vows) if j > 0 and vows[j - 1] == k - 1}
    if full >= 1:  # hiatus vowels and the opening syllable of long words get a secondary stress
        sec |= {k for j, k in enumerate(vows) if j > 0 and vows[j - 1] == k - 1}
        if len(vows) >= 4 and vows[0] != stressed:
            sec.add(vows[0])
    if full >= 2:
        sec |= set(vows)
    sec.discard(stressed)
    out = []
    for k, (s, li) in enumerate(ph):
        if k in sec:
            out.append("ˌ")
        if k == stressed:
            out.append("ˈ")
            s = {"e": "ɛ", "o": "ɔ"}.get(s, s)
        out.append(s)
        if li is not None and (long == 2 or (long == 3 and k != stressed) or (long == 1 and (k == stressed or k in hiat or k in sec))):
            out.append(s)  # a doubled vowel holds longer than the length mark in this voice
    return "".join(out)


def text_to_ipa(text, full=0, long=0):
    out, word = [], ""
    for ch in text + " ":
        if ch.isalpha() or unicodedata.normalize("NFD", ch)[0].isalpha():
            word += ch
        else:
            if word:
                out.append(word_to_ipa(word, full, long)); word = ""
            out.append(ch)
    return "".join(out).strip()


def syllables(raw):
    """Number of vowel nuclei, by the same rules as word_to_ipa (diphthong au, qu, ngu, initial i)."""
    ipa = word_to_ipa(raw, 0, 0)
    return max(1, len(re.findall(r"au|[aeiouɛɔ]", ipa)))
