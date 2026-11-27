"""Pipeline tests (tasks 1.1 and 1.3). Run with `make test`."""
import copy
import json
import os
import unittest

from missal_content import build, ids, tlm_propers

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCES = os.path.join(HERE, "..", "sources")
PIPELINE_KEYS = {"id", "src", "source", "ns"}  # added by the pipeline, not part of the mock-up data


def strip(mass):
    return {"rank": mass["rank"],
            "sections": [dict(s, items=[{k: v for k, v in i.items() if k not in PIPELINE_KEYS}
                                        for i in s["items"]]) for s in mass["sections"]]}


def as_input(ms):
    return [(m["form"].lower(), m["celebration"]["id"].split(".", 1)[1], m["data"]) for m in ms]


class Pipeline(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.masses = build.masses(SOURCES)
        cls.golden = json.load(open(os.path.join(HERE, "golden", "dec08.json"), encoding="utf-8"))

    def fresh(self):
        """The Low and modern Masses; the High Mass is built from the Low, so tests edit Low."""
        return copy.deepcopy([m for m in self.masses if m["kind"] in ("low", "of")])

    def test_rebuild_matches_mockup(self):
        got = {m["form"]: strip(m["data"]) for m in self.masses if m["kind"] in ("low", "of")}
        self.assertEqual(got["TLM"], self.golden["TLM"])
        self.assertEqual(got["OF"], self.golden["OF"])

    def test_content_validates(self):
        self.assertEqual(build.validate(self.masses), [])

    def test_ids_are_identical_on_rebuild(self):
        a, b = copy.deepcopy(self.masses), copy.deepcopy(self.masses)
        lock = ids.assign(as_input(a), {})
        self.assertEqual(ids.assign(as_input(b), lock), lock)
        flat = lambda ms: [i["id"] for m in ms for s in m["data"]["sections"] for i in s["items"]]
        self.assertEqual(flat(a), flat(b))
        # Unique within each Mass; the High Mass shares the Low Mass's IDs for the same lines.
        for m in a:
            got = [i["id"] for s in m["data"]["sections"] for i in s["items"]]
            self.assertEqual(len(set(got)), len(got), f"IDs must be unique in {m['id']}")
        low, high = (next(m for m in a if m["kind"] == k) for k in ("low", "high"))
        first = lambda m, name: next(i["id"] for s in m["data"]["sections"] if s["name"] == name
                                     for i in s["items"] if i["t"] == "line")
        self.assertEqual(first(low, "Last Gospel"), first(high, "Last Gospel"))

    def test_committed_lock_is_up_to_date(self):
        lock = ids.load(os.path.join(HERE, "..", "ids.lock.json"))
        _, cels, _ = build.calendar_and_propers(SOURCES)
        got = ids.assign(build.id_input(copy.deepcopy(self.masses), cels, build.prayers()), lock)
        self.assertEqual(ids.diff(lock, got), [])

    def test_editing_text_keeps_id(self):
        ms = self.fresh()
        lock = ids.assign(as_input(ms), {})
        line = next(i for i in ms[0]["data"]["sections"][0]["items"] if i["t"] == "line")
        before = line["id"]
        edited = self.fresh()
        target = next(i for i in edited[0]["data"]["sections"][0]["items"] if i["t"] == "line")
        target["la"] = target["la"].replace("nómine", "nomine")  # a small correction
        ids.assign(as_input(edited), lock)
        self.assertEqual(target["id"], before)

    def test_splitting_a_line_keeps_the_id_on_its_first_part(self):
        ms = self.fresh()
        lock = ids.assign(as_input(ms), {})
        items = ms[0]["data"]["sections"][0]["items"]
        n, line = next((n, i) for n, i in enumerate(items) if i["t"] == "line" and len(i["la"]) > 60)
        edited = self.fresh()
        eitems = edited[0]["data"]["sections"][0]["items"]
        whole = eitems[n]
        cut = len(whole["la"]) // 3
        eitems[n:n + 1] = [dict(whole, la=whole["la"][:cut]), dict(whole, la=whole["la"][cut:])]
        ids.assign(as_input(edited), lock)
        self.assertEqual(eitems[n]["id"], line["id"])
        self.assertNotEqual(eitems[n + 1]["id"], line["id"])

    def test_high_mass_overlay(self):
        """Task 4.2: rules/tlm_high.yaml on the Low Mass."""
        high = next(m for m in self.masses if m["kind"] == "high")["data"]
        names = [s["name"] for s in high["sections"]]
        self.assertEqual(names[:3], ["Asperges", "Vidi aquam", "Prayers at the Foot of the Altar"])
        self.assertNotIn("Prayers after Low Mass", names)
        self.assertTrue(high["rank"].endswith("High Mass"))
        secs = {s["name"]: s for s in high["sections"]}
        kyrie = [i for i in secs["Kyrie"]["items"] if i["t"] == "line"]
        self.assertTrue(all(i["who"] == "Ch" and i["voice"] == "sung" for i in kyrie))
        gloria = [i for i in secs["Gloria"]["items"] if i["t"] == "line"]
        self.assertEqual([(i["who"], i["voice"]) for i in gloria], [("P", "sung"), ("Ch", "sung")])
        self.assertEqual(gloria[0]["la"], "Glória in excélsis Deo.")
        foot = [i for i in secs["Prayers at the Foot of the Altar"]["items"] if i["t"] == "line"]
        self.assertTrue(all(i["voice"] == "silent" for i in foot))
        # Proper slots are left to the app
        self.assertTrue(all(i["voice"] == "aloud" for i in secs["Introit"]["items"] if i["t"] == "line"))
        self.assertEqual(secs["Introit"]["posture"], "Stand")

    def test_solemn_high_mass_overlay(self):
        """Task 4.3: rules/tlm_solemn.yaml on the High Mass."""
        m = next(m for m in self.masses if m["kind"] == "solemn")["data"]
        self.assertTrue(m["rank"].endswith("Solemn High Mass"))
        names = [s["name"] for s in m["sections"]]
        self.assertEqual(names[:4], ["Asperges", "Vidi aquam", "Prayers at the Foot of the Altar",
                                     "Incensation of the Altar"])
        secs = {s["name"]: s["items"] for s in m["sections"]}
        gospel = [(i["who"], i["la"][:20]) for i in secs["Gospel"] if i["t"] == "line" and not i.get("src")]
        self.assertEqual(gospel[:4], [("D", "Munda cor meum ac lá"), ("D", "Jube, domne, benedíc"),
                                      ("P", "Dóminus sit in corde"), ("D", "Dóminus vobíscum.")])
        offertory = [i["la"] for i in secs["Offertory"] if i["t"] == "line"]
        self.assertTrue(any(x.startswith("Incénsum istud") for x in offertory))
        ite = next(i for i in secs["Dismissal"] if i["t"] == "line" and i["la"].startswith("Ite"))
        self.assertEqual((ite["who"], ite["voice"]), ("D", "sung"))
        # the added texts are Divinum Officium's, the rubrics ours
        added = [i for i in secs["Incensation of the Altar"]]
        self.assertEqual([i["source"] for i in added], ["missal-app", "divinum-officium", "divinum-officium"])

    def test_genuflections_mark_kneel_and_rise(self):
        secs = {s["name"]: s["items"] for s in self.masses[0]["data"]["sections"]}
        for name in ("Credo", "Last Gospel"):
            ups = [i.get("up") for i in secs[name] if i.get("up")]
            self.assertEqual(ups, ["kneel", "stand"], name)
        self.assertFalse(any("(Here" in i.get("en", "") for i in secs["Credo"] + secs["Last Gospel"]))

    def test_new_meaning_gets_new_id_and_old_id_is_retired(self):
        ms = self.fresh()
        lock = ids.assign(as_input(ms), {})
        edited = self.fresh()
        items = edited[0]["data"]["sections"][0]["items"]
        target = next(i for i in items if i["t"] == "line")
        target["la"] = "Completely different words that share nothing with the original line at all."
        old_id = next(i for i in ms[0]["data"]["sections"][0]["items"] if i["t"] == "line")["id"]
        new_lock = ids.assign(as_input(edited), lock)
        self.assertNotEqual(target["id"], old_id)
        self.assertTrue(new_lock[old_id]["retired"])
        # and a retired ID is never handed out again
        again = ids.assign(as_input(self.fresh()), new_lock)
        self.assertTrue(again[old_id]["retired"])

    def test_check_mode_fails_when_ids_would_change(self):
        import tempfile
        with tempfile.TemporaryDirectory() as d:
            lock = os.path.join(d, "ids.lock.json")
            json.dump({}, open(lock, "w"))
            rc = build.main(["--sources", SOURCES, "--out", d, "--lock", lock, "--check"])
            self.assertEqual(rc, 1)
            rc = build.main(["--sources", SOURCES, "--out", d, "--lock", lock])
            self.assertEqual(rc, 0)
            self.assertTrue(os.path.exists(os.path.join(d, "core.sqlite")))


class NoSourceMarkup(unittest.TestCase):
    def test_no_divinum_officium_pause_codes_in_1962_texts(self):
        """Every text cell of the built core pack is free of pause codes such as "wait10"."""
        import re, sqlite3, tempfile
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(build.main(["--sources", SOURCES, "--out", d,
                                         "--lock", os.path.join(d, "ids.lock.json")]), 0)
            db = sqlite3.connect(os.path.join(d, "core.sqlite"))
            hits = []
            for (table,) in db.execute("SELECT name FROM sqlite_master WHERE type = 'table'"):
                for row in db.execute(f"SELECT * FROM {table}"):
                    hits += [(table, v[:60]) for v in row if isinstance(v, str) and re.search(r"\bwait\d+\b", v)]
            db.close()
            self.assertEqual(hits, [])


if __name__ == "__main__":
    unittest.main()
