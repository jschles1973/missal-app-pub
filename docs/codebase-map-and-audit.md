# Missal App codebase map and audit

Dec 14, 2026 · @Jason

This document lists every file in the Missal App repository, grouped by what it does, and then gives the audit's results for those files. Read the groups first; the audit findings and the long-function list come at the end.

## Terms

| Term | Meaning |
| --- | --- |
| APK | The Android install file for the app |
| Flutter | Google's framework the app is built with; its engine draws the screens |
| Dart | The language the app is written in |
| Kotlin | Android's own language; two small files use it for muting the phone |
| Python | The language the content pipeline is written in |
| Content pipeline | The program that turns Mass texts and our rules into the packs, run on every build |
| Pack | A database file of Mass texts that ships inside the app (SQLite format) |
| YAML | Plain-text data files that hold our rules, calendars and prayers |
| Widget | One piece of a Flutter screen, such as a button or a card |
| Function | One named block of code that does one job |
| Header comment | The short note at the top of a file saying what it does |
| Covenant | The project's code rules in `CLAUDE.md`, such as at most 500 lines a file and about 60 a function |
| CI | The build server (GitHub Actions) that checks, tests and builds every change |
| Spec | The requirements, design and tasks documents in `specs/` |

## At a glance

| Group | Files | Lines |
| --- | --- | --- |
| Start-up and splash | 5 | 455 |
| Screens | 23 | 5,673 |
| Shared look | 28 | 3,974 |
| App state | 2 | 268 |
| Liturgy logic | 11 | 1,816 |
| Data and phone services | 7 | 1,083 |
| Assets (fonts, pictures, packs) | 49 | — |
| Pipeline data (YAML) | 14 | 7,214 |
| Pipeline code | 33 | 5,449 |
| Source tools | 3 | 804 |
| App tests | 44 | 5,862 |
| Pipeline tests | 16 | 1,304 |
| Specs | 6 | 1,550 |

## Totals

| Files | Lines | Size |
| --- | --- | --- |
| 241 | 35,452 | 5.4 MB |

Size is on disk in the repository. The two packs (26 MB) are built on every build and are not counted.

Every file, one row each, is listed in the Appendix at the end of this document.

## How the project is organized

The repository has two programs and their paperwork. The **content pipeline** (Python, runs only on the build server) turns Mass texts into database files. The **app** (Dart with Flutter, runs on the phone) reads those files and draws the screens.

| Folder | What it holds |
| --- | --- |
| `content/` | The content pipeline: sources, rules, calendars, readings, prayers and the Python that builds the database files (called packs) |
| `app/lib/` | The app's code |
| `app/assets/` | Files bundled in the app: the packs, fonts, theme pictures and splash pictures |
| `app/test/` | The app's automated tests |
| `app/android/` | Android's own project files, plus two small Kotlin files for muting the phone |
| `app/linux/` | Flutter's desktop Linux project (only for running on the Beelink desktop) |
| `specs/` | Requirements, design, tasks, style guide, backlog |
| `tools/` | The covenant check and a texture maker |
| `.github/workflows/` | The build server's recipe (CI) |

Inside `app/lib/`, code is stacked in layers. A layer may use the ones below it, never the ones above. This is the usual layout for a Flutter app.

| Layer | Folder | Job |
| --- | --- | --- |
| Screens | `features/` | One folder per screen: what you see and tap |
| Shared look | `ui/` | Theme colors and fonts, and widgets used by several screens |
| App state | `state/` | Settings and the mute schedule, kept while the app runs |
| Liturgy logic | `domain/` | Which Mass, which parts, which rules; plain Dart, no drawing |
| Data access | `data/` | Reads the packs |
| Phone services | `platform/` | Muting, build number, feedback email |

## App code, file by file

The app has 82 Dart files and 2 Kotlin files. "Long function" means more than the covenant's 60-line guide, with the lengths given. "No header" means the file lacks its required header comment. Blank means the audit found nothing.

### Start-up

| File | Lines | What it does | Audit |
| --- | --- | --- | --- |
| `main.dart` | 25 | Starts the app | No header |
| `app.dart` | 61 | Sets up the theme and the first screen | No header |
| `ui/splash/splash.dart` | 251 | The start-up splash: chalice, beams, title, build number |  |
| `ui/splash/beams.dart` | 69 | The splash's turning light beams |  |
| `ui/splash/maker_line.dart` | 49 | The splash's Quinidore Labs line |  |

### Screens (`features/`)

