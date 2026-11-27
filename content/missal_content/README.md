# Content pipeline modules

What each module does and the rules it follows, moved here from long code comments (CLAUDE.md rule 2). `roman_missal/` and `calendar1962/` have their own READMEs.

## `build.py`

Build the Masses, each tagged with where its items came from.

report: if given, a list that gets the rule coverage report (reports/tagging.txt).

## `calendar_of.py`

The modern Roman calendar for the United States (task 2.1; R6.1, R6.7).

Our own rules, written from the Universal Norms on the Liturgical Year and the
Calendar (UNLY) and the USCCB's particular norms. The saints are in
calendar/of_us.yaml. The pipeline computes every date in a range and stores the
result in the pack, so the app only looks dates up (decision 2026-11-02).

Precedence follows the Table of Liturgical Days (UNLY 59): each day is given a
number, smaller wins:

```
  1 Paschal Triduum
  2 Christmas, Epiphany, Ascension, Pentecost; Sundays of Advent, Lent and Easter;
    Ash Wednesday; Monday to Wednesday of Holy Week; days in the Easter Octave
  3 solemnities (and All Souls)          5 feasts of the Lord
  6 Sundays of Christmas Time and Ordinary Time
  7 feasts of Mary and the saints
  9 weekdays of Advent from Dec 17, days in the Christmas Octave, Lenten weekdays
 10 obligatory memorials                 12 optional memorials
 13 other weekdays
```

US particulars: Epiphany on the Sunday from Jan 2 to 8, with the Baptism of the
Lord on the next day when Epiphany is Jan 7 or 8; Ascension on the 7th Sunday of
Easter; Corpus Christi on the Sunday after Trinity.

## `do_data.py`

Read Divinum Officium data files the way Divinum Officium does (task 1.4).

A Python port of the file-loading rules in Divinum Officium's
`web/cgi-bin/DivinumOfficium/SetupString.pl` (MIT licence), limited to what
the Mass needs:

- sections `[Name]`, optionally with a condition: `[Graduale] (rubrica 196)`;
- conditional lines `(sed rubrica 196) ...` with their scopes;
- inclusions `@File:Section:substitutions` and whole-file inclusions;
- language layering: English sections fall back to Latin ones;
- Commune files are read from the Office (`horas`) tree, as DO does.

Conditions are evaluated in a `Context`: the rubrical version (always the
1960 rubrics here) plus the parts that depend on the day (season, weekday).

## `do_parse.py`

Parse Divinum Officium missal files (1962 Mass texts).

Files are named like the flat copies in content/sources/divinum-officium:
`{Latin|English}_{Ordo|Sancti|Commune}_{name}.txt`.

## `holydays.py`

Holy days of obligation in the United States (task 2.3).

Canon 1246 and the USCCB's complementary norm (1991, confirmed by the Holy See):
besides every Sunday, the holy days of obligation are Mary, Mother of God (Jan 1),
the Ascension, the Assumption (Aug 15), All Saints (Nov 1), the Immaculate
Conception (Dec 8) and Christmas (Dec 25). When Jan 1, Aug 15 or Nov 1 falls on a
Saturday or a Monday, the obligation is lifted. When Dec 8 is a Sunday, the modern
calendar moves the solemnity to Monday, Dec 9, without the obligation.

The obligation belongs to the date, not the form: a Catholic meets it at either Mass.
Most US provinces keep the Ascension on the Sunday, which is already a day of
obligation, so the Thursday that the 1962 calendar keeps is not flagged.

Each row gets `holy_day`: 'obligation', 'lifted' (a holy day whose obligation is
lifted that year), or None.

## `ids.py`

Stable line IDs (R4.7, task 1.3).

Every item gets an ID like `tlm.ord.canon.004` or `tlm.sanct.12-08.introitus.001`.
IDs are recorded in content/ids.lock.json together with what they point to.
On each build an item keeps the ID of the locked entry it matches:

1. same namespace, type and speaker, and the same text (compared by hash);
2. otherwise an unclaimed entry whose text opens with the same words (so a line
   split in two keeps its ID on the first part), or else the most similar
   unclaimed text (ratio >= 0.6), so correcting a typo or a translation keeps the ID;
3. otherwise a new ID with the next free number.

Locked entries that nothing matches are marked retired and their IDs are never
reused, so an ID can never come to mean a different line.

`check` mode fails if the lock would change, which keeps CI honest: any change
to IDs has to be committed on purpose with `make ids`.

**`new`**

Give every item an `id`. `masses` is a list of (form, celebration, mass_dict).

The same line at the same place in several Masses (e.g. a Proper shared by
two seasonal variants) gets the same ID. Returns the new lock (dict id ->
entry). `lock` is not modified.

## `lectionary.py`

Modern Mass readings, public-domain stand-ins (task 1.6a).

