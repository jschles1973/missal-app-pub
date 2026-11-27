"""Propers of every 1962 Mass, from Divinum Officium (task 1.4).

Ports missa/propers.pl and horas/horascommon.pl; seasonal variants in README.md."""
import datetime as dt
import os
import re
from dataclasses import dataclass

from .do_data import Context, Library

# DO season names (get_tempus_id), in liturgical order.
SEASONS = ["Adventus", "Nativitatis", "Epiphaniæ", "post Epiphaniam", "Septuagesimæ",
           "Quadragesimæ", "Passionis", "Octava Paschæ", "post Octavam Paschæ",
           "Octava Ascensionis", "Octava Pentecostes", "post Pentecosten"]
PASCHAL = {"Octava Paschæ", "post Octavam Paschæ", "Octava Ascensionis", "Octava Pentecostes"}
LENTEN = {"Septuagesimæ", "Quadragesimæ", "Passionis"}  # DO: dayname matches /Quad/

SLOTS = ["introitus", "collect", "lectio", "graduale", "sequentia", "evangelium",
         "offertorium", "secreta", "communio", "postcommunio"]
REQUIRED = ["introitus", "collect", "lectio", "graduale", "evangelium",
            "offertorium", "secreta", "communio", "postcommunio"]
SECTION_OF = {"introitus": "Introitus", "collect": "Oratio", "lectio": "Lectio",
              "graduale": "Graduale", "sequentia": "Sequentia", "evangelium": "Evangelium",
              "offertorium": "Offertorium", "secreta": "Secreta", "communio": "Communio",
              "postcommunio": "Postcommunio"}


@dataclass
class Celebration:
    id: str          # e.g. 'tlm.sanct.12-08', 'tlm.temp.adv1-0'
    file: str        # DO file, e.g. 'Sancti/12-08'
    title: str       # Latin title from the calendar or the file
    rank: str
    seasons: list    # the seasons this celebration can fall in
    commemoration_only: bool = False  # only commemorated: collect, secret, postcommunion


# --- calendar tables ---------------------------------------------------------

CALENDAR_VERSION = "Rubrics 1960 - 2020 USA"


def _version_chain(lib, version=CALENDAR_VERSION):
    """Kalendaria layers, oldest first: 1960 rubrics, then the US saints (Jason, 2026-11-02)."""
    rows = {}
    for line in open(os.path.join(lib.root, "Tabulae", "data.txt"), encoding="utf-8"):
        p = line.strip().split(",")
        if len(p) >= 2 and not line.startswith("#"):
            rows.setdefault(p[0], p)
    chain, v = [], version
    while v in rows:
        chain.append(rows[v][1])
        v = rows[v][4] if len(rows[v]) > 4 else ""
    return list(reversed(chain))


BASE_VERSION = "Rubrics 1960 - 1960"


def kalendar_1960(lib, version=CALENDAR_VERSION):
    """MM-DD -> (main file, [commemorated files], title, rank), layered like DO."""
    kal = {}
    for layer in _version_chain(lib, version):
        for line in open(os.path.join(lib.root, "Tabulae", "Kalendaria", f"{layer}.txt"), encoding="utf-8"):
            line = line.strip()
            m = re.match(r"^(\d\d-\d\d)=(.*)$", line)
            if not m:
                continue
            key, rest = m.groups()
            if rest.startswith("XXXXX"):
                kal.pop(key, None)
                continue
            parts = rest.split("=")
            files = parts[0].split("~")
            kal[key] = (files[0], files[1:], parts[1] if len(parts) > 1 else "",
                        parts[2] if len(parts) > 2 else "")
    return kal


def tempora_map_1960(lib):
    """Tempora file replacements that apply under the 1960 rubrics (Tabulae/Tempora/Generale.txt)."""
    out = {}
    path = os.path.join(lib.root, "Tabulae", "Tempora", "Generale.txt")
    for line in open(path, encoding="utf-8"):
        m = re.match(r"^(Tempora/[^=]+)=(Tempora/[^;]+);;(.*)$", line.strip())
        if m and "1960" in m.group(3).split():
            out[m.group(1)] = m.group(2)
    return out


