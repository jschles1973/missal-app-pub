"""Read Divinum Officium data files the way Divinum Officium does (task 1.4).

A port of SetupString.pl's file-loading rules (MIT licence); see README.md."""
import os
import re
from dataclasses import dataclass, field
from functools import lru_cache

VERSION = "Rubrics 1960 - 1960"


@dataclass(frozen=True)
class Context:
    """What a condition may ask about; `tempus` uses Divinum Officium's season names."""
    version: str = VERSION
    tempus: str = "post Pentecosten"
    dayofweek: int | None = None  # 0 = Sunday
    month: int | None = None
    dayname: str = ""  # DO's dayname[0], e.g. 'Pasc2-3'; '' for saints' days
    missanumber: int = 1


# --- conditions ------------------------------------------------------------

STOPWORDS = {"sed": 1, "vero": 1, "atque": 2, "attamen": 3, "si": 0, "deinde": 1}
BACKSCOPED = {"sed", "vero", "atque", "attamen"}
SCOPE_NULL, SCOPE_LINE, SCOPE_CHUNK, SCOPE_NEST = 0, 1, 2, 3

_SCOPE = (r"(?:\bloco\s+(?:hu[ij]us\s+versus|horum\s+versuum)\b)?\s*"
          r"(?:\b(?:(?:dicitur|dicuntur)(?:\s+semper)?|(?:hic\s+versus\s+)?omittitur|"
          r"(?:hoc\s+versus\s+)?omittitur|(?:hæc\s+versus\s+)?omittuntur|"
          r"(?:hi\s+versus\s+)?omittuntur|(?:haec\s+versus\s+)?omittuntur)\b)?")
_STOP = "|".join(STOPWORDS)
CONDITIONAL = re.compile(r"\(\s*((?:(?:" + _STOP + r")\b\s*)*)(.*?)(" + _SCOPE + r")?\s*\)", re.I)
LINE_CONDITIONAL = re.compile(r"^\s*" + CONDITIONAL.pattern + r"\s*(.*)$", re.I)
SECTION = re.compile(r"^\s*\[([\w #,:-]+)\](?:\s*" + CONDITIONAL.pattern + r")?", re.I)
INCLUSION = re.compile(r"^\s*@([^\n:]+)?(?::([^\n:]+?))?[^\S\n\r]*(?::(.*))?$")
BLANK = re.compile(r"^\s*_?\s*$")


def _subjects(ctx):
    return {
        "rubricis": ctx.version, "rubrica": ctx.version, "communi": ctx.version,
        "tempore": ctx.tempus, "missa": str(ctx.missanumber),
        "die": "", "feria": "" if ctx.dayofweek is None else str(ctx.dayofweek + 1),
        "commune": "", "votiva": "", "officio": "", "ad": "missam",
        "mense": "" if ctx.month is None else str(ctx.month),
        "anno": "", "dioecesis": "", "tonus": "", "toni": "",
    }


PREDICATES = {
    "tridentina": lambda s: "Trident" in s,
    "monastica": lambda s: "Monastic" in s,
    "innovata": lambda s: bool(re.search(r"2020 USA|NewCal", s, re.I)),
    "innovatis": lambda s: bool(re.search(r"2020 USA|NewCal", s, re.I)),
    "paschali": lambda s: bool(re.search(r"Paschæ|Ascensionis|Octava Pentecostes", s, re.I)),
    "post septuagesimam": lambda s: bool(re.search(r"Septua|Quadra|Passio", s, re.I)),
    "prima": lambda s: s == "1", "secunda": lambda s: s == "2", "tertia": lambda s: s == "3",
    "longior": lambda s: s == "1", "brevior": lambda s: s == "2",
    "summorum pontificum": lambda s: bool(re.search(r"194[2-9]]|195[45]|196", s)),
    "feriali": lambda s: bool(re.search(r"feria|vigilia", s, re.I)),
}


def vero(condition, ctx):
    """Evaluate a condition such as 'rubrica 196 aut rubrica 1955' (port of vero())."""
    condition = condition.strip()
    if not condition:
        return True
    subjects = _subjects(ctx)
    for alt in re.split(r"\baut\b", condition):
        negation, ok = False, True
        for part in re.split(r"\b(et|nisi)\b", alt):
            if part == "nisi":
                negation = True
                continue
            if part == "et":
                continue
            part = re.sub(r"\s+", " ", part.strip())
            words = part.split(" ", 1)
            subject, predicate = (words + [""])[:2] if len(words) > 1 else ("", words[0])
            if subject and subject.lower() not in subjects:
                predicate, subject = f"{subject} {predicate}", ""
            subject = subject or "tempore"
            text = predicate
            pred = PREDICATES.get(predicate.lower()) or (lambda s, t=text: bool(re.search(t, s, re.I)))
            value = subjects.get(subject.lower())
            if value is None or not (pred(value) != negation):
                ok = False
                break
        if ok:
            return True
    return False


