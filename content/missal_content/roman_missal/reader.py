"""Roman Missal import, part 2: reading a printed Mass and its Prefaces.
See README.md in this folder."""
import re

from .text import CITE, CONCLUSION, HEADINGS, MONTHS, ORATIONS, RUBRIC, fix_text, heading, is_junk


class Part:
    """One printed Mass part: slot, citation, lines, label ("Or", ...) and where printed."""

    def __init__(self, slot, cite, lines, label, at):
        self.slot, self.cite, self.lines, self.label, self.at = slot, cite, lines, label, at

    def __repr__(self):
        return f"<{self.slot} {self.label or ''} {self.cite or ''} {self.lines[:1]}>"


class Reader:
    def __init__(self, lines, fixes, problems):
        self.L, self.fixes, self.problems = lines, fixes, problems
        self.pending = []  # oration headings printed out of place (the scan put them early)

    def oration(self, i, first=""):
        """Lines of a prayer from index i up to its conclusion. Returns (lines, next i)."""
        out = [first] if first else []
        if first and CONCLUSION.search(first):
            return out, i
        while i < len(self.L):
            s = self.L[i].text
            if heading(s) or s == "Or:" or len(out) > 30:
                self.problems.append(f"no conclusion: scan line {self.L[i].n}")
                return out, i
            i += 1
            if not re.search(r"[A-Za-z]", s):
                continue
            if not out and RUBRIC.match(s):
                while i < len(self.L) and not re.search(r"[.:]\s*$", s):  # a rubric over two lines
                    s = self.L[i].text
                    i += 1
                continue
            out.append(s)
            if CONCLUSION.search(s):
                break
        return out, i

    def antiphon(self, i):
        """Lines of an antiphon from index i to the end of its paragraph."""
        out = []
        while i < len(self.L):
            ln = self.L[i]
            s = ln.text
            if heading(s) or s.startswith("Or:") or s.startswith("When ") and "read" in s or RUBRIC.match(s):
                break
            if out and ln.gap >= 2:
                prev = out[-1]
                if re.search(r"[.!?]\s*$", prev) or not s[:1].islower():
                    break
            out.append(s)
            i += 1
        return out, i

    def part(self, i):
        """The part whose heading is at index i (with any alternatives). Returns (parts, next i)."""
        m = heading(self.L[i].text)
        slot, rest = HEADINGS[m.group(1)], m.group(2).strip()
        at = (self.L[i].n, self.L[i].page)
        i += 1
        # Two headings run together in the scan: see README.md, "Merged headings".
        self.queue = []
        while i < len(self.L) and heading(self.L[i].text) and not heading(self.L[i].text).group(2) \
                and HEADINGS[heading(self.L[i].text).group(1)] in ORATIONS:
            self.queue.append(HEADINGS[heading(self.L[i].text).group(1)])
            i += 1
        parts = []
        if slot in ORATIONS:
            label = None
            while True:
                # Christmas weekdays: "Before the Solemnity of the Epiphany" / "After ..."
                if i < len(self.L) and re.match(r"^(Before|After) the Solemnity", self.L[i].text):
                    label = self.L[i].text
                    i += 1
                lines, i = self.oration(i, rest)
                rest = ""
                parts.append(Part(slot, None, lines, label, at))
                label = None
                while i < len(self.L) and re.match(r"^R[k.]* Amen\.$", self.L[i].text):
                    i += 1
                if i < len(self.L) and self.L[i].text == "Or:":
                    label, i = "Or", i + 1
                    continue
                if i < len(self.L) and re.match(r"^(Before|After) the Solemnity", self.L[i].text):
                    continue
                return parts, i
        cite, label = rest, None
        while True:
            if not cite and i < len(self.L) and CITE.match(self.L[i].text) and len(self.L[i].text) < 45:
                cite, i = self.L[i].text, i + 1
            if i < len(self.L) and self.L[i].text == "for optional use":
                i += 1
            lines, i = self.antiphon(i)
            if lines:
                parts.append(Part(slot, cite or None, lines, label, at))
            if i >= len(self.L):
                return parts, i
            s = self.L[i].text
            if s.startswith("Or:"):
                cite, label, i = s[3:].strip(), "Or", i + 1
                continue
            m = re.match(r"^(When .*? (?:is|are) (?:not )?read)\s*:?\s*(.*)$", s)
            if m and len(parts) < 6:
                label, cite, i = m.group(1), m.group(2), i + 1
                continue
            return parts, i


