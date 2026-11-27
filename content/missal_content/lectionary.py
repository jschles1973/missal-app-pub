"""Modern Mass readings, public-domain stand-ins (task 1.6a).

Citations from lectionary/of_us.yaml, text from Douay-Rheims and Vulgate; see README.md."""
import json
import os
import re

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TABLES = [os.path.join(HERE, "lectionary", f) for f in ("of_us.yaml", "of_us_extra.yaml")]

BOOKS = {  # USCCB abbreviation -> book name in the Douay-Rheims and Vulgate JSON
    "Am": "Amos", "Bar": "Baruch", "1 Chr": "1-Chronicles", "2 Chr": "2-Chronicles", "Dn": "Daniel",
    "Dt": "Deuteronomy", "Eccl": "Ecclesiastes", "Est": "Esther", "Ex": "Exodus", "Ez": "Ezekiel",
    "Ezr": "Ezra", "Gn": "Genesis", "Hb": "Habakkuk", "Hg": "Haggai", "Hos": "Hosea", "Is": "Isaiah",
    "Jer": "Jeremiah", "Jb": "Job", "Jl": "Joel", "Jon": "Jonah", "Jos": "Joshua", "Jdt": "Judith",
    "Jgs": "Judges", "1 Kgs": "1-Kings", "2 Kgs": "2-Kings", "Lam": "Lamentations", "Lv": "Leviticus",
    "1 Mc": "1-Maccabees", "2 Mc": "2-Maccabees", "Mal": "Malachi", "Mi": "Micah", "Na": "Nahum",
    "Neh": "Nehemiah", "Nm": "Numbers", "Ob": "Obadiah", "Prv": "Proverbs", "Ps": "Psalms",
    "Ru": "Ruth", "1 Sm": "1-Samuel", "2 Sm": "2-Samuel", "Sir": "Sirach", "Sg": "SongOfSongs",
    "Tb": "Tobit", "Wis": "Wisdom", "Zec": "Zechariah", "Zep": "Zephaniah",
    "Acts": "Acts", "Col": "Colossians", "1 Cor": "1-Corinthians", "2 Cor": "2-Corinthians",
    "Eph": "Ephesians", "Gal": "Galatians", "Heb": "Hebrews", "Jas": "James", "Jn": "John",
    "1 Jn": "1-John", "2 Jn": "2-John", "3 Jn": "3-John", "Jude": "Jude", "Lk": "Luke", "Mk": "Mark",
    "Mt": "Matthew", "1 Pt": "1-Peter", "2 Pt": "2-Peter", "Phil": "Philippians", "Phlm": "Philemon",
    "Rv": "Revelation", "Rom": "Romans", "1 Thes": "1-Thessalonians", "2 Thes": "2-Thessalonians",
    "1 Tm": "1-Timothy", "2 Tm": "2-Timothy", "Ti": "Titus",
}
ENGLISH = {  # book names as read aloud ("A reading from the Book of ...")
    "Ps": "Psalms", "Sg": "Song of Songs", "Rv": "Revelation"}

# Vulgate chapters that differ: (book, NAB chapter, first, last) -> (Vulgate chapter, offset).
VULGATE = [
    ("Jl", 3, 1, 5, 2, 27), ("Jl", 4, 1, 21, 3, 0),
    ("Mal", 3, 19, 24, 4, -18),
    ("Is", 8, 23, 23, 9, -22), ("Is", 9, 1, 20, 9, 1),
    ("Is", 63, 19, 19, 64, -18), ("Is", 64, 1, 11, 64, 1),
    ("Mi", 4, 14, 14, 5, -13), ("Mi", 5, 1, 14, 5, 1),
    ("1 Kgs", 5, 1, 14, 4, 20), ("1 Kgs", 5, 15, 32, 5, -14),
    ("Jon", 2, 1, 1, 1, 16), ("Jon", 2, 2, 11, 2, -1),
    ("Hos", 14, 1, 1, 13, 15), ("Hos", 14, 2, 10, 14, -1),
    ("Hos", 12, 1, 1, 11, 11), ("Hos", 12, 2, 15, 12, -1),
    ("Zec", 2, 1, 4, 1, 17), ("Zec", 2, 5, 17, 2, -4),
    ("Gn", 32, 2, 33, 32, -1),
    ("Mt", 17, 22, 27, 17, -1),
]
# Esther's Greek additions: (letter, first, last) -> (Vulgate chapter, offset); C is 13:8-14:19.
ESTHER = [("C", 1, 11, 13, 7), ("C", 12, 30, 14, -11)]
ONE_CHAPTER = {"Ob", "Phlm", "2 Jn", "3 Jn", "Jude"}

