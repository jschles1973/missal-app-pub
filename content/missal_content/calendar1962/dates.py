"""The 1962 calendar, part 1: our data corrections and date arithmetic (port of Date.pm).
See README.md in this folder."""
import datetime as dt
import functools
import os


VERSION_TAG = "1960"
CORRECTIONS = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "calendar", "tlm_1962.yaml")


@functools.lru_cache(maxsize=None)
def corrections():
    """Our corrections to DO's data from the 1962 Missal's Calendarium (calendar/tlm_1962.yaml)."""
    import yaml
    with open(CORRECTIONS, encoding="utf-8") as f:
        c = yaml.safe_load(f)
    return c.get("rank", {}), c.get("class", {})  # how 1960 rows are tagged in DO's Tabulae files


# --- dates (Date.pm) ----------------------------------------------------------

def easter(y):
    """DO's geteaster (Date::Easter)."""
    g = y % 19
    c = y // 100
    h = (c - c // 4 - (8 * c + 13) // 25 + 19 * g + 15) % 30
    i = h - (h // 28) * (1 - (h // 28) * (29 // (h + 1)) * ((21 - g) // 11))
    j = (y + y // 4 + i + 2 - c + c // 4) % 7
    l = i - j
    month = 3 + (l + 40) // 44
    day = l + 28 - 31 * (month // 4)
    return dt.date(y, month, day)


def advent1(y):
    x = dt.date(y, 12, 25)
    return x - dt.timedelta(days=(dow(x) or 7) + 21)


def dow(d):
    """0 = Sunday, like DO."""
    return (d.weekday() + 1) % 7


def leap(y):
    return y % 4 == 0 and (y % 100 != 0 or y % 400 == 0)


def getweek(d):
    """DO's week name for the Missal, e.g. 'Adv2', 'Nat02', 'Epi3', 'Quad5', 'Pent07', 'PentEpi4'."""
    y = d.year
    adv = advent1(y)
    if d >= adv:
        if d < dt.date(y, 12, 25):
            return f"Adv{1 + (d - adv).days // 7}"
        return f"Nat{d.day}"
    ordtime = dt.date(y, 1, 6) + dt.timedelta(days=7 - dow(dt.date(y, 1, 6)))
    if d.month == 1 and d < ordtime:
        return f"Nat{d.day:02d}"
    e = easter(y)
    t = (d - e).days
    if t < -63:
        return f"Epi{(d - ordtime).days // 7 + 1}"
    if t < -56:
        return "Quadp1"
    if t < -49:
        return "Quadp2"
    if t < -42:
        return "Quadp3"
    if t < 0:
        return f"Quad{1 + (t + 42) // 7}"
    if t < 56:
        return f"Pasc{t // 7}"
    n = (t - 49) // 7
    if n < 23:
        return f"Pent{n:02d}"
    wdist = ((adv - d).days + 6) // 7
    if wdist < 2:
        return "Pent24"
    if n == 23:
        return "Pent23"
    return f"PentEpi{8 - wdist}"


def sday(d):
    """DO's Sanctoral key: in leap years Feb 24 is '02-29' and later days shift back one."""
    m, day = d.month, d.day
    if leap(d.year) and m == 2:
        if day == 24:
            day = 29
        elif day > 24:
            day -= 1
    return f"{m:02d}-{day:02d}"


_MONTH_START = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334]


def monthday(d):
    """DO's monthday() with the 1960 ('modern') style: e.g. '093-3' for September Ember Wednesday."""
    if d.month < 7:
        return ""
    y = d.year
    lp = 1 if leap(y) else 0
    yday = d.timetuple().tm_yday
    firsts, lit = [], 0
    for m in range(8, 13):
        first = _MONTH_START[m - 1] + 1 + lp
        w = dow(dt.date(y, m, 1))
        fs = first - w
        if w:  # modern style: a month's first Sunday is the first Sunday in it
            fs += 7
        firsts.append(fs)
        if yday >= fs:
            lit = m
        else:
            break
    if not lit:
        return ""
    adv = advent1(y).timetuple().tm_yday
    if lit > 10 and yday >= adv:
        return ""
    week = (yday - firsts[lit - 8]) // 7
    if lit == 10 and week >= 2 and dt.date(y, 1, 1) + dt.timedelta(days=firsts[2] - 1) >= dt.date(y, 10, 4):
        week += 1
    if lit == 11:
        week = 4 - (adv - yday - 1) // 7
        if week == 1:
            week = 0
    return f"{lit:02d}{week + 1}-{dow(d)}"
