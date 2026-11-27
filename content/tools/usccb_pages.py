"""The US bishops' daily readings pages -> one JSON file of Lectionary texts, by date.

Licensed: pages and JSON stay outside the repository. Commands in README.md."""
import datetime as dt
import html
import json
import os
import re
import subprocess
import sys
import time

URL = "https://bible.usccb.org/bible/readings/{:%m%d%y}.cfm"
DAY = dt.timedelta(days=1)


def fetch(dates, out, delay=30):
    """Saves each date's page in order; on the check page waits longer and retries, 4 tries."""
    os.makedirs(out, exist_ok=True)
    pending = list(dates)
    backoff = 60
    for _ in range(40):
        left = []
        for d in pending:
            fn = os.path.join(out, f"{d:%Y-%m-%d}.html")
            if os.path.exists(fn) and os.path.getsize(fn) > 20000:
                continue
            for _try in range(4):
                body = subprocess.run(["curl", "-sS", "-m", "40", URL.format(d)], capture_output=True).stdout
                subs = re.findall(rb'href="https://bible\.usccb\.org/bible/readings/(\d{6}-[A-Za-z0-9-]+)\.cfm"', body)
                if b"Daily Readings" in body and (b"content-body" in body or subs):
                    for slug in dict.fromkeys(subs):  # a day with several Masses: one page each
                        sub = os.path.join(out, f"{d:%Y-%m-%d}~{slug.decode().split('-', 1)[1].lower()}.html")
                        for wait in (0, 60, 120, 240):  # the site's check can answer here too
                            if os.path.exists(sub):
                                break
                            time.sleep(delay + wait)
                            got = subprocess.run(["curl", "-sS", "-m", "40",
                                                  f"https://bible.usccb.org/bible/readings/{slug.decode()}.cfm"],
                                                 capture_output=True).stdout
                            if b"content-body" in got:
                                with open(sub, "wb") as f:
                                    f.write(got)
                    if subs and not all(os.path.exists(os.path.join(out, f"{d:%Y-%m-%d}~{x.decode().split('-', 1)[1].lower()}.html"))
                                        for x in subs):
                        print(time.strftime("%H:%M:%S"), "waiting", d, "(a Mass page)", flush=True)
                        time.sleep(backoff)
                        backoff = min(backoff * 2, 900)
                        continue
                    with open(fn, "wb") as f:
                        f.write(body)
                    print(time.strftime("%H:%M:%S"), "ok", d, f"({len(set(subs))} Masses)" if subs else "", flush=True)
                    backoff = 60
                    break
                print(time.strftime("%H:%M:%S"), "waiting", d, flush=True)
                time.sleep(backoff)
                backoff = min(backoff * 2, 900)
            else:
                left.append(d)
            time.sleep(delay)
        pending = left
        if not pending:
            break
    if pending:
        print("not fetched:", " ".join(str(d) for d in pending), file=sys.stderr)


NAMES = {  # heading on the page -> our slot name
    "reading i": "first_reading", "reading 1": "first_reading", "first reading": "first_reading",
    "reading ii": "second_reading", "reading 2": "second_reading", "second reading": "second_reading",
    "responsorial psalm": "psalm", "alleluia": "acclamation", "verse before the gospel": "acclamation",
    "gospel acclamation": "acclamation", "gospel": "gospel", "sequence": "sequence",
}


def _text(fragment):
    """HTML of a paragraph -> lines (one per <br>)."""
    fragment = re.sub(r"<br\s*/?>", "\n", fragment)
    fragment = re.sub(r"<[^>]+>", "", fragment)
    lines = [re.sub(r"\s+", " ", html.unescape(ln).replace("\xa0", " ")).strip() for ln in fragment.split("\n")]
    return [ln for ln in lines if ln]


def _paragraphs(body):
    """The text of a section: a list of paragraphs, each a list of lines."""
    paras = re.split(r"<p(?:\s[^>]*)?>|</p>", body)  # text outside <p> counts too
    return [p for p in (_text(x) for x in paras) if p]


def _tidy_cite(cite):
    """Some pages print citations in capitals ("1 COR 1:3-9", "JUDITH 13:18BCDE")."""
    if cite != cite.upper():
        return cite
    m = re.match(r"((?:\d\s*)?[^\d]+)(.*)$", cite)
    return m.group(1).title() + m.group(2).lower() if m else cite