| File | Lines | What it does | Audit |
| --- | --- | --- | --- |
| `menu/main_menu_screen.dart` | 214 | Main menu: Missal, Training, Library, Settings, About, Exit | Long function (76) |
| `menu/training_screen.dart` | 79 | Training list, all "coming soon" |  |
| `today/today_screen.dart` | 381 | The Missal start screen: day, Mass choice, Begin Mass | No header |
| `today/day_card.dart` | 135 | The feast card on the start screen | Long function (87) |
| `today/day_strip.dart` | 208 | The swipeable row of days |  |
| `mass/mass_screen.dart` | 418 | The Mass screen: holds the parts below | No header; long functions (74, 62) |
| `mass/mass_title_card.dart` | 342 | Title, form, date, text size and buttons at the top of the Mass |  |
| `mass/mass_rows.dart` | 464 | The Mass text, row by row, and the parts rail | Long functions (213, 119) |
| `mass/mass_widgets.dart` | 269 | Small pieces: rail chips, posture tag, reading line, choice chips | Long functions (71, 64) |
| `mass/mass_marks.dart` | 157 | Small headings, OPTIONAL and the hymn boxes |  |
| `mass/mass_diagram.dart` | 71 | The sanctuary diagram inside the Mass screen |  |
| `calendar/calendar_screen.dart` | 215 | The Calendar screen: Month or Timeline | No header |
| `calendar/calendar_month.dart` | 408 | Month view and the sheet for a picked day | Long functions (160, 61) |
| `calendar/calendar_timeline.dart` | 279 | A year of Sundays and feasts as a list | Long function (134) |
| `calendar/year_picker.dart` | 52 | The year grid |  |
| `library/library_screen.dart` | 491 | Library shelves, prayers list and prayer page, Parts of the Mass | No header; long functions (96, 93, 70); 9 lines under the 500-line limit |
| `settings/settings_screen.dart` | 431 | All of Settings | No header; long functions (253, 72) |
| `settings/switch_row.dart` | 127 | A Settings switch row and the (i) pop-up |  |
| `settings/diagram_key.dart` | 206 | The Diagram key pop-up | Long function (106) |
| `silence/schedule_screen.dart` | 352 | Mute Phone schedule: add, change, remove times | Long function (172) |
| `silence/silence_settings.dart` | 204 | Mute Phone's three modes in Settings | Long function (88) |
| `silence/silence_text.dart` | 36 | Schedule times as words |  |
| `about/about_screen.dart` | 134 | About: build, packs, sources | No header; long function (85) |

### Shared look (`ui/theme/`, `ui/widgets/`)

| File | Lines | What it does | Audit |
| --- | --- | --- | --- |
| `theme/tokens.dart` | 426 | Every color, font and size, for each theme |  |
| `theme/materials.dart` | 360 | Each theme's page, texture, gold edges and shading |  |
| `theme/theme.dart` | 184 | Turns the tokens into Flutter's theme | No header; long function (114) |
| `widgets/surface/raised.dart` | 374 | Raised cards, buttons, chips and switches | Long function (76) |
| `widgets/surface/faces.dart` | 224 | Small button and panel faces | Long function (91) |
| `widgets/surface/ornaments.dart` | 417 | Corner ornaments, divider marks, gold cross |  |
| `widgets/surface/background.dart` | 118 | Page gradient, texture and watermark behind each screen | Long function (68) |
| `widgets/surface/footer.dart` | 49 | The picture at the foot of the start and Calendar screens |  |
| `widgets/surface/slide_switch.dart` | 104 | The two- or three-way slider |  |
| `widgets/sanctuary.dart` | 8 | Entry point for the diagram files below |  |
| `widgets/sanctuary/box.dart` | 117 | The diagram's box | Long function (74) |
| `widgets/sanctuary/drawing.dart` | 187 | Draws the sanctuary and the people |  |
| `widgets/sanctuary/positions.dart` | 256 | Where everyone stands at each moment |  |
| `widgets/sanctuary/posture.dart` | 66 | The small kneel, sit or stand figure |  |
| `widgets/sanctuary/speaker_bead.dart` | 22 | A speaker's bead in the Mass text |  |
| `widgets/top_bar.dart` | 39 | Standard top bar |  |
| `widgets/screen_title.dart` | 42 | A screen's name in its top bar |  |
| `widgets/settings_button.dart` | 59 | The gear that opens Settings |  |
| `widgets/text_size_button.dart` | 27 | A− and A+ buttons |  |
| `widgets/round_button.dart` | 44 | The Mass screen's round buttons | Header still names the removed prayers' deck |
| `widgets/square_icon_button.dart` | 58 | Small square icon button |  |
| `widgets/style_swatch.dart` | 62 | A theme's round swatch |  |
| `widgets/hairline.dart` | 45 | Thin rule between Latin and English |  |
| `widgets/icons.dart` | 66 | The app's own icons | No header |
| `widgets/grab_region.dart` | 69 | Mouse dragging on the Linux desktop | Only for Linux desktop runs |
| `widgets/mute_news.dart` | 68 | Mute Phone pop-ups |  |
| `widgets/silence_status.dart` | 300 | Mute Phone status card | No header; long function (73) |
| `widgets/sound_button.dart` | 183 | The Mass screen's sound button | No header |

### App state, liturgy logic, data and phone services

| File | Lines | What it does | Audit |
| --- | --- | --- | --- |
| `state/settings.dart` | 192 | Every setting, saved on the phone | No header |
| `state/auto_silence.dart` | 76 | Keeps muting in step with Settings |  |
| `domain/model.dart` | 347 | What a Mass is made of: lines, parts, speakers |  |
| `domain/assembler.dart` | 160 | Puts a day's Mass together |  |
| `domain/latin_mass.dart` | 257 | The 1962 Mass of a day |  |
| `domain/todays_mass.dart` | 490 | The modern Mass of a day | 10 lines under the 500-line limit |
| `domain/day_rules.dart` | 90 | Days that change a part of the modern Mass |  |
| `domain/sung_or_said.dart` | 66 | The Sung or Said choice |  |
| `domain/voice_marks.dart` | 64 | Which lines may be sung or said (not speech) |  |
| `domain/silent_runs.dart` | 65 | Collapses runs of silent prayers |  |
| `domain/season_motif.dart` | 40 | Which branch the Season theme draws |  |
| `domain/parts_of_mass.dart` | 131 | The Parts of the Mass shelf's text |  |
| `domain/mute_check.dart` | 106 | What the Mute Phone card says |  |
| `data/content_pack.dart` | 356 | Opens and reads the packs | No header; long function (69) |
| `platform/silence.dart` | 190 | Talks to Android's muting | No header |
| `platform/app_version.dart` | 62 | Build number and version code |  |
| `platform/feedback.dart` | 43 | Opens the feedback email | No header |
| `platform/pack_files.dart` | 38 | Finds the packs on the phone | No header |
| `android/.../MainActivity.kt` | 87 | Android side: email, version code, mute calls |  |
| `android/.../Silence.kt` | 307 | Android side: Do Not Disturb, alarms, notices |  |

