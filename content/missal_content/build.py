"""Build every content pack: `python -m missal_content.build` (or `make packs`).

Steps (design §3.4): import sources -> normalize -> tag -> stable IDs -> validate -> write packs.
"""
import argparse
import collections
import json
import os
import sys

import yaml

from . import brief_rubrics, calendar1962, calendar_of, english_speech, holydays, ids, lectionary, lectionary_licensed, lectionary_usccb, latin_words, of_dec08, pack, roman_missal, rules, tlm_dec08, tlm_kinds, tlm_prefaces, tlm_propers, voice
from .do_data import Library

VERSION = "2026.11.0"

SOURCES = {
    "divinum-officium": {
        "id": "divinum-officium", "name": "Divinum Officium (1962 Missal texts and translation)",
        "license": "Public domain texts; MIT-licensed project files",
        "url": "https://github.com/DivinumOfficium/divinum-officium"},
    "bible": {
        "id": "bible", "name": "Douay-Rheims (1899 Challoner) and Clementine Vulgate (Esther 11-16 and "
        "Malachi 4 from SuperNerdMedia/DouayRheimsBible and BibleGet-I-O/Clementine-Vulgate)",
        "license": "Public domain", "url": "https://github.com/yoarikso/douayrheimsbible"},
    "traditional": {
        "id": "traditional", "name": "Traditional prayers (each prayer records its own source)",
        "license": "Public domain"},
    "usccb-calendar": {
        "id": "usccb-calendar", "name": "Reading citations of the US Lectionary for Mass, as listed in the USCCB's Liturgical Calendars",
        "license": "Citations only (facts); no Lectionary text"},
    "psalm-citations": {
        "id": "psalm-citations", "name": "Responsorial Psalm citations of the US Lectionary for Mass, from "
        "westhong/catholic-daily-readings and the Liturgical Calendar Project, a few typed",
        "license": "Citations only (facts); no Lectionary text"},
    "missal-app": {
        "id": "missal-app", "name": "Missal app editors (rubrics, bell labels, notes)",
        "license": "Missal app"},
    "lectionary": {
        "id": "lectionary", "name": "Lectionary for Mass (USCCB), Responsorial Psalms, from "
        "github.com/magdalenesacredmusic/Lectionary-Psalm-Texts",
        "license": "Lectionary copyright (USCCB/CCD): development use only; license required before release",
        "restricted": True},
    "usccb-readings": {
        "id": "usccb-readings", "name": "Lectionary for Mass (2002 US edition): readings, Responsorial Psalms "
        "and Gospel Acclamations, from the USCCB's daily readings pages (bible.usccb.org)",
        "license": "Lectionary and New American Bible copyright (USCCB/CCD): development and beta use only",
        "restricted": True},
    "roman-missal": {
        "id": "roman-missal", "name": "The Roman Missal, English translation according to the third typical "
        "edition (2011 US edition), from the scan at archive.org/details/roman-missal-third-edition_202411",
        "license": "ICEL copyright: development and beta use only; license required before release (R11.3)",
        "restricted": True},
    "icel": {
        "id": "icel", "name": "Roman Missal, English translation (ICEL 2010), typed for development",
        "license": "ICEL copyright: development use only; license required before release (R11.3)",
        "restricted": True},
}

PACKS = {
    "core": {"id": "core", "version": VERSION, "form": "both",
             "license": "Public domain and Missal app content"},
    "of-ordinary-en": {"id": "of-ordinary-en", "version": VERSION, "form": "OF",
                       "license": "Contains ICEL texts: development use only, license before release"},
}


ID_NAMES = {"Preparation of the Gifts": "Offertory"}


def day_rules():
    """rules/of_days.yaml: which days change a part of the modern Mass (R3.24-R3.26)."""
    with open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "rules", "of_days.yaml"),
              encoding="utf-8") as f:
        return yaml.safe_load(f)