# --- Prefaces -----------------------------------------------------------------------------

DIALOGUE = re.compile(r"^(V\.|R\.|Text without music|The Lord be with you|And with your spirit|"
                      r"Lift up your hearts|We lift them up|Let us give thanks|It is right and just)")
SANCTUS = re.compile(r"^Holy, Holy, Holy")


def preface_body(lines, i, end=None):
    """A Preface's text from its heading to the Sanctus, without music; returns (lines, i)."""
    j, end = i, min(len(lines), end or i + 400)
    # the first Sanctus closes the first printing; prefer the plain text if one follows
    first_sanctus = next((k for k in range(i, end) if SANCTUS.match(lines[k].text)), None)
    if first_sanctus is None:
        return [], i + 1
    plain = next((k for k in range(i, end) if lines[k].text.startswith("Text without music")), None)
    plain_stop = plain is not None and next((k for k in range(plain, end) if SANCTUS.match(lines[k].text)), None)
    if plain_stop:
        j, stop = plain, plain_stop
    else:
        stop = first_sanctus
    body = []
    for k in range(j + 1, stop):
        s = lines[k].text
        if DIALOGUE.match(s) or is_junk(s):
            continue
        if not body and not re.search(r"truly right|right and just|It is truly|truly just|tis truly", s):
            continue  # heading, subtitle and rubric lines before the text
        body.append(lines[k])
    return body, stop + 1


def prefaces(lines, start, end, fixes):
    """Prefaces of the Order of Mass section: {page: {"title", "lines"}} in book order."""
    out = {}
    i = start
    while i < end:
        s = lines[i].text
        m = re.match(r"^(COMMON )?PREFACE\b(.*)$", s)
        if m and _upper(s):
            title = _preface_title(s)
            nxt = next((k for k in range(i + 1, end) if re.match(r"^(COMMON )?PREFACE\b", lines[k].text)
                        and _upper(lines[k].text)), end)
            body, j = preface_body(lines, i, nxt)
            if body:
                out.setdefault(lines[i].page, []).append(
                    {"title": title, "paras": paragraphs(body, fixes), "page": lines[i].page})
            i = max(j, i + 1)
            continue
        i += 1
    return out


def paragraphs(body, fixes):
    """Preface lines (Line objects) -> its printed paragraphs, each one string."""
    out = []
    for ln in body:
        t = fix_text(ln.text, fixes)
        if not out or (ln.gap >= 1 and re.search(r"[.:!?]$", out[-1]) and t[:1].isupper()):
            out.append(t)
        else:
            out[-1] += " " + t
    return out


def _upper(s):
    """A heading in capitals (the roman numerals may be misread as Il, |, ])."""
    s = re.sub(r"(?<=PREFACE )[IVXl|\]1]+\]?", "", s)
    return s.upper() == s


def _preface_title(s):
    s = re.sub(r"\bPREFACE [|lI1]{1,3}\]?\b", lambda m: "PREFACE " + "I" * len(m.group()[8:].rstrip("]")), s)
    s = re.sub(r"\b(IIl|IlI|III\])(?=\s)|\bII\](?=\s)", "III", s)
    s = re.sub(r"\b(Il|I1|lI|Il\])(?=\s)", "II", s)
    s = s.replace("PREFACE | ", "PREFACE I ")
    words = s.title().replace(" Of ", " of ").replace(" The ", " the ").replace(" For ", " for ")
    words = re.sub(r"\b(Ii|Iii|Iv|Vi|Vii|Viii)\b", lambda m: m.group().upper(), words)
    return words.replace(" And ", " and ").replace(" In ", " in ")


# --- Walking the Propers ------------------------------------------------------------------

ORATION_START = re.compile(r"^(O God|God|Lord|Almighty|Grant|Father|Merciful|All-powerful|Pour|Look|"
                           r"Keep|May|Stir|Hear|Accept|Receive|We|Through|Bestow|Be|Let)\b")
PREFACE_REF = re.compile(r"^(Preface|Common Preface)\b(?!:)")
PREFACE_INLINE = re.compile(r"^Preface\s*:\s*(.*)$")


class Mass:
    def __init__(self, key, variant, title, at):
        self.key, self.variant, self.title, self.at = key, variant, title, at
        self.parts = {}          # slot -> [Part]
        self.preface_refs = []   # pages, or names
        self.preface_inline = None  # {"title", "paras"}
        self.common = None       # page of the Common it names
        self.common_text = ""

    def add(self, parts):
        """False if this Mass already has that part (then the parts are not added)."""
        slot = parts[0].slot
        if slot in self.parts:
            return False
        self.parts[slot] = parts
        return True

    def __repr__(self):
        return f"<Mass {self.key}/{self.variant} {sorted(self.parts)}>"