## Assets bundled in the app

Assets are files the app reads but does not run. The packs are made by the content pipeline on every build and are not kept in the repository; the rest are kept in `app/assets/`. The audit found every asset in use.

| Group | Files | Size on disk | What they are |
| --- | --- | --- | --- |
| Packs | `core.sqlite`, `of-ordinary-en.sqlite`, their `.json` manifests, `build.json` | 18.4 MB + 7.7 MB (about 5 MB compressed in the APK) | The 1962 Masses, calendar and prayers (public domain); the modern Mass texts (licensed); the build number |
| Fonts | EB Garamond and Source Sans 3, regular and italic, plus their two licence files | 2.6 MB | Text fonts, bundled so the app works offline |
| Theme watermarks | 8 `.webp` pictures (linen cloth, parchment, Vespers chalice, Night Chapel candles and window) | 0.5 MB | The faint picture behind each theme's screens |
| Season pictures | 9 branches (olive, evergreen, holly, lily, thorns, palm, rose, flames, cypress) in three sets: drawing, watermark, button | 0.5 MB | The Season theme's branch for the day |
| Textures | grain, linen, paper, weave | 64 KB | Each theme's surface texture |
| Splash | chalice picture, Quinidore Labs mark | 120 KB | The start-up splash |

## Content pipeline, file by file

The pipeline (`content/`) is Python that runs on the build server with `make packs`. It downloads pinned sources, applies our rules and writes the two packs. Nothing in it ships in the app except its output. The audit found no unused modules.

### Data the pipeline reads (YAML, edited by hand)

| Folder | Files | What they hold |
| --- | --- | --- |
| `rules/` | `tlm.yaml`, `tlm_high.yaml`, `tlm_solemn.yaml`, `of.yaml`, `of_days.yaml`, `roman_missal.yaml`, `brief_rubrics.yaml` | Who speaks, postures, positions, bells, said or sung, day-specific changes, short rubrics |
| `calendar/` | `tlm_1962.yaml`, `of_us.yaml` | Calendar corrections for the 1962 and modern US calendars |
| `lectionary/` | `of_us.yaml`, `of_us_extra.yaml`, `of_us_options.yaml`, `announcements.yaml` | Which readings fall on which day; "A reading from…" lines |
| `prayers/` | `prayers.yaml` | The Library's prayers with their sources |
| top level | `sources.lock.json`, `ids.lock.json` | Pinned source downloads; locked line ids |

### Python modules (`content/missal_content/`)

| Group | File | Lines | What it does | Audit |
| --- | --- | --- | --- | --- |
| Run it | `build.py` | 422 | Runs every step and writes the packs | Long function (93) |
| Run it | `fetch.py` | 94 | Downloads the pinned sources and checks them |  |
| Run it | `pack.py` | 184 | Writes one pack: database file and manifest | Long function (90); one known multi-line comment |
| Run it | `ids.py` | 148 | Gives every line a stable id | Long function (74) |
| 1962 texts | `do_parse.py` | 61 | Reads Divinum Officium's text files |  |
| 1962 texts | `do_data.py` | 315 | Follows Divinum Officium's file rules |  |
| 1962 texts | `tlm_dec08.py` | 288 | The 1962 Low Mass Ordinary | Long function (98) |
| 1962 texts | `tlm_kinds.py` | 188 | High and Solemn High Mass changes | Long function (74) |
| 1962 texts | `propers.py`, `proper_items.py`, `tlm_propers.py` | 339, 123, 46 | Every 1962 Proper |  |
| 1962 texts | `tlm_prefaces.py` | 120 | The 1962 Prefaces |  |
| 1962 calendar | `calendar1962/dates.py`, `directorium.py`, `occurrence.py`, `rows.py` | 131, 109, 223, 130 | Which Mass is said on each date | `occurrence.py`: long function (149) |
| Modern texts | `of_dec08.py` | 204 | The modern Order of Mass (licensed, stored encrypted) |  |
| Modern texts | `roman_missal/text.py`, `reader.py`, `sections.py`, `builder.py`, `blessings.py` | 148, 313, 272, 238, 60 | Modern Propers from the Roman Missal scan (licensed) | Long functions: `reader.py` (82), `sections.py` (79), `builder.py` (86) |
| Modern calendar and readings | `calendar_of.py` | 291 | The modern US calendar | Long function (96) |
| Modern calendar and readings | `holydays.py` | 30 | US holy days of obligation |  |
| Modern calendar and readings | `lectionary.py`, `lectionary_licensed.py`, `lectionary_usccb.py` | 306, 131, 360 | Readings: public-domain stand-ins, the licensed psalms, the US bishops' texts |  |
| Tagging | `rules.py`, `voice.py`, `brief_rubrics.py` | 107, 6, 51 | Apply the YAML rules: speakers, said/silent/sung, short rubrics |  |

### Source tools (`content/tools/`, run by hand)

| File | Lines | What it does |
| --- | --- | --- |
| `usccb_pages.py` | 364 | Collects the US bishops' daily readings pages into one file |
| `usccb_readings.py` | 330 | Makes the readings calendar from the US bishops' PDFs |
| `usccb_golden.py` | 110 | Makes the test file of the US bishops' calendar |

## Tests, build tools, CI and specs