def parse(page):
    """One saved page -> {title, lect, sections: [{heading, slot, cite, paras}]}."""
    i = page.find("b-lectionary")
    if i < 0:
        return None
    page = page[i:]
    m = re.search(r"<h2>(.*?)</h2>\s*<p>(.*?)</p>", page, re.S)
    title = " ".join(_text(m.group(1))) if m else ""
    lect = re.sub(r"^Lectionary:\s*", "", " ".join(_text(m.group(2)))) if m else ""
    sections = []
    for s in re.finditer(r'<h3 class="name">(.*?)</h3>\s*<div class="address">(.*?)</div>\s*</div>\s*'
                         r'<div class="content-body">(.*?)</div>\s*</div>', page, re.S):
        heading = " ".join(_text(s.group(1)))
        cite = " ".join(_text(s.group(2)))
        cite = _tidy_cite(cite) if re.search(r"\d", cite) else ""  # else a broken link, no citation
        sections.append({"heading": heading, "slot": NAMES.get(heading.lower().rstrip(":").strip(), ""),
                         "cite": cite, "paras": _paragraphs(s.group(3))})
    return {"title": title, "lect": lect, "sections": sections}


def needed(start, end, pages):
    """Prints one date per reading set not yet saved; one page per set is enough."""
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from missal_content import calendar_of, lectionary
    table = lectionary.load_table()
    have = {f[:-5] for f in os.listdir(pages)} if os.path.isdir(pages) else set()
    dates = {}
    for r in calendar_of.days(start, end):
        k = lectionary.lookup(table, r["readings_id"], r["sunday_cycle"], r["weekday_cycle"])
        if k:
            dates.setdefault(k, []).append(r["date"])
    print("\n".join(sorted({ds[0] for ds in dates.values() if not have & set(ds)})))


def extract(pages, out, bible_dir=None):
    data = {}
    for fn in sorted(os.listdir(pages)):
        if not fn.endswith(".html"):
            continue
        with open(os.path.join(pages, fn), encoding="utf-8", errors="replace") as f:
            got = parse(f.read())
        if got and got["sections"]:
            data[fn[:-5]] = got
        else:
            print(f"{fn}: no readings found", file=sys.stderr)
    with open(out, "w", encoding="utf-8") as f:
        json.dump({"source": "bible.usccb.org daily readings (Lectionary for Mass, 2002 US edition)",
                   "days": data, "bible": bible_extract(bible_dir)}, f, ensure_ascii=False, indent=0, sort_keys=True)
    print(f"{len(data)} days -> {out}", file=sys.stderr)


def _index(index_dir):
    """Felix Just's Lectionary indexes -> {number: [citations]}, "X or Y" written out."""
    out, kind = {}, ""
    for fn, col in (("Index-Sundays.htm", 1), ("Index-Weekdays.htm", 3)):
        path = os.path.join(index_dir, fn)
        if not os.path.exists(path):
            continue
        with open(path, encoding="latin-1") as f:
            page = f.read()
        for row in re.findall(r"<tr[^>]*>(.*?)</tr>", page, re.S | re.I):
            cells = [" ".join(_text(c)) for c in re.findall(r"<t[dh][^>]*>(.*?)</t[dh]>", row, re.S | re.I)]
            if cells and re.match(r"(Old|New) Testament|Gospel|Responsorial", cells[0]):
                kind = {"O": "ot", "N": "nt", "G": "gospel", "R": "psalm"}[cells[0][0]]
                continue
            if len(cells) <= col or not re.match(r"\d+", cells[col]):
                continue
            num = re.match(r"\d+[A-Za-z]?", cells[col]).group(0)  # "572A" is not 572
            lect = int(num) if num.isdigit() else num
            cycles = (cells[1].split("-")[1] if "-" in cells[1] else "ABC") if col == 1 else cells[2]
            first, *more = re.split(r"\s+or\s+", cells[0].replace("*", ""))
            book = re.match(r"((?:\d\s*)?[^\d]+)", first).group(1)
            for i, c in enumerate([first] + [m if re.match(r"\D", m) else book + m for m in more]):
                short = i > 0 and not re.match(r"\D", more[i - 1])  # "X or 22:1-2": a shorter form
                out.setdefault(lect, []).append((c, (fn[6], cycles), kind, short))
    return out


BIBLE_URL = "https://bible.usccb.org/bible/{}/{}"