def with_solemn_blessings(sections, src_dir):
    """The Missal's Solemn Blessings as forms after the simple blessing; none if the scan isn't fetched."""
    path = os.path.join(src_dir, roman_missal.FILE)
    if not os.path.exists(path):
        return sections
    with open(path, encoding="utf-8") as f:
        found = roman_missal.blessings.read(f.read().split("\n"))
    at = next(k for k, s in enumerate(sections) if s["name"].startswith("Blessing~"))
    simple = sections[at]["items"]
    forms = roman_missal.blessings.forms(found, simple[:2], simple[-1], day_rules()["solemn-blessings"])
    for f in forms:
        for it in f["items"]:
            if it["t"] == "line" and it["who"] in ("P", "D") and it["en"] != "The Lord be with you.":
                it["source"] = "roman-missal"
    return sections[:at + 1] + forms + sections[at + 1:]


def masses(src_dir, report=None):
    """Builds the Masses, tagged with their sources; `report` gets the coverage (reports/tagging.txt)."""
    tlm_rules, of_rules = rules.Rules("tlm"), rules.Rules("of")
    tlm = tlm_dec08.build(os.path.join(src_dir, "divinum-officium"), tlm_rules)
    of = of_dec08.build(os.path.join(src_dir, "douay-rheims", "douay-rheims.json"),
                        os.path.join(src_dir, "vulgate", "vulgate.json"))
    set_by = voice.tag(tlm, of, tlm_rules, of_rules)
    if report is not None:
        report += coverage(tlm, tlm_rules, set_by[0])
    # Builders share some item dicts; a JSON round trip gives each item its own copy.
    tlm, of = json.loads(json.dumps(tlm)), json.loads(json.dumps(of))
    for sec in tlm["sections"]:
        for it in sec["items"]:
            it.setdefault("source", "missal-app" if it["t"] == "bell" else "divinum-officium")
    # High Mass: the Low Mass with rules/tlm_high.yaml (task 4.2).
    high, high_rules = tlm_kinds.apply(tlm, "high", tlm_rules)
    if report is not None:
        report += ["", "# High Mass overlay (rules/tlm_high.yaml): items each rule changed", ""]
        report += [f"  {k}: {v}" for k, v in high_rules.hits.items()]
    # Solemn High Mass: the High Mass with rules/tlm_solemn.yaml (task 4.3).
    solemn, solemn_rules = tlm_kinds.apply(tlm, "solemn", tlm_rules)
    if report is not None:
        report += ["", "# Solemn High Mass overlay (rules/tlm_solemn.yaml): items each rule changed", ""]
        report += [f"  {k}: {v}" for k, v in solemn_rules.hits.items()]
    of["sections"] = with_solemn_blessings(of["sections"], src_dir)
    for sec in of["sections"]:
        for it in sec["items"]:
            it.setdefault("source", "icel" if it["t"] == "line" else "missal-app")
            # Order of Mass IDs are of.ord.<part>; Dec 8's own texts sit under it (task 3.1).
            base = sec["name"].split("~")[0]
            # Renamed parts keep their old ID name, so locked IDs and rules still match (R3.21).
            base = ID_NAMES.get(base, base)
            if it.pop("proper", False):
                it["src"] = base
            else:
                it["ns"] = f"of.ord.{ids.slug(base)}"
    return [
        {"pack": "core", "id": "tlm.sanct.12-08.low", "form": "TLM", "kind": "low",
         "celebration": {"id": "tlm.sanct.12-08", "title": "Immaculate Conception of the Blessed Virgin Mary",
                         "rank": "I class", "color": "white"},
         "data": tlm},
        {"pack": "core", "id": "tlm.sanct.12-08.high", "form": "TLM", "kind": "high",
         "celebration": {"id": "tlm.sanct.12-08", "title": "Immaculate Conception of the Blessed Virgin Mary",
                         "rank": "I class", "color": "white"},
         "data": high},
        {"pack": "core", "id": "tlm.sanct.12-08.solemn", "form": "TLM", "kind": "solemn",
         "celebration": {"id": "tlm.sanct.12-08", "title": "Immaculate Conception of the Blessed Virgin Mary",
                         "rank": "I class", "color": "white"},
         "data": solemn},
        {"pack": "of-ordinary-en", "id": "of.sanct.12-08", "form": "OF", "kind": "of",
         "celebration": {"id": "of.sanct.12-08", "title": "The Immaculate Conception of the Blessed Virgin Mary",
                         "rank": "Solemnity", "color": "white"},
         "data": of},
    ]