Every build runs all of these; nothing merges unless they pass. The audit found one test file over the 500-line limit (`today_screen_test.dart`, 796 lines, on the covenant's allow list).

### App tests (`app/test/`, 43 files, 5,900 lines)

| Area | Test files |
| --- | --- |
| Mass screen | `mass_batch`, `mass_buttons`, `mass_hairline`, `mass_marks`, `mass_mouse`, `mass_next_block`, `mass_optional`, `mass_sections`, `mass_text_size`, `speaker_bead`, `sanctuary`, `role_colors` |
| Liturgy logic | `assembler`, `latin_mass`, `todays_mass`, `day_rules`, `sung_or_said`, `voice_marks`, `silent_runs`, `season_motif`, `brief_rubrics` |
| Start, menu and Calendar | `splash`, `main_menu`, `missal_screen`, `today_screen`, `calendar_swipe`, `timeline_switches`, `about`, `app_version` |
| Settings and Mute Phone | `settings_rows`, `mute_check`, `mute_phone`, `silence`, `silence_receiver` |
| Themes and look | `theme_contrast`, `theme_materials`, `theme_watermarks`, `fonts`, `consistency`, `accessibility` |
| Structure and data | `architecture` (no Flutter in liturgy logic), `content_pack` |
| Helpers | `support/open_today.dart`, `support/real_fonts.dart` |

### Pipeline tests (`content/tests/`, 16 files, 1,300 lines)

They check each pipeline step against known answers ("golden files"): the 1962 and modern calendars, Propers, Prefaces, prayers, readings, Roman Missal import, blessings, short rubrics and the tagging rules.

### Build tools and CI

| File | What it does |
| --- | --- |
| `.github/workflows/app.yml` | The build server's recipe: checks the build number went up, unlocks the licensed files, runs the covenant check, builds the packs, then format, analyzer and every test, builds the phone APK and publishes it to the release page |
| `tools/covenant_check.py` | Checks file sizes and comment lengths on every build |
| `tools/covenant_allowlist.txt` | The 2 files allowed to break the covenant (it may only shrink) |
| `tools/make_textures.py` | Made the theme textures (run by hand) |
| `content/Makefile` | `make packs`, `make test`, `make ids` |
| `BUILD_NUMBER` | Our build number, raised by 1 in every pull request |

### Specs (`specs/`)

| File | Lines | What it holds |
| --- | --- | --- |
| `requirements.md` | 449 | What the app must do, numbered R1 to R22 |
| `design.md` | 456 | How it is built |
| `tasks.md` | 378 | The work list, with what is done |
| `style-guide.md` | 148 | Look and wording rules |
| `backlog.md` | 119 | Ideas for later versions |

## Audit findings

The phone APK (Build 12) is 29 MB. The code is in good shape: nothing is dead or unused, and comments are short. The APK is made of:

| Part of the phone APK | Size |
| --- | --- |
| Flutter engine (draws the screens) | 11.8 MB |
| Our compiled app code | 7.2 MB |
| Mass texts (packs, compressed) | about 5 MB |
| Fonts | 2.6 MB |
| Database reader (SQLite) | 1.7 MB |
| Theme and splash pictures | 1.2 MB |
| Android's own code and resources | about 1 MB |

The file-by-file audit found:

- No dead Dart files: every app file is reached from the app's starting file, `main.dart`.
- Every package listed is used, and every picture and font is used.
- 17 app files have no header comment, which the covenant asks for (its check does not test for a missing header).
- One file's header is out of date: `round_button.dart` names a prayers' deck that no longer exists.
- Two pieces exist only for running the app on the Linux desktop, which you stopped doing on 2026-12-05: `grab_region.dart` and the `app/linux/` folder.
- 37 functions are over the covenant's 60-line guide (see the last section). Splitting them changes layout, not size or speed.
- Comments are already short: no multi-line comments outside file headers, apart from one known exception in `pack.py`.

The code is about 26,000 lines: 12,900 in the app, 5,900 in the app's tests, 6,000 in the content pipeline and its tools, and 1,300 in the pipeline's tests.

## Long functions

Splitting long functions is optional upkeep, not a fix. It changes neither the app's size nor its speed. Its only payoff is that later changes are easier and cheaper: a long function has to be read whole, by Claude or a person, before any part of it can be changed safely.

The 37 functions over the covenant's 60-line guide, longest first:

| Where | Lengths (lines) | Likely next touched by |
| --- | --- | --- |
| Settings screen | 253, 72 | Menus work |
| Mass text rows | 213, 119 | Paper-missal add-ons |
| Mute Phone schedule screen | 172 | Not planned |
| Calendar month and timeline | 160, 134, 61 | Not planned |
| 1962 calendar (pipeline) | 149 | Not planned |
| Theme setup | 114 | New themes only |
| Diagram key | 106 | Not planned |
| Library screen | 96, 93, 70 | Menus work |
| Other pipeline modules (9 functions) | 74 to 98 | Content work |
| Other screens and widgets (14 functions) | 61 to 91 | When those screens change |

A typical developer splits a long function when they next change it, and the covenant says the same. So the cheapest route is to split the Settings and Library ones during the menus work, and the rest only if and when their screens change. Splitting all 37 now would cost about 8 to 10 hours of Claude's work for no change you could see.

## Appendix: every file

One row per file, 241 in all, generated from the repository on 2026-12-14, grouped as in the At a glance table. Descriptions come from each file's header comment; *(no header)* marks a file missing one, with our own description. Lines are shown as a dash for pictures, fonts and encrypted files. KB is the size on disk.

### Start-up (`app/lib/`)

| File | Lines | KB | What it is |
| --- | --- | --- | --- |
| `main.dart` | 25 | 1 | Starts the app *(no header)* |
| `app.dart` | 61 | 2 | Sets up the theme and the first screen *(no header)* |
| `ui/splash/splash.dart` | 251 | 7 | The start-up splash: chalice under turning beams, MISSAL, tagline, maker's line, version |
| `ui/splash/beams.dart` | 69 | 2 | The splash's light: a soft glow on the host and 24 slowly turning beams |
| `ui/splash/maker_line.dart` | 49 | 1 | The splash's maker's line: FROM, the Quinidore Labs sun mark, QUINIDORE LABS |

### Screens (`app/lib/features/`)

| File | Lines | KB | What it is |
| --- | --- | --- | --- |
| `menu/main_menu_screen.dart` | 214 | 6 | The main menu, the app's first screen: Missal, Training, Library, Settings, About and Exit |
| `menu/training_screen.dart` | 79 | 2 | The Training screen: learning tools, each "coming soon" until built |
| `today/today_screen.dart` | 381 | 12 | The Missal start screen: day, Mass choice, Begin Mass *(no header)* |
| `today/day_card.dart` | 135 | 4 | The feast card on the Missal start screen: date, celebration, Latin title and chips |
| `today/day_strip.dart` | 208 | 6 | The row of days under the Missal top bar; swipe a day at a time, tap to pick one |
| `mass/mass_screen.dart` | 418 | 14 | The Mass screen: holds its title card, text and diagram *(no header)* |
| `mass/mass_title_card.dart` | 342 | 11 | The Mass title card: title, form, date, rank, text size, Settings, buttons and day card |
| `mass/mass_rows.dart` | 464 | 16 | The Mass text: the parts rail, and each row of the text with its marks |
| `mass/mass_widgets.dart` | 269 | 8 | Small Mass screen widgets: rail chips, posture tag, reading line, key to the marks, choice chips |
| `mass/mass_marks.dart` | 157 | 4 | Layout marks in the Mass text: small headings, OPTIONAL, and the hymn boxes |
| `mass/mass_diagram.dart` | 71 | 2 | The sanctuary diagram in the Mass title card, and the reading line's handles |
| `calendar/calendar_screen.dart` | 215 | 6 | The Calendar screen: Month or Timeline *(no header)* |
| `calendar/calendar_month.dart` | 408 | 14 | The Calendar's month view and the sheet for a picked day |
| `calendar/calendar_timeline.dart` | 279 | 9 | The Calendar's timeline: a year of Sundays and feasts |
| `calendar/year_picker.dart` | 52 | 2 | The Calendar's year grid, opened from the month title |
| `library/library_screen.dart` | 491 | 14 | Library shelves, prayer list and prayer page, Parts of the Mass *(no header)* |
| `settings/settings_screen.dart` | 431 | 15 | All of Settings *(no header)* |
| `settings/switch_row.dart` | 127 | 4 | A Settings switch row with room for an (i) button, and the standard info pop-up |
| `settings/diagram_key.dart` | 206 | 7 | The Diagram key: modern and Latin sample diagrams with each part named |
| `silence/schedule_screen.dart` | 352 | 13 | The Mute Phone scheduler: add, change and remove times |
| `silence/silence_settings.dart` | 204 | 6 | Settings > Mute Phone: the three modes and the Do Not Disturb warning |
| `silence/silence_text.dart` | 36 | 1 | Mute Phone times as words: clock times, one rule, the whole schedule |
| `about/about_screen.dart` | 134 | 4 | About: build, packs and sources *(no header)* |

### Shared look (`app/lib/ui/`)

| File | Lines | KB | What it is |
| --- | --- | --- | --- |
| `theme/tokens.dart` | 426 | 13 | The one file for the app's look: every color, font, size and radius |
| `theme/materials.dart` | 360 | 11 | Each theme's material: page, texture, gold edges, shading, corners, watermark |
| `theme/theme.dart` | 184 | 6 | Turns the tokens into Flutter's theme *(no header)* |
| `widgets/surface/raised.dart` | 374 | 11 | Raised cards, buttons, chips and switches in the theme's material |
| `widgets/surface/faces.dart` | 224 | 6 | Small faces in the theme's material: buttons, choice options, card ink, panels |
| `widgets/surface/ornaments.dart` | 417 | 11 | A theme's drawn pieces: Begin Mass and divider marks, corner ornaments, gold cross |
| `widgets/surface/background.dart` | 118 | 4 | The background behind every screen: gradient, texture, watermark, corners |
| `widgets/surface/footer.dart` | 49 | 2 | The theme's picture along the foot of the Missal start and Calendar screens |
| `widgets/surface/slide_switch.dart` | 104 | 3 | A two- or three-position slider |
| `widgets/sanctuary.dart` | 8 | 1 | The sanctuary diagram's entry file; the parts live in `sanctuary/` |
| `widgets/sanctuary/box.dart` | 117 | 4 | The diagram box in the Mass title card and the Diagram key |
| `widgets/sanctuary/drawing.dart` | 187 | 8 | Draws the fixed sanctuary plan and the people on it |
| `widgets/sanctuary/positions.dart` | 256 | 7 | Where everyone stands in each diagram position |
| `widgets/sanctuary/posture.dart` | 66 | 3 | The small side-view figure for the people's posture |
| `widgets/sanctuary/speaker_bead.dart` | 22 | 1 | A speaker's bead in the Mass text, drawn by the diagram's own code |
| `widgets/top_bar.dart` | 39 | 1 | The standard top bar: 60 tall, back arrow, the screen's name, right-hand buttons |
| `widgets/screen_title.dart` | 42 | 1 | A screen's name in its top row |
| `widgets/settings_button.dart` | 59 | 2 | The Settings gear in every screen's top-right corner |
| `widgets/text_size_button.dart` | 27 | 1 | The A− and A+ buttons, shared by the Mass top bar and Settings |
| `widgets/round_button.dart` | 44 | 1 | The Mass screen's floating round button (header still names the removed prayers' deck) |
| `widgets/square_icon_button.dart` | 58 | 1 | A small square button holding one icon (day strip, Mute Phone schedule) |
| `widgets/style_swatch.dart` | 62 | 2 | One theme's round swatch: its page color, pattern and first letter |
| `widgets/hairline.dart` | 45 | 1 | A thin rule between the Latin and the English of one text block |
| `widgets/icons.dart` | 66 | 2 | The margin icons of the style guide |
| `widgets/grab_region.dart` | 69 | 2 | Mouse cursors and dragging for the Mass screen on the Linux desktop |
| `widgets/mute_news.dart` | 68 | 2 | Mute Phone pop-ups: scheduled start and end, and "Mute forced off" |
| `widgets/silence_status.dart` | 300 | 9 | Mute Phone status card *(no header)* |
| `widgets/sound_button.dart` | 183 | 5 | The Mass screen's sound button *(no header)* |

