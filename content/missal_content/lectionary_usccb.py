"""The Lectionary for Mass (2002 US edition) from the US bishops' daily readings pages.

Licensed, development and beta only, of-ordinary-en pack only; see README.md."""
import datetime as dt
import functools
import json
import os
import re

import yaml

from . import calendar_of, lectionary

# Choices that may take online Bible text: not psalms (Lectionary response) or Alleluias.
BIBLE_SLOTS = ("first_reading", "second_reading", "gospel")
BIBLE_NOTE = ("Bible text (New American Bible, revised edition): the Lectionary's wording may differ "
              "slightly, and verse parts are given whole.")
OPTIONS = os.path.join(lectionary.HERE, "lectionary", "of_us_options.yaml")
ANNOUNCEMENTS = os.path.join(lectionary.HERE, "lectionary", "announcements.yaml")
ANNOUNCED = ("first_reading", "second_reading")
_PAGE_TYPOS = {"sgs": "Sg", "sirarch": "Sir", "phmn": "Phlm"}  # spellings seen on the daily pages

# Book spellings of the pages and Felix Just's tables -> lectionary.BOOKS abbreviations.
_SPELLINGS = {"matt": "Mt", "matthew": "Mt", "mark": "Mk", "luke": "Lk", "john": "Jn", "isa": "Is",
              "dan": "Dn", "job": "Jb", "rev": "Rv", "psalm": "Ps", "psalms": "Ps", "song of songs": "Sg",
              "wisdom": "Wis", "romans": "Rom", "acts of the apostles": "Acts", "sirach": "Sir",
              "philippians": "Phil", "revelation": "Rv", "lamentations": "Lam", "gen": "Gn", "exod": "Ex",
              "lev": "Lv", "num": "Nm", "deut": "Dt", "josh": "Jos", "judg": "Jgs", "neh": "Neh", "tob": "Tb",
              "esth": "Est", "prov": "Prv", "eccl": "Eccl", "cant": "Sg", "song": "Sg", "jer": "Jer",
              "ezek": "Ez", "hos": "Hos", "joel": "Jl", "amos": "Am", "obad": "Ob", "jonah": "Jon", "mic": "Mi",
              "nah": "Na", "hab": "Hb", "zeph": "Zep", "hag": "Hg", "zech": "Zec", "titus": "Ti",
              "heb": "Heb", "jas": "Jas", "jude": "Jude", "phlm": "Phlm", "gal": "Gal", "eph": "Eph",
              "col": "Col", "ruth": "Ru", "bar": "Bar", "sir": "Sir", "jdt": "Jdt", "ezra": "Ezr"}
for _ab, _name in lectionary.BOOKS.items():
    _SPELLINGS[_ab.lower()] = _ab
    _SPELLINGS[_name.lower().replace("-", " ")] = _ab
for _n, _w in (("1", "first"), ("2", "second"), ("3", "third")):
    for _a, _b in (("macc", "Mc"), ("thess", "Thes"), ("tim", "Tm"), ("john", "Jn"), ("cor", "Cor"),
                   ("kgs", "Kgs"), ("sam", "Sm"), ("chron", "Chr"), ("pet", "Pt"), ("peter", "Pt"), ("chr", "Chr")):
        _SPELLINGS[f"{_n} {_a}"] = f"{_n} {_b}"


def cite_key(cite):
    """A citation in any spelling -> one key, e.g. "ROM 6:3–9" -> "Rom 6:3-9"; None if unknown."""
    c = re.sub(r"^(see|cf\.)\s+", "", (cite or "").strip(), flags=re.I)
    m = re.match(r"((?:[123]\s*)?[A-Za-z][A-Za-z .]*?)\s*(\d.*)$", c)
    if not m:
        return None
    book = _SPELLINGS.get(re.sub(r"\s+", " ", m.group(1).replace(".", "")).strip().lower())
    if not book:
        return None
    rest = re.sub(r"\s*(?:[-–]|--)\s*", "-", m.group(2))
    rest = re.sub(r"\s*—\s*", "—", rest)
    rest = re.sub(r"\s*\+\s*", " and ", rest)
    rest = re.sub(r"\s+", " ", rest).strip()
    return f"{book} {rest}"