def _parse_conditional(stopwords, condition, scope, ctx):
    words = stopwords.lower().split()
    strength = sum(STOPWORDS.get(w, 0) for w in words)
    result = vero(condition, ctx)
    implicit = any(w in BACKSCOPED for w in words)
    scope = scope or ""
    if re.search(r"versuum|omittuntur", scope, re.I):
        back = SCOPE_NEST
    elif re.search(r"versus|omittitur", scope, re.I):
        back = SCOPE_CHUNK
    elif not re.search(r"semper", scope, re.I) and implicit:
        back = SCOPE_LINE
    else:
        back = SCOPE_NULL
    if re.search(r"omittitur|omittuntur", scope, re.I):
        fwd = SCOPE_NULL
    elif re.search(r"dicuntur", scope, re.I):
        fwd = SCOPE_CHUNK if back == SCOPE_CHUNK else SCOPE_NEST
    else:
        fwd = SCOPE_CHUNK if back in (SCOPE_CHUNK, SCOPE_NEST) else SCOPE_LINE
    return strength, result, back, fwd


def process_conditional_lines(lines, ctx):
    """Port of process_conditional_lines(): drop lines whose conditions fail."""
    AFF, NOT_YET, DUMMY = 1, 0, 2
    out = []
    stack = [[AFF, SCOPE_NEST]]
    offsets = [-1]
    for line in lines:
        m = LINE_CONDITIONAL.match(line)
        if m:
            strength, result, back, fwd = _parse_conditional(m.group(1) or "", m.group(2), m.group(3), ctx)
            line = m.group(4)
            last = len(offsets) - 1
            if stack[-1][0] == AFF or strength >= last:
                if strength >= last:
                    stack = []
                elif strength >= last - (len(stack) - 1):
                    del stack[last - strength:]
                if result:
                    fence = offsets[strength] if last >= strength else -1
                    if back == SCOPE_LINE:
                        if len(out) - 1 > fence:
                            out.pop()
                    elif back == SCOPE_CHUNK:
                        while len(out) - 1 > fence and not BLANK.match(out[-1]):
                            out.pop()
                        while len(out) - 1 > fence and BLANK.match(out[-1]):
                            out.pop()
                    elif back == SCOPE_NEST:
                        del out[fence + 1:]
                if fwd == SCOPE_NULL:
                    fwd, result = SCOPE_NEST, True
                if result:
                    while len(offsets) <= strength:
                        offsets.append(-1)
                    for i in range(strength + 1):
                        offsets[i] = len(out) - 1
                while strength < (len(offsets) - 1) - (len(stack) - 1) - 1:
                    stack.append([DUMMY, fwd])
                stack.append([AFF if result else NOT_YET, fwd])
            if not line:
                continue
        if line.startswith("~"):
            line = line[1:]
        if stack[-1][0] == AFF:
            out.append(line)
        while stack[-1][1] == SCOPE_LINE or (stack[-1][1] == SCOPE_CHUNK and BLANK.match(line)):
            stack.pop()
            while stack and stack[-1][0] == DUMMY:
                stack.pop()
            if not stack:
                stack.append([AFF, SCOPE_NEST])
    return out


# --- files -------------------------------------------------------------------