CITE = re.compile(r"^((?:[123] )?[A-Z][a-z]+)\s+(.*)$")


def parse(cite):
    """'1 Sm 9:1-4; 10:1a' -> ('1 Sm', [(9, 1), ...]); ranges may cross chapters, 1a is verse 1."""
    m = CITE.match(cite.strip())
    if not m or m.group(1) not in BOOKS:
        raise ValueError(f"not a citation: {cite!r}")
    book, rest = m.groups()
    out, ch = [], (1 if book in ONE_CHAPTER else None)
    for part in re.split(r"[;,]\s*", rest):
        part = part.strip()
        if not part:
            continue
        a, _, b = part.partition("—") if "—" in part else part.partition("-")
        def point(s, ch_):
            s = s.strip()
            if ":" in s:
                c, v = s.split(":", 1)
                c = c.strip()
                return (c if c.isalpha() else int(c)), int(re.match(r"\s*(\d+)", v).group(1))
            return ch_, int(re.match(r"\d+", s).group())
        ch, v1 = point(a, ch)
        if not b:
            out.append((ch, v1))
            continue
        ch2, v2 = point(b, ch)
        if ch2 == ch:
            out += [(ch, v) for v in range(v1, v2 + 1)]
        else:  # across chapters: to the end of this one, then on from verse 1
            out += [(ch, v) for v in range(v1, 200)] + [(c, v) for c in range(ch + 1, ch2)
                                                       for v in range(1, 200)]
            out += [(ch2, v) for v in range(1, v2 + 1)]
        ch = ch2
    return book, out


def psalm_vulgate(ps, v):
    """Hebrew (NAB) psalm number and verse -> Vulgate. Both count the titles as verses."""
    if ps <= 8 or ps >= 148:
        return ps, v
    if ps == 9 or ps == 10:  # Vulgate 9 is Hebrew 9 and 10 (Hebrew 9 has 21 verses)
        return 9, v if ps == 9 else v + 21
    if 11 <= ps <= 113 or 117 <= ps <= 146:
        return ps - 1, v
    if ps == 114:
        return 113, v
    if ps == 115:  # Vulgate 113:9-26 (Hebrew 114 has 8 verses)
        return 113, v + 8
    if ps == 116:
        return (114, v) if v <= 9 else (115, v - 9)
    if ps == 147:
        return (146, v) if v <= 11 else (147, v - 11)
    return ps, v


def vulgate(book, ch, v):
    if book == "Ps":
        return psalm_vulgate(ch, v)
    if book == "Est" and isinstance(ch, str):
        for letter, lo, hi, vc, off in ESTHER:
            if ch == letter and lo <= v <= hi:
                return vc, v + off
        raise ValueError(f"Esther {ch}:{v} is not mapped")
    for b, c, lo, hi, vc, off in VULGATE:
        if b == book and c == ch and lo <= v <= hi:
            return vc, v + off
    return ch, v


FALLBACK_BOOKS = {"Esther": ("Esther", "Est"), "Malachi": ("Malachias", "Mal")}  # ours: (DR-Drbo, .lat file)