Which readings: content/lectionary/of_us.yaml, the citations of the US Lectionary for
Mass as printed in the USCCB's yearly Liturgical Calendar (made by tools/usccb_readings.py).
Each set is keyed by the celebration whose readings are used (calendar_of: readings_id)
and, where the Lectionary has cycles, the cycle: Sundays and the Lord's feasts by year
A/B/C, Ordinary Time weekdays by cycle I/II.

The text: Douay-Rheims (English) and the Clementine Vulgate (Latin), public domain, until
the licensed Lectionary pack (task 1.6b). The Lectionary follows the New American Bible's
verse numbers; the few places where the Vulgate numbers differently are mapped in VULGATE,
the Psalms by PSALMS (Hebrew to Vulgate numbers), and Esther's Greek additions (chapter
letters, "Est C:12") by ESTHER. Verse parts (a, b, c) are read as the whole verse.

The two Bible JSON files lack Esther 11-16 and Malachi 4. FALLBACK fills those verses from
a second Douay-Rheims (SuperNerdMedia/DouayRheimsBible, MIT) and the Clementine Vulgate
Project's source files (BibleGet-I-O/Clementine-Vulgate).

The Responsorial Psalm: its citation (the "psalm" of a set) is read from the Bible like
the other readings; a set without one keeps a note.

**`ESTHER`**

Esther's Greek additions, as the NAB letters them: (letter, first, last) -> (Vulgate
chapter, verse offset). Addition C (the prayers of Mordecai and Esther) is Vulgate
13:8-14:19.

## `lectionary_licensed.py`

The Responsorial Psalm as printed in the Lectionary for Mass (USCCB), with its refrain:
licensed text, development use only (it goes into the of-ordinary-en pack, never core).

Source: github.com/magdalenesacredmusic/Lectionary-Psalm-Texts, one text file per Sunday,
solemnity and major feast (about 180), fetched by commit (sources.lock.json). A file is a
refrain line "R. ..." (possibly running over two lines), then stanzas, each followed by the
refrain again. Weekdays are not in this source.

**`psalms`**

Celebrations for the of-ordinary-en pack: one variant per readings set of `table`
(lectionary.load_table()) that the source has, with only the psalm slot.
Returns (celebrations, report).

## `lectionary_usccb.py`

The Lectionary for Mass (2002 US edition) as printed on the USCCB's daily readings pages:
the readings, the Responsorial Psalm with its response, the Alleluia (or Verse before the
Gospel) and the Gospel. Licensed text, development and beta use only: it goes into the
of-ordinary-en pack, never core, and is never committed (see tools/usccb_pages.py).

Input: the JSON that `tools/usccb_pages.py extract` writes, one entry per date. Each date
is matched to our reading sets (lectionary/of_us.yaml) through the modern calendar, and a
page is used only when its Lectionary number is the set's, so a memorial that USCCB prints
with its own readings never lands on the weekday's set. The first matching date fills a set.

Line IDs: these items never go into ids.lock.json (it keeps the opening words of each line,
and this text is not to be committed). They get positional IDs instead, such as
of.usccb.temp.ot31-2.II.psalm.003, which is enough for a development pack.

**`cites`**

Does the page print every reading of the set? (Some pages carry two numbers, such as
Palm Sunday's "37 and 38", or a number our calendar has wrong, as Easter Day's 42.)
A memorial page with the saint's own first reading does not pass.

