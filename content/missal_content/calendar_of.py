"""The modern Roman calendar for the United States (task 2.1; R6.1, R6.7).

Our own rules from the Universal Norms and the US bishops' norms; precedence in README.md."""
import datetime as dt
import os

import yaml

from .calendar1962 import advent1, easter

DAY = dt.timedelta(days=1)
WEEKDAYS = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August",
          "September", "October", "November", "December"]
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MOTHER_OF_CHURCH = "of.sanct.mary-mother-church"
DAY_OF_PRAYER = "of.sanct.01-22"  # kept like a memorial, but it does not push out the day's saints
RULES = os.path.join(HERE, "calendar", "of_us.yaml")


def dow(d):
    """0 = Sunday."""
    return (d.weekday() + 1) % 7


def ordinal(n):
    suffix = "th" if 10 <= n % 100 <= 20 else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")
    return f"{n}{suffix}"


def epiphany(y):
    """US: the Sunday from January 2 to 8."""
    d = dt.date(y, 1, 2)
    while dow(d):
        d += DAY
    return d


def baptism(y):
    ep = epiphany(y)
    return ep + DAY if ep.day >= 7 else ep + 7 * DAY


def holy_family(y):
    """The Sunday within the Christmas Octave, or December 30 when there is none."""
    for k in range(26, 32):
        if dow(dt.date(y, 12, k)) == 0:
            return dt.date(y, 12, k)
    return dt.date(y, 12, 30)


def cycles(d):
    """(Sunday cycle A/B/C, weekday cycle I/II) of the liturgical year d falls in."""
    ly = d.year + 1 if d >= advent1(d.year) else d.year
    return "ABC"[(ly - 1) % 3], "I" if ly % 2 else "II"


def T(key, title, n, color, season, rank):
    return {"id": "of.temp." + key, "title": title, "n": n, "color": color, "season": season,
            "rank": rank, "kind": "temporal"}


