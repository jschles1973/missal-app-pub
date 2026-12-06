# Content pipeline

Turns public-domain and (for development) licensed Mass texts into the SQLite
content packs the app reads (design §3.3–3.4, tasks M1).

```
make packs   # fetch sources, build all packs into ../app/assets/packs
make test    # pipeline tests
make ids     # accept line ID changes and update ids.lock.json (commit it)
```

Needs Python 3.10+ and PyYAML for the rule files (`pip install -r requirements.txt`).

## How it fits together

| File | Role |
| --- | --- |
| `sources.lock.json` | Every source file, pinned to a commit and a SHA-256. `make fetch` downloads them into `sources/` (not committed). |
| `missal_content/do_parse.py` | Parses Divinum Officium missal files and strips their pause codes (`wait10`). |
| `missal_content/tlm_dec08.py`, `of_dec08.py` | The mock-up's Dec 8 Masses (the 1962 Ordinary, and the modern stand-in that 1.6 replaces). |
| `missal_content/do_data.py` | Our Python port of Divinum Officium's file rules (SetupString.pl): sections, `(sed rubrica 1960)` conditions, `@file:section` inclusions, English laid over Latin. |
| `missal_content/propers.py` | Our port of DO's 1960 rules for the Propers: calendar tables, commons (`ex`/`vide`), Alleluia or Tract by season, Sunday texts on ferias, prefaces. Each celebration is resolved for every season it can fall in. |
| `missal_content/calendar1962/` | Our port of DO's 1960 occurrence rules: which Mass is said on each date (task 2.1). The build stores 2000–2100 in the pack and fails if any day's Mass lacks its Propers. |
| `missal_content/proper_items.py`, `tlm_propers.py` | Turn each Proper into citations and Latin/English lines (with Gloria Patri and conclusions written out). |
| `rules/brief_rubrics.yaml`, `missal_content/brief_rubrics.py` | Brief red text (R3.14): each rubric's short form (at most 60 characters) or `hide`, by line id for the Order of Mass and by full wording for notes in the day's Propers. Stored in the packs' `brief` columns. `reports/brief_rubrics.txt` lists long rubrics still without one. |
| `rules/tlm.yaml`, `rules/of.yaml` | Tagging rules and hand corrections (task 1.5): sections, postures, the priest's positions, bells, aloud/silent/sung, genuflections. Edit these, not the code. |
| `missal_content/rules.py`, `voice.py` | Apply the rule files. A rule that matches nothing fails the build. |
| `rules/latin_respelling.yaml`, `missal_content/respelling.py` | Church Latin respelled for the phone's own Catalan, Spanish and Romanian voices (R18.12). Checked and copied into the app as `latin_respelling.json` beside the packs; the app's `domain/latin_respelling.dart` applies it. See "Latin respelling" below. |
| `rules/english_speech.yaml`, `missal_content/english_speech.py` | The English prayers' phone voices by exact name, the app's pauses and respelled words (R7.10). Checked and copied into the app as `english_speech.json`; the app's `domain/english_speech.dart` applies it. |
| `prayers/prayers.yaml` | The Library's prayers (task 1.7), each with its source. |
| `reports/tagging.txt` | Rule coverage for the whole 1962 Ordinary: what each rule set, and which lines kept the default. |
| `missal_content/ids.py` | Stable line IDs (R4.7), recorded in `ids.lock.json`. |
| `missal_content/pack.py` | Writes a pack: `<id>.sqlite` plus `<id>.json` manifest with version, sources, license and checksum. |
| `missal_content/build.py` | Runs everything, validates, writes the packs. |
| `tests/golden/dec08.json` | The mock-up's data; the rebuild must match it exactly. |
| `missal_content/roman_missal/`, `rules/roman_missal.yaml` | The modern Propers (Antiphons, Collects, Prayers over the Offerings and after Communion, Prayers over the People, Prefaces) read from the text layer of a scan of the Roman Missal (2011 US edition) on archive.org. The YAML holds the scan's misread words, citations typed by hand, and anchors for the few prayers the reader can't find alone. `reports/roman_missal.txt` lists what to check by hand. |
| `reports/propers.txt` | Propers to check by hand: where Latin and English are laid out differently (so each group is joined into one line) or the English is missing. Hand corrections come with task 1.5. |

The 1962 Propers are built by our own code from DO's data files only; DO's Perl
engine is never run. The whole DO tree we need is a sparse git checkout pinned to
one commit (`divinum-officium-tree` in `sources.lock.json`).

## Latin respelling

The phone has no Latin voice, so each voice gets the Latin spelled the way its own language would
say Church Latin (R18.12). Each Latin word is respelled on its own, so the app can still highlight it:

1. **Church Latin, every language** (`church_latin`): the Latin as an Italian reader says it.
   *ch* and *th* lose the *h*, *h* between vowels sounds as *k* (*mihi*), other *h* is silent,
   *æ* and *œ* become *e*, *x* becomes *cs*, *j* becomes *i*, *ti* before a vowel becomes *zi*
   (*grátias*), *y* becomes *i*, and *k* is written as Italian spells its sound. Accents turn
   grave, as Italian writes the stressed vowel.
2. **Endings** (`endings`): a Latin word with this ending gets its last letters changed, only
   when the Latin spelling matches (Jason's rule, 2026-11-29): Catalan *bonæ* becomes *bonay*,
   but a plain final *e* stays.
3. **Word fixes** (`words`): whole words, keyed on the step 1 spelling without accents.
4. **Letters** (`letters`): the language's own letters for the Church Latin sounds, such as
   Spanish *ch* for soft *c* and Romanian *sh* for *sc* before e or i.

Every rule in steps 2 to 4 comes from a spelling Jason locked by ear on the phone voice test
page (2026-11-29). Catalan *qui* is *qwi* in every line: he made it universal after locking lines
2 and 7 with *qui*. The app's test (`app/test/latin_respelling_test.dart`) holds the ten sample
lines in each language.

## Line IDs

Each item gets an ID such as `tlm.ord.canon.004` (the Ordinary) or
`tlm.sanct.12-08.introitus.001` (a day's Propers). Fixing a typo or a
translation keeps the ID; replacing a line with different words gives a new ID
and retires the old one for good. `make packs` (and CI) fail if IDs would
change; run `make ids` to accept the change on purpose and commit `ids.lock.json`.

## Packs

| Pack | Holds | License |
| --- | --- | --- |
| `core` | 1962 Masses, the Propers of every 1962 celebration (tables `proper_variant`, `proper`, `text`) the Library's prayers (`prayer`, `prayer_line`) and the 1962 calendar (`calendar`, `calendar_title`) | Public domain |
| `of-ordinary-en` | Modern Mass English texts: the Order of Mass (still the Dec 8 development copy) and the Propers of 606 modern celebrations from the Roman Missal (celebration ids `of.missal.<calendar id without "of.">`) | ICEL: development use only, license before release (R11.3) |

Licensed text lives only in its own pack, never in app code (R11.2). `make packs` fails if all packs together pass 30 MB (R9.5).
