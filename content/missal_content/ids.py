"""Stable line IDs (R4.7, task 1.3), locked in content/ids.lock.json.

How an item keeps its ID across builds is in README.md."""
import difflib
import hashlib
import json
import re
import unicodedata

THRESHOLD = 0.6
TEXT = 120  # characters of each line kept in the lock, for matching edits
OPENING = 30  # characters that must match for a split line to keep its ID


def slug(s):
    s = re.sub(r"['’]", "", s)
    s = unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")


def text_of(item):
    return item.get("la") or item.get("en") or ""


def namespace(form, celebration, section, item):
    """Where an item comes from: the Ordinary (shared by every Mass) or a celebration's Propers."""
    if item.get("ns"):
        return item["ns"]
    src = item.get("src")
    if src:
        return f"{form}.{celebration}.{slug(src)}"
    return f"{form}.ord.{slug(section)}"


def _kind(item):
    return f"{item['t']}:{item.get('who', '')}"


def _sha(text):
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:16]


def _entry(kind, text):
    return {"kind": kind, "text": text[:TEXT], "sha": _sha(text)}


def assign(masses, lock):
    """Gives every item an `id`; the same line at the same place shares one. Returns the new lock."""
    new = {k: dict(v) for k, v in lock.items()}
    for v in new.values():  # older locks kept the whole text
        if "sha" not in v:
            v["sha"] = _sha(v["text"])
            v["text"] = v["text"][:TEXT]
    by_ns, top = {}, {}
    for k, v in new.items():
        ns, n = k.rsplit(".", 1)
        top[ns] = max(top.get(ns, 0), int(n))
        if not v.get("retired"):
            by_ns.setdefault(ns, []).append(k)
    claimed = set()
    same = {}  # (ns, kind, sha, occurrence) -> id, shared across Masses
    pending = []  # (key, item) needing a fuzzy match or a new ID, in order

    for form, cel, mass in masses:
        seen = {}
        for sec in mass["sections"]:
            for item in sec["items"]:
                ns = namespace(form, cel, sec["name"], item)
                text, kind = text_of(item), _kind(item)
                sha = _sha(text)
                occ = seen[(ns, kind, sha)] = seen.get((ns, kind, sha), 0) + 1
                key = (ns, kind, sha, occ)
                if key in same:
                    item["id"] = same[key]
                    continue
                hit = next((k for k in by_ns.get(ns, []) if k not in claimed
                            and new[k]["kind"] == kind and new[k]["sha"] == sha), None)
                if hit:
                    claimed.add(hit)
                    item["id"] = same[key] = hit
                else:
                    pending.append((key, item))

    for key, item in pending:
        if key in same:
            item["id"] = same[key]
            continue
        ns, kind, sha, _ = key
        text = text_of(item)
        best, score = None, THRESHOLD
        head = text[:OPENING]
        for k in by_ns.get(ns, []):
            if k not in claimed and new[k]["kind"] == kind and len(head) == OPENING \
                    and new[k]["text"].startswith(head):
                best, score = k, 2.0
                break
        for k in by_ns.get(ns, []) if best is None else []:
            if k in claimed or new[k]["kind"] != kind:
                continue
            r = difflib.SequenceMatcher(None, new[k]["text"], text[:TEXT]).ratio()
            if r >= score:
                best, score = k, r
        if best:
            claimed.add(best)
            new[best].update(_entry(kind, text))
            item["id"] = same[key] = best
            continue
        top[ns] = top.get(ns, 0) + 1
        k = f"{ns}.{top[ns]:03d}"
        new[k] = _entry(kind, text)
        by_ns.setdefault(ns, []).append(k)
        claimed.add(k)
        item["id"] = same[key] = k

    for k, v in new.items():
        if k not in claimed and not v.get("retired"):
            v["retired"] = True
    return new


def load(path):
    try:
        with open(path, encoding="utf-8") as f:
            return json.load(f)
    except FileNotFoundError:
        return {}


def save(path, lock):
    with open(path, "w", encoding="utf-8") as f:
        json.dump(dict(sorted(lock.items())), f, ensure_ascii=False, indent=1)
        f.write("\n")


def diff(old, new):
    """Human-readable list of lock changes."""
    out = []
    for k in sorted(set(old) | set(new)):
        a, b = old.get(k), new.get(k)
        if a == b:
            continue
        if a is None:
            out.append(f"new      {k}: {b['text'][:60]}")
        elif b.get("retired") and not a.get("retired"):
            out.append(f"retired  {k}: {a['text'][:60]}")
        else:
            out.append(f"changed  {k}: {a['text'][:40]} -> {b['text'][:40]}")
    return out