def coverage(mass, rules_, set_by):
    """Rule coverage for the 1962 Ordinary: which lines a rule tagged, which kept the default."""
    out = ["# Tagging rule coverage, 1962 Ordinary (rules/tlm.yaml). Generated by `make packs`.", "",
           "Section | lines | voice set by a rule | aloud by default | position changes | bells"]
    defaults = []
    for sec in mass["sections"]:
        lines = [i for i in sec["items"] if i["t"] == "line" and not i.get("src")]
        ruled = [i for i in lines if id(i) in set_by]
        moves = [i for i in sec["items"] if i.get("pos")]
        bells = [i for i in sec["items"] if i["t"] == "bell"]
        out.append(f"{sec['name']} | {len(lines)} | {len(ruled)} | {len(lines) - len(ruled)} | {len(moves)} | {len(bells)}")
        defaults += [f"  {sec['name']}: {i['la'][:70]}" for i in lines if id(i) not in set_by]
    out += ["", "Rules and how many items each set:"]
    out += [f"  {k}: {v}" for k, v in sorted(rules_.hits.items(), key=lambda kv: (kv[0].split(" #")[0], int(kv[0].split("#")[1].split()[0])))]
    unused = rules_.unused()
    out += ["", f"Rules that matched nothing: {', '.join(unused) if unused else 'none'}"]
    out += ["", "Lines aloud by default (no rule matched; check they really are said aloud):"] + defaults
    return out


HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SIZE_LIMIT = 30 * 1024 * 1024  # installed text content (R9.5, task 1.9)


def prayers():
    """The Library's prayers, each line ready for a stable ID (prayer.<id>.NNN)."""
    with open(os.path.join(HERE, "prayers", "prayers.yaml"), encoding="utf-8") as f:
        ps = yaml.safe_load(f)["prayers"]
    for p in ps:
        for ln in p["lines"]:
            ln.update(t="line", ns=f"prayer.{p['id']}")
    return ps


def validate_prayers(ps):
    errors, seen = [], set()
    for p in ps:
        if p["id"] in seen:
            errors.append(f"prayer {p['id']}: duplicate id")
        seen.add(p["id"])
        if not p.get("source"):
            errors.append(f"prayer {p['id']}: no source (R7.5)")
        if not p["lines"] or any(not ln.get("en") for ln in p["lines"]):
            errors.append(f"prayer {p['id']}: a line has no English")
        if p.get("la") and any(not ln.get("la") for ln in p["lines"]):
            errors.append(f"prayer {p['id']}: a line has no Latin, so the two are split differently (R7.9)")
    return errors


def id_input(ms, cels, ps):
    """Everything that gets a stable line ID, in the shape ids.assign() takes."""
    return ([(m["form"].lower(), m["celebration"]["id"].split(".", 1)[1], m["data"]) for m in ms]
            + tlm_propers.id_masses([c for c in cels if c.get("form", "TLM") == "TLM"])
            + lectionary.id_masses([c for c in cels if c.get("form") == "OF" and not c.get("pack")])
            + lectionary_licensed.id_masses([c for c in cels if c.get("pack") == "of-ordinary-en"])
            + [("prayer", p["id"], {"sections": [{"name": "", "items": p["lines"]}]}) for p in ps])


