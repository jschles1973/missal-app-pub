"""Roman Missal import, part 3: the Proper of Time, the Proper of Saints and the Commons.
See README.md in this folder."""
import re

import yaml

from .reader import Mass, Part, Reader, prefaces, walk
from .text import FIXES, MONTHS, WEEKDAYS, is_junk, ordinal_number, read_lines


class ProperOfTime:
    """Names the Masses of the Proper of Time as our calendar does (calendar_of.temporal)."""

    FIXED = {
        "THE NATIVITY OF THE LORD": "christmas", "THE HOLY FAMILY OF JESUS": "holy-family",
        "SOLEMNITY OF MARY": "sanct.01-01", "THE EPIPHANY OF THE LORD": "epiphany",
        "THE BAPTISM OF THE LORD": "baptism", "ASH WEDNESDAY": "ash",
        "PALM SUNDAY OF THE": "palm", "THURSDAY OF THE LORD’S SUPPER": "holy-thursday",
        "THURSDAY OF THE LORD'S SUPPER": "holy-thursday", "FRIDAY OF THE PASSION OF THE LORD": "good-friday",
        "THE EASTER VIGIL IN THE HOLY NIGHT": "easter", "THE ASCENSION OF THE LORD": "ascension",
        "PENTECOST SUNDAY": "pentecost", "THE MOST HOLY TRINITY": "trinity",
        "THE MOST HOLY BODY AND BLOOD OF CHRIST": "corpus-christi",
        "THE MOST SACRED HEART OF JESUS": "sacred-heart",
        "OUR LORD JESUS CHRIST, KING OF THE UNIVERSE": "christ-king",
        "OUR LORD JESUS CHRIST KING OF THE UNIVERSE": "christ-king",
    }

    def __init__(self):
        self.masses, self.season, self.week, self.base, self.key = {}, None, 0, None, None
        self.prev = ""

    def get(self, key, variant, title, ln):
        if key is None:
            return None
        k = (key, variant)
        if k not in self.masses:
            self.masses[k] = Mass(key, variant, title, (ln.n, ln.page))
        return self.masses[k]

    def __call__(self, ln, i, mass):
        s = ln.text.rstrip(" ,")
        joined, self.prev = (self.prev + " " + s).strip(), s
        if joined in self.FIXED:
            s = joined
        S = s.upper()
        g = lambda key, variant=None: self.get(key, variant, s, ln)
        m = re.match(r"^([A-Z\-]+) SUNDAY (OF ADVENT|OF LENT|OF EASTER|IN ORDINARY TIME)$", s)
        if m:
            n = ordinal_number(m.group(1))
            self.season = {"OF ADVENT": "adv", "OF LENT": "lent", "OF EASTER": "easter",
                           "IN ORDINARY TIME": "ot"}[m.group(2)]
            self.week, self.base = n, f"{self.season}{n}-0"
            return g(self.base)
        m = re.match(r"^([A-Z\-]+) WEEK IN ORDINARY TIME$", s)
        if m:
            self.season, self.week = "ot", ordinal_number(m.group(1))
            self.base = f"ot{self.week}-1"
            return g(self.base)
        if s in WEEKDAYS[1:]:
            d = WEEKDAYS.index(s)
            if self.season in ("adv", "lent", "easter"):
                return g(f"{self.season}{self.week}-{d}")
            if self.season == "xmaswk":
                return g(f"xmaswk-{d}")
            return mass
        m = re.match(r"^December (\d+)$", s)
        if m:
            day = int(m.group(1))
            if 17 <= day <= 24:
                self.season = "dec"
                return g(f"dec{day}")
            if day in (29, 30, 31):
                return g(f"christmas-{day - 24}")
            return mass
        m = re.match(r"^(MONDAY|TUESDAY|WEDNESDAY|THURSDAY|FRIDAY|SATURDAY) WITHIN THE OCTAVE OF EASTER$", S)
        if m:
            self.season, self.week = "easter", 1
            return g(f"easter1-{WEEKDAYS.index(m.group(1).title())}")
        m = re.match(r"^(MONDAY|TUESDAY|WEDNESDAY) OF HOLY WEEK$", S)
        if m:
            return g(f"holy-{WEEKDAYS.index(m.group(1).title())}")
        m = re.match(r"^(THURSDAY|FRIDAY|SATURDAY) AFTER ASH WEDNESDAY$", S)
        if m:
            self.season = "ash"
            return g(f"ash-{WEEKDAYS.index(m.group(1).title())}")
        fixed = self.FIXED
        if s == "THURSDAY OF HOLY WEEK [HOLY THURSDAY]":
            if self.base == "holy-thursday":
                return mass  # a running head
            self.base = None  # the Chrism Mass follows
            return None
        if s in fixed:
            key = fixed[s]
            if key == self.base:
                return mass  # a running head repeating the title
            self.base = key
            if key == "easter":
                return g("easter", "vigil")
            if key == "ash":
                self.season = "ash"
            if key in ("christmas", "epiphany", "ascension", "pentecost"):
                return None  # its Masses follow under "At the ... Mass"
            return g(key)
        if s in ("THE CHRISM MASS", "HOLY SATURDAY", "SECOND SUNDAY AFTER THE NATIVITY [CHRISTMAS]"):
            self.base = None
            return None
        if s == "WEEKDAYS OF CHRISTMAS TIME":
            self.season, self.base = "xmaswk", None
            return None
        variants = {"At the Vigil Mass": "vigil", "At the Mass during the Night": "night",
                    "At the Mass at Dawn": "dawn", "At the Mass during the Day": "day"}
        if s in variants and self.base in ("christmas", "epiphany", "ascension", "pentecost", "easter"):
            if self.masses.get((self.base, variants[s])) and self.masses[(self.base, variants[s])].parts:
                return None  # a second form of the same Mass
            return g(self.base, variants[s])
        return mass