def load_fallback(drbo_path, lat_dir):
    """The fallback texts as {book: {chapter: {verse: text}}}, for FALLBACK_BOOKS only."""
    en, la = {}, {}
    names = {v[0]: k for k, v in FALLBACK_BOOKS.items()}
    if drbo_path and os.path.exists(drbo_path):
        for b in json.load(open(drbo_path, encoding="utf-8")):
            if b["Title"] in names:
                book = en.setdefault(names[b["Title"]], {})
                for c in b["Chapters"]:
                    book[str(c["ChapterNumber"])] = {
                        str(v["VerseNumber"]): re.sub(r"<[^>]+>", "", v["Text"]) for v in c["Verses"]}
    for ours, (_, lat) in FALLBACK_BOOKS.items():
        p = os.path.join(lat_dir or "", f"{lat}.lat")
        if not lat_dir or not os.path.exists(p):
            continue
        book = la.setdefault(ours, {})
        for line in open(p, encoding="utf-8"):
            m = re.match(r"^(\d+):(\d+)\s+(.*)$", line.rstrip("\n"))
            if m:
                book.setdefault(m.group(1), {})[m.group(2)] = m.group(3).rstrip("\\ ").replace(" :", ":") \
                    .replace(" ;", ";").replace(" ?", "?").replace(" !", "!")
    return en, la


class Bible:
    def __init__(self, dr_path, vg_path, fallback=None):
        self.en = json.load(open(dr_path, encoding="utf-8"))
        self.la = json.load(open(vg_path, encoding="utf-8"))
        self.fb_en, self.fb_la = load_fallback(*fallback) if fallback else ({}, {})

    # Douay-Rheims numbers Psalms 115 and 147 on from the shared Hebrew psalm; Vulgate from 1.
    SPLIT_PSALMS = {"115": 9, "147": 11}

    def _verse(self, main, fb, name, c, v):
        t = main.get(name, {}).get(c, {}).get(v)
        if not t and name == "Psalms" and c in self.SPLIT_PSALMS:
            t = main.get(name, {}).get(c, {}).get(str(int(v) + self.SPLIT_PSALMS[c]))
        return t if t else fb.get(name, {}).get(c, {}).get(v)

    def passage(self, cite):
        """(latin, english, missing verses) for one citation."""
        book, verses = parse(cite)
        name = BOOKS[book]
        la, en, missing, seen = [], [], [], set()
        explicit = "—" not in cite  # a range across chapters asks for verses that may not exist
        for ch, v in verses:
            vc, vv = vulgate(book, ch, v)
            if (vc, vv) in seen:
                continue
            seen.add((vc, vv))
            l = self._verse(self.la, self.fb_la, name, str(vc), str(vv))
            e = self._verse(self.en, self.fb_en, name, str(vc), str(vv))
            if l and e:
                la.append(l.strip())
                en.append(re.sub(r"^\d+\s+", "", e.strip()))  # "147 Praise the Lord": a stray number
            elif explicit:  # (a range across chapters stops at each chapter's end)
                missing.append(f"{ch}:{v}")
        return " ".join(la), " ".join(en), missing


SLOT_NAMES = {2: ["first_reading", "gospel"], 3: ["first_reading", "second_reading", "gospel"]}
TITLES = {"first_reading": "First Reading", "second_reading": "Second Reading", "gospel": "Gospel",
          "procession_gospel": "Gospel at the Procession with Palms", "psalm": "Responsorial Psalm"}


def slot_names(cel_id, n):
    if cel_id == "of.temp.palm" and n == 4:
        return ["procession_gospel", "first_reading", "second_reading", "gospel"]
    if n in SLOT_NAMES:
        return SLOT_NAMES[n]
    return [f"reading_{i + 1}" for i in range(n - 1)] + ["gospel"]


def variant(readings_id, sunday_cycle, weekday_cycle):
    """Which cycle a celebration's readings depend on ('' if none)."""
    name = readings_id.split(".", 2)[2] if readings_id.startswith("of.temp.") else ""
    if re.fullmatch(r"ot\d+-[1-6]", name):
        return weekday_cycle
    if name.endswith("-0") or name in SUNDAY_LIKE:
        return sunday_cycle
    return ""


# Temporal celebrations whose readings follow the Sunday cycle, besides the Sundays.
SUNDAY_LIKE = {"christmas", "holy-family", "baptism", "ascension", "pentecost", "trinity",
               "corpus-christi", "sacred-heart", "christ-king", "easter", "palm", "epiphany",
               "holy-thursday", "good-friday", "holy-saturday"}


def load_table(paths=TABLES):
    import yaml
    out = {}
    for p in paths:
        with open(p, encoding="utf-8") as f:
            for k, v in yaml.safe_load(f)["readings"].items():
                out.setdefault(k, v)  # the hand-typed table only fills gaps
    return out