### App state (`app/lib/state/`)

| File | Lines | KB | What it is |
| --- | --- | --- | --- |
| `settings.dart` | 192 | 7 | Every setting, saved on the phone *(no header)* |
| `auto_silence.dart` | 76 | 2 | Keeps the phone in step with Settings and runs the Mute Phone check |

### Liturgy logic (`app/lib/domain/`)

| File | Lines | KB | What it is |
| --- | --- | --- | --- |
| `model.dart` | 347 | 9 | What a Mass is made of, independent of how it is stored or drawn |
| `assembler.dart` | 160 | 5 | Puts a day's Mass together: calendar, Ordinary, Propers, readings, positions, postures |
| `latin_mass.dart` | 257 | 8 | The day's 1962 Mass, as a Low, High or Solemn High Mass |
| `todays_mass.dart` | 490 | 14 | The modern Mass of a date: the Order of Mass with the day's own texts |
| `day_rules.dart` | 90 | 3 | Days that change a part of the modern Mass |
| `sung_or_said.dart` | 66 | 2 | Sung or Said: one pick for the antiphons, psalm and Gospel Acclamation |
| `voice_marks.dart` | 64 | 2 | Which modern Mass lines may be sung or said |
| `silent_runs.dart` | 65 | 2 | Collapse silent prayers: each run of silent lines shown as one line |
| `season_motif.dart` | 40 | 1 | Which branch the Season theme draws for a day |
| `parts_of_mass.dart` | 131 | 5 | The Library's Parts of the Mass: what each part is, what you do, how the forms differ |
| `mute_check.dart` | 106 | 3 | What the Mute Phone card says and offers, from Jason's flowchart |