def bible_slug(book):
    """Our abbreviation ('1 Cor') -> the site's book slug ('1corinthians')."""
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from missal_content import lectionary
    return {"SongOfSongs": "songofsongs"}.get(lectionary.BOOKS[book],
                                                lectionary.BOOKS[book].replace("-", "").lower())


def bible_chapter(page):
    """An online Bible chapter page (New American Bible) -> {verse: [lines]}, no footnotes."""
    i = page.find('class="contentarea"')
    if i < 0:
        return {}
    body = page[i:page.find("</div>", i)]
    body = re.sub(r'<a class="(?:en|fn)ref".*?</a>', "", body, flags=re.S)
    body = re.sub(r"<h\d.*?</h\d>", "", body, flags=re.S)
    verses, cur = {}, None
    for para in re.findall(r"<p[^>]*>(.*?)</p>", body, re.S):
        for j, piece in enumerate(re.split(r'<span class="bcv">(\d+)</span>', para)):
            if j % 2:
                cur = int(piece)
                verses.setdefault(cur, [])
                continue
            text = " ".join(_text(piece))
            if text and cur is not None:
                verses[cur].append(text)
    return verses


def bible_needed():
    """The chapters the extra choices (lectionary/of_us_options.yaml) need from the online Bible."""
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from missal_content import lectionary, lectionary_usccb
    out = set()
    for opts in lectionary_usccb.load_options().values():
        for slot, cites in opts.get("choices", {}).items():
            if slot in lectionary_usccb.BIBLE_SLOTS:
                for c in cites:
                    book, verses = lectionary.parse(lectionary_usccb.cite_key(c))
                    out |= {(book, ch) for ch, _ in verses}
    return sorted(out)


def bible_extract(bible_dir):
    """Saved chapter pages -> {"Wis 4": {"7": [lines], ...}}."""
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from missal_content import lectionary
    slugs = {bible_slug(b): b for b in lectionary.BOOKS}
    out = {}
    for fn in sorted(os.listdir(bible_dir)) if bible_dir and os.path.isdir(bible_dir) else []:
        m = re.match(r"(.+)-(\d+)\.html$", fn)
        if m and m.group(1) in slugs:
            with open(os.path.join(bible_dir, fn), encoding="utf-8", errors="replace") as f:
                out[f"{slugs[m.group(1)]} {m.group(2)}"] = {str(v): ls for v, ls in bible_chapter(f.read()).items()}
    return out


def bible_fetch(chapters, out, delay=20):
    """chapters: [(book abbreviation, chapter)] -> saved pages in `out`, as fetch() does."""
    os.makedirs(out, exist_ok=True)
    for book, ch in chapters:
        fn = os.path.join(out, f"{bible_slug(book)}-{ch}.html")
        for wait in (0, 60, 120, 240, 480, 900):
            time.sleep(wait)
            if os.path.exists(fn) and os.path.getsize(fn) > 20000:
                break
            body = subprocess.run(["curl", "-sS", "-m", "40", BIBLE_URL.format(bible_slug(book), ch)],
                                  capture_output=True).stdout
            if b'class="contentarea"' in body:
                with open(fn, "wb") as f:
                    f.write(body)
                print(time.strftime("%H:%M:%S"), "ok", book, ch, flush=True)
                break
            print(time.strftime("%H:%M:%S"), "waiting", book, ch, flush=True)
        time.sleep(delay)


def _start(cite):
    """Book, chapter and first verse: the tables and the pages split stanzas differently."""
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from missal_content.lectionary_usccb import cite_key
    m = re.match(r"(.*?\d+:\d+)", cite_key(cite) or "")
    return m.group(1) if m else cite


SKIP_LECT = {41}  # the Easter Vigil: its third to seventh readings have no slots yet