TEMPORA_RE = re.compile(r"^(Adv[1-4]|Epi[1-6]|Quadp[1-3]|Quad[1-6]|Pasc[0-7]|Pent\d\d|PentEpi[3-6])-[0-6]$|"
                        r"^Nat(0[2-5]|2[89]|3[01])$|^Nat[12]-0a?$|^Epi1-0a$|^Pent01-0a$")


def tempus_of(name):
    """DO's season for a temporal day name such as 'Pasc2-3' (get_tempus_id, simplified to the Mass)."""
    if name.startswith("Adv"):
        return "Adventus"
    if name.startswith("Nat"):
        return "Nativitatis"
    if name.startswith("Epi"):
        return "post Epiphaniam" if not name.startswith("Epi1-0a") else "Epiphaniæ"
    if name.startswith("Quadp"):
        return "Septuagesimæ"
    if name.startswith("Quad"):
        return "Quadragesimæ" if int(name[4]) < 5 else "Passionis"
    if name.startswith("Pasc0"):
        return "Octava Paschæ"
    if name.startswith("Pasc"):
        w, d = int(name[4]), int(name[6])
        if w < 5 or (w == 5 and d < 4):
            return "post Octavam Paschæ"
        return "Octava Ascensionis" if w < 7 else "Octava Pentecostes"
    return "post Pentecosten"


def _easter(y):
    a, b, c = y % 19, y // 100, y % 100
    d, e = b // 4, b % 4
    f = (b + 8) // 25
    g = (b - f + 1) // 3
    h = (19 * a + b - d - g + 15) % 30
    i, k = c // 4, c % 4
    l = (32 + 2 * e + 2 * i - h - k) % 7
    m = (a + 11 * h + 22 * l) // 451
    month = (h + l - 7 * m + 114) // 31
    day = (h + l - 7 * m + 114) % 31 + 1
    return dt.date(y, month, day)


def seasons_for_date(mmdd):
    """Every season a fixed date can fall in, over all possible Easter dates."""
    month, day = map(int, mmdd.split("-"))
    if mmdd == "01-00":  # Holy Name: the Sunday between Jan 2 and 5, else Jan 2
        day = 2
    seen = set()
    for y in range(2000, 2100):
        if month == 2 and day == 29 and y % 4:
            continue
        try:
            d = dt.date(y, month, day)
        except ValueError:
            continue
        e = _easter(y)
        sept = e - dt.timedelta(days=63)
        adv1 = dt.date(y, 12, 25) - dt.timedelta(days=(dt.date(y, 12, 25).weekday() + 1) % 7 + 21)
        if d >= adv1 and d < dt.date(y, 12, 25):
            seen.add("Adventus")
        elif d >= dt.date(y, 12, 25) or d < dt.date(y, 1, 6):
            seen.add("Nativitatis")
        elif d <= dt.date(y, 1, 13):
            seen.add("Epiphaniæ")
        elif d < sept:
            seen.add("post Epiphaniam")
        elif d < e - dt.timedelta(days=46):
            seen.add("Septuagesimæ")
        elif d < e - dt.timedelta(days=14):
            seen.add("Quadragesimæ")
        elif d < e:
            seen.add("Passionis")
        elif d < e + dt.timedelta(days=7):
            seen.add("Octava Paschæ")
        elif d < e + dt.timedelta(days=39):
            seen.add("post Octavam Paschæ")
        elif d < e + dt.timedelta(days=49):
            seen.add("Octava Ascensionis")
        elif d < e + dt.timedelta(days=56):
            seen.add("Octava Pentecostes")
        else:
            seen.add("post Pentecosten")
    return [s for s in SEASONS if s in seen]