### Data and phone services (`app/lib/data/`, `app/lib/platform/`, Android)

| File | Lines | KB | What it is |
| --- | --- | --- | --- |
| `data/content_pack.dart` | 356 | 10 | Read-only access to one pack |
| `platform/pack_files.dart` | 38 | 1 | Finds the packs on the phone *(no header)* |
| `platform/silence.dart` | 190 | 6 | Talks to Android's muting |
| `platform/app_version.dart` | 62 | 2 | Our build number and Android's version code |
| `platform/feedback.dart` | 43 | 1 | Opens the feedback email |
| `MainActivity.kt` | 87 | 4 | Android side: feedback email, version code, mute calls *(no header)* |
| `Silence.kt` | 307 | 13 | Android side: Do Not Disturb, alarms and notices *(no header)* |

### Assets (`app/assets/`)

| File | KB | What it is |
| --- | --- | --- |
| `fonts/EBGaramond.ttf` | 831 | Text font |
| `fonts/EBGaramond-Italic.ttf` | 737 | Text font, italic |
| `fonts/SourceSans3.ttf` | 631 | Label font |
| `fonts/SourceSans3-Italic.ttf` | 386 | Label font, italic |
| `fonts/OFL-EBGaramond.txt` | 4 | Font licence |
| `fonts/OFL-SourceSans3.txt` | 4 | Font licence |
| `splash/chalice.png` | 115 | Splash chalice |
| `splash/quinidore-mark.svg` | 3 | Quinidore Labs mark |
| `themes/README.md` | 2 | Where the theme pictures came from |
| `themes/watermarks/parchment-bible.webp` | 140 | Parchment background |
| `themes/watermarks/parchment-paper.webp` | 99 | Parchment paper |
| `themes/watermarks/vespers-chalice.webp` | 88 | Vespers background |
| `themes/watermarks/linen-cloth.webp` | 66 | Linen background |
| `themes/watermarks/night-votives.webp` | 33 | Night Chapel background |
| `themes/watermarks/night-window.webp` | 26 | Night Chapel background |
| `themes/watermarks/night-candle-left.webp` | 24 | Night Chapel candle |
| `themes/watermarks/night-candle-right.webp` | 23 | Night Chapel candle |
| `themes/textures/grain.png`, `linen.png`, `paper.png`, `weave.png` | 19, 10, 19, 12 | Theme surface textures |
| `themes/season/` (9 `.svg`: cypress, evergreen, flames, holly, lily, olive, palm, rose, thorns) | 106 in all | Season branch drawings |
| `themes/season-watermarks/` (9 `.webp`, same branches) | 291 in all | Season branch backgrounds |
| `themes/season-buttons/` (9 `.svg`, same branches) | 27 in all | Season branch on buttons |
| `packs/.gitkeep` | 1 | Keeps the packs folder; the packs are built on every build |