def temporal(d):
    """The day of the temporal cycle (Proper of Time) for date d."""
    y, w = d.year, dow(d)
    wd = WEEKDAYS[w]
    E, adv, xmas = easter(y), advent1(y), dt.date(y, 12, 25)
    ep, bap = epiphany(y), baptism(y)
    ash, palm, pent = E - 46 * DAY, E - 7 * DAY, E + 49 * DAY
    if d >= xmas:
        if d == xmas:
            return T("christmas", "The Nativity of the Lord (Christmas)", 2, "white", "Christmas Time", "Solemnity")
        if d == holy_family(y):
            return T("holy-family", "The Holy Family of Jesus, Mary and Joseph", 5, "white", "Christmas Time", "Feast")
        k = (d - xmas).days + 1
        return T(f"christmas-{k}", f"{ordinal(k)} Day within the Octave of Christmas", 9, "white",
                 "Christmas Time", "Weekday")
    if d >= adv:
        wk = (d - adv).days // 7 + 1
        if w == 0:
            return T(f"adv{wk}-0", f"{ordinal(wk)} Sunday of Advent", 2, "rose" if wk == 3 else "violet",
                     "Advent", "Sunday")
        if d.month == 12 and d.day >= 17:
            return T(f"dec{d.day}", f"December {d.day}", 9, "violet", "Advent", "Weekday")
        return T(f"adv{wk}-{w}", f"{wd} of the {ordinal(wk)} Week of Advent", 13, "violet", "Advent", "Weekday")
    if d <= bap:
        if d.month == 1 and d.day == 1:
            return T("christmas-8", "Octave Day of Christmas", 9, "white", "Christmas Time", "Weekday")
        if d == ep:
            return T("epiphany", "The Epiphany of the Lord", 2, "white", "Christmas Time", "Solemnity")
        if d == bap:
            return T("baptism", "The Baptism of the Lord", 5, "white", "Christmas Time", "Feast")
        if d < ep:
            return T(f"jan{d.day:02d}", f"January {d.day}", 13, "white", "Christmas Time", "Weekday")
        return T(f"epiphany-{w}", f"{wd} after Epiphany", 13, "white", "Christmas Time", "Weekday")
    if d < ash:
        s2 = bap + (7 - dow(bap)) * DAY
        n = 1 if d < s2 else 2 + (d - s2).days // 7
        return _ot(n, w)
    if d < palm:
        if d == ash:
            return T("ash", "Ash Wednesday", 2, "violet", "Lent", "Weekday")
        l1 = ash + 4 * DAY
        if d < l1:
            return T(f"ash-{w}", f"{wd} after Ash Wednesday", 9, "violet", "Lent", "Weekday")
        wk = (d - l1).days // 7 + 1
        if w == 0:
            return T(f"lent{wk}-0", f"{ordinal(wk)} Sunday of Lent", 2, "rose" if wk == 4 else "violet",
                     "Lent", "Sunday")
        return T(f"lent{wk}-{w}", f"{wd} of the {ordinal(wk)} Week of Lent", 9, "violet", "Lent", "Weekday")
    if d < E:
        k = (d - palm).days
        if k == 0:
            return T("palm", "Palm Sunday of the Passion of the Lord", 2, "red", "Lent", "Sunday")
        if k < 4:
            return T(f"holy-{w}", f"{wd} of Holy Week", 2, "violet", "Lent", "Weekday")
        if k == 4:
            return T("holy-thursday", "Thursday of the Lord's Supper (Holy Thursday)", 1, "white",
                     "Easter Triduum", "Triduum")
        if k == 5:
            return T("good-friday", "Friday of the Passion of the Lord (Good Friday)", 1, "red",
                     "Easter Triduum", "Triduum")
        return T("holy-saturday", "Holy Saturday", 1, "white", "Easter Triduum", "Triduum")
    if d <= pent:
        k = (d - E).days
        wk = k // 7 + 1
        if k == 0:
            return T("easter", "Easter Sunday of the Resurrection of the Lord", 1, "white", "Easter Triduum",
                     "Solemnity")
        if k < 7:
            return T(f"easter1-{w}", f"{wd} within the Octave of Easter", 2, "white", "Easter Time",
                     "Octave of Easter")  # ranked with solemnities, but not called one
        if k == 7:
            return T("easter2-0", "2nd Sunday of Easter (Sunday of Divine Mercy)", 2, "white", "Easter Time",
                     "Sunday")
        if k == 42:
            return T("ascension", "The Ascension of the Lord", 2, "white", "Easter Time", "Solemnity")
        if k == 49:
            return T("pentecost", "Pentecost Sunday", 2, "red", "Easter Time", "Solemnity")
        if w == 0:
            return T(f"easter{wk}-0", f"{ordinal(wk)} Sunday of Easter", 2, "white", "Easter Time", "Sunday")
        return T(f"easter{wk}-{w}", f"{wd} of the {ordinal(wk)} Week of Easter", 13, "white", "Easter Time",
                 "Weekday")
    k = (d - E).days
    king = adv - 7 * DAY
    if k == 56:
        return T("trinity", "The Most Holy Trinity", 3, "white", "Ordinary Time", "Solemnity")
    if k == 63:
        return T("corpus-christi", "The Most Holy Body and Blood of Christ (Corpus Christi)", 3, "white",
                 "Ordinary Time", "Solemnity")
    if k == 68:
        return T("sacred-heart", "The Most Sacred Heart of Jesus", 3, "white", "Ordinary Time", "Solemnity")
    if d == king:
        return T("christ-king", "Our Lord Jesus Christ, King of the Universe", 3, "white", "Ordinary Time",
                 "Solemnity")
    return _ot(34 - (king - (d - w * DAY)).days // 7, w)


def _ot(n, w):
    if w == 0:
        return T(f"ot{n}-0", f"{ordinal(n)} Sunday in Ordinary Time", 6, "green", "Ordinary Time", "Sunday")
    return T(f"ot{n}-{w}", f"{WEEKDAYS[w]} of the {ordinal(n)} Week in Ordinary Time", 13, "green",
             "Ordinary Time", "Weekday")


class CalendarOF:
    def __init__(self, path=RULES):
        with open(path, encoding="utf-8") as f:
            self.rules = yaml.safe_load(f)
        self.ranks = self.rules["ranks"]
        self.sanctoral = {}
        for md, entries in self.rules["sanctoral"].items():
            several = len(entries) > 1
            self.sanctoral[md] = [
                self._cel("of.sanct." + md + ("abcdefgh"[i] if several else ""), e)
                for i, e in enumerate(entries)]
        self.movable = {k: self._cel("of.sanct." + k, e) | {"rule": e["rule"]}
                        for k, e in self.rules["movable"].items()}

    def _cel(self, cid, e):
        r = self.ranks[e["rank"]]
        return {"id": cid, "title": e["title"], "n": r["n"], "color": e["color"], "rank": e.get("label", r["label"]),
                "code": e["rank"], "kind": "sanctoral"}

    def _movable_date(self, rule, y):
        if rule.startswith("easter+"):
            return easter(y) + int(rule[7:]) * DAY
        if rule == "4th thursday of november":
            d = dt.date(y, 11, 1)
            while dow(d) != 4:
                d += DAY
            return d + 21 * DAY
        raise SystemExit(f"of_us.yaml: unknown rule {rule!r}")

    def sanctoral_year(self, y):
        """date -> the saints assigned to it in year y, before precedence, with fixed transfers."""
        out = {}
        d = dt.date(y, 1, 1)
        while d.year == y:
            md = f"{d.month:02d}-{d.day:02d}"
            if md in self.sanctoral:
                to = self.rules.get("sunday_moves", {}).get(md)
                day = dt.date(y, *map(int, to.split("-"))) if to and dow(d) == 0 else d
                out.setdefault(day, []).extend(dict(c) for c in self.sanctoral[md])
            d += DAY
        for c in self.movable.values():
            out.setdefault(self._movable_date(c["rule"], y), []).append(dict(c))
        E = easter(y)
        palm = E - 7 * DAY

        def move(md, to):
            frm = dt.date(y, *map(int, md.split("-")))
            cs = [c for c in out.get(frm, []) if c["code"] == "S"]
            for c in cs:
                out[frm].remove(c)
                out.setdefault(to, []).insert(0, c)
        # St Joseph in Holy Week: the Saturday before Palm Sunday (CDW, 2008).
        if palm <= dt.date(y, 3, 19) < E:
            move("03-19", palm - DAY)
        # The Annunciation in Holy Week or the Easter Octave: the Monday after it.
        if palm <= dt.date(y, 3, 25) <= E + 7 * DAY:
            move("03-25", E + 8 * DAY)
        # The Nativity of St John the Baptist on the Sacred Heart: the day before (CDW, 2022).
        if E + 68 * DAY == dt.date(y, 6, 24):
            move("06-24", dt.date(y, 6, 23))
        return out

    def year(self, y):
        """date -> (celebrated, [optional memorials]) for every date of year y."""
        sanct = self.sanctoral_year(y)
        queue, out = [], {}
        d = dt.date(y, 1, 1)
        while d.year == y:
            t = temporal(d)
            cands = sorted(sanct.get(d, []), key=lambda c: c["n"])
            # Solemnities and feasts beat a lower day; memorials are settled below.
            best = next((c for c in cands if c["code"] in "SLF" and c["n"] < t["n"]), None)
            # A displaced solemnity goes to the next day not in nos. 1 to 8 (UNLY 60).
            for c in cands:
                if c["code"] == "S" and c is not best:
                    queue.append(c)
            win = best or t
            if queue and win["n"] > 8:
                win = queue.pop(0)
            options = []
            if win is t and t["n"] >= 9:
                mems = [c for c in cands if c["code"] == "M"]
                opts = [c for c in cands if c["code"] == "O"]
                if t["n"] == 9:
                    # Privileged weekdays: memorials may only be commemorated (UNLY 14).
                    options = mems + opts
                elif len(mems) == 1:
                    # An obligatory memorial leaves out the optional ones (UNLY 60).
                    win = mems[0]
                    if win["id"] == DAY_OF_PRAYER:
                        options = opts
                elif any(c["id"] == MOTHER_OF_CHURCH for c in mems):
                    # Mary, Mother of the Church prevails over another memorial (CDW, 2018).
                    win = next(c for c in mems if c["id"] == MOTHER_OF_CHURCH)
                else:
                    # Two obligatory memorials on one day are both optional.
                    options = mems + opts
            out[d] = (win, options)
            d += DAY
        if queue:
            raise SystemExit(f"OF {y}: no day found for {[c['id'] for c in queue]}")
        return out


def days(start, end, cal=None):
    """Every date from start to end inclusive: dicts ready for the pack (form 'OF')."""
    cal = cal or CalendarOF()
    out, years = [], {}
    d = start
    while d <= end:
        if d.year not in years:
            years = {d.year: cal.year(d.year)}
        win, options = years[d.year][d]
        sun, wk = cycles(d)
        t = temporal(d)
        # Memorials read the weekday's readings (Lectionary, Introduction no. 83).
        readings = win["id"] if win.get("code", "T") in "SLFT" else t["id"]
        out.append({"date": d.isoformat(), "form": "OF", "celebration_id": win["id"],
                    "title_la": "", "title_en": win["title"], "rank": win["rank"], "rank_n": win["n"],
                    "color": win["color"], "season": t["season"], "commemoration": "", "readings_id": readings,
                    "readings_title": win["title"] if readings == win["id"] else t["title"],
                    "options": [c["id"] for c in options],
                    "titles": {c["id"]: ("", c["title"]) for c in options},
                    "sunday_cycle": sun, "weekday_cycle": wk})
        d += DAY
    return out
