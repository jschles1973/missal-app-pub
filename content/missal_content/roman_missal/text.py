"""Roman Missal import, part 1: the scan's text lines, citations and hand fixes.
See README.md in this folder."""
import os
import re

HERE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FIXES = os.path.join(HERE, "rules", "roman_missal.yaml")
SOURCE = "roman-missal"
FILE = os.path.join("roman-missal", "roman-missal-2011.txt")

# Slots, in Mass order, as the build thread and the app name them.
SLOTS = ("entrance", "collect", "offerings", "preface", "communion", "postcommunion", "people")
HEADINGS = {
    "Entrance Antiphon": "entrance", "Collect": "collect", "Prayer over the Offerings": "offerings",
    "Communion Antiphon": "communion", "Prayer after Communion": "postcommunion",
    "Prayer over the People": "people",
}
SLOT_RE = re.compile(r"^(?:\d+\.\s+)?(Entrance Antiphon|Collect|Prayer over the Offerings|Communion Antiphon|"
                     r"Prayer after Communion|Prayer over the People)\b(?: for optional use)?:?\s*(.*)$")
ORATIONS = {"collect", "offerings", "postcommunion", "people"}


def heading(s):
    """The slot whose printed heading s is, or None (a rubric that merely starts with the word)."""
    m = SLOT_RE.match(s)
    if not m:
        return None
    rest = m.group(2)
    if rest and re.match(r"(with|is|are|of|and|in|the|from|may|to|or|for|which|that|at|on|as|said|sung)\b", rest):
        return None
    if rest and HEADINGS[m.group(1)] in ORATIONS and not rest[0].isupper():
        return None
    return m
CONCLUSION = re.compile(r"(for ever and ever|Christ our Lord|for all the ages of ages)\.\s*$")
HEADER = re.compile(r"^(\d{1,4}\.? [A-Z][A-Z ,'’\-:\[\]()]+|[A-Z][A-Z ,'’\-:\[\]()]+ \d{1,4}|\d{1,4})$")
CITE = re.compile(r"^(Cf\.|Ce |See )?\s*([123] ?)?[A-Z][a-z]{0,4}\.? ?\d+ ?(\(\d+\))?:")
WEEKDAYS = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
ORDINALS = ["FIRST", "SECOND", "THIRD", "FOURTH", "FIFTH", "SIXTH", "SEVENTH", "EIGHTH", "NINTH", "TENTH",
            "ELEVENTH", "TWELFTH", "THIRTEENTH", "FOURTEENTH", "FIFTEENTH", "SIXTEENTH", "SEVENTEENTH",
            "EIGHTEENTH", "NINETEENTH", "TWENTIETH"]
MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September",
          "October", "November", "December"]


def ordinal_number(word):
    """'TWENTY-THIRD' -> 23."""
    word = word.upper()
    if word in ORDINALS:
        return ORDINALS.index(word) + 1
    tens = {"TWENTY": 20, "THIRTY": 30, "TWENTIETH": 20, "THIRTIETH": 30}
    if word in tens:
        return tens[word]
    a, _, b = word.partition("-")
    return tens[a] + ORDINALS.index(b) + 1


# --- Reading the text layer -------------------------------------------------------------

class Line:
    __slots__ = ("n", "text", "page", "gap")

    def __init__(self, n, text, page, gap):
        self.n, self.text, self.page, self.gap = n, text, page, gap  # gap: blank lines before

    def __repr__(self):
        return f"{self.n}:{self.text!r}"


def read_lines(path):
    """The text layer as Lines, without running heads, page numbers or blank lines."""
    with open(path, encoding="utf-8") as f:
        raw = f.read().split("\n")
    out, page, gap = [], 0, 0
    for n, s in enumerate(raw, 1):
        s = s.strip()
        if not s:
            gap += 1
            continue
        if HEADER.match(s):
            num = int(re.search(r"\d+", s).group())
            if s.isdigit():  # a page number alone, at the foot of a page
                if page <= num <= page + 3:
                    page = num + 1
            elif num >= page - 1:
                page = num
            gap = max(gap, 2)
            continue
        out.append(Line(n, s, page, gap))
        gap = 0
    return out