### Pipeline data (`content/`)

| File | Lines | KB | What it is |
| --- | --- | --- | --- |
| `rules/tlm.yaml` | 159 | 9 | Tagging rules for the 1962 Mass |
| `rules/tlm_high.yaml` | 159 | 6 | High Mass: changes to the Low Mass |
| `rules/tlm_solemn.yaml` | 77 | 6 | Solemn High Mass: the High Mass with a deacon and subdeacon |
| `rules/of.yaml` | 21 | 1 | Tagging rules for the modern Mass |
| `rules/of_days.yaml` | 35 | 1 | Days that change a part of the modern Mass |
| `rules/roman_missal.yaml` | 105 | 4 | Hand corrections for the Roman Missal import |
| `rules/brief_rubrics.yaml` | 198 | 11 | Short forms of the red rubrics |
| `calendar/tlm_1962.yaml` | 13 | 1 | Corrections where the 1962 Missal's calendar differs from Divinum Officium |
| `calendar/of_us.yaml` | 300 | 18 | The modern US calendar |
| `lectionary/of_us.yaml` | 5,534 | 108 | Modern Mass readings by day (citations) |
| `lectionary/of_us_options.yaml` | 146 | 4 | Days with extra reading choices |
| `lectionary/of_us_extra.yaml` | 24 | 2 | Readings the bishops' calendars leave out, typed by hand |
| `lectionary/announcements.yaml` | 76 | 3 | What the reader says before a reading, by book |
| `prayers/prayers.yaml` | 367 | 20 | The Library's prayers |

### Pipeline code (`content/missal_content/`)

| File | Lines | KB | What it is |
| --- | --- | --- | --- |
| `__init__.py` | 1 | 1 | Names the pipeline package |
| `build.py` | 422 | 22 | Builds every pack (`make packs`) |
| `fetch.py` | 94 | 4 | Downloads the pinned sources and checks them |
| `pack.py` | 184 | 10 | Writes one pack: SQLite file plus manifest |
| `ids.py` | 148 | 5 | Stable line ids |
| `rules.py` | 107 | 4 | Applies the YAML tagging rules |
| `voice.py` | 6 | 1 | Marks each line aloud, silent or sung |
| `brief_rubrics.py` | 51 | 2 | Short forms of the rubrics |
| `do_parse.py` | 61 | 2 | Parses Divinum Officium's 1962 text files |
| `do_data.py` | 315 | 13 | Reads Divinum Officium data the way Divinum Officium does |
| `tlm_dec08.py` | 288 | 14 | The 1962 Low Mass Ordinary |
| `tlm_kinds.py` | 188 | 7 | High and Solemn High Mass changes |
| `propers.py` | 339 | 14 | Every 1962 Proper |
| `proper_items.py` | 123 | 4 | Turns Propers into Mass lines and citations |
| `tlm_propers.py` | 46 | 2 | Runs the 1962 Propers |
| `tlm_prefaces.py` | 120 | 4 | The 1962 Prefaces |
| `calendar1962/__init__.py` | 4 | 1 | The 1962 calendar's entry file |
| `calendar1962/dates.py` | 131 | 4 | 1962 calendar part 1: corrections and date arithmetic |
| `calendar1962/directorium.py` | 109 | 4 | 1962 calendar part 2: Divinum Officium's tables |
| `calendar1962/occurrence.py` | 223 | 10 | 1962 calendar part 3: which Mass wins on a date |
| `calendar1962/rows.py` | 130 | 5 | 1962 calendar part 4: title, rank, color, season per date |
| `calendar_of.py` | 291 | 13 | The modern US calendar |
| `holydays.py` | 30 | 1 | US holy days of obligation |
| `lectionary.py` | 306 | 14 | Modern readings: public-domain stand-ins |
| `lectionary_licensed.py` | 131 | 6 | The Responsorial Psalms (licensed) |
| `lectionary_usccb.py` | 360 | 15 | The Lectionary from the US bishops' daily pages |
| `of_dec08.py` | — | 51 | The modern Order of Mass (licensed, stored encrypted) |
| `roman_missal/__init__.py` | 6 | 1 | The Roman Missal import's entry file |
| `roman_missal/text.py` | 148 | 6 | Roman Missal part 1: the scan's lines, citations, hand fixes |
| `roman_missal/reader.py` | 313 | 13 | Roman Missal part 2: a printed Mass and its Prefaces |
| `roman_missal/sections.py` | 272 | 12 | Roman Missal part 3: Proper of Time, Proper of Saints, Commons |
| `roman_missal/builder.py` | 238 | 11 | Roman Missal part 4: matching Masses to calendar days |
| `roman_missal/blessings.py` | 60 | 2 | Roman Missal part 4: the 20 Solemn Blessings |

### Source tools (`content/tools/`)

| File | Lines | KB | What it is |
| --- | --- | --- | --- |
| `usccb_pages.py` | 364 | 17 | The bishops' daily readings pages into one file of Lectionary texts |
| `usccb_readings.py` | 330 | 15 | The readings calendar from the bishops' PDFs |
| `usccb_golden.py` | 110 | 5 | The bishops' calendar PDFs into a test file |

### App tests (`app/test/`)

