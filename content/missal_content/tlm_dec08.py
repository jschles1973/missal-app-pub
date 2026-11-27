"""1962 Low Mass for 8 December (Immaculate Conception), built from Divinum Officium.

Ordinary from the Ordo, tagged by rules/tlm.yaml (task 1.5); Propers in tlm_propers.py."""
import re

from . import do_parse
from .do_parse import rd, sections, blocks, units

PR = PROP = LECT = PREF = None


def _load(do_dir):
    global PR, PROP, LECT, PREF
    do_parse.set_dir(do_dir)
    PR = {L: sections(rd(f"{L}_Ordo_Prayers.txt")) for L in ("Latin", "English")}
    PROP = {L: sections(rd(f"{L}_Sancti_12-08.txt")) for L in ("Latin", "English")}
    LECT = {L: sections(rd(f"{L}_Sancti_09-08.txt")) for L in ("Latin", "English")}
    PREF = {L: sections(rd(f"{L}_Ordo_Prefationes.txt")) for L in ("Latin", "English")}

WHO = {"S": "P", "V": "P", "v": "P", "c": "P", "D": "P", "O": "℟", "M": "S", "R": "S", "r": "P"}
WHO_EN = {"P": "P", "S": "S", "V": "P", "v": "P", "c": "P", "M": "S", "R": "S", "r": "P", "O": "℟"}

def clean(t):
    return re.sub(r"\s+", " ", t.replace("\t", " ")).strip()
def strip_paren(t):  # Latin: drop inline rubrics
    return clean(re.sub(r"\([^)]*\)", "", t))

def simple_pairs(la_txt, en_txt):
    """Pair prefixed lines (V./R./r.) of two short prayer sections."""
    def ls(t): return [l for l in t.splitlines() if re.match(r"^[VRrv]\.", l)]
    out = []
    for a, b in zip(ls(la_txt), ls(en_txt)):
        out.append({"t": "line", "who": WHO[a[0]], "la": clean(a[2:]), "en": clean(b[2:])})
    return out

def concl(key):
    k = {"Per eundem": "Per eundem", "Per Dominum": "Per Dominum"}[key]
    return simple_pairs(PR["Latin"][k], PR["English"][k])

def groups(txt):
    """Split a proper into [lead lines], then groups starting at each '!' citation."""
    g, cur = [], {"cite": None, "lines": []}
    for l in txt.splitlines():
        l = l.rstrip()
        if not l.strip(): continue
        if l.startswith("!"):
            if cur["cite"] or cur["lines"]: g.append(cur)
            cur = {"cite": l[1:].strip(), "lines": []}
        else:
            cur["lines"].append(l)
    g.append(cur)
    return g

def proper(la_txt, en_txt, who="P"):
    out = []
    ga, ge = groups(la_txt), groups(en_txt)
    assert len(ga) == len(ge), (len(ga), len(ge), la_txt[:60])
    for a, b in zip(ga, ge):
        if b["cite"]: out.append({"t": "cite", "en": b["cite"]})
        def split(lines):
            body, extra = [], []
            for l in lines:
                if l.startswith("&Gloria"): extra.append("gloria")
                elif l.startswith("$"): extra.append(l[1:].strip())
                elif extra: extra.append(("text", l))
                else: body.append(re.sub(r"^[vV]\.\s*", "", l))
            return body, extra
        ba, ea = split(a["lines"]); be, ee = split(b["lines"])
        if ba or be:
            out.append({"t": "line", "who": who, "la": clean(" ".join(ba)), "en": clean(" ".join(be))})
        for x, y in zip(ea, ee):
            if x == "gloria":
                out += simple_pairs(PR["Latin"]["Gloria"], PR["English"]["Gloria"])
                for it in out[-2:]: it["who"] = "P" if it is out[-2] else "S"
            elif isinstance(x, tuple):
                out.append({"t": "line", "who": who, "la": clean(re.sub(r"^[vV]\.\s*", "", x[1])), "en": clean(re.sub(r"^[vV]\.\s*", "", y[1]))})
            else:
                out += concl(x if x in ("Per eundem", "Per Dominum") else "Per Dominum")
    return out