def celebrations(lib):
    """Every 1962 celebration: the sanctoral calendar plus the temporal cycle."""
    out = []
    # A US saint on a 1960 saint's date is its own celebration (tlm.sanct.11-13n).
    base = kalendar_1960(lib, BASE_VERSION)
    entries = [(mmdd, v) for mmdd, v in base.items()]
    entries += [(v[0].lower(), v) for mmdd, v in kalendar_1960(lib).items()
                if mmdd not in base or v[0] != base[mmdd][0]]
    for mmdd, (main, _comm, title, rank) in sorted(entries):
        seasons = seasons_for_date(mmdd[:5])
        masses = [f"m{n}" for n in (1, 2, 3) if lib.path("Latin", f"Sancti/{main}m{n}.txt")]
        if masses:  # e.g. Christmas, All Souls: several Masses on one day
            for m in masses:
                out.append(Celebration(f"tlm.sanct.{mmdd}.{m}", f"Sancti/{main}{m}", title, rank, seasons))
        else:
            out.append(Celebration(f"tlm.sanct.{mmdd}", f"Sancti/{main}", title, rank, seasons))
    tmap = tempora_map_1960(lib)
    tdir = os.path.join(lib.root, "missa", "Latin", "Tempora")
    for f in sorted(os.listdir(tdir)):
        name = f[:-4]
        if not TEMPORA_RE.match(name):
            continue
        file = tmap.get(f"Tempora/{name}", f"Tempora/{name}")
        out.append(Celebration(f"tlm.temp.{name.lower()}", file, "", "", [tempus_of(name)]))
    return out


# --- propers -----------------------------------------------------------------

def _common(rank_field, seasonal_paschal):
    """Port of extract_common(): ('ex'|'vide', 'Commune/C4a') from a Rank line's 4th field."""
    m = re.match(r"^(ex|vide)\s*(?!Sancti)((?:[a-z\s]*/)?C[0-9]+[a-z]*-*[123]*)", rank_field, re.I)
    if m:
        name = m.group(2)
        return m.group(1).lower(), f"Commune/{name}", seasonal_paschal
    m = re.match(r"(ex|vide)\s*Sancti/(.*)\s*$", rank_field, re.I)
    if m:
        return m.group(1).lower(), f"Sancti/{m.group(2).strip()}", False
    m = re.match(r"(ex|vide)\s*(.*)\s*$", rank_field, re.I)
    if m and m.group(2).strip():
        name = re.sub(r"^Tempora/", "", m.group(2).strip())
        return m.group(1).lower(), (name if re.search(r"Sancti|Commune", name) else f"Tempora/{name}"), False
    return None, None, False


def resolve(lib, cel, season):
    """The Propers of one celebration in one season: {slot: {'la': text, 'en': text}}, plus info."""
    tname = cel.file.split("/")[-1]
    ctx = Context(tempus=season, dayname=tname if cel.file.startswith("Tempora") else "")
    paschal = season in PASCHAL
    lenten = season in LENTEN
    out, info = {}, {}
    for lang, key in (("Latin", "la"), ("English", "en")):
        w = lib.sections(lang, cel.file, ctx)
        rank = w.get("Rank", "").strip().split("\n")[0]
        fields = rank.split(";;")
        common_type, common_file, _ = _common(fields[3] if len(fields) > 3 else "", paschal)
        if not common_file:
            rule = w.get("Rule", "")
            m = re.search(r"\b(ex|vide)\s+(C\d+[a-z]*(?:-\d)?|Sancti/\S+|Tempora/\S+)", rule)
            if m:
                common_type, common_file, _ = _common(f"{m.group(1)} {m.group(2).rstrip(';')}", paschal)
        if common_file and common_file.startswith("Commune/") and paschal:
            if lib.path("Latin", common_file + "p.txt"):
                common_file += "p"
        if common_file and lib.path("Latin", common_file + "m3.txt"):
            common_file += "m3"  # e.g. 'ex Sancti/12-25': the Mass of Christmas Day
        c = lib.sections(lang, common_file, ctx) if common_file else {}
        sunday = {}
        if cel.file.startswith("Tempora"):
            m = re.match(r"^(.*?\d)-\d", tname)
            if m and not tname.endswith("-0"):
                sname = f"{m.group(1)}-0"
                if re.match(r"(Epi1|Nat)", sname):
                    sname = "Epi1-0a"
                if sname.startswith("Pent01"):
                    sname = "Pent01-0a"
                sunday = lib.sections(lang, f"Tempora/{sname}", ctx)
        for slot in SLOTS:
            text = _getitem(SECTION_OF[slot], w, c, sunday, paschal, lenten,
                            weekday=cel.file.startswith("Tempora") and not tname.endswith("-0"))
            if slot == "sequentia" and not text and "Sequentia" in w.get("Rule", ""):
                text = c.get("Sequentia", "")
            if text:
                out.setdefault(slot, {})[key] = text
        info.setdefault("rule", w.get("Rule", ""))
        info.setdefault("rank_line", rank)
        info.setdefault("common", common_file)
        if key == "la":
            info["officium"] = (w.get("Officium") or fields[0]).strip()
        else:
            info["officium_en"] = (w.get("Officium") or fields[0]).strip()
    out["prefatio"] = {"name": _preface(info, cel, season)}
    return out, info