def index_options(index_dir, out):
    """Felix Just's indexes -> a YAML review list of other readings per set; not used by the build."""
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    import yaml
    from missal_content import lectionary
    index = _index(index_dir)
    from missal_content import lectionary_usccb
    table = lectionary.load_table()
    own_options = lectionary_usccb.load_options()

    def fits(cycle, where):
        """Does an index row (which index, its cycles) apply to a set of this cycle?"""
        book, cycles = where
        if cycle in ("A", "B", "C"):
            return book == "S" and cycle in cycles
        if cycle in ("I", "II"):
            return book == "W" and {"I": "1", "II": "2"}[cycle] in cycles
        return cycles in ("ABC", "1+2")

    result = {}
    for key, row in sorted(table.items()):
        lect = row.get("lect")
        if lect not in index or lect in SKIP_LECT or key.split("/")[0] in own_options:
            continue
        cycle = key.split("/")[1] if "/" in key else ""
        own = list(row.get("cites", [])) + ([row["psalm"]] if row.get("psalm") else [])
        have = {_start(c) for c in own}
        first_nt = bool(own) and re.match(r"(Acts|Rv|1 Jn|1 Pt)", own[0] or "")
        choices = {}
        for cite, cycles, kind, short in index[lect]:
            if short or _start(cite) in have or not fits(cycle, cycles):
                continue
            if kind == "nt":
                slot = "first_reading" if (len(row.get("cites", [])) < 3 or (first_nt and re.match(
                    r"(Acts|Rev)", cite))) else "second_reading"
            else:
                slot = {"ot": "first_reading", "gospel": "gospel", "psalm": "psalm"}[kind]
            choices.setdefault(slot, [])
            if _start(cite) not in {_start(c) for c in choices[slot]}:
                choices[slot].append(cite)
        choices = {k: v for k, v in choices.items() if len(v) <= 4}  # more is a table mix-up
        if choices:
            result[key] = {"choices": choices}
    with open(out, "w", encoding="utf-8") as f:
        f.write("# For review only: other readings per reading set from Felix Just's indexes.\n")
        yaml.safe_dump(result, f, allow_unicode=True, sort_keys=True, width=120)
    print(f"{len(result)} reading sets with other choices -> {out}", file=sys.stderr)


def crosscheck(json_path, index_dir):
    """Prints citations the index gives for a page's number that the page does not print."""
    sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    from missal_content.lectionary_usccb import cite_key
    from missal_content import calendar_of
    index = _index(index_dir)
    with open(json_path, encoding="utf-8") as f:
        days = json.load(f)["days"]
    rows = {r["date"]: r for r in calendar_of.days(dt.date.fromisoformat(min(days)[:10]), dt.date.fromisoformat(max(days)[:10]))}

    def start(cite):  # book, chapter and first verse: the tables and pages split stanzas differently
        m = re.match(r"(.*?\d+:\d+)", cite_key(cite) or "")
        return m.group(1) if m else cite

    for date in sorted(days):
        m = re.match(r"\s*(\d+)", days[date]["lect"] or "")
        if not m or int(m.group(1)) not in index:
            continue
        r = rows.get(date, {})
        cycle = {"I": "1", "II": "2"}.get(r.get("weekday_cycle"), "")
        have = {start(s["cite"]) for s in days[date]["sections"]}
        gone = [c for c, (_, cy), _, _ in index[int(m.group(1))]
                if ((r.get("sunday_cycle") or "-") in cy or (cycle or "-") in cy or cy in ("ABC", "1+2"))
                and start(c) not in have]
        if gone:
            print(f"{date} Lectionary {m.group(1)} ({days[date]['title']}): not on the page: {'; '.join(gone)}")


if __name__ == "__main__":
    cmd, *args = sys.argv[1:]
    if cmd == "fetch":
        if args[0] == "--dates":  # a file of dates, one per line (e.g. from `needed`)
            with open(args[1], encoding="utf-8") as f:
                fetch([dt.date.fromisoformat(x.strip()) for x in f if x.strip()], args[2])
        else:
            start, end = dt.date.fromisoformat(args[0]), dt.date.fromisoformat(args[1])
            fetch([start + DAY * i for i in range((end - start).days + 1)], args[2])
    elif cmd == "needed":
        needed(dt.date.fromisoformat(args[0]), dt.date.fromisoformat(args[1]), args[2])
    elif cmd == "extract":  # extract PAGES_DIR OUT.json [BIBLE_DIR]
        extract(args[0], args[1], args[2] if len(args) > 2 else None)
    elif cmd == "index-options":  # index-options INDEX_DIR OUT.yaml
        index_options(args[0], args[1])
    elif cmd == "bible":  # bible BIBLE_DIR: fetch the chapters the extra choices need
        bible_fetch(bible_needed(), args[0])
    elif cmd == "crosscheck":
        crosscheck(args[0], args[1])
    else:
        raise SystemExit(__doc__)