def book_of(cite):
    """The book abbreviation a citation starts with, e.g. "Esther C:12" -> "Est"; None if unknown."""
    c = re.sub(r"^(see|cf\.)\s+", "", (cite or "").strip(), flags=re.I)
    m = re.match(r"((?:[123]\s*)?[A-Za-z][A-Za-z .]*?)\s*(?:[A-F]:)?\d", c)
    if not m:
        return None
    name = re.sub(r"\s+", " ", m.group(1).replace(".", "")).strip().lower()
    return _SPELLINGS.get(name) or _PAGE_TYPOS.get(name)


@functools.lru_cache(maxsize=None)
def _announcements():
    with open(ANNOUNCEMENTS, encoding="utf-8") as f:
        return yaml.safe_load(f)


def announcement(name, cite):
    """The reader's opening line of a First or Second Reading (R3.23); None for other slots."""
    book = book_of(cite) if name in ANNOUNCED else None
    if not book:
        return None
    text = f"A reading from {_announcements()[book]}."
    return {"t": "line", "who": "L", "voice": "aloud", "la": text, "en": text}


ORDER = ["first_reading", "psalm", "second_reading", "sequence", "acclamation", "gospel"]


def _lect(s):
    m = re.match(r"\s*(\d+)", str(s or ""))
    return int(m.group(1)) if m else None


def load(path, part="days"):
    if not path or not os.path.exists(path):
        return {}
    with open(path, encoding="utf-8") as f:
        return json.load(f).get(part, {})


def bible_text(bible, cite):
    """The online Bible's text of a citation, a paragraph per verse group; None if not saved."""
    try:
        book, verses = lectionary.parse(cite_key(cite) or "")
    except ValueError:
        return None
    lines, seen = [], set()
    for ch, v in verses:
        chap = bible.get(f"{book} {ch}")
        if chap is None:
            return None
        if (ch, v) in seen or str(v) not in chap:  # (a range across chapters asks past the end)
            continue
        seen.add((ch, v))
        lines += chap[str(v)]
    return "\n".join(lines) if lines else None


def _start(cite):
    m = re.match(r"(.*?\d+:\d+)", cite_key(cite) or "")
    return m.group(1) if m else None


def _same_readings(row, page):
    """Does the page print every reading of the set? A memorial's own reading does not pass."""
    cites = row.get("cites") or []
    printed = {_start(s["cite"]) for s in page.get("sections", [])}
    return bool(cites) and all(_start(c) in printed for c in cites)


def match(days, table):
    """{table key: (date, page)}: the first date whose page is that set's Mass."""
    if not days:
        return {}, []
    dates = sorted(days)
    rows = calendar_of.days(dt.date.fromisoformat(dates[0][:10]), dt.date.fromisoformat(dates[-1][:10]))
    rows = {r["date"]: r for r in rows}
    out, report = {}, []
    for date in dates:  # "2024-12-25~night": one of a day's several Masses
        r, page = rows.get(date[:10]), days[date]
        if not r:
            continue
        key = lectionary.lookup(table, r["readings_id"], r["sunday_cycle"], r["weekday_cycle"])
        if not key:
            report.append(f"usccb    {date}: no reading set for {r['readings_id']}")
            continue
        want, got = table[key].get("lect"), _lect(page.get("lect"))
        if want != got and not _same_readings(table[key], page):
            report.append(f"usccb    {date} {key}: page is Lectionary {page.get('lect')}, set is {want}"
                          f" ({page.get('title')})")
            continue
        out.setdefault(key, (date, page))
    return out, report


