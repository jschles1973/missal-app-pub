"""The 1962 calendar, part 4: what the app shows for each date (title, rank, color, season).
See README.md in this folder."""
import datetime as dt
import re

from .. import propers
from .dates import corrections, dow, monthday
from .occurrence import Calendar1962


# --- what the app shows -------------------------------------------------------

def liturgical_color(title):
    """Vestment color from the Latin title (port of DO's liturgical_color, mapped to vestments)."""
    t = title
    if re.search(r"(?:Beat|Sanct)(?:ae|æ) Mari", t) and "Vigil" not in t:
        return "white"
    if re.search(r"Vigilia Pentecostes|Quattuor Temporum Pentecostes|Decollatione|Martyr|Reliquia", t, re.I):
        return "red"
    if re.search(r"Defunctorum|Parasceve|Morte", t, re.I):
        return "black"
    if re.search(r"^In Vigilia Ascensionis|^In Vigilia Epiphaniæ", t):
        return "white"
    if re.search(r"^Dominica III Adventus|^Dominica IV in Quadragesima", t):
        return "rose"
    if re.search(r"Vigilia|Quattuor|Rogatio|Passion|Palmis|gesim|(?:Majoris )?Hebdomadæ(?: Sanctæ)?|Sabbato Sancto|"
                 r"Dolorum|Ciner|Adventus", t, re.I) and not re.search(r"commemoratione|votivum", t, re.I):
        return "violet"
    if re.search(r"Conversione|Dedicatione|Cathedra|oann|Pasch|Confessor|Ascensio|Cena", t, re.I):
        return "white"
    if re.search(r"Pentecosten(?!.*infra octavam)|Epiphaniam|post octavam", t, re.I):
        return "green"
    if re.search(r"Pentecostes|Evangel|Innocentium|Sanguinis|Cruc|Apostol", t, re.I):
        return "red"
    return "white"


def rank_class(n, title, f):
    """The 1960 class of a day (I-IV), from DO's rank number."""
    if re.search(r"Pasc[07]-[1-6]|Pasc6-6", f) or n >= 6:
        return "I class"
    if n >= 5 or n == 4.9 or re.search(r"Pasc5-3", f):
        return "II class"
    if n >= 2 or n == 1.3:
        return "III class" if "Sabbato" not in title or n >= 2 else "IV class"
    return "IV class"


def _fallback_id(f, taken=()):
    """An ID for a file with no Propers entry; ".c" if it shares its date with the feast."""
    kind, name = f.split("/", 1)
    i = {"Sancti": "tlm.sanct.", "Commune": "tlm.comm.", "Tempora": "tlm.temp."}[kind] + name.lower()
    return i + ".c" if i in taken else i


def season(week):
    if week.startswith("Adv"):
        return "Advent"
    if week.startswith("Nat"):
        return "Christmastide"
    if week.startswith("Epi"):
        return "Time after Epiphany"
    if week.startswith("Quadp"):
        return "Septuagesima"
    if week.startswith("Quad"):
        return "Passiontide" if week[4] in "56" else "Lent"
    if week.startswith("Pasc"):
        return "Eastertide"
    return "Time after Pentecost"


def ids_by_file(lib):
    """DO file -> our celebration ID, for every celebration that has Propers (task 1.4)."""
    out = {}
    for c in propers.celebrations(lib):
        out.setdefault(c.file, c.id)
        if c.id.endswith(".m1"):  # a day with several Masses (Christmas, All Souls): the first;
            out.setdefault(c.file[:-2], c.id)  # the app offers the others (.m2, .m3)
        if c.file.startswith("Tempora/"):
            out.setdefault("Tempora/" + c.id.split(".", 2)[2].capitalize(), c.id)
    return out


def days(lib, start, end):
    """Every date from start to end inclusive: dicts ready for the pack."""
    cal = Calendar1962(lib)
    known = ids_by_file(lib)
    taken = set(known.values())

    def celebration_id(f):
        return known.get(f) or _fallback_id(f, taken)
    def mass_file(f, d):
        """The September Ember days are their own Masses, laid over the week's feria."""
        if re.match(r"Tempora/(Pent|Epi)", f) and not re.match(r"Tempora/Pent0[1-5]", f):
            md = monthday(d)
            if md and cal.exists(f"Tempora/{md}"):
                return f"Tempora/{md}"
        return f
    d, out = start, []
    while d <= end:
        win, comm, week = cal.occurrence(d)
        win.file = mass_file(win.file, d)
        comm = mass_file(comm, d) if comm else comm
        title = win.title or (win.rank[0] if win.rank else "")
        out.append({"date": d.isoformat(), "celebration_id": celebration_id(win.file), "file": win.file,
                    "tempus": "Nativitatis" if week.startswith("Nat") else propers.tempus_of(f"{week}-{dow(d)}"),
                    "commemoration_file": comm,
                    "title_la": title,
                    "rank": corrections()[1].get(win.file) or rank_class(win.n, title, win.file), "rank_n": win.n,
                    "color": liturgical_color(title), "season": season(week),
                    "commemoration": celebration_id(comm) if comm else ""})
        d += dt.timedelta(days=1)
    return out


def extra_celebrations(lib, rows):
    """Calendar celebrations with no Propers entry yet, each with the seasons it falls in."""
    known = ids_by_file(lib)
    found = {}
    for r in rows:
        for f, only in ((r["file"], False), (r["commemoration_file"], True)):
            if not f or f in known:
                continue
            e = found.setdefault(f, {"seasons": [], "only": only, "title": r["title_la"] if not only else ""})
            e["only"] = e["only"] and only
            if r["tempus"] not in e["seasons"]:
                e["seasons"].append(r["tempus"])
    taken = set(known.values())
    return [propers.Celebration(_fallback_id(f, taken), f, e["title"], "", e["seasons"], e["only"])
            for f, e in sorted(found.items())]