A page's sections -> our slots. An "Or:" section right after a slot is another
permitted choice for it: the slot keeps the first as its items and lists them all in
`choices` ([{cite, items}], choice 0 being the slot's own). Sections we have no slot for
(the Easter Vigil's third to seventh readings) are left out.
latin: slot name -> Latin text of the stand-in (the Vulgate), kept for the Latin view.

**`by_name`**

Add a day's further permitted choices (lectionary/of_us_options.yaml) to its slots.
A reading takes its text from any page that prints the same passage; a psalm only from
the day's own page, since the same verses carry another response on other days.

**`days`**

Put the Lectionary texts from `path` into the of-ordinary-en pack in `cels` (in place):
a set's variant from these pages replaces the psalm-only one (lectionary_licensed).
Call after IDs are assigned. Returns report lines.

## `of_dec08.py`

**`EP`**

The four Eucharistic Prayers (Order of Mass 83-123), English from the Roman Missal (2011),
with Saint Joseph named in Prayers II-IV as decreed in 2013. Sections named
"name~label@group" are forms that share one pick across parts: choosing a Prayer at the
Eucharistic Prayer shows the same Prayer at the Consecration and after the acclamation.
A label starting with "*" is the form shown before any pick.

**`base`**

Flag (proper=True) the items that are Dec 8's own: antiphons, prayers, readings, the
Preface's text and the sample intentions. The rest is the Order of Mass, shared by every
date (task 3.1).

## `pack.py`

**`briefs`**

masses: list of dicts with id, celebration (dict), form, kind, data (rank + sections).

propers: celebrations from tlm_propers.build() (1962, seasonal variants) and
    lectionary.build() (modern readings, a variant per cycle).
prayers: the Library's prayers (prayers/prayers.yaml).
calendar: one row per date and form (calendar1962.days(), calendar_of.days()).

## `proper_items.py`

Turn Divinum Officium proper texts into Mass items (lines and citations).

DO marks up a proper like this:

    !Ps 24:1-3              a citation
    v. Ad te levávi ...     a verse (said by the priest)
    &Gloria                 the Gloria Patri
    $Per Dominum            a conclusion, from Ordo/Prayers.txt

Latin and English are parsed separately and paired line by line. When the two
languages are not structured alike, the text of each citation group is joined
into one line, and the pairing is reported so it can be corrected by hand.

## `propers.py`

Propers of every 1962 Mass, from Divinum Officium (task 1.4).

For each celebration we resolve the Mass sections in Latin and English under the
1960 rubrics. Some texts depend on the season the day falls in (Alleluias in
Paschaltide, the Tract in Lent, the Paschal common of martyrs), so each
celebration is resolved once for every season it can fall in, and the distinct
results are kept as variants, each listing the seasons it applies to.

Ports the selection rules of DO's `missa/propers.pl` (getitem, graduale,
prefatio) and `horas/horascommon.pl` (extract_common).

**`rows`**

Kalendaria layers, oldest first (from Tabulae/data.txt): the 1960 rubrics with
Divinum Officium's United States calendar on top (Jason's choice, 2026-11-02).
Only the saints come from the US layer; transfers and the temporal cycle keep
the 1960 tables (calendar1962.VERSION_TAG).

**`base`**

The 1960 saints keep their IDs; a US saint on the same date (e.g. St Frances
Cabrini, Sancti/11-13n, over St Didacus) is a celebration of its own,
tlm.sanct.11-13n, so the Missal's own feast keeps its texts and line IDs.

**`result`**

[(celebration, [(seasons, propers, info), ...])] for every celebration.

extra: more Celebrations, e.g. files the calendar reaches only by transfer.

## `rules.py`

Tagging rules and hand corrections, kept in YAML under content/rules/ (task 1.5).

A rule says which lines it is for (`when`) and what it sets. Every rule counts
the lines it matched, so the build can report coverage and catch rules that no
longer match anything (for example after a source text changes).

## `tlm_dec08.py`

1962 Low Mass for 8 December (Immaculate Conception), built from Divinum Officium.

The Ordinary is read from DO's Ordo; how it is divided and tagged comes from
rules/tlm.yaml (task 1.5). The Propers of every day are built by tlm_propers.py.

## `tlm_kinds.py`

High and Solemn High Mass: overlays on the 1962 Low Mass (design §3.2, tasks 4.2-4.3).

An overlay (rules/tlm_<kind>.yaml) changes the Low Mass's Ordinary: who says a line,
whether it is sung, the posture, added rubrics and sections. The day's Propers are
sung by rule in the app (latin_mass.dart), since they change every day, so lines
with a `src` (a Proper slot) are left alone here.

**`la`**

The Asperges me or Vidi aquam from Divinum Officium's prayers, as sung at High Mass:
the choir sings the antiphon, psalm verse and Glory be; the priest sings the versicles
and the prayer, all answer.

**`ov`**

The Mass `low` (built by tlm_dec08 and tagged) changed by rules/tlm_<kind>.yaml
(after the overlay it names as its `base`). Returns the Mass and the overlay, whose
`hits` count what each rule changed.

## `tlm_prefaces.py`

The 1962 Prefaces, from Divinum Officium's Ordo/Prefationes.txt.

Each Preface becomes a pseudo-celebration 'tlm.prefatio.<Name>' with one slot,
'prefatio', holding one line said aloud by the priest; the app puts it in place of
the Dec 8 Preface (Proper variants name theirs, e.g. 'Nat', 'Communis').

DO marks the word that changes with the feast, e.g. '*Festivitáte*' in the Preface
of Our Lady; a feast names its word ('Maria=Nativitate'), and each such pair gets
its own Preface, 'tlm.prefatio.Maria-nativitate'. Where DO gives alternatives ('(sed tempore
Passionis)' and the next line), the first, everyday one is kept.

## `tlm_propers.py`

All 1962 Propers (task 1.4), from Divinum Officium, resolved by our own port of its rules.

Each celebration has one or more variants: the same feast can need different texts in
different seasons (e.g. Alleluia or Tract), so it is resolved for every season it can
fall in and identical results are merged. Each variant's slots are turned into items
(citations and lines) ready for stable IDs and the pack.

**`lib`**

Returns (celebrations, report).

celebrations: [{"id", "title", "rank", "file", "variants": [
    {"seasons": [...], "preface", "rank_line", "slots": [{"name", "items"}]}]}]
report: lines describing texts that need a look (fallback pairing, missing English).