def _response(lines):
    """Psalm or acclamation lines -> (response, stanzas); an 'or:' second response is skipped."""
    response, stanzas, cur, skip_next = None, [], [], False
    for ln in lines:
        if ln.lower().rstrip(":") == "or":
            skip_next = True
            continue
        m = re.match(r"R\.\s*(?:\((?:see |cf\. )?[^)]*\)\s*)?(.*)$", ln)
        if m:
            if cur:
                stanzas.append(cur)
            cur = []
            if response is None and m.group(1).strip():
                response = m.group(1).strip()
            skip_next = False
            continue
        if skip_next and not stanzas and not cur:
            continue
        skip_next = False
        cur.append(ln)
    if cur:
        stanzas.append(cur)
    return response, stanzas


def _lines(sec):
    return [ln for p in sec["paras"] for ln in p]


def _items(name, sec, latin):
    """One section of a page -> the items of our slot `name`."""
    cite = sec["cite"]
    items = [{"t": "cite", "en": cite, "la": cite}]
    items += [a for a in [announcement(name, cite)] if a]
    if name in ("psalm", "acclamation"):
        response, stanzas = _response(_lines(sec))
        if not response:
            text = "\n".join(_lines(sec))
            items.append({"t": "line", "who": "Ch", "voice": "sung", "la": text, "en": text})
        else:
            if name == "psalm":
                items.append({"t": "rub", "en": "The cantor sings the response; all repeat it.", "la": "",
                              "source": "missal-app"})
            r = {"t": "line", "who": "℟", "voice": "aloud", "la": response, "en": response}
            items.append(dict(r))
            for st in stanzas:
                text = "\n".join(st)
                items.append({"t": "line", "who": "Ch", "voice": "sung", "la": text, "en": text})
                items.append(dict(r))
    elif name == "sequence":
        text = "\n\n".join("\n".join(p) for p in sec["paras"])
        items.append({"t": "line", "who": "Ch", "voice": "sung", "la": text, "en": text})
    else:
        text = "\n\n".join("\n".join(p) for p in sec["paras"])
        items.append({"t": "line", "who": "P" if name == "gospel" else "L", "voice": "aloud",
                      "la": latin or text, "en": text})
    for it in items:
        it.setdefault("source", "usccb-readings")
        it["src"] = name
    return items


def _is_or(sec):
    return not sec["slot"] and sec["heading"].lower().rstrip(":").strip() == "or"


def slots_of(page, latin):
    """A page's sections -> our slots, "Or:" sections as `choices`; see README.md."""
    found, last = {}, None
    for sec in page["sections"]:
        if sec["slot"]:
            last = sec["slot"] if sec["slot"] not in found else None
            if last:
                found[last] = [sec]
        elif _is_or(sec) and last:
            found[last].append(sec)
        else:
            last = None
    slots = []
    for name in ORDER:
        secs = found.get(name)
        if not secs:
            continue
        choices = [{"cite": sec["cite"], "items": _items(name, sec, latin.get(name) if i == 0 else None)}
                   for i, sec in enumerate(secs)]
        slot = {"name": name, "items": choices[0]["items"]}
        if len(choices) > 1:
            slot["choices"] = choices
        slots.append(slot)
    return slots


def load_options(path=OPTIONS):
    with open(path, encoding="utf-8") as f:
        return yaml.safe_load(f) or {}


def passages(days):
    """{(slot, cite key): (date, section)}: every passage the pages print, first date wins."""
    out = {}
    for date in sorted(days):
        last = None
        for sec in days[date]["sections"]:
            slot = sec["slot"] or (last if _is_or(sec) else None)
            last = slot if sec["slot"] else last
            k = cite_key(sec["cite"])
            if slot and k:
                out.setdefault((slot, k), (date, sec))
    return out


def _same(slot, key):
    """Psalms are one choice per psalm, since sources divide stanzas differently."""
    return (key or "").split(":")[0] if slot == "psalm" else key


