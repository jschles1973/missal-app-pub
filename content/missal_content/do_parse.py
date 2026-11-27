"""Parse Divinum Officium missal files (1962 Mass texts).

Files: content/sources/divinum-officium/{Latin|English}_{Ordo|Sancti|Commune}_{name}.txt."""
import re

_DIR = None


def set_dir(path):
    """Point the parser at the folder of fetched Divinum Officium files."""
    global _DIR
    _DIR = path


# Divinum Officium's pause codes ("wait10") inside a line; whole-line codes are dropped in units().
WAIT = re.compile(r"(?<=\S)[ \t]*\bwait\d+\b[ \t]*")


def rd(n):
    return WAIT.sub(" ", open(f"{_DIR}/{n}", encoding="utf-8").read())

def sections(txt):
    """[Name] sections of a propers/prayers file."""
    out, cur = {}, None
    for ln in txt.splitlines():
        m = re.match(r"^\[(.+)\]\s*$", ln)
        if m: cur = m.group(1); out[cur] = []; continue
        if cur is not None: out[cur].append(ln)
    return {k: "\n".join(v).strip() for k, v in out.items()}

def blocks(txt):
    """Split Ordo into blocks (blank-line separated) and drop conditional blocks not used at a Low Mass with Gloria and Credo."""
    keep = []
    for blk in re.split(r"\n\s*\n", txt):
        lines = [l.rstrip() for l in blk.splitlines() if l.strip()]
        if not lines: continue
        m = re.match(r"^!\*(\S+)", lines[0])
        if m:
            c = m.group(1)
            ok = c not in ("D", "S", "SnD")
            lines = lines[1:]
            if not ok: continue
        keep.append(lines)
    return [l for b in keep for l in b]

SPEAK = re.compile(r"^(S|M|V|R|v|D|P|O)\.\s?(.*)$")
def units(lines, eng):
    """Group Ordo lines into (header, kind, who, text) units."""
    out, hdr = [], "Incipit"
    for l in lines:
        if l.startswith("#"): hdr = l.lstrip("#").strip(); out.append(("H", hdr, None, None)); continue
        if l.startswith("!!!"): out.append(("X", hdr, "P", l[3:].strip())); continue
        if l.startswith("!!"): out.append(("H2", hdr, None, l[2:].strip())); continue
        if l.startswith("!"): out.append(("R", hdr, None, l[1:].strip())); continue
        if l.startswith("(") and l.endswith(")"): out.append(("R", hdr, None, l.strip("() "))); continue
        if l.startswith("&") or l.startswith("@"): out.append(("REF", hdr, None, l[1:].strip())); continue
        if l in ("_",) or l.startswith("wait"): continue
        m = SPEAK.match(l)
        if m: out.append(("T", hdr, m.group(1), m.group(2).strip()))
        else: out.append(("T", hdr, "c", l.strip()))
    return out
