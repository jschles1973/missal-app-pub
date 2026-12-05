"""The USCCB daily-page reader (tools/usccb_pages.py) and the dev-pack builder
(missal_content/lectionary_usccb.py), on a made-up page in the site's layout (no real text)."""
import os
import sys
import unittest

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(HERE, "tools"))

import usccb_pages  # noqa: E402
from missal_content import lectionary_usccb  # noqa: E402

SECTION = """<div class="content-header">
  <h3 class="name">{name} </h3>
  <div class="address"><a href="#">{cite} </a></div>
</div>
<div class="content-body">
  {body}
</div>
</div>"""

PAGE = ('<div class="wr-block b-lectionary"><div class="innerblock"><h2>Tuesday of the Week\n</h2>'
        '<p>Lectionary: 486</p></div></div>'
        + SECTION.format(name="Reading 1", cite="Book 2:5-11", body="<p>Line one,<br>line two.</p>")
        + SECTION.format(name="Responsorial Psalm", cite="Psalm 22:26b-27, 28",
                         body="<p>R. (26a) <strong>Praise the Lord.</strong><br>or:<br>R. <strong>Alleluia.</strong>"
                              "<br>Stanza one a,<br>stanza one b.<br>R. <strong>Praise the Lord.</strong>"
                              "<br>Stanza two.<br>R.&nbsp;<strong>Praise the Lord.&nbsp;</strong></p><p>&nbsp;</p>")
        + SECTION.format(name="Or:", cite="Book 3:1", body="<p>Another option.</p>")
        + SECTION.format(name="Alleluia", cite="Matthew 11:28",
                         body="<p>R.<strong> Alleluia, alleluia.</strong><br>Come to me.<br>R. <strong>Alleluia, alleluia.</strong></p>")
        + SECTION.format(name="Gospel", cite="Luke 14:15-24", body="<p>Jesus said,<br>“Go.”</p><p>Second paragraph.</p>"))


class Pages(unittest.TestCase):
    def test_parse(self):
        p = usccb_pages.parse(PAGE)
        self.assertEqual(p["title"], "Tuesday of the Week")
        self.assertEqual(p["lect"], "486")
        self.assertEqual([s["slot"] for s in p["sections"]],
                         ["first_reading", "psalm", "", "acclamation", "gospel"])
        self.assertEqual(p["sections"][0]["paras"], [["Line one,", "line two."]])
        self.assertEqual(p["sections"][4]["paras"], [["Jesus said,", "“Go.”"], ["Second paragraph."]])

    def test_slots(self):
        p = usccb_pages.parse(PAGE)
        slots = lectionary_usccb.slots_of(p, {"gospel": "Dixit Iesus"})
        self.assertEqual([s["name"] for s in slots], ["first_reading", "psalm", "acclamation", "gospel"])
        psalm = [(it["who"], it["en"]) for it in slots[1]["items"] if it["t"] == "line"]
        self.assertEqual(psalm, [("℟", "Praise the Lord."), ("Ch", "Stanza one a,\nstanza one b."),
                                 ("℟", "Praise the Lord."), ("Ch", "Stanza two."), ("℟", "Praise the Lord.")])
        acc = [it["en"] for it in slots[2]["items"] if it["t"] == "line"]
        self.assertEqual(acc, ["Alleluia, alleluia.", "Come to me.", "Alleluia, alleluia."])
        gospel = slots[3]["items"][1]
        self.assertEqual(gospel["en"], "Jesus said,\n“Go.”\n\nSecond paragraph.")
        self.assertEqual(gospel["la"], "Dixit Iesus")  # the Vulgate stand-in stays for the Latin view
        self.assertTrue(all(it["source"] in ("usccb-readings", "missal-app") for s in slots for it in s["items"]))
        # The "Or:" section after the psalm is a second permitted choice for it.
        self.assertEqual([c["cite"] for c in slots[1]["choices"]], ["Psalm 22:26b-27, 28", "Book 3:1"])
        self.assertIs(slots[1]["choices"][0]["items"], slots[1]["items"])
        self.assertNotIn("choices", slots[0])

    def test_text_outside_paragraphs(self):
        self.assertEqual(usccb_pages._paragraphs("R. <strong>A.</strong><br>B.<p>&nbsp;</p><p>C.</p>"),
                         [["R. A.", "B."], ["C."]])

    def test_cite_key(self):
        key = lectionary_usccb.cite_key
        self.assertEqual(key("Romans 6:3-9"), key("ROM 6:3–9"))
        self.assertEqual(key("1 Thessalonians 4:13-18"), "1 Thes 4:13-18")
        self.assertEqual(key("See Matthew 11:25"), "Mt 11:25")
        self.assertEqual(key("Ps 25:6+7bc, 17-18"), "Ps 25:6 and 7bc, 17-18")
        self.assertIsNone(key("Nowhere 1:1"))

    def test_options(self):
        page = usccb_pages.parse(PAGE)
        slots = lectionary_usccb.slots_of(page, {})
        other = {("gospel", "Jn 6:37-40"): ("2025-01-01", {"cite": "John 6:37-40", "paras": [["Jesus said."]]})}
        gaps = lectionary_usccb.add_options(
            slots, {"choices": {"gospel": ["Lk 14:15-24", "Jn 6:37-40", "Jn 5:24-29"],
                                "psalm": ["Ps 22:1-2", "Ps 23:1-3, 4"]}}, other, {})
        gospel = next(s for s in slots if s["name"] == "gospel")["choices"]
        self.assertEqual([c["cite"] for c in gospel], ["Luke 14:15-24", "John 6:37-40", "Jn 5:24-29"])
        self.assertEqual(gospel[1]["from"], "2025-01-01")
        self.assertEqual(gospel[1]["items"][1]["en"], "Jesus said.")
        self.assertTrue(gospel[2]["missing"])
        psalm = next(s for s in slots if s["name"] == "psalm")["choices"]
        self.assertEqual([c["cite"] for c in psalm], ["Psalm 22:26b-27, 28", "Book 3:1", "Ps 23:1-3, 4"])
        self.assertEqual(gaps, ["gospel Jn 5:24-29", "psalm Ps 23:1-3, 4"])

    def test_match_needs_the_same_lectionary_number(self):
        # 2026-11-03 is Tuesday of the 31st week in Ordinary Time, Year II.
        table = {"of.temp.ot31-2/II": {"lect": 486, "cites": []}}
        page = usccb_pages.parse(PAGE)
        found, _ = lectionary_usccb.match({"2026-11-03": page}, table)
        self.assertIn("of.temp.ot31-2/II", found)
        found, report = lectionary_usccb.match({"2026-11-03": dict(page, lect="999")}, table)
        self.assertEqual(found, {})
        self.assertTrue(any("999" in r for r in report))

    def test_no_file_keeps_the_pack(self):
        cels = []
        report = lectionary_usccb.merge(cels, "/nonexistent.json", {}, {})
        self.assertEqual(cels, [])
        self.assertIn("psalm-only", report[0])


    def test_bible_chapter_and_text(self):
        page = ('<div class="contentarea" id="scribeI"><h3 class="x">CHAPTER 4</h3>'
                '<p class="pof" id="27004007"><span class="bcv">7</span>Line a,<a class="enref" href="#n">'
                '<sup>a</sup></a></p><p class="poi">line b.</p>'
                '<p class="pf"><span class="bcv">8</span>Prose eight. <span class="bcv">9</span>Nine.</p></div>')
        chap = usccb_pages.bible_chapter(page)
        self.assertEqual(chap, {7: ["Line a,", "line b."], 8: ["Prose eight."], 9: ["Nine."]})
        bible = {"Wis 4": {str(k): v for k, v in chap.items()}}
        self.assertEqual(lectionary_usccb.bible_text(bible, "Wisdom 4:7-8"), "Line a,\nline b.\nProse eight.")
        self.assertIsNone(lectionary_usccb.bible_text(bible, "Wis 5:1"))
        page = usccb_pages.parse(PAGE)
        slots = lectionary_usccb.slots_of(page, {})
        lectionary_usccb.add_options(slots, {"choices": {"gospel": ["Wis 4:9"]}}, {}, {}, bible)
        ch = next(s for s in slots if s["name"] == "gospel")["choices"][1]
        self.assertEqual(ch["from"], "online Bible")
        self.assertEqual([it["t"] for it in ch["items"]], ["cite", "rub", "line"])
        self.assertEqual(ch["items"][2]["en"], "Nine.")


