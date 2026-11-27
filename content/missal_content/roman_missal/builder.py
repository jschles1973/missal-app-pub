"""Roman Missal import, part 4: matching printed Masses to calendar celebrations.
See README.md in this folder."""
import difflib
import re

from .sections import CONCLUSION_START, DEFAULT_PREFACES, load_fixes, read
from .text import CONCLUSION, ORATIONS, SOURCE, WEEKDAYS, clean_cite, fix_text


def _norm_title(s):
    s = s.lower().replace("saints", "sts").replace("saint", "st").replace("blessed", "bl")
    s = re.sub(r"\b(the|of|and|a|virgin|martyrs?|bishops?|priests?|religious|doctors?|church|pope|deacon|"
               r"abbot|companions|memorial|feast|solemnity)\b", " ", s)
    return re.sub(r"[^a-z ]", " ", s).split()


def title_score(a, b):
    """How alike two saints' titles are (0-1), on the names only."""
    x, y = _norm_title(a), _norm_title(b)
    if not x or not y:
        return 0.0
    common = len(set(x) & set(y))
    return max(common / min(len(set(x)), len(set(y))),
               difflib.SequenceMatcher(None, " ".join(x), " ".join(y)).ratio() * 0.8)


class Builder:
    def __init__(self, data, fixes):
        self.d, self.fixes, self.report = data, fixes, []

    # items -------------------------------------------------------------------------------
    def text(self, lines):
        return fix_text(" ".join(lines), self.fixes.get("words", {}))

    def antiphon_items(self, p):
        items = []
        if p.label and p.label != "Or":
            items.append({"t": "rub", "en": p.label + ":"})
        if p.cite:
            cite = self.fixes.get("cites", {}).get(p.cite.strip()) or clean_cite(p.cite)
            if cite:
                items.append({"t": "cite", "en": cite})
            else:
                line = f"cite-dropped   {p.cite.strip()!r} (scan line {p.at[0]}, page {p.at[1]})"
                if line not in self.report:
                    self.report.append(line)
        items.append({"t": "line", "who": "Ch", "en": self.text(p.lines)})
        return items

    def oration_items(self, p):
        text = self.text(p.lines)
        text = re.sub(r"^[A-Z][^:]{0,200}\b(?:says|sings)\b[^:]*:\s*", "", text)  # "the Priest ... says this prayer:"
        items = []
        if p.label and p.label != "Or" and not p.label.startswith(("Before", "After")):
            items.append({"t": "rub", "en": p.label})
        cut = [m.start() for m in CONCLUSION_START.finditer(text)]
        if cut:
            items += [{"t": "line", "who": "P", "en": text[:cut[-1]].strip()},
                      {"t": "line", "who": "P", "en": text[cut[-1]:].strip()}]
        else:
            items.append({"t": "line", "who": "P", "en": text})
            if not CONCLUSION.search(text):
                self.report.append(f"no-conclusion  scan line {p.at[0]}")
        items.append({"t": "line", "who": "℟", "en": "Amen."})
        return items

    def preface_items(self, pf):
        return [{"t": "rub", "en": pf["title"]}] + [{"t": "line", "who": "P", "en": x} for x in pf["paras"]]

    # prefaces ----------------------------------------------------------------------------
    def prefaces_in(self, a, b):
        """The Prefaces printed on pages a to b."""
        found = [pf for pg in sorted(self.d["prefaces"]) if a <= pg <= b for pf in self.d["prefaces"][pg]]
        return found or [m.preface_inline for m in self.d["time"].values()
                         if m.preface_inline and a <= m.preface_inline["page"] <= b]

    def preface_choices(self, mass, default=None, where=""):
        """[(title, items)] for a Mass: its own printed Preface, the ones it names, or a default."""
        if mass is not None and mass.preface_inline:
            pf = mass.preface_inline
            return [self.preface_items(pf)], pf["title"]
        found = []
        for ref in (mass.preface_refs if mass is not None else []):
            for a, b in [tuple(map(int, x)) for x in re.findall(r"pp?\.\s*(\d+)(?:\s*[-–]\s*(\d+))?", ref)
                         for x in [(x[0], x[1] or x[0])]]:
                for pf in self.prefaces_in(a, b):
                    if pf not in found:
                        found.append(pf)
        if not found and default:
            found = self.prefaces_in(*default)
        if not found:
            self.report.append(f"no-preface     {where}")
            return [], ""
        return [self.preface_items(pf) for pf in found], found[0]["title"]

    # slots -------------------------------------------------------------------------------
    def slot(self, name, parts, note=None, pick=None):
        """One slot with its choices; parts: the printed Part objects for it."""
        if pick:
            parts = [p for p in parts if pick(p)] or parts
        make = self.oration_items if name in ORATIONS else self.antiphon_items
        choices = [make(p) for p in parts]
        if note:
            choices = [[{"t": "rub", "en": note}] + c for c in choices]
        out = {"name": name, "items": choices[0]}
        if len(choices) > 1:
            out["choices"] = [{"items": c} for c in choices]
        return out

    def variant(self, mass, seasons, default_preface=None, common=None, pick_collect=None, where=""):
        slots, pref_title = [], ""
        for name in ("entrance", "collect", "offerings", "preface", "communion", "postcommunion", "people"):
            if name == "preface":
                src = mass if (mass.preface_inline or mass.preface_refs) or common is None else common
                choices, pref_title = self.preface_choices(src, default_preface, where)
                if choices:
                    s = {"name": "preface", "items": choices[0]}
                    if len(choices) > 1:
                        s["choices"] = [{"items": c} for c in choices]
                    slots.append(s)
                continue
            if name in mass.parts:
                slots.append(self.slot(name, mass.parts[name], pick=pick_collect if name == "collect" else None))
            elif common is not None and name in common.parts and name != "people":
                slots.append(self.slot(name, common.parts[name], note=mass.common_text or None))
            elif name != "people":
                self.report.append(f"missing        {where} {name}")
        return {"seasons": seasons, "preface": pref_title, "rank_line": "", "slots": slots}