def ref_items(name):
    L, E = "Latin", "English"
    if name == "introitus": return proper(PROP[L]["Introitus"], PROP[E]["Introitus"])
    if name == "collect":
        return [{"t": "line", "who": "P", "la": "Orémus.", "en": "Let us pray."}] + proper(PROP[L]["Oratio"], PROP[E]["Oratio"])
    if name == "DominusVobiscum": return simple_pairs(PR[L]["Dominus vobiscum"], PR[E]["Dominus vobiscum"])
    if name == "lectio":
        it = proper(LECT[L]["Lectio"], LECT[E]["Lectio"])
        return it + [{"t": "line", "who": "S", "la": "Deo grátias.", "en": "Thanks be to God."}]
    if name == "graduale": return proper(PROP[L]["Graduale"], PROP[E]["Graduale"])
    if name == "evangelium":
        it = proper(PROP[L]["Evangelium"], PROP[E]["Evangelium"])
        it[0]["la"] = it[0]["la"].replace("++", "✠"); it[0]["en"] = it[0]["en"].replace("+", "✠")
        it.insert(1, {"t": "line", "who": "S", "la": "Glória tibi, Dómine.", "en": "Glory be to Thee, O Lord."})
        it += [{"t": "line", "who": "S", "la": "Laus tibi, Christe.", "en": "Praise be to Thee, O Christ."},
               {"t": "line", "who": "P", "la": "Per evangélica dicta deleántur nostra delícta.", "en": "By the words of the Gospel may our sins be blotted out."}]
        return it
    if name == "offertorium": return proper(PROP[L]["Offertorium"], PROP[E]["Offertorium"])
    if name == "secreta":
        it = proper(PROP[L]["Secreta"], PROP[E]["Secreta"])
        # the conclusion of the Secret is said aloud as "Per omnia saecula saeculorum" at the Preface dialogue
        return it
    if name == "Gloria":
        it = simple_pairs(PR[L]["Gloria"], PR[E]["Gloria"]); [i.update(who="P") for i in it]; return it
    if name == "prefatio":
        la = PREF[L]["Maria"].replace("*Festivitáte*", "Conceptióne immaculáta"); en = PREF[E]["Maria"].replace("*Feast*", "Immaculate Conception")
        it = proper(la, en)
        return [i for i in it if i["t"] != "cite"]
    if name == "communicantes":
        return [{"t": "line", "who": "P", "la": "Communicántes, et memóriam venerántes, in primis gloriósæ semper Vírginis Maríæ, Genetrícis Dei et Dómini nostri Jesu Christi: sed et beáti Joseph, ejúsdem Vírginis Sponsi,",
                 "en": "In communion with, and honoring the memory in the first place of the glorious ever Virgin Mary, Mother of our God and Lord Jesus Christ; and also of blessed Joseph, her Spouse;", "join": True}]
    if name == "hancigitur": return []
    if name == "Communio_Populi":
        return [{"t": "rub", "en": "If the faithful are to receive Communion, the priest genuflects, turns to them holding a Host above the ciborium, and says:"},
                {"t": "line", "who": "P", "la": "Ecce Agnus Dei, ecce qui tollit peccáta mundi.", "en": "Behold the Lamb of God, behold Him who taketh away the sins of the world."},
                {"t": "line", "who": "℟", "la": "Dómine, non sum dignus, ut intres sub tectum meum: sed tantum dic verbo, et sanábitur ánima mea. (ter)", "en": "Lord, I am not worthy that Thou shouldst enter under my roof; say but the word, and my soul shall be healed. (three times)"},
                {"t": "rub", "en": "Go to the altar rail and kneel. The priest places the Host on your tongue, saying:", "up": "walk"},
                {"t": "line", "who": "P", "la": "Corpus Dómini nostri Jesu Christi custódiat ánimam tuam in vitam ætérnam. Amen.", "en": "May the Body of our Lord Jesus Christ preserve thy soul unto life everlasting. Amen."}]
    if name == "communio": return proper(PROP[L]["Communio"], PROP[E]["Communio"])
    if name == "postcommunio":
        return [{"t": "line", "who": "P", "la": "Orémus.", "en": "Let us pray."}] + proper(PROP[L]["Postcommunio"], PROP[E]["Postcommunio"])
    if name == "itemissaest":
        p = simple_pairs(PR[L]["IteMissa"], PR[E]["IteMissa"])[:2]; return p
    if name == "Ultimaev":
        la, en = PR[L]["Ultima Evangelium"], PR[E]["Ultima Evangelium"]
        la = "\n".join(l for l in la.splitlines() if not l.startswith("!Junctis"))
        it = proper(la, en)
        it = [i for i in it if not (i["t"] == "line" and not i["la"] and not i["en"])]
        for i in it:
            if i["t"] == "line": i["la"] = i["la"].replace("++", "✠"); i["en"] = i["en"].replace("++", "✠")
        return it + [{"t": "line", "who": "S", "la": "Deo grátias.", "en": "Thanks be to God."}]
    raise KeyError(name)