if __name__ == "__main__":
    unittest.main()


class Announcements(unittest.TestCase):
    """R3.23: the reader's "A reading from ..." before a First or Second Reading."""

    def said(self, cite, slot="first_reading"):
        line = lectionary_usccb.announcement(slot, cite)
        return line and line["en"]

    def test_books(self):
        cases = {"Is 2:1-5": "the Book of the Prophet Isaiah", "Isaiah 2:1-5": "the Book of the Prophet Isaiah",
                 "1 Cor 1:3-9": "the first Letter of Saint Paul to the Corinthians",
                 "Acts of the Apostles 2:1-11": "the Acts of the Apostles", "Heb 4:12": "the Letter to the Hebrews",
                 "2 Sm 7:1-5": "the second Book of Samuel", "Rv 21:1": "the Book of Revelation",
                 "Esther C:12, 14-16": "the Book of Esther", "Phmn 7-20": "the Letter of Saint Paul to Philemon",
                 "Sgs 3:1-4b": "the Song of Songs", "Sirarch 5:1-8": "the Book of Sirach",
                 "Jas 1:1": "the Letter of Saint James", "Rom 6:3": "the Letter of Saint Paul to the Romans"}
        for cite, book in cases.items():
            self.assertEqual(self.said(cite), f"A reading from {book}.", cite)
        self.assertEqual(self.said("1 Jn 3:1", "second_reading"), "A reading from the first Letter of Saint John.")

    def test_only_readings_one_and_two(self):
        self.assertIsNone(self.said("Mt 5:1", "gospel"))
        self.assertIsNone(self.said("Ps 23:1", "psalm"))
        self.assertIsNone(self.said("Book 2:5"))

    def test_every_book_has_one(self):
        self.assertEqual(set(lectionary_usccb._announcements()), set(lectionary_usccb.lectionary.BOOKS))

    def test_reader_says_it_after_the_citation(self):
        page = PAGE.replace("Book 2:5-11", "Isaiah 2:5-11")
        items = lectionary_usccb.slots_of(usccb_pages.parse(page), {})[0]["items"]
        self.assertEqual([it["t"] for it in items], ["cite", "line", "line"])
        self.assertEqual((items[1]["who"], items[1]["en"]), ("L", "A reading from the Book of the Prophet Isaiah."))
        self.assertEqual(items[2]["en"], "Line one,\nline two.")
