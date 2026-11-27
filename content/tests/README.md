# Pipeline tests

What some tests check and their deliberate differences, moved here from long code comments (CLAUDE.md rule 2).

## `test_calendarium.py`

Task 2.2 (1962): every fixed date against the 1962 Missal's Calendarium.

tests/golden/calendarium_1962.yaml was typed from the Missal's Calendarium. For
each date we look at every year 2000-2100 and check that the feast is kept with
the printed class (in the years nothing outranks it), and that a date printed as
a commemoration is only commemorated. Deliberate differences are listed below.

**`US`**

The United States calendar (Jason's choice, 2026-11-02; DO's Tabulae/Kalendaria/NC.txt):
date -> the 1962 saint it pushes down to a commemoration, or None. Each US feast is
III class. On 09-23 the Missal's second commemoration (St Thecla) is not kept: a day
holds one commemoration in the pack for now.

## `test_usccb.py`

Task 2.2 (modern Mass): every date from Nov 30, 2025 to Dec 31, 2028 against the
USCCB's Liturgical Calendar for the Dioceses of the United States of America.

tests/golden/usccb_calendar.yaml is made from the USCCB's PDFs by tools/usccb_golden.py.
For each date we check the rank, the color, the title (by shared words), the number of
optional memorials, the holy day note and both Lectionary cycles.

Deliberate differences:
- On a Sunday the USCCB does not print "Holyday of Obligation" (Sunday binds anyway);
  our pack still marks the Sunday Ascension or All Saints as an obligation.
- Our Lady on Saturday ("BVM" in the USCCB list) is not stored as an option yet.
- Rank labels that the USCCB leaves blank: Easter octave days, All Souls, Jan 22.
