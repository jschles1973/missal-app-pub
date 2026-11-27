# Content tools

Scripts run by hand to make source data files; the build does not run them. Moved here from long code comments (CLAUDE.md rule 2).

## `usccb_golden.py`

Turn the USCCB's yearly "Liturgical Calendar for the Dioceses of the United States
of America" PDFs into the golden file for task 2.2 (tests/golden/usccb_calendar.yaml).

    python3 tools/usccb_golden.py 2026cal.pdf 2027cal.pdf 2028cal.pdf > tests/golden/usccb_calendar.yaml

Needs pdftotext (poppler). For each date it keeps only what the test compares: the
rank printed under the title (Solemnity, Feast, Memorial, or none), the colors, the
title, the optional memorials in [brackets], the holy day note, and the cycles.
Readings are left out. A later PDF wins where two overlap (late November, December).

## `usccb_pages.py`

The USCCB's daily readings pages -> one JSON file of the Lectionary texts, by date.

    python3 tools/usccb_pages.py needed 2023-11-26 2026-11-28 PAGES_DIR > dates.txt
    python3 tools/usccb_pages.py fetch --dates dates.txt PAGES_DIR
    python3 tools/usccb_pages.py fetch 2023-11-26 2026-11-28 PAGES_DIR   (every date)
    python3 tools/usccb_pages.py bible BIBLE_DIR   (chapters for the extra choices)
    python3 tools/usccb_pages.py extract PAGES_DIR OUT.json [BIBLE_DIR]
    python3 tools/usccb_pages.py crosscheck OUT.json INDEX_DIR   (choices the pages leave out)

Each page (bible.usccb.org/bible/readings/MMDDYY.cfm) prints the day's Mass as in the
Lectionary for Mass (2002 US edition): the readings and Gospel, the Responsorial Psalm
with its response ("R.") between the stanzas, and the Alleluia or Verse before the Gospel.

These are licensed texts, for development and beta only: the pages and the JSON stay
outside the repository (for example /mnt/project-files/sources/usccb-readings/), and the
pipeline puts them in the of-ordinary-en pack only (missal_content/lectionary_usccb.py).

fetch asks for one page every few seconds and skips pages already saved. When the site
answers with its "Checking connection" page instead of the readings, it waits (longer
each time) and tries that date again later; it never tries to get past that page.

Save each date's page in `out`, in the order given (soonest first). When the site
answers with its check page, wait (longer each time) and ask for the same date again,
so the order holds; after four tries the date goes to the end of the list.

Felix Just's Lectionary indexes (catholic-resources.org/Lectionary/Index-Sundays.htm and
Index-Weekdays.htm, saved in index_dir) -> {Lectionary number: [citations]}, with each
"X or Y" short form written out in full.

Felix Just's indexes -> a review list (YAML) of, for each reading set, the other readings
its Lectionary number lists. Not used by the build: the tables mix citation styles and
numbering (Sirach, "Eccl/Qoh"), so real choices are checked by hand and copied into
lectionary/of_us_options.yaml. Shorter forms are left out.

## `usccb_readings.py`

Make content/lectionary/of_us.yaml (task 1.6a) from the USCCB's Liturgical Calendar PDFs.

    python3 tools/usccb_readings.py 2019cal.pdf 2026cal.pdf ... \
        --psalms readings.json --litcal lectionary/ > lectionary/of_us.yaml

For each date the PDF prints the readings of the day's Mass, such as
"1 Sm 9:1-4, 17-19; 10:1a/Mk 2:13-17 (310)". We key them by the celebration whose
readings are used that day (our calendar's readings_id) and the cycle, so one year
of A, B or C (or I or II) fills that cycle for every year. Where two PDFs give the same
set, the first one wins; a disagreement is reported on stderr.

Only citations and Lectionary numbers are kept. For a day with several Masses
(Christmas, the Assumption, Pentecost) the Mass during the Day is used; for Easter
Sunday the morning Mass; where readings are "A or B", the first.

The PDFs leave out the Responsorial Psalm. Its citation comes from, in order:
--psalms, data/lectionary/readings.json of github.com/westhong/catholic-daily-readings
(commit ee31de8; citations only, 2023-2027, no license file); --litcal, the Liturgical
Calendar Project's jsondata/sourcedata/rite/roman/lectionary (Apache-2.0); a set with the
same Lectionary number; and last TYPED_PSALMS. psalm_typed marks the typed ones.

**`data`**

Give each set its Responsorial Psalm citation from a citation-only copy of the USCCB's
daily readings (westhong/catholic-daily-readings, data/lectionary/readings.json). A date's
psalm is used for a set only when its first reading and Gospel match the set's.

**`load`**

For sets still without a psalm: the Liturgical Calendar Project's lectionary data
(Apache-2.0; jsondata/sourcedata/rite/roman/lectionary/*/en.json), when its Gospel starts
at the same verse as ours. Its Sundays are complete for Year A only.

**`same`**

A set without a psalm takes the psalm of a set with the same Lectionary number and
first reading (Christmas, the Ascension, and the like: one psalm in every year); the
rest come from TYPED_PSALMS.
