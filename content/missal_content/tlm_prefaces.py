"""The 1962 Prefaces, from Divinum Officium's Ordo/Prefationes.txt.

Each becomes a pseudo-celebration tlm.prefatio.<Name>; see README.md."""
import os
import re

FILE = os.path.join("missa", "{lang}", "Ordo", "Prefationes.txt")


def _sections(text):
    out, name = {}, None
    for line in text.splitlines():
        m = re.match(r"^\[(.+)\]\s*$", line)
        if m:
            name = m.group(1)
            out[name] = []
        elif name:
            out[name].append(line)
    return out


def _text(lines):
    """One Preface's lines -> its text: titles dropped, alternatives resolved, markers removed."""
    kept, skip = [], False
    for line in lines:
        s = line.strip()
        if skip:
            skip = False
            continue
        if not s or s.startswith("!"):
            continue
        if re.match(r"^\(sed .*\)$", s):
            # the alternative replaces the line before it; keep the first one
            skip = True
            continue
        kept.append(s)
    text = ""
    for s in kept:
        joined = s.endswith("~")
        s = s.rstrip("~").strip()
        text += s + (" " if joined else "\n")
    text = re.sub(r"^v\.\s*", "", text.strip())
    return re.sub(r"\s+", " ", text).strip()


# The feast words DO uses, by their plain lower-case Latin: (Latin, English).
WORDS = {
    "festivitate": ("Festivitáte", "Feast"),
    "nativitate": ("Nativitáte", "Nativity"),
    "conceptione immaculata": ("Conceptióne immaculáta", "Immaculate Conception"),
    "assumptione": ("Assumptióne", "Assumption"),
    "assumptionis": ("Assumptióne", "Assumption"),
    "veneratione": ("Veneratióne", "Veneration"),
    "apparitione": ("Apparitióne", "Apparition"),
    "visitatione": ("Visitatióne", "Visitation"),
    "transfixione": ("Transfixióne", "Transfixion"),
    "presentatione": ("Præsentatióne", "Presentation"),
    "commemoratione": ("Commemoratióne", "Commemoration"),
    "annuntiatione": ("Annuntiatióne", "Annunciation"),
    "solemnitate": ("Solemnitáte", "Solemnity"),
    "hodierna die": ("hodiérna die", "this day"),
}


def _plain(s):
    table = str.maketrans("áéíóúýǽæœ", "aeiouyaee")
    return s.lower().translate(table).strip()


def key(preface):
    """'Maria=Nativitate' -> 'Maria-nativitate'; 'Nat' -> 'Nat'; '' -> ''."""
    name, _, word = preface.partition("=")
    return name + ("-" + re.sub(r"[^a-z]+", "-", _plain(word)).strip("-") if word else "")


def _with_word(text, word):
    """Put the feast word in place of DO's marked one."""
    return re.sub(r"\*[^*]*\*", word, text, count=1)


def _generic(text):
    """Without a feast word: keep the marked word, drop an empty marker."""
    text = re.sub(r"\*\s*\*", " ", text)
    return re.sub(r"\s+", " ", re.sub(r"\*([^*]+)\*", r"\1", text)).strip()


def build(do_root, used=()):
    """([celebration], {name: key}) for every Preface in both languages and used feast word."""
    def read(lang):
        with open(os.path.join(do_root, FILE.format(lang=lang)), encoding="utf-8") as f:
            return _sections(f.read())
    la, en = read("Latin"), read("English")
    forms = {}  # key -> (name, Latin word, English word)
    for name in la:
        # C-/H- sections are the Communicantes and Hanc igitur, not Prefaces
        if not name.startswith(("C-", "H-")) and name in en:
            forms[name] = (name, None, None)
    keys = {}
    for p in used:
        name, _, word = p.partition("=")
        if name not in forms:
            continue
        if word:
            la_w, en_w = WORDS.get(_plain(word), (word, word))
            forms[key(p)] = (name, la_w, en_w)
        keys[p] = key(p)
    out = []
    for k, (name, la_w, en_w) in forms.items():
        la_t, en_t = _text(la[name]), _text(en[name])
        if not la_t or not en_t:
            continue
        la_t = _generic(_with_word(la_t, la_w) if la_w else la_t)
        en_t = _generic(_with_word(en_t, en_w) if en_w else en_t)
        item = {"t": "line", "who": "P", "voice": "aloud", "la": la_t, "en": en_t,
                "source": "divinum-officium", "src": "prefatio"}
        out.append({"id": f"tlm.prefatio.{k}", "title": f"Preface ({k})", "rank": "",
                    "file": "Ordo/Prefationes", "variants": [
                        {"seasons": [], "preface": k, "rank_line": "",
                         "slots": [{"name": "prefatio", "items": [item]}]}]})
    return out, keys