def _getitem(section, w, c, sunday, paschal, lenten, weekday):
    """Port of getitem(): own text, else the common's, else (weekdays) the Sunday's."""
    def pick(d):
        t = d.get(section, "")
        if section == "Graduale" and paschal and d.get("GradualeP"):
            t = d["GradualeP"]
        if section == "Graduale" and lenten and d.get("Tractus"):
            t = d["Tractus"]
        return t
    t = pick(w) or pick(c)
    if not t and sunday:
        t = sunday.get(section, "")
        if section == "Graduale" and weekday and sunday.get("GradualeF"):
            t = sunday["GradualeF"]
    if not t.strip():
        return ""
    if paschal:
        t = re.sub(r"\((Al+[eé].*?)\)", r"\1", t, flags=re.I)
    else:
        t = re.sub(r"\(Al+[eé].*?\)", "", t, flags=re.I)
    return t.strip() + "\n"


def _preface(info, cel, season):
    """Port of prefatio(): which preface (a section of Ordo/Prefationes.txt)."""
    rule = info.get("rule", "")
    m = re.search(r"Prefatio1960=([^;\n]+)", rule, re.I) or re.search(r"Prefatio=([^;\n]+)", rule, re.I)
    if m:
        # e.g. 'Apostolis', or 'Maria=Nativitate': the Preface and its feast word
        return m.group(1).strip()
    seasonal = {"Adventus": "Adv", "Epiphaniæ": "Epi", "Septuagesimæ": None, "Quadragesimæ": "Quad",
                "Passionis": "Quad5", "Octava Paschæ": "Pasch", "post Octavam Paschæ": "Pasch",
                "Octava Ascensionis": "Asc", "Octava Pentecostes": "Spiritu"}.get(season)
    if season == "Nativitatis" and re.match(r"Sancti/(12-2[5-9]|12-3|01-01)|Tempora/Nat(2[6-9]|3)", cel.file):
        seasonal = "Nat"
    if seasonal:
        return seasonal
    if re.search(r"Beata.*?Maria.*?Virg", info.get("rank_line", ""), re.I):
        return "Maria"
    common = info.get("common") or ""
    if re.search(r"C1$|C1p$|C[234]b", common):
        return "Apostolis"
    if cel.file.startswith("Tempora") and cel.file.endswith("-0"):
        return "Trinitate"
    return "Communis"


def all_propers(lib, extra=()):
    """[(celebration, [(seasons, propers, info), ...])]; `extra` adds e.g. transferred files."""
    result = []
    for cel in celebrations(lib) + list(extra):
        variants = []
        for season in cel.seasons:
            props, info = resolve(lib, cel, season)
            for v in variants:
                if v[1] == props:
                    v[0].append(season)
                    break
            else:
                variants.append(([season], props, info))
        result.append((cel, variants))
    return result


# A commemoration adds only these to the Mass of the day.
COMMEMORATION = ["collect", "secreta", "postcommunio"]


def missing_slots(props, required=REQUIRED):
    return [s for s in required if not props.get(s, {}).get("la")]