def walk():
    la = units(blocks(rd("Latin_Ordo_Ordo.txt")), False)
    en = units(blocks(rd("English_Ordo_Ordo.txt")), True)
    la_main = []
    for u in la:
        if u[0] not in ("T", "REF", "X", "H"): continue
        if u[0] == "T" and u[3].startswith("Pater, et Fílius") and la_main[-1][3].startswith("Benedícat"):
            p = la_main[-1]; la_main[-1] = (p[0], p[1], p[2], p[3] + " " + u[3]); continue
        la_main.append(u)
    out, i = [], 0
    # English Credo is split into three plain lines: merge consecutive 'c' lines in the Creed
    en2 = []
    for u in en:
        if u[0] == "T" and u[2] == "c" and en2 and en2[-1][0] == "T" and en2[-1][1] in ("Creed",) and u[1] == "Creed":
            en2[-1] = ("T", u[1], en2[-1][2], en2[-1][3] + " " + u[3]); continue
        en2.append(u)
    for u in en2:
        k = u[0]
        if k in ("R", "H2"):
            if k == "H2": out.append({"t": "mark", "en": u[3]})
            elif not u[3].startswith(("*", "&")): out.append({"t": "rub", "en": clean(u[3])})
            continue
        a = la_main[i]; i += 1
        if k == "H": out.append({"t": "hdr", "en": u[1], "la": a[1]}); continue
        if k == "REF":
            assert a[0] == "REF" and a[3] == u[3], (a, u)
            out.append({"t": "ref", "name": u[3]}); continue
        if k == "X":
            out.append({"t": "line", "who": "P", "la": a[3], "en": u[3], "consecration": True}); continue
        who = WHO_EN.get(u[2], "P")
        out.append({"t": "line", "who": who, "la": a[3], "en": u[3]})
    assert i == len(la_main), (i, len(la_main))
    return out