class ProperOfSaints:
    """Masses of the Proper of Saints by date ("MM-DD"), and the Commons by page."""

    def __init__(self, commons=False):
        self.masses, self.date, self.commons = [], None, commons
        self.title, self.variant = [], None

    def __call__(self, ln, i, mass):
        s = ln.text
        m = re.match(r"^(%s) (\d{1,2})\*?$" % "|".join(MONTHS), s)
        if m and not self.commons:
            self.date = f"{MONTHS.index(m.group(1)) + 1:02d}-{int(m.group(2)):02d}"
            self.title, self.variant = [], None
            return None
        if s.startswith("[") or s.startswith("(*") or s in ("Memorial", "Feast", "Solemnity") \
                or s.title() in MONTHS or s == "PROPER OF SAINTS":
            return mass
        if s in ("At the Vigil Mass", "At the Mass during the Day"):
            self.variant = "vigil" if "Vigil" in s else "day"
            mass = Mass(self.date, self.variant, " ".join(self.title), (ln.n, ln.page))
            self.masses.append(mass)
            return mass
        if self.commons:
            if (s.isupper() or re.match(r"^[IVX]+\. ", s) or re.match(r"^[A-F]$", s)) and len(s) < 90:
                self.title.append(s)
                mass = Mass(None, None, " ".join(self.title[-3:]), (ln.n, ln.page))
                self.masses.append(mass)
                return mass
            return mass
        if s.isupper() and mass is not None and not mass.parts and not self.commons:
            self.title.append(s.title())
            mass.title = " ".join(self.title)
            return mass
        title_like = (re.match(r"^(Saint|Saints|Blessed|Our Lady|The |Dedication|All |Commemoration|"
                               r"Thanksgiving|Day of Prayer|Mary|Holy|Nativity|Exaltation|Presentation|"
                               r"Visitation|Assumption|Transfiguration|Conversion|Chair|Annunciation|"
                               r"Immaculate|Beheading|Birth|Most|Queenship|Passion|Martyrdom|Seven|Sacred|First)", s)
                      and not re.search(r"\.$", s))
        if self.date and (mass is None or (mass.parts and title_like)):
            self.title = [s]
            mass = Mass(self.date, None, s, (ln.n, ln.page))
            self.masses.append(mass)
            return mass
        if mass is not None and not mass.parts and len(self.title) < 3 and not s.endswith("."):
            self.title.append(s)
            mass.title = " ".join(self.title)
        return mass

    def split(self, mass):
        """A further Mass for the same day (All Souls has three)."""
        n = sum(1 for m in self.masses if m.key == mass.key and m.title == mass.title) + 1
        new = Mass(mass.key, str(n), mass.title, mass.at)
        if mass.variant is None:
            mass.variant = "1"
        new.common, new.common_text = mass.common, mass.common_text
        self.masses.append(new)
        return new