def _common_default(mass):
    for k, v in DEFAULT_PREFACES.items():
        if k.startswith("Common") and k in (mass.common_text or ""):
            return v
    return DEFAULT_PREFACES["saint"]


def build(path, calendar_ids, fixes=None):
    """The of-ordinary-en celebrations (ids "of.missal.<calendar id>"); returns (cels, report)."""
    fixes = fixes if fixes is not None else load_fixes()
    d = read(path, fixes)
    b = Builder(d, fixes)
    report = [f"scan     {p}" for p in d["problems"]]
    time, pool = d["time"], d["pool"]
    cels = {}

    def add(cid, title, variants):
        cels[cid] = {"id": "of.missal." + cid[3:], "form": "OF", "title": title, "rank": "",
                     "pack": "of-ordinary-en", "variants": variants}

    # Proper of Time
    for cid, title in sorted(calendar_ids.items()):
        if not cid.startswith("of.temp."):
            continue
        key = cid[len("of.temp."):]
        m = re.match(r"^ot(\d+)-(\d)$", key)
        if m:
            n, wd = int(m.group(1)), int(m.group(2))
            mass = time.get((f"ot{n}-0", None)) or time.get((f"ot{n}-1", None))
            if mass:
                add(cid, title, [b.variant(mass, [], DEFAULT_PREFACES["ot-sunday" if wd == 0 else "ot-weekday"],
                                           where=cid)])
            continue
        m = re.match(r"^(jan\d\d|epiphany-(\d))$", key)
        if m:  # weekdays of Christmas Time: the weekday's Mass, Collect before or after Epiphany
            before = key.startswith("jan")
            days = range(1, 7) if before else [int(m.group(2))]
            vs = []
            for wd in days:
                mass = time.get((f"xmaswk-{wd}", None))
                if mass:
                    vs.append(b.variant(mass, [WEEKDAYS[wd]] if before else [], where=cid,
                                        pick_collect=lambda p, bf=before: (p.label or "").startswith("Before" if bf else "After")))
            if vs:
                add(cid, title, vs)
            continue
        vs = [b.variant(mass, [v] if v else [], where=f"{cid} {v or ''}")
              for (k, v), mass in time.items() if k == key and mass.parts]
        if vs:
            add(cid, title, vs)

    # Proper of Saints, matched to the calendar by date and title
    by_date = {}
    for mass in d["saints"]:
        by_date.setdefault(mass.key, []).append(mass)
    taken = set()
    for cid, title in sorted(calendar_ids.items()):
        if not cid.startswith("of.sanct."):
            continue
        key = cid[len("of.sanct."):]
        date = key[:5] if re.match(r"\d\d-\d\d", key) else None
        if (key and ("sanct." + key, None) in time):  # Mary, Mother of God: printed in the Proper of Time
            add(cid, title, [b.variant(time[("sanct." + key, None)], [], where=cid)])
            continue
        cands = [m for m in (by_date.get(date, []) if date else d["saints"]) if id(m) not in taken]
        override = fixes.get("saints", {}).get(cid)
        if override == "none":
            continue
        scored = sorted(((title_score(title, m.title), i, m) for i, m in enumerate(cands)), key=lambda x: (-x[0], x[1]))
        if not scored or (scored[0][0] < 0.5 and not (date and len({m.title for m in cands}) == 1)):
            report.append(f"no-mass        {cid} {title}")
            continue
        best = scored[0][2]
        if scored[0][0] < 0.5:
            report.append(f"date-only      {cid} {title} <- {best.title}")
        group = [m for m in cands if m.key == best.key and (m.title == best.title or m.variant)]
        for m in group:
            taken.add(id(m))
        group = [m for m in group if m.parts or m.common] if len(group) > 1 else group
        vs = []
        for m in group:
            common = pool.at_page(m.common) if m.common else None
            if m.common and common is None:
                report.append(f"no-common      {cid} p. {m.common}")
            vs.append(b.variant(m, [m.variant] if m.variant else [], _common_default(m), common,
                                where=f"{cid} {m.variant or ''}"))
        add(cid, title, vs)
    for m in d["saints"]:
        if id(m) not in taken and m.parts:
            report.append(f"unused         {m.key} {m.title[:60]}")
    return list(cels.values()), report + b.report


def id_items(cels):
    """Positional line IDs (never in ids.lock.json); see README.md."""
    for c in cels:
        for v in c["variants"]:
            tag = "." + ".".join(v["seasons"]) if v["seasons"] else ""
            for slot in v["slots"]:
                base = f"{c['id']}{tag}.{slot['name']}"
                for n, it in enumerate(slot["items"], 1):
                    it.update(id=f"{base}.{n:03d}", source=SOURCE, la="")
                for k, ch in enumerate(slot.get("choices", [])[1:], 1):
                    for n, it in enumerate(ch["items"], 1):
                        it.update(id=f"{base}~{k}.{n:03d}", source=SOURCE, la="")
                if slot.get("choices"):
                    slot["choices"][0]["items"] = slot["items"]
    return cels