| File | Lines | KB | What it tests |
| --- | --- | --- | --- |
| `today_screen_test.dart` | 795 | 28 | The Missal start screen *(no header)* |
| `silence_test.dart` | 498 | 19 | Mute Phone settings and schedule *(no header)* |
| `content_pack_test.dart` | 294 | 11 | Reads back the packs and compares them with known data |
| `assembler_test.dart` | 279 | 10 | How a Mass is put together *(no header)* |
| `main_menu_test.dart` | 257 | 10 | Main menu, Training, Back one level at a time |
| `theme_materials_test.dart` | 254 | 9 | Theme corners, watermark, day color, season branch |
| `sanctuary_test.dart` | 199 | 6 | The sanctuary diagram *(no header)* |
| `todays_mass_test.dart` | 197 | 8 | The modern Mass of a day *(no header)* |
| `splash_test.dart` | 188 | 6 | The splash and the version shown |
| `mass_sections_test.dart` | 168 | 6 | Up and down step one prayer; bold part at the reading line |
| `mass_batch_test.dart` | 167 | 6 | Mass screen key panel, date row, switches, collapsed prayers |
| `consistency_test.dart` | 151 | 5 | One look across screens: top bars, swatches, A−/A+ |
| `settings_rows_test.dart` | 141 | 5 | Settings rows, (i) buttons, Diagram key, no voice sections |
| `missal_screen_test.dart` | 128 | 5 | Missal start screen: day strip, Mass slider, card buttons |
| `mass_mouse_test.dart` | 122 | 4 | Mouse dragging on the Linux desktop |
| `mute_phone_test.dart` | 116 | 4 | Mute Phone without permission |
| `theme_contrast_test.dart` | 107 | 3 | Text contrast on every background (accessibility standard) |
| `mass_optional_test.dart` | 103 | 3 | OPTIONAL parts, small headings, the kinds of pill |
| `mass_marks_test.dart` | 99 | 3 | Marks only where they change: people's bead, posture, Kyrie |
| `mute_check_test.dart` | 99 | 3 | Every row of the Mute Phone table |
| `speaker_bead_test.dart` | 97 | 4 | Speaker beads match the diagram in every theme |
| `accessibility_test.dart` | 92 | 3 | Screen-reader labels and text sizes *(no header)* |
| `voice_marks_test.dart` | 90 | 3 | The sung-or-said marks *(no header)* |
| `timeline_switches_test.dart` | 90 | 3 | Calendar timeline switches |
| `brief_rubrics_test.dart` | 89 | 3 | Short rubrics from the packs |
| `sung_or_said_test.dart` | 88 | 3 | Sung or Said: who leads, where the diagram puts them |
| `calendar_swipe_test.dart` | 86 | 3 | Month swipes, year grid, day strip month |
| `mass_next_block_test.dart` | 84 | 2 | Next steps through every block, none skipped |
| `day_rules_test.dart` | 76 | 3 | Day rules for the modern Mass |
| `theme_watermarks_test.dart` | 73 | 2 | Parchment paper and foot pictures |
| `latin_mass_test.dart` | 68 | 2 | The 1962 Mass of a day *(no header)* |
| `season_motif_test.dart` | 68 | 2 | The Season branch for each kind of day |
| `mass_text_size_test.dart` | 65 | 2 | Labels follow A−/A+ |
| `mass_hairline_test.dart` | 58 | 2 | Lines between Latin and English |
| `role_colors_test.dart` | 54 | 2 | Speaker colors never change with theme |
| `silent_runs_test.dart` | 50 | 2 | Which items join a silent run |
| `about_test.dart` | 48 | 2 | The About screen *(no header)* |
| `mass_buttons_test.dart` | 45 | 1 | Mass choice buttons wear the theme's material |
| `app_version_test.dart` | 43 | 1 | Build number and version code |
| `support/open_today.dart` | 36 | 1 | Helper: opens the Missal start screen |
| `silence_receiver_test.dart` | 30 | 1 | Muting acts only on our own alarm |
| `support/real_fonts.dart` | 24 | 1 | Helper: loads the real fonts |
| `architecture_test.dart` | 23 | 1 | Liturgy logic stays free of Flutter |
| `fonts_test.dart` | 23 | 1 | Fonts and licences are bundled |

### Pipeline tests (`content/tests/`)

| File | Lines | KB | What it tests |
| --- | --- | --- | --- |
| `test_pipeline.py` | 177 | 9 | The whole pipeline |
| `test_usccb_pages.py` | 163 | 9 | The bishops' daily-page reader |
| `test_lectionary.py` | 122 | 6 | Modern Mass readings |
| `test_calendar_of.py` | 103 | 5 | The modern US calendar |
| `test_calendarium.py` | 103 | 4 | Every 1962 fixed date, 2000 to 2100 |
| `test_roman_missal.py` | 103 | 5 | The Roman Missal import |
| `test_calendar.py` | 101 | 4 | The 1962 calendar |
| `test_propers.py` | 66 | 3 | All 1962 Propers |
| `test_usccb.py` | 59 | 3 | Every modern date, 2025 to 2028, against the bishops' calendar |
| `test_blessings.py` | 57 | 2 | The Solemn Blessings |
| `test_prefaces.py` | 53 | 2 | The 1962 Prefaces |
| `test_prayers.py` | 50 | 2 | The prayers and the size check |
| `test_rules.py` | 50 | 2 | The tagging rules |
| `test_holydays.py` | 49 | 2 | US holy days |
| `test_brief_rubrics.py` | 48 | 2 | Short rubrics |
| `__init__.py` | 0 | 1 | Marks the folder as a Python package *(no header)* |

### Specs (`specs/`)

| File | Lines | KB | What it is |
| --- | --- | --- | --- |
| `requirements.md` | 449 | 68 | Requirements |
| `design.md` | 456 | 47 | Design |
| `tasks.md` | 378 | 45 | Tasks |
| `backlog.md` | 119 | 18 | Backlog and change log |
| `style-guide.md` | 148 | 8 | Style guide |
| `mute-phone-logic.png` | — | 154 | Mute Phone decision flowchart (picture) |
