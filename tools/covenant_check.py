"""Checks the code covenant in CLAUDE.md: file size and comment length.
Usage: python3 tools/covenant_check.py [--write-allowlist]
Known offenders sit in tools/covenant_allowlist.txt; the list may only shrink."""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ALLOWLIST = os.path.join(ROOT, "tools", "covenant_allowlist.txt")
SCAN = ["app/lib", "app/test", "app/android/app/src/main/kotlin",
        "content/missal_content", "content/tools", "content/tests", "tools"]
EXTS = (".dart", ".py", ".kt")
MAX_LINES = 500
MAX_HEADER = 4
MAX_COMMENT = 1


def comment_runs(lines, is_py):
    """Yields (first line number, length, is_header) for each comment block."""
    mark = "#" if is_py else "//"
    seen_code = False
    i = 0
    while i < len(lines):
        s = lines[i].strip()
        start = i
        if is_py and re.match(r'^[rbu]?("""|\'\'\')', s):
            q = s.lstrip("rbu")[:3]
            if s.count(q) < 2 or len(s) == 3:
                i += 1
                while i < len(lines) and q not in lines[i]:
                    i += 1
            i += 1
        elif not is_py and s.startswith("/*"):
            while i < len(lines) and "*/" not in lines[i]:
                i += 1
            i += 1
        elif s.startswith(mark) and not s.startswith("#!"):
            while i < len(lines) and lines[i].strip().startswith(mark):
                i += 1
        else:
            if s:
                seen_code = True
            i += 1
            continue
        yield start + 1, i - start, not seen_code


def problems(path):
    rel = os.path.relpath(path, ROOT)
    with open(path, encoding="utf-8") as f:
        lines = f.read().split("\n")
    if lines and lines[-1] == "":
        lines.pop()
    out = []
    if len(lines) > MAX_LINES:
        out.append((rel, "size", f"{len(lines)} lines (limit {MAX_LINES})"))
    for line, n, header in comment_runs(lines, path.endswith(".py")):
        limit = MAX_HEADER if header else MAX_COMMENT
        if n > limit:
            kind = "header" if header else "comment"
            out.append((rel, kind, f"line {line}: {n}-line {kind} (limit {limit})"))
    return out


def scan():
    found = []
    for d in SCAN:
        for dp, _, files in os.walk(os.path.join(ROOT, d)):
            for f in sorted(files):
                if f.endswith(EXTS):
                    found += problems(os.path.join(dp, f))
    return found


def main():
    found = scan()
    keys = sorted({f"{rel}: {rule}" for rel, rule, _ in found})
    if "--write-allowlist" in sys.argv:
        with open(ALLOWLIST, "w") as f:
            f.write("# Files that still break a covenant rule. Remove a line once the file is fixed.\n")
            f.write("".join(k + "\n" for k in keys))
        print(f"Wrote {len(keys)} entries.")
        return 0
    allowed = set()
    if os.path.exists(ALLOWLIST):
        with open(ALLOWLIST) as f:
            allowed = {l.strip() for l in f if l.strip() and not l.startswith("#")}
    new = [p for p in found if f"{p[0]}: {p[1]}" not in allowed]
    stale = sorted(allowed - set(keys))
    for rel, _, msg in new:
        print(f"{rel}: {msg}")
    for k in stale:
        print(f"{k}: fixed, remove it from tools/covenant_allowlist.txt")
    print(f"{len(found)} known issues in {len(keys)} allow-listed entries; {len(new)} new, {len(stale)} stale.")
    return 1 if new or stale else 0


if __name__ == "__main__":
    sys.exit(main())
