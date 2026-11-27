"""Make content/lectionary/of_us.yaml (task 1.6a) from the US bishops' calendar PDFs.

    python3 tools/usccb_readings.py 2019cal.pdf ... --psalms readings.json --litcal lectionary/
Where each citation comes from is in README.md."""
import datetime as dt
import json
import os
import re
import subprocess
import sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, "tools"))

import usccb_golden  # noqa: E402
from missal_content import calendar_of, lectionary  # noqa: E402

LABEL = re.compile(r"(Easter Vigil|Vigil|Night|Dawn|Day|Morning|Chrism Mass|Evening Mass of the Lord[’']s Supper|"
                   r"Mass of the Lord[’']s Supper|Procession):\s*")


def readings(lines):
    """The printed lines of one date -> (citations, Lectionary number), or None."""
    lines = [re.sub(r"\s{2,}(\d+|Prop|Pss.*)$", "", ln) for ln in lines]  # page numbers, wrapped notes
    while lines and not re.search(r"\d:\d", lines[0]):
        lines = lines[1:]  # a title line that ran on (e.g. "The Octave Day of the Nativity")
    text = " ".join(lines)
    text = re.sub(r"([A-Za-z])(\d)", r"\1 \2", text).replace("Dan ", "Dn ")
    all_nums = re.findall(r"\((\d+)[A-Z]?(?:[,)]|\s)", text)
    text = re.split(r"\bor,\s", text)[0]  # "or, at an afternoon or evening Mass, ..." etc.
    parts = LABEL.split(text)
    if len(parts) > 1:  # labelled Masses: keep the Mass during the Day, else the last one
        masses = dict(zip(parts[1::2], parts[2::2]))
        text = masses.get("Day") or masses.get("Morning") \
            or next((v for k, v in masses.items() if "Supper" in k), None) or list(masses.values())[-1]
    nums = re.findall(r"\((\d+)[A-Z]?(?:[,)]|\s)", text) or all_nums
    text = re.sub(r"\([^)]*\)", "", text)
    text = re.sub(r"\bPss\b.*$", "", text).strip()
    cites, book = [], None
    for part in text.split("/"):
        part = re.split(r"\s+or\s+", part.strip())[0].strip()
        part = re.sub(r"\s{2,}.*$", "", part)  # a page number or note that ran into the line
        if not part:
            continue
        m = lectionary.CITE.match(part)
        if m and m.group(1) in lectionary.BOOKS:
            book = m.group(1)
        elif book and re.match(r"^\d+:\d", part):
            part = f"{book} {part}"  # "Mt 1:1-25 or 1:18-25" style continuation
        else:
            return None
        cites.append(part)
    if not cites or not nums:
        return None
    return cites, int(nums[-1]), max(int(n) for n in nums)


SAINTS = 509  # US Lectionary: nos. 509 and up are the Proper of Saints and the Commons


FULL_NAMES = {  # book names spelled out in the daily-readings data -> USCCB abbreviations
    "Psalm": "Ps", "Psalms": "Ps", "PS": "Ps", "Isaiah": "Is", "Daniel": "Dn", "Luke": "Lk",
    "1 Samuel": "1 Sm", "Exodus": "Ex", "Jeremiah": "Jer", "Tobit": "Tb", "Judith": "Jdt",
    "1 Chronicles": "1 Chr", "Deuteronomy": "Dt", "Sirach": "Sir", "Wisdom": "Wis", "Jonah": "Jon",
    "Philippians": "Phil", "Colossians": "Col", "Ephesians": "Eph", "Revelation": "Rv", "Hosea": "Hos",
    "Habakkuk": "Hb", "Zephaniah": "Zep", "Matthew": "Mt", "Mark": "Mk", "John": "Jn",
}


