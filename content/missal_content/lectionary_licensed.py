"""The Responsorial Psalm with its refrain, as in the Lectionary for Mass (licensed).

Development use only, of-ordinary-en pack only; the source is described in README.md."""
import os
import re

from . import lectionary

ROOT = "lectionary-psalms"

FIXED = {  # file name (without ", ABC" / ", A") -> our readings ID
    "Mass in the day": "of.temp.christmas", "Baptism of the Lord": "of.temp.baptism",
    "Epiphany": "of.temp.epiphany", "Holy Family": "of.temp.holy-family",
    "Mary, Mother of God": "of.sanct.01-01", "Ascension": "of.temp.ascension",
    "Easter II": "of.temp.easter2-0", "Easter Sunday": "of.temp.easter", "Pentecost": "of.temp.pentecost",
    "Palm Sunday": "of.temp.palm", "Holy Thursday": "of.temp.holy-thursday",
    "Good Friday": "of.temp.good-friday", "Ash Wednesday": "of.temp.ash",
    "Christ the King": "of.temp.christ-king", "Corpus Christi": "of.temp.corpus-christi",
    "Trinity": "of.temp.trinity",
    "All Saints": "of.sanct.11-01", "All Souls": "of.sanct.11-02", "Annunciation": "of.sanct.03-25",
    "Assumption, Day": "of.sanct.08-15", "Holy Cross": "of.sanct.09-14",
    "Immaculate Conception": "of.sanct.12-08", "Lateran Basilica": "of.sanct.11-09",
    "Nativity of John the Baptist, Day": "of.sanct.06-24", "Presentation": "of.sanct.02-02",
    "St. Joseph": "of.sanct.03-19", "Sts. Peter and Paul, Day": "of.sanct.06-29",
    "Transfiguration": "of.sanct.08-06",
}
SEASON = {"Advent": "adv", "Lent": "lent", "Easter": "easter", "SOT": "ot"}


def key_of(filename):
    """'SOT 4, C.txt' -> ('of.temp.ot4-0', ['C']); 'Epiphany, ABC.txt' -> ('of.temp.epiphany', [])."""
    name = filename[:-4] if filename.endswith(".txt") else filename
    m = re.fullmatch(r"(.*), (A|B|C|ABC)", name)
    base, cyc = (m.group(1), m.group(2)) if m else (name, "ABC")
    cycles = [] if cyc == "ABC" else [cyc]
    m = re.fullmatch(r"(Advent|Lent|Easter|SOT) (\d+)", base, re.I)
    if m:
        season = next(v for k, v in SEASON.items() if k.lower() == m.group(1).lower())
        return f"of.temp.{season}{int(m.group(2))}-0", cycles
    if base in FIXED:
        return FIXED[base], cycles
    return None, cycles


def parse(text):
    """(refrain, [stanza, ...]); each stanza a list of lines."""
    lines = [ln.strip() for ln in text.replace("\r", "").split("\n") if ln.strip()]
    starts = [i for i, ln in enumerate(lines) if ln.startswith("R.")]
    if not starts:
        return None, []
    # The refrain is the lines that the first and second "R." blocks share.
    a, b = starts[0], (starts[1] if len(starts) > 1 else len(lines))
    n = 1
    if len(starts) > 1:
        while (a + n < b and starts[1] + n < len(lines) and lines[a + n] == lines[starts[1] + n]
               and not lines[a + n].startswith("R.")):
            n += 1
    refrain = " ".join([lines[a][2:].strip()] + lines[a + 1:a + n])
    stanzas, cur, i = [], [], a + n
    while i < len(lines):
        if lines[i].startswith("R."):
            if cur:
                stanzas.append(cur)
            cur = []
            i += n
            continue
        cur.append(lines[i])
        i += 1
    if cur:
        stanzas.append(cur)
    return refrain, stanzas


def load(src_dir):
    """{readings_id: {tuple(cycles): (refrain, stanzas)}} from the fetched source."""
    root = os.path.join(src_dir, ROOT)
    out = {}
    for dirpath, _, files in os.walk(root):
        if ".git" in dirpath:
            continue
        for f in sorted(files):
            if not f.endswith(".txt"):
                continue
            rid, cycles = key_of(f)
            if not rid:
                continue
            with open(os.path.join(dirpath, f), encoding="utf-8", errors="replace") as fh:
                refrain, stanzas = parse(fh.read())
            if refrain and stanzas:
                out.setdefault(rid, {})[tuple(cycles)] = (refrain, stanzas)
    return out


def build(src_dir, table, titles):
    """of-ordinary-en celebrations: a psalm-only variant per readings set the source has."""
    psalms = load(src_dir)
    cels, report, used = {}, [], set()
    for key in sorted(table):
        rid, *cycles = key.split("/")
        sunday = [c for c in cycles if c in "ABC"]
        got = psalms.get(rid, {})
        hit = got.get(tuple(sunday)) or got.get(())
        if not hit:
            continue
        used.add(rid)
        refrain, stanzas = hit
        cite = table[key].get("psalm", "")
        items = [{"t": "cite", "en": cite, "la": cite, "source": "psalm-citations"},
                 {"t": "rub", "en": "The cantor sings the response; all repeat it.", "la": "",
                  "source": "missal-app"},
                 {"t": "line", "who": "℟", "voice": "aloud", "la": refrain, "en": refrain, "source": "lectionary"}]
        for st in stanzas:
            text = " ".join(st)
            items.append({"t": "line", "who": "Ch", "voice": "sung", "la": text, "en": text, "source": "lectionary"})
            items.append({"t": "line", "who": "℟", "voice": "aloud", "la": refrain, "en": refrain,
                          "source": "lectionary"})
        for it in items:
            it["src"] = "psalm"
        c = cels.setdefault(rid, {"id": rid, "form": "OF", "title": titles.get(rid, rid), "rank": "",
                                  "file": "", "variants": []})
        c["variants"].append({"seasons": cycles, "preface": "", "rank_line": "", "lect": table[key].get("lect"),
                              "slots": [{"name": "psalm", "items": items}]})
    missing = sorted(set(psalms) - used)
    if missing:
        report.append(f"lectionary psalms not matched to a reading set: {', '.join(missing)}")
    return list(cels.values()), report


def id_masses(cels):
    """IDs like of.lic.temp.adv1-0.B.psalm.002 (kept apart from the stand-in readings)."""
    return [("of", "lic." + n, m) for _, n, m in lectionary.id_masses(cels)]
