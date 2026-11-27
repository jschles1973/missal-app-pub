"""Holy days of obligation in the United States (task 2.3).

Each row gets `holy_day`: 'obligation', 'lifted' or None; the rules are in README.md."""
import datetime as dt

LIFTED_ON_SATURDAY_OR_MONDAY = {(1, 1), (8, 15), (11, 1)}
ALWAYS = {(12, 8), (12, 25)}


def holy_day(d, form, celebration_id=""):
    md = (d.month, d.day)
    wd = d.weekday()  # Monday 0 ... Saturday 5, Sunday 6
    if md in LIFTED_ON_SATURDAY_OR_MONDAY:
        return "lifted" if wd in (0, 5) else "obligation"
    if md in ALWAYS:
        if md == (12, 8) and form == "OF" and wd == 6:
            return None  # the Advent Sunday is kept; the solemnity moves to Monday
        return "obligation"
    if md == (12, 9) and form == "OF" and celebration_id == "of.sanct.12-08":
        return "lifted"
    if form == "OF" and celebration_id == "of.temp.ascension":
        return "obligation"
    return None


def flag(rows):
    """Adds `holy_day` to each calendar row (both forms)."""
    for r in rows:
        r["holy_day"] = holy_day(dt.date.fromisoformat(r["date"]), r["form"], r["celebration_id"])
    return rows