def fix_text(s, fixes):
    """Fixes the scan's misreadings: drop capitals and the words in roman_missal.yaml."""
    s = re.sub(r"^tis truly\b", "It is truly", s)
    s = re.sub(r"^I([A-Z]) ?([a-z])", r"\1\2", s)
    for a, b in fixes.items():
        s = re.sub(r"(?<![\w’'])" + re.escape(a) + r"(?![\w’'])", b, s)
    s = s.replace("’", "’").replace(" ,", ",")
    return re.sub(r"\s+", " ", s).strip()


BOOKS = ("Gn Ex Lv Nm Dt Jos Jgs Ru 1 Sm 2 Sm 1 Kgs 2 Kgs 1 Chr 2 Chr Ezr Neh Tb Jdt Est 1 Mc 2 Mc Jb Ps Prv "
         "Eccl Sg Wis Sir Is Jer Lam Bar Ez Dn Hos Jl Am Ob Jon Mi Na Hb Zep Hg Zec Mal Mt Mk Lk Jn Acts Rom "
         "1 Cor 2 Cor Gal Eph Phil Col 1 Thes 2 Thes 1 Tm 2 Tm Ti Phlm Heb Jas 1 Pt 2 Pt 1 Jn 2 Jn 3 Jn Jude Rev "
         "4 Esdr").split()
BOOK = "(?:[1234] )?(?:" + "|".join(sorted({b for b in BOOKS if not b.isdigit()}, key=len, reverse=True)) + ")"
REF = BOOK + r" \d+(?: \(\d+\))?(?:: \d+[a-d]?(?:[-–]\d+[a-d]?)?(?:, ?\d+[a-d]?(?:[-–]\d+[a-d]?)?)*)?"
GOOD_CITE = re.compile(r"^(?:Cf\. |See )?" + REF + r"(?:; (?:cf\. )?(?:" + REF + r"|\d+(?: \(\d+\))?: [\d,\- –]+))*$")


def clean_cite(s):
    """A tidied citation, or None when the scan garbled it beyond doubt."""
    s = s.strip().rstrip(".").strip()
    s = re.sub(r"^(?:Ce|CE|Ch|Ci|CL|Cr|Ck|CF|Cf|Ct|ch|cr|ci)[.,]?\s*(?=[1-4A-Z])", "Cf. ", s)
    s = re.sub(r"^Cf\. ?", "Cf. ", s)
    s = re.sub(r"\b([1-4])(?=[A-Z])", r"\1 ", s)
    s = re.sub(r"(\d\)?) ?: ?(\d)", r"\1: \2", s)
    s = re.sub(r"(\d) (\(\d+\))(?=\d)", r"\1 \2: ", s)
    s = re.sub(r"(\d),(\d)", r"\1, \2", s)
    s = re.sub(r"\b(?:jn|ja|In|fn)(?= ?\d)", "Jn", s)
    s = re.sub(r"\b(?!Cf\b)([A-Z][a-z]{1,3})\.? ?(?=\d)", r"\1 ", s)
    s = re.sub(r"^Cf\.(?=\d)", "Cf. ", s)
    s = re.sub(r"(\d)\(", r"\1 (", s)
    return s if GOOD_CITE.match(s) else None


COMMON_WORDS = {"lord", "god", "and", "the", "of", "you", "your", "our", "we", "us", "in", "to", "holy", "he",
                "his", "is", "my", "me", "all", "for", "who", "may", "o"}


def is_junk(s):
    """Chant notation misread as text (staff lines, neumes, syllables split by hyphens)."""
    letters = sum(c.isalpha() for c in s)
    if letters < 0.6 * len(s.replace(" ", "")) or len(s) < 4:
        return True
    if len(re.findall(r"[a-z]-[a-z]", s)) >= 2 or re.search(r"(^|\s)-\w", s):
        return True
    words = re.findall(r"[A-Za-z]+", s)
    if {w.lower() for w in words} & COMMON_WORDS:
        return False
    return sum(len(w) for w in words) / max(1, len(words)) < 2.8


# --- Mass parts ---------------------------------------------------------------------------

RUBRIC = re.compile(r"^(The Gloria in excelsis|The Creed is|A formula of Solemn|The Solemn Blessing|"
                    r"When the Roman Canon|In this Mass|Preface\b|\d+\. )")
