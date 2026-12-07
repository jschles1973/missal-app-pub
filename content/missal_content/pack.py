"""Write content packs: one SQLite file plus a JSON manifest (design §3.3)."""
import hashlib
import json
import os
import sqlite3

from . import brief_rubrics

SCHEMA_VERSION = 8

SCHEMA = """
CREATE TABLE pack (key TEXT PRIMARY KEY, value TEXT NOT NULL);
CREATE TABLE source (
  id TEXT PRIMARY KEY, name TEXT NOT NULL, license TEXT NOT NULL,
  url TEXT, restricted INTEGER NOT NULL);
CREATE TABLE celebration (
  id TEXT PRIMARY KEY, form TEXT NOT NULL, title TEXT NOT NULL,
  rank TEXT NOT NULL, color TEXT NOT NULL);
CREATE TABLE mass (
  id TEXT PRIMARY KEY, celebration_id TEXT NOT NULL REFERENCES celebration(id),
  form TEXT NOT NULL, kind TEXT NOT NULL, rank_line TEXT NOT NULL);
CREATE TABLE section (
  mass_id TEXT NOT NULL REFERENCES mass(id), idx INTEGER NOT NULL,
  name TEXT NOT NULL, la TEXT NOT NULL, rite TEXT NOT NULL,
  posture TEXT NOT NULL, pos TEXT NOT NULL,
  PRIMARY KEY (mass_id, idx));
CREATE TABLE item (
  mass_id TEXT NOT NULL, section_idx INTEGER NOT NULL, idx INTEGER NOT NULL,
  id TEXT NOT NULL, t TEXT NOT NULL, who TEXT, voice TEXT,
  la TEXT, en TEXT, pos TEXT, up TEXT, rings INTEGER, consecration INTEGER NOT NULL,
  source_id TEXT NOT NULL REFERENCES source(id), brief TEXT,
  PRIMARY KEY (mass_id, section_idx, idx));
-- brief: a rubric's short form for brief mode; NULL = the full text, '' = hidden.
CREATE INDEX item_id ON item(id);
CREATE TABLE proper_variant (
  celebration_id TEXT NOT NULL REFERENCES celebration(id), variant INTEGER NOT NULL,
  seasons TEXT NOT NULL, preface TEXT NOT NULL, rank_line TEXT NOT NULL,
  PRIMARY KEY (celebration_id, variant));
-- Propers repeat a lot (commons, seasonal variants), so each text is stored once.
CREATE TABLE text (id INTEGER PRIMARY KEY, la TEXT NOT NULL, en TEXT NOT NULL, brief TEXT);
CREATE TABLE proper (
  celebration_id TEXT NOT NULL, variant INTEGER NOT NULL,
  slot_idx INTEGER NOT NULL, slot TEXT NOT NULL, idx INTEGER NOT NULL,
  id TEXT NOT NULL, t TEXT NOT NULL, who TEXT, text_id INTEGER NOT NULL REFERENCES text(id),
  source_id TEXT NOT NULL REFERENCES source(id),
  PRIMARY KEY (celebration_id, variant, slot_idx, idx)) WITHOUT ROWID;
CREATE INDEX proper_id ON proper(id);
-- Which Mass is said on each date (task 2.1), computed by the pipeline.
CREATE TABLE calendar (
  date TEXT NOT NULL, form TEXT NOT NULL, celebration_id TEXT NOT NULL,
  rank TEXT NOT NULL, color TEXT NOT NULL, season TEXT NOT NULL, commemoration_id TEXT,
  options TEXT, sunday_cycle TEXT, weekday_cycle TEXT, holy_day TEXT, readings_id TEXT,
  PRIMARY KEY (date, form)) WITHOUT ROWID;
-- options: the optional memorials the priest may choose (modern Mass), comma-separated.
-- sunday_cycle A/B/C and weekday_cycle I/II: the modern Lectionary's cycles.
-- holy_day: 'obligation', 'lifted' (US holy day without the obligation this year), or NULL.
-- readings_id (modern Mass): whose readings are read, e.g. the weekday's on a memorial. Its
-- Propers have one variant per cycle (seasons 'A', 'II', 'II,A'...) or one with no cycle.
CREATE TABLE calendar_title (
  celebration_id TEXT PRIMARY KEY, la TEXT NOT NULL, en TEXT NOT NULL);
CREATE TABLE prayer (
  id TEXT PRIMARY KEY, idx INTEGER NOT NULL, grp TEXT NOT NULL, en TEXT NOT NULL, la TEXT,
  note TEXT, source TEXT NOT NULL, checked INTEGER NOT NULL,
  source_id TEXT NOT NULL REFERENCES source(id));
CREATE TABLE prayer_line (
  prayer_id TEXT NOT NULL REFERENCES prayer(id), idx INTEGER NOT NULL,
  id TEXT NOT NULL, who TEXT, la TEXT, en TEXT NOT NULL,
  PRIMARY KEY (prayer_id, idx));
"""


MISSING = "This reading is not in the app yet."


def _flat_slots(v):
    """A variant's slots as stored: a slot's further permitted choices (`choices`, choice 0
    being the slot's own items) become slots named 'name~1', 'name~2', ...; a choice with
    no text yet keeps its citation and a note. A variant's `any_from` (readings may come
    from other Lectionary numbers) becomes a slot 'any_from' holding its note."""
    out = []
    for slot in v["slots"]:
        out.append(slot)
        for i, ch in enumerate(slot.get("choices", [])[1:], 1):
            base = f"{slot['items'][0]['id'] if slot['items'] else slot['name']}.c{i}"
            items = ch["items"] or [
                {"id": f"{base}.cite", "t": "cite", "en": ch["cite"], "source": "usccb-readings"},
                {"id": f"{base}.missing", "t": "rub", "en": MISSING, "source": "usccb-readings"}]
            out.append({"name": f"{slot['name']}~{i}", "items": items})
    if v.get("any_from"):
        out.append({"name": "any_from", "items": [
            {"id": f"any_from.{v['any_from']['lect']}", "t": "rub", "en": v["any_from"]["note"],
             "source": "usccb-readings"}]})
    return out