def norm_cite(c, default_book=None):
    """'Psalm 57:8-9, 10 and 12' -> 'Ps 57:8-9, 10, 12'; a bare '98:1, 2-3ab' gets default_book."""
    c = re.sub(r"\s+", " ", c.replace("–", "-").replace(" and ", ", ")).strip().rstrip(".")
    c = re.sub(r"^R\.\s*", "", c)
    c = re.sub(r":\s+(?=\d)", ":", c)  # "Ps 122: 1-2"
    c = re.sub(r"^ps\s*(?=\d)", "Ps ", c, flags=re.I)  # "PS147:12", "pS 33:4"
    c = re.sub(r"(?<=\d[a-e])(?=\d)", "-", c)  # "3b4" -> "3b-4"
    if default_book and re.match(r"^\d+:\d", c):
        c = f"{default_book} {c}"
    m = re.match(r"^((?:[123] )?[A-Za-z]+(?: of [A-Za-z]+)?)\s+(\d.*)$", c)
    if m:
        names = dict(FULL_NAMES, **{v.replace("-", " "): k for k, v in lectionary.BOOKS.items()},
                     **{"Song of Songs": "Sg"})
        if m.group(1) in names:
            c = f"{names[m.group(1)]} {m.group(2)}"
    return c


def _key(c):
    return re.sub(r"[\s—-]", "", c)


def _start(c):
    """Book, chapter and first verse: 'Mk 1:14-20' -> 'Mk1:14'."""
    m = re.match(r"^((?:[123] )?[A-Za-z]+)\s*(\d+):(\d+)", c)
    return f"{m.group(1)}{m.group(2)}:{m.group(3)}" if m else c


def add_psalms(table, path, notes, dates=None):
    """Psalm citations from westhong/catholic-daily-readings, where reading and Gospel match."""
    data = json.load(open(path, encoding="utf-8"))
    found, by_key = {}, {}
    for date, masses in data.items():
        for m in masses:
            r = m["readings"]
            try:
                first = norm_cite(r["first_reading"][0]["citation"])
                gospels = [norm_cite(g["citation"]) for g in r["gospel"]]
                psalm = norm_cite(r["responsorial_psalm"][0]["citation"], "Ps")
            except (KeyError, IndexError, TypeError, AttributeError):
                continue
            gospel = gospels[-1] if len(gospels) < 3 else gospels[1]  # Palm Sunday: procession, Passion, short form
            for g in gospels:
                found.setdefault((_start(first), _start(g)), psalm)
            # The same date in our calendar, when the Gospel starts at the same verse.
            k = (dates or {}).get(date)
            if k and _start(gospel) == _start(table[k]["cites"][-1]):
                by_key.setdefault(k, psalm)
    missing = []
    for k, e in sorted(table.items()):
        names = lectionary.slot_names(k.split("/")[0], len(e["cites"]))
        first = e["cites"][names.index("first_reading")] if "first_reading" in names else e["cites"][0]
        ps = by_key.get(k) or found.get((_start(first), _start(e["cites"][-1])))
        if ps:
            e["psalm"] = ps
        else:
            missing.append(k)
    notes.append(f"psalms: {len(table) - len(missing)} of {len(table)} sets; none for: {', '.join(missing)}")