def check_size(paths, limit=SIZE_LIMIT):
    """Error message if the packs together exceed the limit, else None."""
    total = sum(os.path.getsize(p) for p in paths)
    if total > limit:
        return f"content packs are {total / 2**20:.1f} MB, over the {limit / 2**20:.0f} MB limit (R9.5)"
    return None


CALENDAR_YEARS = (2000, 2100)  # the app shows last year to next year; the data covers more


def calendar_and_propers(src_dir):
    """Both calendars, every 1962 Propers they reach, and the modern readings (task 1.6a)."""
    root = os.path.join(src_dir, PROPERS_ROOT)
    lib = Library(root)
    import datetime as dt
    days = calendar1962.days(lib, dt.date(CALENDAR_YEARS[0], 1, 1), dt.date(CALENDAR_YEARS[1], 12, 31))
    cels, report = tlm_propers.build(root, calendar1962.extra_celebrations(lib, days))
    pref_cels, pref_keys = tlm_prefaces.build(
        root, {v["preface"] for c in cels for v in c["variants"]})
    for c in cels:
        for v in c["variants"]:
            v["preface"] = pref_keys.get(v["preface"], v["preface"])
    cels += pref_cels
    titles = {c["id"]: c["title"] for c in cels}
    for d in days:
        d["form"] = "TLM"
        d["title_en"] = titles.get(d["celebration_id"], "")
    of_days = calendar_of.days(dt.date(CALENDAR_YEARS[0], 1, 1), dt.date(CALENDAR_YEARS[1], 12, 31))
    of_cels, of_report = lectionary.build(
        os.path.join(src_dir, "douay-rheims", "douay-rheims.json"), os.path.join(src_dir, "vulgate", "vulgate.json"),
        {d["readings_id"]: d["readings_title"] for d in of_days},
        fallback=(os.path.join(src_dir, "douay-rheims-drbo", "DR-Drbo.json"), os.path.join(src_dir, "clementine-vulgate")))
    table = lectionary.load_table()
    gaps = collections.Counter()
    for d in of_days:
        if not lectionary.lookup(table, d["readings_id"], d["sunday_cycle"], d["weekday_cycle"]):
            cyc = lectionary.variant(d["readings_id"], d["sunday_cycle"], d["weekday_cycle"])
            lectionary.add_gap(of_cels, d["readings_id"], [cyc] if cyc else [], d["readings_title"])
            gaps[d["readings_id"] + (f"/{cyc}" if cyc else "")] += 1
    of_report += [f"no-set   {k}: {n} date(s) 2000-2100" for k, n in sorted(gaps.items())]
    lic_cels, lic_report = lectionary_licensed.build(
        src_dir, table, {d["readings_id"]: d["readings_title"] for d in of_days})
    for c in lic_cels:
        c["pack"] = "of-ordinary-en"
    return holydays.flag(days + of_days), cels + of_cels + lic_cels, report + of_report + lic_report


def modern_titles(days):
    """{celebration_id: English title} of every modern celebration, optional memorials too."""
    out = {}
    for d in days:
        if d["form"] != "OF":
            continue
        out.setdefault(d["celebration_id"], d["title_en"])
        for cid, (_, en) in d.get("titles", {}).items():
            out.setdefault(cid, en)
    return out


def validate_calendar(days, cels):
    ids_ = {c["id"] for c in cels}
    errors = []
    for d in days:
        if d["form"] == "OF":
            if not d["title_en"] or any(not en for _, en in d["titles"].values()):
                errors.append(f"calendar {d['date']} OF: {d['celebration_id']} has no English title")
            if d["readings_id"] not in ids_:
                errors.append(f"calendar {d['date']} OF: no readings for {d['readings_id']}")
            continue
        if d["celebration_id"] not in ids_:
            errors.append(f"calendar {d['date']}: {d['celebration_id']} has no Propers")
        if d["commemoration"] and d["commemoration"] not in ids_:
            errors.append(f"calendar {d['date']}: commemoration {d['commemoration']} has no Propers")
        if not d["title_en"]:
            errors.append(f"calendar {d['date']}: {d['celebration_id']} has no English title")
    return errors


