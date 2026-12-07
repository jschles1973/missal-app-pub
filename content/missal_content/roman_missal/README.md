# Roman Missal import

The modern Mass Propers from the Roman Missal (English translation, third typical edition, 2011,
United States printing): Entrance and Communion Antiphons, Collects, Prayers over the Offerings,
Prefaces, Prayers after Communion, the Lenten Prayers over the People, and the 20 Solemn Blessings.

| File | Holds |
| --- | --- |
| `text.py` | Reading the scan's text layer into lines, fixing misread words, tidying citations |
| `reader.py` | Reading one printed Mass, its parts, and the Prefaces |
| `sections.py` | Walking the Proper of Time, the Proper of Saints and the Commons |
| `builder.py` | Matching printed Masses to calendar celebrations and writing the pack's items |
| `blessings.py` | The Solemn Blessings, as forms of the Blessing; their days are in `content/rules/of_days.yaml` |

## Licensing

Licensed text (International Commission on English in the Liturgy), development and beta use
only: it goes into the `of-ordinary-en` pack, never `core`. The source is the text layer of the
copy on archive.org (`roman-missal-third-edition_202411`), fetched by `make fetch` and pinned by
SHA-256 in `sources.lock.json`. It is never committed.

## How it is read

- The text layer keeps the printed lines. Running heads and page numbers are removed, but each
  line keeps its page number, because the Missal's cross references ("Preface I of Advent,
  p. 534", "From the Common of Pastors: For One Pastor (p. 1078)") are resolved by page. Page
  numbers come from the running heads. Each line records how many blank lines preceded it.
- Each Mass part starts at its printed heading. A prayer runs to its conclusion ("... for ever and
  ever.", "Through Christ our Lord."), so a page break inside it does not matter. An antiphon runs
  to the end of its paragraph. "Or:" adds a permitted alternative, with a label such as "Or" or
  "When the Gospel of the Samaritan Woman is read".
- **Merged headings.** The scan sometimes puts two headings together ("Entrance Antiphon /
  Collect / the antiphon / the prayer"). The second heading's text then follows the first's, or,
  in the Proper of Saints, belongs to the next Mass, after its title.
- **Prefaces.** A Preface runs from its heading to the Sanctus. When the Missal prints it with
  music first, the plain text ("Text without music:") is used. A Mass can also point to a Preface
  printed inside another Mass (Pentecost's Vigil uses the Preface of the Mass during the Day).
- **Misreadings.** Drop capitals are rejoined ("tis truly" for "It is truly", "IL ord" for
  "Lord"), and other misread words are fixed from `rules/roman_missal.yaml`. A citation is tidied
  ("Cf.1 Jn 4:16" becomes "Cf. 1 Jn 4: 16"). When the scan garbled it beyond doubt, the antiphon
  shows without a citation rather than with a wrong one.

## Which Mass belongs to which day

The Proper of Time is walked in order (Sundays and weekdays by their printed headings). The Proper
of Saints is read by date ("MM-DD", several Masses per date when the Missal prints several) and
matched to `calendar/of_us.yaml` by title. The Commons, the Masses for Various Needs, the Votive
Masses and the Masses for the Dead are found by the page each starts on, since that is how the
Proper of Saints names them. A saint whose Mass prints only some parts takes the rest from the
Common it names (the first Mass of that Common section), as the Missal directs.

## Pack IDs

Each celebration is `of.missal.` plus the calendar's id without `of.` (for example
`of.missal.temp.adv1-0`, `of.missal.sanct.12-08`). Like the Lectionary texts, line IDs never go into
`ids.lock.json`, which would keep the opening words of every prayer. They are positional, for
example `of.missal.temp.adv1-0.collect.001`. A variant's tag (vigil, Monday, ...) follows the
celebration, and choices take `~N`.
