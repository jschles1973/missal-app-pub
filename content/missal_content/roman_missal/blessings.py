"""Roman Missal import, part 4: the 20 Solemn Blessings, as forms of the Blessing (R3.25).
Which days each fits is in rules/of_days.yaml; README.md in this folder."""
import re

from .text import fix_text

START, END = "1. Advent", "PRAYERS OVER THE PEOPLE"
RUNNING_HEAD = re.compile(r"^(\d+ )?[A-Z][A-Z ]+[A-Z]( \d+)?$")  # page headers like "676 THE ORDER OF MASS"
HEADING = re.compile(r"^(\d{1,2})\. (.+)$")


FINAL = ("And may the blessing of almighty God, the Father, and the Son, ✠ and the Holy Spirit, "
         "come down on you and remain with you for ever.")


def _clean(s):
    # The closing part is the same in every blessing; the scan misreads its crosses.
    return FINAL if s.startswith("And may the blessing of almighty God") else s.replace(" * ", " ✠ ").strip()


def read(lines, fixes=None):
    """[(number, title, [part, ...])] from the scan's text lines; each part ends with "R. Amen"."""
    fixes = fixes or {}
    try:
        i = next(k for k, s in enumerate(lines) if s.strip() == START)
    except StopIteration:
        return []
    out, cur, words = [], None, []
    for s in lines[i:]:
        s = s.strip()
        if s.startswith(END) and cur:
            break
        if not s or s.isdigit() or RUNNING_HEAD.match(s) or re.match(r"^[IV]+\. [A-Z]", s):
            continue
        m = HEADING.match(s)
        if m and int(m.group(1)) == len(out) + 1 and not words:
            cur = (int(m.group(1)), m.group(2).strip(), [])
            out.append(cur)
            continue
        if s.startswith("R. Amen"):
            cur[2].append(_clean(fix_text(" ".join(words), fixes)))
            words = []
            continue
        words.append(s)
    return out


def forms(blessings, dv, amen, rules):
    """The Blessing's forms: "Blessing~<title>: Solemn Blessing#solemn-<n>" sections."""
    out = []
    for n, title, parts in blessings:
        if n not in rules:
            continue
        name = re.sub(r"^(The |For the |In )", "", title)
        items = [dict(dv[0]), dict(dv[1]), dict(t="line", who="D", la="", en="Bow down for the blessing.", voice="aloud")]
        for p in parts:
            items += [dict(t="line", who="P", la="", en=p, voice="aloud"), dict(amen)]
        out.append(dict(name=f"Blessing~{name}: Solemn Blessing#solemn-{n}", la="Benedictio",
                        rite="Concluding Rites", posture="Stand", pos="chair", items=items))
    return out