def walk(lines, start, end, on_text, fixes, problems):
    """Reads the Mass parts in lines[start:end]; on_text handles every other line."""
    r = Reader(lines, fixes, problems)
    mass, i = None, start
    while i < end:
        ln = lines[i]
        s = ln.text
        if heading(s):
            parts, i = r.part(i)
            for slot in r.queue:
                nxt = lines[i].text if i < end else ""
                if re.match(r"^(%s) \d" % "|".join(MONTHS), nxt) or nxt.startswith(("[", "From the")) \
                        or nxt.isupper() or heading(nxt):
                    r.pending.append(slot)
                else:
                    more, i = r.oration(i)
                    parts.append(Part(slot, None, more, "queued", (lines[i - 1].n, lines[i - 1].page)))
            queued = [p for p in parts if p.label == "queued"]
            parts = [p for p in parts if p.label != "queued"]
            if mass is not None and parts:
                if hasattr(on_text, "starts_new") and on_text.starts_new(mass, parts[0].slot):
                    mass = on_text.split(mass)
                if not mass.add(parts) and hasattr(on_text, "split"):
                    mass = on_text.split(mass)
                    mass.add(parts)
                elif parts[0].slot in mass.parts and mass.parts[parts[0].slot] is not parts:
                    problems.append(f"twice: {mass.key}/{mass.variant} {parts[0].slot} at line {parts[0].at[0]}")
            for p in queued:
                p.label = None
                if mass is not None and not mass.add([p]):
                    problems.append(f"twice: {mass.key}/{mass.variant} {p.slot} at line {p.at[0]}")
            continue
        if r.pending and mass is not None and not mass.parts and (mass.common or ORATION_START.match(s)) \
                and not s.startswith("From the") and not PREFACE_REF.match(s):
            slot = r.pending.pop(0)
            lines_, i = r.oration(i)
            mass.add([Part(slot, None, lines_, None, (ln.n, ln.page))])
            continue
        s = re.sub(r"^\d+\.\s+(?=Preface)", "", s)
        m = PREFACE_INLINE.match(s)
        if m and mass is not None:
            nxt = next((k for k in range(i + 1, min(end, i + 500)) if heading(lines[k].text)), end)
            ref = next((lines[k].text for k in range(i + 1, nxt)
                        if lines[k].text.startswith("Text without music") and pages_of(lines[k].text)), None)
            if ref:  # printed with music only; the plain text is the one at that page
                mass.preface_refs.append(ref.split(":", 1)[1].strip())
                i = nxt
                continue
            body, j = preface_body(lines, i, nxt)
            if body:
                if mass.preface_inline:
                    problems.append(f"two Prefaces: {mass.key} at line {ln.n}")
                mass.preface_inline = {"title": "Preface: " + m.group(1).rstrip("."), "paras": paragraphs(body, fixes),
                                       "page": ln.page}
                i = j
                continue
        if PREFACE_REF.match(s) and mass is not None:
            ref = s
            k = i + 1
            while not re.search(r"\.\s*$", ref) and k < end and k < i + 3:
                ref += " " + lines[k].text
                k += 1
            mass.preface_refs.append(ref)
            i = k
            continue
        if (s.startswith("From the Common") or s.startswith("From the Masses")) and mass is not None:
            ref = s
            k = i + 1
            while (ref.count("(") > ref.count(")") or not re.search(r"[.)],?\s*$", ref)) and k < end \
                    and k < i + 4 and not heading(lines[k].text):
                ref += " " + lines[k].text
                k += 1
            pm = re.search(r"\(pp?\. (\d+)", ref)
            if pm and mass.common is None:
                mass.common = int(pm.group(1))
                mass.common_text = re.sub(r"\s*\(pp?\. [\d\-–, ]+\)", "", ref.split(", or ")[0]).rstrip(".,")
            i = k
            continue
        mass = on_text(ln, i, mass)
        i += 1


def pages_of(ref):
    """'Preface I or II of Advent, pp. 534-537.' -> (534, 537)."""
    m = re.search(r"pp?\.\s*(\d+)(?:\s*[-–]\s*(\d+))?", ref)
    if not m:
        return None
    a = int(m.group(1))
    return a, int(m.group(2) or a)