def lookup(table, readings_id, sunday_cycle, weekday_cycle):
    """The table key for a date: the most specific cycle first, then the plain set."""
    for cyc in ((weekday_cycle, sunday_cycle), (weekday_cycle,), (sunday_cycle,), ()):
        k = "/".join((readings_id,) + cyc)
        if k in table:
            return k
    return None


def build(dr_path, vg_path, titles, table=None, fallback=None):
    """The readings as Propers: one celebration per readings_id, a variant per cycle."""
    table = load_table() if table is None else table
    bible = Bible(dr_path, vg_path, fallback)
    cels, report = {}, []
    for key in sorted(table):
        cid, *cycles = key.split("/")
        entry = table[key]
        slots = []
        cites = entry["cites"]
        def text_slot(name, cite):
            try:
                la, en, missing = bible.passage(cite)
            except ValueError:  # a citation the parser or the verse maps cannot read
                la, en, missing = "", "", []
            if missing:
                report.append(f"verses   {key} {name} {cite}: not in the Vulgate/Douay-Rheims JSON: "
                              f"{', '.join(missing[:6])}{' ...' if len(missing) > 6 else ''}")
            if not la:
                report.append(f"no-text  {key} {name} {cite}")
                la = en = f"[{cite}: see the Lectionary]"
            return {"name": name, "items": [
                {"t": "cite", "en": cite, "la": cite},
                {"t": "line", "who": "P" if "gospel" in name else "L", "la": la, "en": en}]}

        for name, cite in zip(slot_names(cid, len(cites)), cites):
            slots.append(text_slot(name, cite))
            if name in ("first_reading", "reading_1"):
                if entry.get("psalm"):
                    slots.append(text_slot("psalm", entry["psalm"]))
                else:
                    report.append(f"no-psalm {key}")
                    slots.append({"name": "psalm", "items": [{"t": "rub", "la": "", "en":
                                  f"The Responsorial Psalm is in the Lectionary (no. {entry['lect']})."}]})
        c = cels.setdefault(cid, {"id": cid, "form": "OF", "title": titles.get(cid, cid), "rank": "",
                                   "file": "", "variants": []})
        c["variants"].append({"seasons": cycles, "preface": "", "rank_line": "",
                              "lect": entry["lect"], "slots": slots})
    for c in cels.values():
        # Christmas, Epiphany and the like read the same in every year: one set, no cycle.
        vs = c["variants"]
        full = {("A",), ("B",), ("C",)}, {("I",), ("II",)}
        if len(vs) > 1 and {tuple(v["seasons"]) for v in vs} in full \
                and all(v["slots"] == vs[0]["slots"] for v in vs):
            c["variants"] = [dict(vs[0], seasons=[])]
        for v in c["variants"]:
            for s in v["slots"]:
                for it in s["items"]:
                    it["source"] = {"cite": "psalm-citations" if s["name"] == "psalm" else "usccb-calendar",
                                    "rub": "missal-app"}.get(it["t"], "bible")
                    it["src"] = s["name"]
    return list(cels.values()), report


def add_gap(cels, cid, cycles, title):
    """A note where the table has no readings yet, so every date has a Liturgy of the Word."""
    c = next((c for c in cels if c["id"] == cid), None)
    if c is None:
        c = {"id": cid, "form": "OF", "title": title, "rank": "", "file": "", "variants": []}
        cels.append(c)
    if any(v["seasons"] == cycles for v in c["variants"]):
        return
    note = {"t": "rub", "la": "", "en": "The readings of this day are not in the app yet; see the Lectionary.",
            "source": "missal-app", "src": "readings"}
    c["variants"].append({"seasons": cycles, "preface": "", "rank_line": "", "lect": None,
                          "slots": [{"name": "readings", "items": [note]}]})


def id_masses(cels):
    """For ids.assign(): one pseudo-Mass per variant (IDs like of.temp.ot5-1.II.gospel.002)."""
    out = []
    for c in cels:
        for v in c["variants"]:
            name = ".".join([c["id"].split(".", 1)[1]] + v["seasons"])
            out.append(("of", name, {"sections": v["slots"]}))
    return out