class ByPage:
    """The Commons, Various Needs, Votive Masses and Masses for the Dead, by first page."""

    def __init__(self):
        self.masses, self.recent = [], []

    def __call__(self, ln, i, mass):
        s = ln.text
        if len(s) < 90 and not re.search(r"[.:;,]$", s) and not s.startswith("V.") and not is_junk(s):
            self.recent = (self.recent + [s])[-3:]
        if mass is None:
            return self.split(None, ln)
        return mass

    def starts_new(self, mass, slot):
        return slot == "entrance" and bool(mass.parts)

    def split(self, mass, ln=None):
        at = (ln.n, ln.page) if ln else mass.at
        new = Mass(None, None, " / ".join(self.recent), at)
        self.masses.append(new)
        return new

    def at_page(self, page):
        """The first Mass whose first part is printed on or after `page`."""
        best = None
        for m in self.masses:
            if not m.parts:
                continue
            first = min(p[0].at[1] for p in m.parts.values())
            if first >= page and (best is None or first < best[0]):
                best = (first, m)
        return best[1] if best else None


# --- From the printed Masses to the pack's celebrations -------------------------------------

# The book's parts, by page (the running heads number the pages).
PAGES = {"time": (138, 510), "order": (511, 799), "saints": (800, 1030), "pool": (1031, 1415)}
# Prefaces to offer when the Missal prints no reference (the general rubrics apply).
DEFAULT_PREFACES = {
    "ot-sunday": (572, 587),       # Prefaces I-VIII of the Sundays in Ordinary Time
    "ot-weekday": (610, 621),      # Common Prefaces I-VI
    "Common of Martyrs": (602, 605), "Common of Pastors": (606, 606),
    "Common of Doctors": (606, 606), "Common of Virgins": (608, 608),
    "Common of the Blessed Virgin": (590, 593), "Common of Holy Men": (598, 601),
    "saint": (598, 601),           # Prefaces I and II of Saints
}
CONCLUSION_START = re.compile(r"\s(?=(Through our Lord Jesus Christ|Through Christ our Lord|Who lives and reigns|"
                              r"Who live and reign|Through him who lives|Who is God,|He who lives)\b)")


def load_fixes(path=FIXES):
    with open(path, encoding="utf-8") as f:
        return yaml.safe_load(f) or {}


def span(lines, a, b):
    """Indexes of the first line on page a and the first line after page b."""
    i = next(k for k, ln in enumerate(lines) if ln.page >= a)
    j = next((k for k, ln in enumerate(lines) if ln.page > b), len(lines))
    return i, j


def read(path, fixes):
    """Everything the import needs from the text layer. Returns a dict of the parts."""
    lines = read_lines(path)
    problems, words = [], fixes.get("words", {})
    t = ProperOfTime()
    start = next(k for k, ln in enumerate(lines) if ln.text == "PROPER OF TIME")
    walk(lines, start, span(lines, *PAGES["time"])[1], t, words, problems)
    s = ProperOfSaints()
    walk(lines, *span(lines, *PAGES["saints"]), s, words, problems)
    pool = ByPage()
    walk(lines, *span(lines, *PAGES["pool"]), pool, words, problems)
    prefs = prefaces(lines, *span(lines, *PAGES["order"]), words)
    # Masses whose parts the scan prints out of the usual pattern, located by their words.
    r = Reader(lines, words, problems)
    for a in fixes.get("anchors", []):
        k = next((k for k, ln in enumerate(lines) if ln.text.startswith(a["first_line"])
                  and lines[k + 1].text.startswith(a.get("next_line", ""))), None)
        if k is None:
            problems.append(f"anchor not found: {a['first_line']}")
            continue
        parts = []
        while True:
            body, k = r.oration(k)
            parts.append(Part(a["slot"], None, body, "Or" if parts else None, (lines[k - 1].n, lines[k - 1].page)))
            while k < len(lines) and re.match(r"^R[k.]* Amen\.$", lines[k].text):
                k += 1
            if not (a.get("or") and k < len(lines) and lines[k].text == "Or:"):
                break
            k += 1
        t.get(a["mass"], a.get("variant"), a["mass"], lines[k - 1]).add(parts)
    return {"time": t.masses, "saints": s.masses, "pool": pool, "prefaces": prefs, "problems": problems}