@dataclass
class Library:
    """A checkout of Divinum Officium's `web/www` folder."""
    root: str
    _cache: dict = field(default_factory=dict)

    def path(self, lang, fname):
        """Where DO would read `fname` (e.g. 'Sancti/12-08.txt') for `lang`."""
        missa = os.path.join(self.root, "missa", lang, fname)
        horas = os.path.join(self.root, "horas", lang, fname)
        if re.search(r"(^|/)C\d", fname) or fname.startswith("Commune/"):
            if os.path.exists(horas):
                return horas
        if os.path.exists(missa):
            return missa
        if os.path.exists(horas):
            return horas
        return None

    def parse(self, lang, fname, ctx):
        """Sections of one file with its conditions applied, no inclusions resolved."""
        key = ("parse", lang, fname, ctx)
        if key in self._cache:
            return self._cache[key]
        path = self.path(lang, fname)
        sections = {}
        if path:
            raw, name, use = {}, "__preamble", True
            selfname = fname[:-4] if fname.endswith(".txt") else fname
            for line in open(path, encoding="utf-8").read().splitlines():
                if line.startswith("["):
                    m = SECTION.match(line)
                    if m:
                        cond = m.group(3)
                        if not cond or vero(cond, ctx):
                            use, name = True, m.group(1)
                            raw[name] = []
                        else:
                            use = False
                        continue
                if not use:
                    continue
                if line.startswith("@") and name != "__preamble":
                    im = INCLUSION.match(line)
                    if im:
                        line = "@" + (im.group(1) or selfname) + ":" + (im.group(2) or name) + \
                               (":" + im.group(3) if im.group(3) else "")
                raw.setdefault(name, []).append(line)
            for k, v in raw.items():
                sections[k] = "\n".join(process_conditional_lines(v, ctx) + [""])
        self._cache[key] = sections
        return sections

    def layered(self, lang, fname, ctx):
        """English layers over Latin: missing English sections come from Latin."""
        own = dict(self.parse(lang, fname, ctx))
        if lang != "Latin":
            base = self.parse("Latin", fname, ctx)
            if own:
                if own.get("__preamble") != base.get("__preamble"):
                    own["__preamble"] = own.get("__preamble", "") + "\n" + base.get("__preamble", "")
                for k, v in base.items():
                    if not own.get(k):
                        own[k] = v
            else:
                own = dict(base)
        return own

    def sections(self, lang, fname, ctx, resolve=True, _depth=0):
        """Port of setupstring(): sections with whole-file and section inclusions resolved."""
        if not fname.endswith(".txt"):
            fname += ".txt"
        key = ("sections", lang, fname, ctx, resolve)
        if key in self._cache:
            return dict(self._cache[key])
        s = self.layered(lang, fname, ctx)
        pre = s.pop("__preamble", "")
        for m in re.finditer(r"^\s*@([^\n:]+)", pre, re.M):
            inc = m.group(1).strip() + ".txt"
            if inc == fname or _depth > 8:
                continue
            other = self.sections(lang, inc, ctx, resolve=False, _depth=_depth + 1)
            for k, v in other.items():
                if not s.get(k):
                    s[k] = v
        if resolve:
            order = (["Rule"] if "Rule" in s else []) + [k for k in s if k != "Rule"]
            for k in order:
                for _ in range(8):
                    if "@" not in s[k]:
                        break
                    new = re.sub(r"^\s*@([^\n:]+)?(?::([^\n:]+?))?[^\S\n\r]*(?::(.*))?$\n?",
                                 lambda m: self._include(s, lang, m.group(1), m.group(2) or k, m.group(3),
                                                         ctx, _depth),
                                 s[k], flags=re.M)
                    if new == s[k]:
                        break
                    s[k] = new
        if "Officium" in s and "Rank" in s:
            s["Officium"] = s["Officium"].rstrip()
            s["Rank"] = re.sub(r"^.*?;;", s["Officium"] + ";;", s["Rank"], count=1)
        self._cache[key] = s
        return dict(s)

    def _include(self, sections, lang, fname, section, subs, ctx, depth):
        if fname:
            other = self.sections(lang, fname.strip(), ctx, resolve=False, _depth=depth + 1)
        else:
            other = sections
        text = other.get(section)
        if not text:
            return f"{fname}:{section} is missing!\n"
        text = re.sub(r"\n+$", "\n", text)
        return substitute(text, subs or "")


def substitute(text, subs):
    """Port of do_inclusion_substitutions(): s/x/y/ edits and line selections."""
    for m in re.finditer(r"(?:s/(?P<s>[^/]*)/(?P<r>[^/]*)/(?P<f>[gism]*))|(?:(?P<n>!?)(?P<b>\d+)(-(?P<e>\d+))?)", subs):
        if m.group("b"):
            start = int(m.group("b")) - 1
            length = int(m.group("e")) - start if m.group("e") else 1
            lines = text.split("\n")
            picked = lines[start:start + length]
            rest = lines[:start] + lines[start + length:]
            text = "\n".join(rest if m.group("n") else picked) + "\n"
        else:
            flags = m.group("f") or ""
            pat = _perl_regex(m.group("s"))
            rep = re.sub(r"\$(\d)", r"\\\1", m.group("r"))
            re_flags = (re.I if "i" in flags else 0) | (re.S if "s" in flags else 0) | (re.M if "m" in flags else 0)
            try:
                text = re.sub(pat, rep, text, count=0 if "g" in flags else 1, flags=re_flags)
            except re.error:
                pass
    return text


def _perl_regex(p):
    return p.replace("\\$", "$")