PROPERS_ROOT = os.path.join("divinum-officium-tree", "web", "www")


def validate(ms, cels=()):
    """Content checks that must pass before packs are written."""
    errors = []
    for c in cels:
        for vi, v in enumerate(c["variants"]):
            for slot in v["slots"]:
                where = f"{c['id']} variant {vi} {slot['name']}"
                if not any(it["t"] == "line" for it in slot["items"]) and c.get("form") != "OF":
                    errors.append(f"{where}: no text")
                for it in slot["items"]:
                    if it.get("source") not in SOURCES:
                        errors.append(f"{where}: item without a known source: {it.get('id')}")
                    # The modern Mass Propers are English only (the Missal import has no Latin).
                    if it["t"] == "line" and ((not it.get("la") and c.get("form") != "OF") or not it.get("who")):
                        errors.append(f"{where}: line without Latin or speaker: {it.get('id')}")
    for m in ms:
        for si, sec in enumerate(m["data"]["sections"]):
            where = f"{m['id']} §{si} {sec['name']}"
            if not sec["items"]:
                errors.append(f"{where}: empty section")
            for it in sec["items"]:
                if it.get("source") not in SOURCES:
                    errors.append(f"{where}: item without a known source: {it}")
                if it["t"] == "line":
                    # The modern Mass is in English (R2.4): its Roman Missal lines have no Latin.
                    if (not it.get("la") and m["form"] != "OF") or not it.get("en"):
                        errors.append(f"{where}: line missing Latin or English: {it.get('id')}")
                    if it.get("voice") not in ("aloud", "silent", "sung"):
                        errors.append(f"{where}: line without voice: {it.get('id')}")
                    if not it.get("who"):
                        errors.append(f"{where}: line without speaker: {it.get('id')}")
                if it["t"] == "bell" and it.get("rings") not in (1, 3):
                    errors.append(f"{where}: bell without 1 or 3 rings: {it.get('id')}")
    return errors


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__)
    here = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    ap.add_argument("--sources", default=os.path.join(here, "sources"))
    ap.add_argument("--out", default=os.path.join(here, "..", "app", "assets", "packs"))
    ap.add_argument("--lock", default=os.path.join(here, "ids.lock.json"))
    ap.add_argument("--tagging", default=os.path.join(here, "reports", "tagging.txt"))
    ap.add_argument("--report", default=os.path.join(here, "reports", "propers.txt"))
    ap.add_argument("--missal-report", default=os.path.join(here, "reports", "roman_missal.txt"))
    ap.add_argument("--check", action="store_true",
                    help="fail if line IDs would change instead of updating ids.lock.json")
    ap.add_argument("--usccb", default=os.environ.get("MISSAL_USCCB_JSON", os.path.join(here, "sources", "usccb-readings.json")),
                    help="JSON from tools/usccb_pages.py extract (licensed; kept outside the repo)")
    a = ap.parse_args(argv)

    tagging = []
    ms = masses(a.sources, tagging)
    unused = [x for x in tagging if x.startswith("Rules that matched nothing") and not x.endswith("none")]
    if unused:
        print(unused[0], file=sys.stderr)
        return 1
    os.makedirs(os.path.dirname(a.tagging), exist_ok=True)
    with open(a.tagging, "w", encoding="utf-8") as f:
        f.write("\n".join(tagging) + "\n")
    days, cels, report = calendar_and_propers(a.sources)
    with open(a.report, "w", encoding="utf-8") as f:
        f.write("# Propers to check by hand (task 1.5 corrections), and gaps in the modern readings\n"
                "# (task 1.6a). Generated by `make packs`.\n")
        f.write("\n".join(report) + "\n")
    ps = prayers()
    old = ids.load(a.lock)
    new = ids.assign(id_input(ms, cels, ps), old)
    changes = ids.diff(old, new)
    if changes:
        print("\n".join(changes), file=sys.stderr)
        if a.check:
            print(f"\n{len(changes)} line ID change(s). Run `make ids` and commit ids.lock.json.", file=sys.stderr)
            return 1
        ids.save(a.lock, new)

    # United States bishops' texts join after IDs: positional IDs, kept out of ids.lock.json.
    usccb_report = lectionary_usccb.merge(cels, a.usccb, lectionary.load_table(),
                                          {d["readings_id"]: d["readings_title"] for d in days if d["form"] == "OF"})
    print(next((r for r in usccb_report if "reading sets" in r), usccb_report[0]), file=sys.stderr)
    if os.path.exists(a.usccb):  # the details (dates, mismatches) go beside the JSON, outside the repo
        with open(a.usccb + ".report.txt", "w", encoding="utf-8") as f:
            f.write("\n".join(usccb_report) + "\n")

    # Roman Missal Propers join the same way; the report lists what to check, without texts.
    missal_report = []
    rm_path = os.path.join(a.sources, roman_missal.FILE)
    if os.path.exists(rm_path):
        missal_cels, missal_report = roman_missal.build(rm_path, modern_titles(days))
        cels += roman_missal.id_items(missal_cels)
        print(f"roman missal: Propers of {len(missal_cels)} celebrations", file=sys.stderr)
    else:
        print("roman missal: source not fetched; the dev pack has no modern Propers", file=sys.stderr)
    with open(a.missal_report, "w", encoding="utf-8") as f:
        f.write("# Roman Missal import (missal_content/roman_missal/): what to check by hand.\n"
                "# Generated by `make packs`. Scan lines refer to the text layer in sources/roman-missal/.\n")
        f.write("\n".join(missal_report) + "\n")

    with open(os.path.join(os.path.dirname(a.report), "brief_rubrics.txt"), "w", encoding="utf-8") as f:
        f.write("\n".join(brief_rubrics.report(ms, cels, *brief_rubrics.load())) + "\n")

    errors = (validate(ms, cels) + validate_prayers(ps) + validate_calendar(days, cels)
              + english_speech.errors(english_speech.load()))
    latin_list, clashes = latin_words.kokoro_list(latin_words.latin_texts(ps), latin_words.load_fixes())
    errors += [f"latin word list: {c}" for c in clashes] + latin_words.errors(
        latin_list, latin_words.read_tokens(os.path.join(a.out, "..", "voices", "kokoro", "tokens.txt")))
    if errors:
        print("\n".join(errors), file=sys.stderr)
        return 1

    os.makedirs(a.out, exist_ok=True)
    PACKS["of-ordinary-en"]["day_rules"] = json.dumps(day_rules(), sort_keys=True)
    for pid, manifest in PACKS.items():
        mine = [m for m in ms if m["pack"] == pid]
        props = [c for c in cels if c.get("pack", "core") == pid]
        prs = ps if pid == "core" else []
        cal = days if pid == "core" else []
        used = sorted({it["source"] for m in mine for s in m["data"]["sections"] for it in s["items"]}
                      | ({it["source"] for c in props for v in c["variants"] for sl in v["slots"]
                          for it in sl["items"]})
                      | ({"divinum-officium", "bible", "usccb-calendar"} if pid == "core" else set()) | ({"traditional"} if prs else set()))
        out = pack.write(os.path.join(a.out, f"{pid}.sqlite"), manifest, [SOURCES[u] for u in used], mine,
                         props, prs, cal)
        extra = f", Propers of {len(props)} celebrations" if props else ""
        print(f"{pid}: {out['counts']['masses']} Mass(es){extra}, {out['counts']['items']} items, "
              f"{os.path.getsize(os.path.join(a.out, out['file'])) // 1024} KB")
    latin_words.write(a.out, latin_list, latin_words.piper_map(latin_words.latin_texts(ps)))
    english_speech.write(a.out)
    err = check_size([os.path.join(a.out, f"{pid}.sqlite") for pid in PACKS])
    if err:
        print(err, file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