def write(path, manifest, sources, masses, propers=(), prayers=(), calendar=(), briefs=None):
    """Writes the pack; masses, propers, prayers and calendar are described in README.md."""
    briefs = briefs or brief_rubrics.load()

    def short(it):
        return brief_rubrics.brief(it, *briefs) if it["t"] == "rub" else None

    if os.path.exists(path):
        os.remove(path)
    db = sqlite3.connect(path)
    db.executescript(SCHEMA)
    for k in ("id", "version", "form", "license"):
        db.execute("INSERT INTO pack VALUES (?, ?)", (k, manifest[k]))
    db.execute("INSERT INTO pack VALUES ('schema', ?)", (str(SCHEMA_VERSION),))
    if manifest.get("day_rules"):
        db.execute("INSERT INTO pack VALUES ('day_rules', ?)", (manifest["day_rules"],))
    for s in sources:
        db.execute("INSERT INTO source VALUES (?, ?, ?, ?, ?)",
                   (s["id"], s["name"], s["license"], s.get("url"), int(s.get("restricted", False))))
    for m in masses:
        c = m["celebration"]
        db.execute("INSERT OR IGNORE INTO celebration VALUES (?, ?, ?, ?, ?)",
                   (c["id"], m["form"], c["title"], c["rank"], c["color"]))
        db.execute("INSERT INTO mass VALUES (?, ?, ?, ?, ?)",
                   (m["id"], c["id"], m["form"], m["kind"], m["data"]["rank"]))
        for si, sec in enumerate(m["data"]["sections"]):
            db.execute("INSERT INTO section VALUES (?, ?, ?, ?, ?, ?, ?)",
                       (m["id"], si, sec["name"], sec["la"], sec["rite"], sec["posture"], sec["pos"]))
            for ii, it in enumerate(sec["items"]):
                db.execute(
                    "INSERT INTO item VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                    (m["id"], si, ii, it["id"], it["t"], it.get("who"), it.get("voice"),
                     it.get("la"), it.get("en"), it.get("pos"), it.get("up"), it.get("rings"),
                     int(bool(it.get("consecration"))), it["source"], short(it)))
    texts = {}
    for c in propers:
        db.execute("INSERT OR IGNORE INTO celebration VALUES (?, ?, ?, ?, '')",
                   (c["id"], c.get("form", "TLM"), c["title"], c["rank"]))
        for vi, v in enumerate(c["variants"]):
            db.execute("INSERT INTO proper_variant VALUES (?, ?, ?, ?, ?)",
                       (c["id"], vi, ",".join(v["seasons"]), v["preface"], v["rank_line"]))
            for si, slot in enumerate(_flat_slots(v)):
                for ii, it in enumerate(slot["items"]):
                    key = (it.get("la") or "", it.get("en") or "")
                    if key not in texts:
                        texts[key] = len(texts) + 1
                        db.execute("INSERT INTO text VALUES (?, ?, ?, ?)", (texts[key], *key, short(it)))
                    db.execute("INSERT INTO proper VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                               (c["id"], vi, si, slot["name"], ii, it["id"], it["t"], it.get("who"),
                                texts[key], it["source"]))
    for r in calendar:
        db.execute("INSERT INTO calendar VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                   (r["date"], r["form"], r["celebration_id"], r["rank"], r["color"], r["season"],
                    r["commemoration"] or None, ",".join(r.get("options", ())) or None,
                    r.get("sunday_cycle"), r.get("weekday_cycle"), r.get("holy_day"), r.get("readings_id")))
        db.execute("INSERT OR IGNORE INTO calendar_title VALUES (?, ?, ?)",
                   (r["celebration_id"], r["title_la"], r["title_en"]))
        for cid, (la, en) in r.get("titles", {}).items():
            db.execute("INSERT OR IGNORE INTO calendar_title VALUES (?, ?, ?)", (cid, la, en))
    for n, p in enumerate(prayers):
        db.execute("INSERT INTO prayer VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'traditional')",
                   (p["id"], n, p["group"], p["en"], p.get("la"), p.get("note"), p["source"],
                    int(bool(p.get("checked")))))
        for k, ln in enumerate(p["lines"]):
            db.execute("INSERT INTO prayer_line VALUES (?, ?, ?, ?, ?, ?)",
                       (p["id"], k, ln["id"], ln.get("who"), ln.get("la") or None, ln["en"]))
    db.commit()
    db.execute("VACUUM")
    db.close()

    with open(path, "rb") as f:
        sha = hashlib.sha256(f.read()).hexdigest()
    counts = {"masses": len(masses),
              "items": sum(len(s["items"]) for m in masses for s in m["data"]["sections"])}
    if prayers:
        counts["prayers"] = len(prayers)
    if calendar:
        counts["calendar_days"] = len(calendar)
    if propers:
        counts["proper_celebrations"] = len(propers)
        counts["proper_items"] = sum(len(s["items"]) for c in propers for v in c["variants"]
                                     for s in _flat_slots(v))
    out = dict(manifest, schema=SCHEMA_VERSION, file=os.path.basename(path), sha256=sha,
               sources=[{k: s[k] for k in ("id", "name", "license") if k in s} for s in sources],
               counts=counts)
    with open(path.rsplit(".", 1)[0] + ".json", "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, indent=2)
        f.write("\n")
    return out
