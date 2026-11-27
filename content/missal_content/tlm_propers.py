"""All 1962 Propers (task 1.4), from Divinum Officium, by our own port of its rules.

Seasonal variants become items ready for IDs and the pack; see README.md."""
from .do_data import Library
from . import proper_items, propers


def build(do_root, extra=()):
    """Returns (celebrations, report); their shapes are in README.md."""
    lib = Library(do_root)
    prayers = proper_items.Prayers(lib)
    out, report = [], []
    for cel, variants in propers.all_propers(lib, extra):
        vs = []
        for seasons, props, info in variants:
            missing = propers.missing_slots(
                props, propers.COMMEMORATION if cel.commemoration_only else propers.REQUIRED)
            if missing:
                raise SystemExit(f"{cel.id} {seasons}: no text for {', '.join(missing)}")
            slots = []
            for slot in propers.SLOTS:
                text = props.get(slot)
                if not text or not text.get("la"):
                    continue
                items, exact = proper_items.items(text["la"], text.get("en", ""), prayers)
                where = f"{cel.id} [{', '.join(seasons)}] {slot}"
                if not exact:
                    report.append(f"joined   {where}: Latin and English laid out differently")
                for it in items:
                    it["source"] = "divinum-officium"
                    it["src"] = slot
                    if it["t"] == "line" and not it["en"]:
                        report.append(f"no-en    {where}: {it['la'][:60]}")
                slots.append({"name": slot, "items": items})
            vs.append({"seasons": seasons, "preface": props["prefatio"]["name"],
                       "rank_line": info.get("rank_line", ""), "slots": slots})
        title = variants[0][2].get("officium_en") or cel.title
        out.append({"id": cel.id, "title": title, "rank": cel.rank or variants[0][2].get("rank_line", ""),
                    "file": cel.file, "variants": vs})
    return out, report


def id_masses(cels):
    """The shape ids.assign() takes: one pseudo-Mass per variant, a section per slot."""
    return [("tlm", c["id"].split(".", 1)[1], {"sections": v["slots"]})
            for c in cels for v in c["variants"]]
