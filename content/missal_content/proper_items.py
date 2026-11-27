"""Turn Divinum Officium proper texts into Mass items (lines and citations).

The markup and the Latin-English pairing are described in README.md."""
import re

from .do_data import Context

WHO = {"V": "P", "v": "P", "r": "P", "R": "S"}


class Prayers:
    """Conclusions and the Gloria Patri, in both languages."""

    def __init__(self, lib):
        self.la = lib.sections("Latin", "Ordo/Prayers", Context())
        self.en = lib.sections("English", "Ordo/Prayers", Context())

    def pairs(self, name):
        def ls(t):
            return [ln for ln in t.splitlines() if re.match(r"^[VRrv]\.", ln)]
        a, b = ls(self.la.get(name, "")), ls(self.en.get(name, ""))
        return [{"t": "line", "who": WHO[x[0]], "la": _clean(x[2:]), "en": _clean(y[2:])}
                for x, y in zip(a, b)]


def _clean(t):
    t = re.sub(r"\s+", " ", t.replace("\t", " ")).strip()
    return t.replace("++", "✠").replace(" + ", " ✠ ")


def tokens(text):
    """[(kind, value)] with kind in cite, text, gloria, concl."""
    out = []
    for ln in text.splitlines():
        s = ln.strip()
        if not s or s == "_":
            continue
        if s.startswith("!"):
            out.append(("cite", _clean(s.lstrip("!"))))
        elif s.startswith("&Gloria"):
            out.append(("gloria", ""))
        elif s.startswith("$"):
            out.append(("concl", s[1:].strip().rstrip(".")))
        elif s.startswith("&"):
            continue  # other script hooks are the Ordinary's business
        else:
            out.append(("text", _clean(re.sub(r"^[vVRr]\.\s*", "", s))))
    return out


ALLELUIA = re.compile(r"^(Allel[úu][ij]a[,.]?\s*)+$", re.I)


def _merge_alleluia(toks):
    """English often runs a bare "Alleluia, alleluia." into the verse before it."""
    out = []
    for k, v in toks:
        if k == "text" and ALLELUIA.match(v) and out and out[-1][0] == "text":
            out[-1] = ("text", out[-1][1] + " " + v)
        else:
            out.append((k, v))
    return out


def _groups(toks):
    g, cur = [], []
    for t in toks:
        if t[0] == "cite" and cur:
            g.append(cur)
            cur = []
        cur.append(t)
    if cur:
        g.append(cur)
    return g


def items(la_text, en_text, prayers, who="P"):
    """Pair a proper's Latin and English. Returns (items, aligned_exactly)."""
    a, b = _merge_alleluia(tokens(la_text)), _merge_alleluia(tokens(en_text or la_text))
    if [k for k, _ in a] == [k for k, _ in b]:
        return _emit(list(zip(a, b)), prayers, who), True
    ga, gb = _groups(a), _groups(b)
    pairs = []
    if len(ga) == len(gb):
        for x, y in zip(ga, gb):
            if [k for k, _ in x] == [k for k, _ in y]:
                pairs += list(zip(x, y))
            else:
                pairs += _join(x, y)
    else:
        pairs = _join(a, b)
    return _emit(pairs, prayers, who), False


def _join(x, y):
    """Fallback pairing: citations from English, the rest joined into one line."""
    head = [(t, t) for t in y if t[0] == "cite"][:1]
    lt = " ".join(v for k, v in x if k == "text")
    et = " ".join(v for k, v in y if k == "text")
    out = head + ([(("text", lt), ("text", et))] if lt or et else [])
    for k, v in x:
        if k in ("gloria", "concl"):
            out.append(((k, v), (k, v)))
    return out


def _emit(pairs, prayers, who):
    out = []
    for (k, la), (_, en) in pairs:
        if k == "cite":
            out.append({"t": "cite", "en": en, "la": la})
        elif k == "text":
            out.append({"t": "line", "who": who, "la": la, "en": en})
        elif k == "gloria":
            g = prayers.pairs("Gloria")
            for i, it in enumerate(g):
                it["who"] = "P" if i == 0 else "S"
            out += g
        elif k == "concl":
            name = {"Per Dominum": "Per Dominum", "Per eundem": "Per eundem", "Qui vivis": "Qui vivis",
                    "Qui tecum": "Qui tecum"}.get(la, la)
            out += prayers.pairs(name) or [{"t": "line", "who": "P", "la": la, "en": en}]
    return out