def add_options(slots, opts, found, latin, bible=None):
    """Adds a day's further choices (of_us_options.yaml); a psalm only from its own page."""
    by_name = {s["name"]: s for s in slots}
    missing = []
    for name, cites in opts.get("choices", {}).items():
        slot = by_name.get(name)
        if slot is None:
            continue
        choices = slot.setdefault("choices", [{"cite": slot["items"][0]["en"], "items": slot["items"]}])
        have = {_same(name, cite_key(c["cite"])) for c in choices}
        for cite in cites:
            k = cite_key(cite)
            if _same(name, k) in have:
                continue
            have.add(_same(name, k))
            hit = None if name == "psalm" else found.get((name, k))
            text = None if hit or name not in BIBLE_SLOTS else bible_text(bible or {}, cite)
            if hit:
                date, sec = hit
                choices.append({"cite": sec["cite"], "items": _items(name, sec, None), "from": date})
            elif text:
                items = [{"t": "cite", "en": cite, "la": cite},
                         {"t": "rub", "en": BIBLE_NOTE, "la": "", "source": "missal-app"},
                         *[a for a in [announcement(name, cite)] if a],
                         {"t": "line", "who": "P" if name == "gospel" else "L", "voice": "aloud",
                          "la": text, "en": text}]
                for it in items:
                    it.setdefault("source", "usccb-readings")
                    it["src"] = name
                choices.append({"cite": cite, "items": items, "from": "online Bible"})
            else:
                choices.append({"cite": cite, "items": [], "missing": True})
                missing.append(f"{name} {cite}")
    return missing


def _stand_in_latin(cels):
    """(celebration id, seasons, slot) -> the Latin line of the public-domain stand-in."""
    out = {}
    for c in cels:
        if c.get("form") != "OF" or c.get("pack"):
            continue
        for v in c["variants"]:
            for s in v["slots"]:
                la = next((it["la"] for it in s["items"] if it["t"] == "line"), "")
                out[(c["id"], tuple(v["seasons"]), s["name"])] = la
    return out


def merge(cels, path, table, titles):
    """Puts these texts into the of-ordinary-en pack in `cels`, after IDs; returns report lines."""
    days = load(path)
    if not days:
        return [f"usccb    no Lectionary texts ({path or 'none given'}): the dev pack keeps the psalm-only sets"]
    found, report = match(days, table)
    latin = _stand_in_latin(cels)
    options, index, bible = load_options(), passages(days), load(path, "bible")
    by_id = {c["id"]: c for c in cels if c.get("pack") == "of-ordinary-en"}
    for key in sorted(found):
        rid, *cycles = key.split("/")
        _, page = found[key]
        la = {name: latin.get((rid, tuple(cycles), name)) or latin.get((rid, (), name))
              for name in ORDER}
        slots = slots_of(page, la)
        extra = {}
        opts = options.get(key) or options.get(rid)
        if opts:
            gaps = add_options(slots, opts, index, la, bible)
            if "any_from" in opts:
                extra["any_from"] = {"lect": opts["any_from"], "note": opts["note"]}
            report.append(f"usccb    {key}: {sum(len(s.get('choices', [])) for s in slots)} choices, "
                          f"{len(gaps)} without text yet: {'; '.join(gaps)}")
        prefix = ".".join(["of.usccb", rid.split(".", 1)[1]] + cycles)
        for s in slots:
            for n, it in enumerate(s["items"], 1):
                it["id"] = f"{prefix}.{s['name']}.{n:03d}"
            for i, ch in enumerate(s.get("choices", [])[1:], 1):
                for n, it in enumerate(ch["items"], 1):
                    it["id"] = f"{prefix}.{s['name']}.c{i}.{n:03d}"
        c = by_id.get(rid)
        if c is None:
            c = by_id[rid] = {"id": rid, "form": "OF", "title": titles.get(rid, rid), "rank": "", "file": "",
                              "variants": [], "pack": "of-ordinary-en"}
            cels.append(c)
        c["variants"] = [v for v in c["variants"] if v["seasons"] != cycles]
        c["variants"].append({"seasons": cycles, "preface": "", "rank_line": "", "lect": table[key].get("lect"),
                              "slots": slots, **extra})
    missing = sorted(k for k in table if k not in found)
    report.append(f"usccb    {len(found)} of {len(table)} reading sets from the USCCB pages "
                  f"({len(days)} dates); not yet: {len(missing)}")
    report += [f"usccb    not yet: {k}" for k in missing]
    return report