def build_sections(rules):
    """Split DO's Ordo into sections and apply the rules in rules/tlm.yaml."""
    secs, cur = [], None
    headings, marks = rules.get("headings"), rules.get("marks")
    before, refs = rules.get("before_headings", {}), rules.get("references", {})
    triggers = rules.get("triggers")
    fired = set()

    def new(sid):
        nonlocal cur
        cur = rules.section(sid)
        secs.append(cur)
    pending_rub = []
    for it in walk():
        if it["t"] == "hdr":
            b = before.get(it["la"])
            if b:
                new(b["section"])
                cur["items"].append({"t": "rub", "en": b["rubric"]})
            if it["la"] == "Evangelium" and cur and cur["name"] == rules.section_name("gospel"):
                continue  # DO repeats the Gospel heading
            new(headings[it["la"]])
            cur["items"] += pending_rub
            pending_rub = []
            continue
        if it["t"] == "mark":
            new(marks[it["en"].strip()])
            continue
        if it["t"] == "ref":
            if it["name"] == "Vidiaquam":
                continue
            sub = ref_items(it["name"])
            if it["name"] in PROPER_SLOTS:
                for x in sub:
                    x.setdefault("src", it["name"])
            if it["name"] in refs:
                new(refs[it["name"]])
            cur["items"] += sub
            continue
        if it["t"] == "rub":
            if cur is None:
                pending_rub.append(it)
            else:
                cur["items"].append(it)
            continue
        # line
        if cur["items"] and cur["items"][-1].get("join"):  # Communicantes prefix + next line
            j = cur["items"].pop()
            it = dict(it, la=j["la"] + " " + it["la"], en=j["en"] + " " + it["en"])
        for n, tr in enumerate(triggers):
            if not it["la"].startswith(tr["starts"]):
                continue
            if "in" in tr and cur["name"] != rules.section_name(tr["in"]):
                continue
            if tr.get("once"):
                if n in fired:
                    continue
            fired.add(n)
            rules.hit(f"trigger #{n + 1}")
            sid = tr.get("section") or tr.get("then")
            if sid and cur["name"] != rules.section_name(sid):
                new(sid)
            bb = tr.get("bell_before")
            if bb and not any(i.get("en") == bb["label"] for i in cur["items"]):
                cur["items"].append({"t": "bell", "en": bb["label"], "rings": bb["rings"]})
            if tr.get("pos"):
                it = dict(it, pos=tr["pos"])
            cur["items"].append(it)
            ba = tr.get("bell_after")
            if ba:
                cur["items"].append({"t": "bell", "en": ba["label"], "rings": ba["rings"]})
            break
        else:
            cur["items"].append(it)
    # tidy
    for s in secs:
        for i in s["items"]:
            for k in ("la", "en"):
                if k in i:
                    i[k] = clean(i[k]).replace(" + ", " ✠ ").replace("+ ", "✠ ").replace(" +", " ✠").replace("++", "✠")
            if i.get("t") == "line":
                i["la"] = strip_paren(i["la"])
                if i["en"].startswith("A. "):
                    i["en"] = i["en"][3:]
                    i["who"] = "℟"
    rules.correct({"sections": secs})
    for n, g in enumerate(rules.get("genuflections", [])):
        for s in secs:
            if s["name"] != rules.section_name(g["section"]):
                continue
            for k, i in enumerate(s["items"]):
                if i["t"] == "line" and i["la"].startswith(g["line"]):
                    s["items"][k:k + 1] = split_line(i, [(c["la"], c["en"], c["rubric"], c["up"]) for c in g["cuts"]])
                    rules.hit(f"genuflection #{n + 1}")
                    break
    return secs


def split_line(line, cuts):
    """Splits a line at the given cuts, a rubric before each part (where the people genuflect)."""
    out, la, en = [], line["la"], line["en"]
    for la_mark, en_mark, rub, up in cuts:
        a, b = la.index(la_mark), en.index(en_mark)
        out.append(dict(line, la=la[:a].strip(), en=en[:b].strip()))
        out.append({"t": "rub", "en": rub, "up": up})
        la, en = la[a:], en[b:]
    out.append(dict(line, la=la.strip(), en=en.strip()))
    for o in out:  # the rubric now says it; drop the bracketed "(Here kneel down.)"
        if o["t"] == "line": o["en"] = re.sub(r"\(Here[^)]*\)\s*", "", o["en"]).strip()
    return out


# References in the Ordo that are filled from the day's Propers (the rest are common texts).
PROPER_SLOTS = {"introitus", "collect", "lectio", "graduale", "evangelium", "offertorium",
                "secreta", "prefatio", "communicantes", "communio", "postcommunio"}


def build(do_dir, rules):
    _load(do_dir)
    return {"rank": "I class · white · Low Mass", "sections": build_sections(rules)}