DAYS = ["", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
LITCAL_FIXED = {
    "christmas": "Christmas", "holy-family": "HolyFamily", "epiphany": "Epiphany", "baptism": "BaptismLord",
    "ash": "AshWednesday", "palm": "PalmSun", "holy-thursday": "HolyThurs", "good-friday": "GoodFri",
    "holy-saturday": "EasterVigil", "easter": "Easter", "ascension": "Ascension", "pentecost": "Pentecost",
    "trinity": "Trinity", "corpus-christi": "CorpusChristi", "sacred-heart": "SacredHeart",
    "christ-king": "ChristKing",
}


def litcal_key(rid):
    """Our temporal ID -> (LitCal lectionary file, event key), or None."""
    name = rid.split(".", 2)[2] if rid.startswith("of.temp.") else None
    if not name:
        return None
    if name in LITCAL_FIXED:
        return "dominicale", LITCAL_FIXED[name]
    m = re.fullmatch(r"(adv|lent|easter|ot)(\d+)-(\d)", name)
    if m:
        season, wk, d = m.group(1), int(m.group(2)), int(m.group(3))
        if d == 0:
            return "dominicale", {"adv": "Advent", "lent": "Lent", "easter": "Easter", "ot": "OrdSunday"}[season] + str(wk)
        if season == "easter" and wk == 1:
            return "feriale_tempus_paschatis", DAYS[d][:3] + "OctaveEaster"
        return ({"adv": "feriale_tempus_adventus", "lent": "feriale_tempus_quadragesimae",
                 "easter": "feriale_tempus_paschatis", "ot": "feriale_per_annum"}[season],
                {"adv": "AdventWeekday", "lent": "LentWeekday", "easter": "EasterWeekday", "ot": "OrdWeekday"}[season]
                + f"{wk}{DAYS[d]}")
    m = re.fullmatch(r"ash-(\d)", name)
    if m:
        return "feriale_tempus_quadragesimae", f"{DAYS[int(m.group(1))]}AfterAshWednesday"
    m = re.fullmatch(r"holy-(\d)", name)
    if m:
        return "feriale_tempus_quadragesimae", DAYS[int(m.group(1))][:3] + "HolyWeek"
    m = re.fullmatch(r"dec(\d+)", name)
    if m:
        return "feriale_tempus_adventus", f"AdventWeekdayDec{m.group(1)}"
    m = re.fullmatch(r"jan0?(\d+)", name)
    if m:
        return "feriale_tempus_nativitatis", f"ChristmasWeekdayJan{m.group(1)}"
    m = re.fullmatch(r"christmas-(\d)", name)
    if m:
        return "feriale_tempus_nativitatis", f"ChristmasWeekdayDec{24 + int(m.group(1))}"
    m = re.fullmatch(r"epiphany-(\d)", name)
    if m:
        return "feriale_tempus_nativitatis", f"DayAfterEpiphany{DAYS[int(m.group(1))]}"
    return None


def add_litcal_psalms(table, root, notes):
    """Psalm citations from the Liturgical Calendar Project (Apache-2.0) where the Gospel matches."""
    def load(f):
        try:
            return json.load(open(os.path.join(root, f, "en.json"), encoding="utf-8"))
        except FileNotFoundError:
            return {}
    got = []
    for k, e in sorted(table.items()):
        if e.get("psalm"):
            continue
        rid, *cyc = k.split("/")
        sunday = next((c for c in cyc if c in "ABC"), None)
        weekday = next((c for c in cyc if c in ("I", "II")), None)
        if rid.startswith("of.sanct."):
            cands = [x for f in ("sanctorum",) for x in load(f).values()]
        else:
            lk = litcal_key(rid)
            if not lk:
                continue
            f, key = lk
            if f == "dominicale":
                files = [f"dominicale_et_festivum_{c}" for c in ([sunday] if sunday else "ABC")]
            elif f == "feriale_per_annum":
                files = [f"feriale_per_annum_{c}" for c in ([weekday] if weekday else ("I", "II"))]
            else:
                files = [f]
            cands = [load(x).get(key) for x in files]
        for c in cands:
            if not c:
                continue
            masses = [c] if "gospel" in c else [v for kk, v in c.items() if kk in ("day", "schema_one")]
            for m in masses:
                gospel = norm_cite(m.get("gospel", "").split("|")[0])
                psalm = m.get("responsorial_psalm", "")
                if psalm and gospel and _start(gospel) == _start(e["cites"][-1]):
                    e["psalm"] = norm_cite(psalm, "Ps")
                    got.append(k)
                    break
            if e.get("psalm"):
                break
    left = [k for k, e in table.items() if not e.get("psalm")]
    notes.append(f"psalms from LitCal: {len(got)}; still none for: {', '.join(left)}")


# Psalms missing from both datasets, typed from the Lectionary for Mass; to check in print.
TYPED_PSALMS = {
    "of.temp.ot4-0/C": "Ps 71:1-2, 3-4, 5-6, 15, 17",
    "of.temp.lent3-0/C": "Ps 103:1-2, 3-4, 6-7, 8, 11",
    "of.temp.lent4-0/C": "Ps 34:2-3, 4-5, 6-7",
    "of.temp.lent5-0/C": "Ps 126:1-2, 2-3, 4-5, 6",
    "of.temp.ot12-0/C": "Ps 63:2, 3-4, 5-6, 8-9",
    "of.temp.ot13-0/C": "Ps 16:1-2, 5, 7-8, 9-10, 11",
    "of.temp.ot24-0/C": "Ps 51:3-4, 12-13, 17, 19",
    "of.temp.ot31-0/C": "Ps 145:1-2, 8-9, 10-11, 13, 14",
    "of.temp.ot32-0/C": "Ps 17:1, 5-6, 8, 15",
    "of.temp.ot32-4/II": "Ps 146:7, 8-9, 9-10",
    "of.temp.ot32-5/II": "Ps 119:1, 2, 10, 11, 17, 18",
    "of.temp.ot32-6/II": "Ps 112:1-2, 3-4, 5-6",
    "of.temp.ot34-4/II": "Ps 100:1-2, 3, 4, 5",
    "of.temp.ot16-2/I": "Ex 15:8-9, 10, 12, 17",
    "of.temp.ot18-3/I": "Ps 106:6-7, 13-14, 21-22, 23",
    "of.temp.ot26-1/I": "Ps 102:16-18, 19-21, 29, 22-23",
}


def fill_psalms(table, notes):
    """A set without a psalm takes one from a set with the same number and first reading."""
    same = {}
    for e in table.values():
        if e.get("psalm"):
            same.setdefault((e.get("lect"), e["cites"][0]), e["psalm"])
    typed = []
    for k, e in table.items():
        if e.get("psalm"):
            continue
        ps = same.get((e.get("lect"), e["cites"][0]))
        if not ps and k in TYPED_PSALMS:
            ps = TYPED_PSALMS[k]
            e["psalm_typed"] = True
            typed.append(k)
        if ps:
            e["psalm"] = ps
    left = [k for k, e in table.items() if not e.get("psalm")]
    notes.append(f"psalms typed: {len(typed)}; still none for: {', '.join(left) or 'none'}")


def main(paths):
    import yaml
    table, notes, dates = {}, [], {}
    psalms = None
    litcal = None
    for flag in ("--psalms", "--litcal"):
        if flag in paths:
            i = paths.index(flag)
            if flag == "--psalms":
                psalms = paths[i + 1]
            else:
                litcal = paths[i + 1]
            paths = paths[:i] + paths[i + 2:]
    for p in paths:
        text = subprocess.run(["pdftotext", "-layout", p, "-"], check=True, capture_output=True,
                              text=True).stdout
        days = usccb_golden.parse(text, with_readings=True)
        first, last = min(days), max(days)
        rows = {r["date"]: r for r in calendar_of.days(dt.date.fromisoformat(first), dt.date.fromisoformat(last))}
        for date, (_, lines) in sorted(days.items()):
            r = rows[date]
            got = readings(lines)
            if not got:
                notes.append(f"{date} {r['readings_id']}: no citations in {lines!r}")
                continue
            rid = r["readings_id"]
            if rid.startswith("of.temp.") and got[2] >= SAINTS:
                continue  # a memorial with its own readings: not the weekday's
            cycle = lectionary.variant(rid, r["sunday_cycle"], r["weekday_cycle"])
            key = rid + (f"/{cycle}" if cycle else "")
            entry = {"lect": got[1], "cites": got[0], "from": f"USCCB {os.path.basename(p)[:4]}",
                     "sunday": r["sunday_cycle"]}
            if key in table and table[key]["cites"] != entry["cites"] and key.count("/") < 2 \
                    and cycle != entry["sunday"]:
                # The same day reads differently by Sunday cycle: keep each year's set under its cycle.
                old = table[key]
                table.setdefault(f"{key}/{old['sunday']}", dict(old, cites=list(old["cites"])))
                key = f"{key}/{entry['sunday']}"
            if table.get(key, entry)["cites"] == entry["cites"]:
                dates[date] = key
            if key in table:
                if table[key]["cites"] != entry["cites"]:
                    notes.append(f"{date} {key}: {table[key]['from']} {table[key]['cites']} vs {entry['cites']}")
                continue
            table[key] = entry
    for e in table.values():
        e.pop("sunday")
    if psalms:
        add_psalms(table, psalms, notes, dates)
    if litcal:
        add_litcal_psalms(table, litcal, notes)
    if psalms:
        fill_psalms(table, notes)
    print("# Modern Mass readings (US Lectionary citations), task 1.6a. Generated by")
    print("# tools/usccb_readings.py from the USCCB's Liturgical Calendar PDFs. Do not edit by hand.")
    print("# key: readings_id[/cycle] -> Lectionary number, citations in order, which PDF,")
    print("# and the Responsorial Psalm citation (see the tool's docstring for its sources).")
    print(yaml.safe_dump({"readings": table}, allow_unicode=True, sort_keys=True, width=1000))
    for n in notes:
        print(n, file=sys.stderr)


if __name__ == "__main__":
    main(sys.argv[1:])
