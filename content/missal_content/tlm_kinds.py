"""High and Solemn High Mass: overlays on the 1962 Low Mass (design §3.2, tasks 4.2-4.3).

Overlays live in rules/tlm_<kind>.yaml; see README.md."""
import copy
import os
import re

import yaml

from . import rules as rules_mod
from . import tlm_dec08

HERE = rules_mod.HERE


class Overlay:
    def __init__(self, kind):
        self.kind = kind
        with open(os.path.join(HERE, f"tlm_{kind}.yaml"), encoding="utf-8") as f:
            self.data = yaml.safe_load(f)
        self.hits = {}

    def hit(self, label, n=1):
        self.hits[label] = self.hits.get(label, 0) + n

    def labels(self):
        out = []
        for sid, ops in (self.data.get("sections") or {}).items():
            for k in ("sing", "lines", "split", "after", "replace"):
                for n, _ in enumerate(_ops(ops.get(k))):
                    out.append(f"{sid} {k} #{n + 1}")
        out += [f"add {a['section']['name']}" for a in self.data.get("add", [])]
        out += [f"drop {d}" for d in self.data.get("drop", [])]
        return out

    def unused(self):
        return [x for x in self.labels() if not self.hits.get(x)]


def _ops(v):
    if v is None:
        return []
    if isinstance(v, dict):  # sing: one op
        return [v]
    return v


def _rub(en):
    return {"t": "rub", "en": " ".join(en.split()), "source": "missal-app"}


def _items(xs):
    """Items written in an overlay: rubrics are ours, lines are Divinum Officium's."""
    out = []
    for x in xs:
        it = dict(x)
        if it["t"] == "rub":
            it["en"] = " ".join(it["en"].split())
        it.setdefault("source", "missal-app" if it["t"] == "rub" else "divinum-officium")
        out.append(it)
    return out


def _clean(t):
    return re.sub(r"\s+", " ", t.replace("\t", " ")).strip()


def asperges(name):
    """The Asperges me or Vidi aquam as sung at High Mass; who sings what is in README.md."""
    la = tlm_dec08.PR["Latin"][name].splitlines()
    en = tlm_dec08.PR["English"][name].splitlines()

    def units(lines):
        out = []
        for ln in lines:
            ln = _clean(ln)
            if not ln or ln.startswith("#") or ln == "_":
                continue
            out.append(ln)
        return out
    a, b = units(la), units(en)
    assert len(a) == len(b), (name, len(a), len(b))
    items = []
    for x, y in zip(a, b):
        if x == "&Gloria":
            ga = tlm_dec08.simple_pairs(tlm_dec08.PR["Latin"]["Gloria"], tlm_dec08.PR["English"]["Gloria"])
            for g in ga:
                items.append(dict(g, who="Ch", voice="sung"))
            continue
        m = re.match(r"^(Ant|Ps|V|R|v)\.\s*(.*)$", x)
        n = re.match(r"^(Ant|Ps|V|R|v)\.\s*(.*)$", y)
        if m:
            tag, x = m.group(1), m.group(2)
            y = n.group(2) if n else y
        else:
            tag = "prayer"
        who = {"Ant": "Ch", "Ps": "Ch", "V": "P", "v": "P", "R": "℟", "prayer": "P"}[tag]
        if tag == "prayer" and x.endswith(" Amen.") and y.endswith(" Amen."):
            items.append({"t": "line", "who": "P", "voice": "sung", "la": x[:-6], "en": y[:-6]})
            items.append({"t": "line", "who": "℟", "voice": "sung", "la": "Amen.", "en": "Amen."})
            continue
        items.append({"t": "line", "who": who, "voice": "sung", "la": x, "en": y})
    for it in items:
        it["source"] = "divinum-officium"
    return items


def _split(item, la, en, first, rest):
    a, b = item["la"].index(la), item["en"].index(en)
    one = dict(item, la=item["la"][:a].strip(), en=item["en"][:b].strip(), **first)
    two = dict(item, la=item["la"][a:].strip(), en=item["en"][b:].strip(), **rest)
    two["en"] = two["en"][:1].upper() + two["en"][1:]
    return [one, two]


def apply(low, kind, tlm_rules):
    """`low` changed by rules/tlm_<kind>.yaml after its `base`; returns the Mass and overlay."""
    ov = Overlay(kind)
    d = ov.data
    if d.get("base"):
        low, _ = apply(low, d["base"], tlm_rules)
    mass = copy.deepcopy(low)
    names = {sid: tlm_rules.section_name(sid) for sid in tlm_rules.get("sections")}
    by_name = {v: k for k, v in names.items()}
    secs = []
    for sec in mass["sections"]:
        sid = by_name.get(sec["name"])
        if sid in d.get("drop", []):
            ov.hit(f"drop {sid}")
            continue
        secs.append(sec)
    for add in d.get("add", []):
        s = dict(add["section"], rite=tlm_rules.get("rites")[add["section"]["rite"]])
        s["items"] = [_rub(add["rubric"])] + (
            asperges(add["text"]) if add.get("text") else _items(add["items"]))
        at = next(k for k, x in enumerate(secs) if x["name"] == names[add["before"]])
        # sections added before the same one keep their order
        while at < len(secs) and secs[at].get("_added"):
            at += 1
        secs.insert(at, dict(s, _added=True))
        ov.hit(f"add {s['name']}")
    for sec in secs:
        sec.pop("_added", None)
        sid = by_name.get(sec["name"])
        ops = (d.get("sections") or {}).get(sid)
        if not ops:
            continue
        for k in ("posture", "pos"):
            if k in ops:
                sec[k] = ops[k]
        items = sec["items"]
        for n, sing in enumerate(_ops(ops.get("sing"))):
            for it in items:
                if it["t"] == "line" and not it.get("src") and it.get("voice") == "aloud" \
                        and it["who"] in sing:
                    it.update(who=sing[it["who"]], voice="sung")
                    ov.hit(f"{sid} sing #{n + 1}")
        for n, r in enumerate(_ops(ops.get("lines"))):
            for it in items:
                if not it.get("src") and tlm_rules.matches(r["when"], it, sec["name"]):
                    it.update(r["set"])
                    ov.hit(f"{sid} lines #{n + 1}")
        for n, r in enumerate(_ops(ops.get("split"))):
            for k, it in enumerate(items):
                if it["t"] == "line" and not it.get("src") and it["la"].startswith(r["starts"]):
                    items[k:k + 1] = _split(it, r["la"], r["en"], r["first"], r["rest"])
                    ov.hit(f"{sid} split #{n + 1}")
                    break
        for n, r in enumerate(_ops(ops.get("replace"))):
            for k, it in enumerate(items):
                if not it.get("src") and tlm_rules.matches(r["when"], it, sec["name"]):
                    items[k:k + 1] = _items(r["items"])
                    ov.hit(f"{sid} replace #{n + 1}")
                    break
        for n, r in enumerate(_ops(ops.get("after"))):
            for k, it in enumerate(items):
                if tlm_rules.matches(r["when"], it, sec["name"]):
                    items[k + 1:k + 1] = _items(r["items"])
                    ov.hit(f"{sid} after #{n + 1}")
                    break
        if ops.get("rubric"):
            items.insert(0, _rub(ops["rubric"]))
    mass["sections"] = secs
    mass["rank"] = re.sub(r"(Low|High) Mass$", d["name"], mass["rank"])
    unused = ov.unused()
    if unused:
        raise ValueError(f"rules/tlm_{kind}.yaml: rules that matched nothing: {', '.join(unused)}")
    return mass, ov
