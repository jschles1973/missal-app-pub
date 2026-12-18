# Missal App: Tasks (v1, Android)

Status: **approved** by Jason · 2026-11-01 (PR #3)
Implements: [requirements.md](requirements.md) · [design.md](design.md)

This is the build plan. Each task is small enough to finish and check in one sitting, names the requirements it serves (R-numbers), and has a **Done when** line that can be checked. Tasks are grouped in milestones. Each milestone ends with something you can install on an Android phone and try.

Work order: milestones run in sequence; tasks inside a milestone mostly run in order. Each milestone is one or more pull requests for your review.

Legend: `[ ]` to do · `[x]` done.

---

## M0. Foundations

Goal: an empty app that builds, tests and installs on your father's phone.

- [x] **0.1 Create the Flutter project** in `app/` with the folder layout from design §2 (`ui`, `state`, `domain`, `data`, `platform`). Android only; iOS folder left out for now.
  Done when: `flutter run` shows a blank Today screen on an Android emulator.
- [x] **0.2 Theme tokens file** `lib/ui/theme/tokens.dart` with every token from the style guide, light and dark, plus a contrast unit test. (R10.1, R10.2, design §9)
  Done when: changing one token changes it app-wide, and the contrast test passes for both themes.
- [x] **0.3 Bundle fonts** EB Garamond and Source Sans 3 (SIL Open Font License), with license notices. (R11.1)
  Done when: text renders in both fonts with the phone offline.
- [x] **0.4 CI** on GitHub Actions: analyze, run tests, build an Android App Bundle on every push.
  Done when: a pull request shows a green check and a downloadable build.
- [ ] **0.5 Beta channel** *(deferred, Jason 2026-11-02: until then, testers install the APK that CI attaches to each run)*: Google Play Console account ($25, yours), app listing, internal testing track, your father added as a tester. CI uploads each build on `main`.
  Done when: your father installs the app from his Play Store invite and gets an update automatically.
  *Needs you:* create the Play Console account and tell me when it's ready; I'll walk you through the signing-key steps.

## M1. Content pipeline and packs

Goal: real Mass texts on the phone, stored by celebration.

- [x] **1.1 Move the mock-up builders** (`tlm.py`, `tlm_build.py`, `of_build.py`, `voice.py`) into `content/`, with a single `make packs` command. (design §3.4)
  Done when: the command rebuilds the Dec 8 Masses from source with the same output as the mock-up.
- [x] **1.2 Content model in code**: Dart classes for Mass, Section, Line, Rubric, Cite, Bell, Source; SQLite schema written by the pipeline and read with `sqlite3` (packs are read-only, so `drift` isn't needed for them). Ordinary/Propers come with 1.4, Prayer with 1.7, LibraryEntry with M7. (R9.2, design §3.1)
  Done when: a unit test writes and reads back a full Mass.
- [x] **1.3 Stable line IDs** assigned by the pipeline, plus a check that fails the build if an existing ID changes meaning. (R4.7)
  Done when: rebuilding twice gives identical IDs; editing a line's text keeps its ID.
- [x] **1.4 1962 Ordinary and all Propers** imported from Divinum Officium: temporal cycle, sanctoral cycle, common Masses, prefaces. (R3.1, R9.3)
  Done when: every 1962 celebration in the calendar tables has its Propers; the validator reports no empty slots.
  Done 2026-11-02: 679 celebrations (sanctoral, temporal, multi-Mass days) in 825 seasonal variants, built by our own Python port of DO's rules. 145 texts are listed in `content/reports/propers.txt` for hand checking in 1.5.
- [x] **1.5 Tagging rules and hand corrections** for speaker, voice, posture, diagram position and bells, kept in YAML next to the sources. (R3.6, R3.9, R5.3)
  Done when: the Dec 8 Low Mass matches the mock-up's tags, and rule coverage is reported for the whole Ordinary.
  Done 2026-11-02: rules in `content/rules/tlm.yaml` and `of.yaml`; coverage in `content/reports/tagging.txt`; a rule that matches nothing fails the build. Hand corrections to the 145 Propers listed in `reports/propers.txt` are made there as they are checked.
- [x] **1.6 Modern Mass content**, in two steps:
  a) public-domain stand-ins (Latin Ordinary, Douay-Rheims readings) so the app works end to end;
  b) the licensed English Order of Mass, Propers and US Lectionary (all three Sunday cycles, both weekday cycles) loaded into separate packs for development use. (R3.1, R9.3, R11.2)
  Done when: (a) any modern date assembles a full Mass; (b) the licensed packs build separately and the app runs with or without them.
  (a) done 2026-11-02 for the readings: every modern date from 2000 to 2100 has its readings in the core pack, in Douay-Rheims English and Vulgate Latin. The citations are the US Lectionary's, taken from six USCCB Liturgical Calendars (2019, 2023, 2024, 2026–2028, uploaded by Jason) by `content/tools/usccb_readings.py` into `content/lectionary/of_us.yaml`. Ten rare Sundays are hand-typed in `of_us_extra.yaml`; six of them (Years B and C) still need checking. Memorials read the weekday's readings (`calendar.readings_id`, schema 7). The Responsorial Psalm (added later the same day, at Jason's request) is read from the Bible too: its citations come from a citation-only dataset of the USCCB daily readings (westhong/catholic-daily-readings), the Liturgical Calendar Project, and 26 typed by hand for days that feasts displaced (`psalm_typed` in `of_us.yaml`, and the `of_us_extra.yaml` Sundays; to check against a printed Lectionary). Esther C (Lent, Thursday of week 1) and Malachi 3:19-24 come from fallback public-domain Bibles. The Ordinary stays the development copy in `of-ordinary-en` until the assembler (3.1) splits Ordinary from Propers.
  (b) progress 2026-11-02: the Propers from the Roman Missal (2011 US edition, the scan at archive.org, fetched by `make fetch`, never committed) are in `of-ordinary-en` for 606 of the 620 modern celebrations: Entrance and Communion Antiphons, Collect, Prayer over the Offerings, Preface, Prayer after Communion and the Lenten Prayer over the People (`content/missal_content/roman_missal/`). Memorials take the slots they don't print from the Common the Missal names. Missing: Holy Saturday (no Mass) and 13 saints added to the calendar after 2011 (listed in `content/reports/roman_missal.txt`). Still to do: the full Order of Mass and the Lectionary texts.
  (b) progress 2026-11-03: the full Order of Mass from the Roman Missal (2011 US edition) is in `of_dec08.py`: the three greetings, both Creeds, all four Eucharistic Prayers (English; Saint Joseph named in II–IV as decreed in 2013), the three memorial acclamations, the four dismissals, and the priest's quiet prayers at the Gospel and at Communion. The Lectionary texts come from the USCCB readings file on the lectionary-texts release (PR #26). With this, 1.6 is done; the Rite of Sprinkling and the Solemn Blessings stay in the backlog.
- [x] **1.7 Prayers pack**: the 23 prayers from the mock-up with sources. (R7.4, R7.5)
  Done when: every prayer in R7.4 is present, each with its source recorded.
  Done 2026-11-02: 23 prayers in `content/prayers/prayers.yaml`, stored in the core pack with stable line IDs (`prayer.<id>.NNN`). Each has `checked: false` until compared word for word with a printed edition.
- [x] **1.8 Pack manifests and About screen data**: version, license, sources, checksum. (R9.4, R11.1)
  Done when: the validator fails if any item lacks a source.
- [x] **1.9 Size check** in CI. (R9.5)
  Done when: CI fails if installed text content exceeds 30 MB.
  Done 2026-11-02: `make packs` fails over 30 MB (now about 6 MB).

## M2. Calendar engine

Goal: the right celebration for any date, in both forms.

- [x] **2.1 Calendar engine in the pipeline** (Python, precomputed per date 2000–2100 into the pack; decided 2026-11-02): computus, temporal cycles, sanctoral tables, precedence, transfers, cycles A/B/C and I/II. (R6.1, R6.7)
  Done when: unit tests pass for the tricky cases already found (Annunciation 2027 transferred, All Souls on a Sunday in 1962, Holy Family dates, Epiphany and Baptism in the US).
  Done 2026-11-02: the 1962 calendar (port of Divinum Officium's 1960 rules; every date has its Propers) and the modern US calendar (`calendar_of.py`, saints in `content/calendar/of_us.yaml`, with optional memorials and the cycles), both stored for 2000–2100.
- [ ] **2.2 Golden files 2025–2030** for both forms, checked against the published USCCB Ordo and a 1962 Ordo. (R6.1)
  Done when: every date in six years matches, with any deliberate differences listed.
  *Needs you:* a 1962 Ordo for one year if you can get one (e.g. Romanitas Press), to spot-check against.
  Progress 2026-11-02: 1962 fixed feasts done. The Missal's Calendarium (from Jason's screenshots) is in `content/tests/golden/calendarium_1962.yaml`; `test_calendarium.py` checks all 275 dates in every year 2000–2100. It found four errors in Divinum Officium's data, now corrected in `content/calendar/tlm_1962.yaml`. The 19 current US feasts (Jason's choice) are checked too: each is III class and the Missal's saint it displaces is commemorated. Modern US: every date from Nov 30, 2025 to Dec 31, 2028 is checked against the USCCB's Liturgical Calendar PDFs (uploaded by Jason; golden file made by `content/tools/usccb_golden.py`, test `test_usccb.py`): rank, color, title, optional memorials, holy days and both cycles. Still open: 2029–2030 when the USCCB publishes them, and a day-by-day 1962 Ordo.
- [x] **2.3 Holy days and US specifics**: obligation flags and the Saturday/Monday abrogation. (R1.1)
  Done when: tests cover Jan 1, Aug 15, Nov 1 falling on Saturday and Monday.
  Done 2026-11-02: `content/missal_content/holydays.py` flags every date in both forms (`holy_day`: obligation or lifted), including the Immaculate Conception on a Sunday (modern Mass: moved to Monday, no obligation).

## M3. Mass screen (first beta)

Goal: follow today's Mass on the phone. **First build for your father.**

Note (2026-11-02): a rough first test build came first, at Jason's request, so he can try the app before the polish: the Today screen shows today's celebration from the pack, and Begin Mass opens a plain scrolling modern Mass (`domain/todays_mass.dart`: the Dec 8 Ordinary with today's readings; the day's prayers and antiphons are notes until the Missal Propers are in a pack). 3.1 to 3.8 replace it step by step.

- [x] **3.1 Mass assembler** (`domain/assembler`): date, form, kind to a flat list of items, with section, position and posture on each. (R3.1, R5.3, design §5)
  Done when: tests confirm Dec 8 output equals the mock-up for the modern Mass and the Low Mass.
  Done 2026-11-03: `app/lib/domain/assembler.dart`. `Assembler.mass(date, form:)` builds any date's Mass from the two packs, and `flatten()` gives each row its section, diagram position and posture, expanding choices to the remembered pick. The Order of Mass now has its own line IDs (`of.ord.*`, like `tlm.ord.*`); Dec 8's own texts keep IDs under the celebration and never reach another day (the sample intentions and the Gloria's "like today" rubric did before).
- [x] **3.2 Text list with inline marks**: speaker letter and voice icon lead each line inline; bold for your words; italic English; silent color; rubrics; ✠; Consecration in capitals; bell lines with one or three bells and a short label. (R3.5–R3.9)
  Done when: a screenshot test of the Dec 8 Low Mass matches the approved mock-up look.
  Done 2026-11-02 during the mock-up catch-up (PRs #15–#24, #31): speaker letters, voice icons (a double icon for parts said or sung), bells, rubrics, the Consecration in capitals.
- [x] **3.3 Latin display modes**: Latin only, English only, side by side, over and under; modern Mass always English. (R2.4)
  Done when: all four modes render a full Mass without overlap at 15 pt and 31 pt.
- [x] **3.4 Reading line and current line**: fixed line at 28%, binary search over row offsets, highlight, top and bottom padding; works with the line hidden. (R4.1–R4.3)
  Done when: scrolling through a full Mass keeps the highlight under the line, on a mid-range phone, without dropped frames.
- [x] **3.5 Rail**: part chips that follow the current part and jump on tap. (R4.4–R4.6)
  Done when: tapping any chip puts that part's first line on the reading line.
- [x] **3.6 Text size** A−/A+ in 2 pt steps, keeping the current line in place. (R3.10)
  Done when: the same line stays on the reading line after each step.
- [x] **3.6a Inline choices**: `Choice` item in content and assembler; chip row where the variation begins; pick remembered per group; current line kept in place. Covers Penitential Act forms, Eucharistic Prayers, memorial acclamations, long and short readings, optional texts. (R3.13)
  Done when: switching Penitential Act A, B, C and a long or short Gospel swaps the text in place, the reading line stays on the same line, and the pick is still set at the next Mass.
  Done 2026-11-02/03: readings (PR #22), Penitential Act (PR #30), and the full Order of Mass (1.6b): greetings, Creeds, the four Eucharistic Prayers (one pick covers the Consecration and the prayers after the acclamation), the three acclamations, the four dismissals.
- [x] **3.7 Keep the screen on** while the Mass is open. (R10.5)
  Done when: the screen stays on for 60 minutes with the setting on, and sleeps normally with it off.
- [x] **3.8 Minimal Today screen** with Begin Mass (form picker comes in M4). (R1.1, R1.3)
  Done when: Begin Mass opens today's modern Mass.
  Done 2026-11-02 (PR #14, then the full home screen in PR #16).
- [ ] **3.9 Beta 1 to your father** with a one-page "what to try" checklist and an in-app "Send feedback" email link.
  Done when: he has used it at one Mass and sent feedback.
  Progress 2026-11-03: Settings has Beta > Send feedback (email with the build, Mass and part filled in; copies the text when no email app). The "what to try" checklist is a shared doc: https://claude.ai/artifact/CzQoMJi1ZxuHpdfKtu4NSK. Left: your father uses it at Mass.

## M4. Today, Settings and both forms

- [ ] **4.1 Form picker**: Modern / Latin ▾ with Low, High, Solemn High. (R1.2)
  Done when: the choice is remembered and Begin Mass opens the right Mass.
  Progress 2026-11-03: Low, High and Solemn High are offered under Latin Mass and remembered; Begin Mass opens the kind picked.
- [ ] **4.2 High Mass overlay**: sung parts, choir responses, Asperges on principal Sunday Masses, posture changes. (R3.11)
  Done when: overlay tests pass and you've compared one High Mass against a hand missal.
  Progress 2026-11-03: overlay in content/rules/tlm_high.yaml (Ordinary) and styleProper in latin_mass.dart (the day's Propers); Asperges on Sundays, Vidi aquam in Eastertide. Tests pass. Left: your check against a hand missal.
- [ ] **4.3 Solemn High Mass overlay**: deacon and subdeacon parts (D, Sd). (R3.12)
  Done when: overlay tests pass and you've compared one Solemn High Mass against a hand missal.
  Progress 2026-11-03: overlay in content/rules/tlm_solemn.yaml on top of the High Mass: incensation of the altar and at the Offertory, the deacon's Munda cor and blessing, Gospel and Ite missa est by the deacon, Epistle by the subdeacon; the diagram draws D and Sd. Tests pass. Left: your check against a hand missal.
- [ ] **4.4 Today screen in full**: date, title, season, rank, color, cycles, holy day, chosen date with Back to today. (R1.1, R1.4)
  Done when: it matches the mock-up on ten sample dates across the year.
  Progress 2026-11-02: date, title, season, rank, color, chosen date with Back to today are built. Still to do: the cycles and the holy day line.
  Progress 2026-11-03: the cycle ("Year B" on Sundays and feasts, "Year II" on weekdays, modern Mass) and the holy day line (obligation, or lifted this year) are on Today and the Calendar's day sheet. Left: your check against the mock-up on ten dates.
- [ ] **4.5 Settings screen**: text size with sample, diagram setting, Latin display, reading line, keep screen on, links. Saved between sessions. (R2.1–R2.6)
  Done when: every setting survives closing and reopening the app.

## M5. Diagram and your posture

- [ ] **5.1 Sanctuary painter** for both forms and all kinds, from the position tables, with the missal position. (R5.1)
  Done when: every position in the tables renders correctly in light and dark themes.
  Progress 2026-11-02: Low Mass and modern Mass layouts (PRs #17, #35). Still to do: High and Solemn High (with 4.2, 4.3).
- [x] **5.2 Posture figure**: stand, sit, kneel, walk, attached left of the diagram. (R5.2)
  Done when: the figure changes at the right lines through a full Mass, including walking at Communion.
- [x] **5.3 Floating diagram**: solid or see-through, draggable, minimize to a corner icon and restore; position and state remembered. (R5.4, R5.5)
  Done when: it follows the current line and never covers the reading line's highlighted text when placed by default.
  Done 2026-11-02 (PRs #17, #34): solid or see-through, dragged under the finger, minimized to a corner button.
- [x] **5.4 In-text diagrams**: inserted only where position or posture changes; captions scale with text size. (R5.6, R5.8)
  Done when: a full Mass shows no two consecutive identical diagrams.
  Done 2026-11-03: Settings > Diagram > In text puts a small diagram (posture, sanctuary, caption sized from the text size) before each line or bell where the position or posture changes, with no box or corner icon; diagramPoints is tested on both forms and Solemn High Mass.
- [ ] **5.5 Screen reader labels** for diagram, posture figure, voice and bell icons. (R10.4)
  Done when: TalkBack reads "Priest, said silently" and the diagram caption.
  Progress 2026-11-03: each line reads its speaker and voice first ("Priest, said silently."), bells read "Bell rings three times", both diagrams read the posture and caption. Left: try it with TalkBack on the phone.

## M6. Calendar screens

- [x] **6.1 Month view** with season tints, feast dots, and a key showing only the colors in that month, previous year through next year. (R6.2, R6.3)
  Progress 2026-11-02: month view with season tints and feast dots (PR #17). Still to do: the key of colors shown in the month.
  Done 2026-11-03: the key under the month lists only that month's seasons and feast colors (tested on December 2026); every day from 2025 to 2027 opens a Mass in both forms (assembler_test).
- [x] **6.2 Day sheet** with celebration, rank, color and Open this Mass. (R6.4, R6.6)
- [x] **6.3 Timeline view** grouped by season, starting at today. (R6.5)
  Done when (6.1–6.3): every day from Jan 2025 to Dec 2027 opens a Mass in both forms.

## M7. Library

- [x] **7.1 Library hub** with shelves; later shelves shown as coming later. (R7.1, R7.2)
- [x] **7.2 Parts of the Mass**: one entry per part with image placeholder, names, what it is, what you do, and the two forms compared. (R7.3)
  *Needs you:* review the entry texts, and decide the image source (free library, our SVGs, or your generated PNGs).
- [x] **7.3 Prayers**: list, detail in the chosen Latin display mode. (R7.4, R7.5)
- [x] **7.4 Search** by English or Latin name across shelves. (R7.6)
  Done when (7.1–7.4): every v1 prayer and part opens, and searching "Salve" or "Kyrie" finds them.
  Done 2026-11-02 (PR #17): Library hub, Parts of the Mass, Prayers and search.

## M8. Auto-silence (Android)

- [ ] **8.1 Silence service** (Kotlin) behind a Dart interface: snapshot the sound settings to a file, mute everything (Do Not Disturb, ringer, every volume including alarms), restore the snapshot; permission check and request. (R8.3, R8.4, R8.12)
- [ ] **8.2 Scheduler screen**: times with weekday chips, start and end; add, remove, and "Remove all times" (asks first). (R8.2, R8.10)
- [ ] **8.3 Scheduled silence**: exact alarms for each start and end, re-armed after restart, time change and app update; a notification with the app's icon at each start and end; never silent past an end time. (R8.5, R8.6, R8.11, R8.13)
- [ ] **8.4 Modes Off / On / Scheduled** in Settings, kept on the phone; changing the mode never clears the times. (R8.1, R8.5, R8.10)
- [ ] **8.5 Mass screen sound button**, always shown left of A−, three icons (sound on, silenced, silenced by the schedule); toggles On and Off and overrides the schedule; "Turn on sound" / "Cancel" before turning the sound on. (R8.7–R8.9)
- [ ] **8.6 Permission paths**: Do Not Disturb access and notifications explained, with links to the phone's settings. (R8.11, R8.12)
  Done when (8.1–8.6): tested on a real phone through a restart, a time change, a denied permission, and a scheduled time that starts and ends with its notifications; the phone always ends with the sound settings it had before.
  Change (2026-11-03): auto-silence redesigned with Jason (three lasting modes, the sound button as a toggle and panic button, snapshot of the sound settings, notifications). The first build (modes Off / schedule / while the Mass is open / manual) is reworked to match.
  Progress (2026-11-03): 8.1–8.6 rebuilt to the new design and tested against a pretend phone (test/silence_test.dart); boxes stay open until the real-phone test above is done.

- [ ] **8.7 Mute Phone check** (R8.15–R8.21, design §8.4).
  - 8.7.1 `domain/mute_check.dart`: `decideMute` for every row of R8.19, plus forced off and unmute-only-what-we-muted. **Done when** a test covers each row.
  - 8.7.2 Silence.kt: no permission at an alarm forces Off and posts "Mute forced off"; restore only from our own snapshot. **Done when** the pretend-phone tests pass.
  - 8.7.3 Missal card: the message (two lines at most), its tone colors (new `warning` and `caution` tokens), the button (schedule icon, or the word buttons "Turn on" and "Allow"), the pop-up; rename to Mute Phone in Settings and the scheduler, with the mode shown at the scheduler's top. **Done when** widget tests show each message and button, and Jason checks it on his phone, including taking permission away.
  Progress (2026-12-04): 8.7.1–8.7.3 built and tested (test/mute_check_test.dart, test/mute_phone_test.dart); open until Jason's phone check.

## M9. Polish and release readiness

- [x] **9.1 About screen**: app and pack versions, sources and licenses. (R9.4, R11.1)
- [ ] **9.2 Accessibility pass**: touch targets, contrast, TalkBack across all screens. (R10.1–R10.4)
  Progress (2026-11-03): test/accessibility_test.dart runs Flutter's tap-target, label and contrast checks on Today, Mass, Settings, Calendar and Library, both forms, light and dark; all pass. A TalkBack walk-through on a real phone is left for before release, ideally by someone who uses TalkBack every day (Jason, 2026-11-03).
- [x] **9.3 Offline test**: airplane mode through every screen. (R9.1)
- [x] **9.4 Performance pass**: start-up under 2 seconds, Mass opens under 1 second on a mid-range phone.
  Done 2026-11-03 on Jason's phone (build 108): 9.3 every screen worked in airplane mode; 9.4 everything starts very quickly.
- [ ] **9.5 Beta 2** to family testers with the full feature set.
- [ ] **9.6 Release prerequisites** from the backlog: licenses (ICEL, USCCB), image licenses, text verification against the printed Missal, bell and posture customs confirmed with a priest or MC.
  *Needs you:* the license requests and the priest or MC review.

- [ ] **9.7 Splash with the tagline and maker's line** (R16, design §6.1; mock-up approved by Jason 2026-11-07/08: one-row maker's line).
  - 9.7.1 Add the final sun mark (dark backgrounds, embedded metadata removed) as `assets/splash/quinidore-mark.svg`.
  - 9.7.2 Tagline under MISSAL; maker's line (FROM, mark, QUINIDORE LABS) in one row that fades in 0.8–1.6 s, in `lib/ui/splash/maker_line.dart`; version smaller.
  - 9.7.3 One screen reader label (R16.7); animations off shows everything at once (R16.6).
  - 9.7.4 Tests: tagline and maker's line shown, maker's line hidden at the start and shown after 1.6 s, shown at once with animations off, the label. App icon and Android start-up screen unchanged (R16.8, R16.9).

- [x] **9.8 Main menu** (R21, design §6.2; mock-up 3 approved by Jason 2026-11-22). Tasks approved by Jason 2026-11-22.
  - 9.8.1 (Not needed: the file stays at 494 lines.) If adding a back arrow would take `today_screen.dart` past 500 lines, first move its date formatting into `features/today/date_format.dart` in its own refactor pull request, with no change in behaviour (covenant rules 1 and 8). **Done when** the tests pass unchanged.
  - 9.8.2 `features/menu/main_menu_screen.dart`: chalice, MISSAL, today's date and title for the chosen form, the five buttons (Missal, Training, Library, Settings, About) and Exit; theme colors and text size from the tokens; packs opened once and shared. (R21.2, R21.10) **Done when** the menu shows all of these in order, in light and dark.
  - 9.8.3 Buttons open their screens: Missal the Today screen, Library the Library unchanged, Settings, About; Exit closes the app. (R21.3, R21.6, R21.7) **Done when** a test taps each and finds its screen.
  - 9.8.4 `features/menu/training_screen.dart`: four rows, "Hear the Mass spoken", "Responses", "Latin primer" and "Quizzes", each "Coming soon", greyed and not tappable. (R21.4, R21.5) **Done when** a test finds the four rows and tapping them opens nothing.
  - 9.8.5 `app.dart` opens on the main menu after the splash; the Today screen gets a back arrow at the top left when there is a screen below it. (R21.1, R21.8, R21.9) **Done when** tests show Back from the Mass screen goes to Today, then to the menu.
  - 9.8.6 Existing tests that started on the Today screen start there directly or tap Missal first; accessibility checks (tap targets, labels, contrast) run on the menu and Training screens; `features/menu/README.md` written. **Done when** the formatter, analyzer, all tests and the covenant check pass.
- [x] **9.9 Tappable silence status** (R8.14, design §6.3).
  - 9.9.1 Tapping `SilenceStatusLine` on the Today screen opens `ScheduleScreen`; at least 44 pt tall; TalkBack hint "Double-tap to open the silence schedule"; look unchanged; on the Mass screen it stays a plain label. **Done when** tests show the Today screen's status opens the scheduler and Back returns, and the Mass screen's status opens nothing.
- [x] **9.11 Settings gear on every screen** (R21.11, design §6.2; requested by Jason 2026-11-27, first built on the Beelink).
  - 9.11.1 `SettingsIconButton` shared widget; used on the menu, Training, Library, its Prayers and Parts pages, Calendar and Today. **Done when** tests tap the gear on the menu, Training, Library and Calendar and find Settings.
- [ ] **9.10 Try it on the phone**: install the build from the latest-build release and walk the menu, Back, Exit and the status tap. *Needs you.*
## M10. Theme materials and ornaments (R22)

Goal: the five themes look like the approved mock-ups on every screen. Comes before the voice work (Jason, 2026-11-27). One pull request.

- [x] **10.1 Season motif rule** `domain/season_motif.dart` and its README note. (R22.5) **Done when** unit tests give the right motif for an Advent weekday, Christmas, Lent, Laetare, Easter, Pentecost, a martyr, a Requiem and an Ordinary Time Sunday, in both forms.
- [x] **10.2 Materials** `ui/theme/materials.dart`: the five materials and the liturgical palette; tokens and `seasonal()` pass them on. (R22.1, R22.3, R22.6) **Done when** the extended contrast test passes for every theme and day color.
- [x] **10.3 Assets**: texture tiles from `tools/make_textures.py`, Jason's watermark pieces and season SVGs under `app/assets/themes/`, sources recorded. (R22.8, R22.12, R11.1) **Done when** the assets load offline and total under 400 KB.
- [x] **10.4 Background layer** `ThemedBackground` with texture, watermark and corners. (R22.4, R22.8, R22.9, R22.11) **Done when** widget tests show corners and watermark on the Today screen, none on the Mass screen, and none read by TalkBack.
- [x] **10.5 Surfaces** `RaisedSurface`, `ThemedSwitch`, `ThemedChip`, `ThemeMark`. (R22.2, R22.3, R22.7) **Done when** widget tests find the double border, the day's color on a selected segment in Season and Vespers, and each theme's mark.
- [x] **10.6 Use them on every screen**: the menu, Today (feast card, switches, Begin Mass, the gold cross), Training, Library, Calendar, Settings, About and the scheduler; the Mass screen gets the background only. (R22.2, R22.11) **Done when** every screen shows its theme's surfaces, existing tests pass, and screenshots of each theme on Linux match the mock-ups.
- [x] **10.7 Docs**: `ui/widgets/surface/README.md`, design §9.1 kept true. **Done when** the formatter, analyzer, all tests and the covenant check pass.
- [x] **10.9 Jason's changes after the first look** (2026-11-27): the Calendar header lets the corners show; Season's top branches frame the feast card and the calendar; foot pictures for Linen, Season and Vespers; Season's top branches drape over the feast card; Season's Begin Mass pictures; the Calendar's weekday letters on their own band and the start screen's dividers in the month and timeline views. (R22.4, R22.8, R22.12) **Done when** widget tests find each foot picture and the branch position.
- [x] **10.10 Timeline switches** (R6.8): key days or every day, English, both or Latin titles, remembered. **Done when** a widget test shows a weekday appearing with Every day, English and Latin side by side with Both, Latin titles with Latin, a row still opening its Mass card, and the choices kept in Settings.
- [ ] **10.8 Try it on the phone**: each theme, and Season on a few days of different colors. *Needs you.*

## M11. Speaker mode, Phase A (R18, R20; design §7.4)

Approved by Jason 2026-11-29. One pull request per task, in this order; each passes the formatter, analyzer, all tests and the covenant check before Jason merges it.

- [x] **11.1 Respelling** for Catalan, Spanish and Romanian: `content/rules/latin_respelling.yaml` and `domain/latin_respelling.dart`, each respelled word linked to its Latin word. (R18.12) **Done when** tests give the expected spelling of the ten sample lines in each language.
- [ ] **11.2 Speech plan**: `domain/speech_plan.dart` turns a Mass into sentences with speaker and word places; skips rubrics, silent prayers when off; marks the people's lines as wait when off. (R18.5, R18.7, R18.8, R18.17) **Done when** tests on a Low Mass, a High Mass and a modern Mass pass.
- [ ] **11.3 Phone speech**: `Speech.kt` and `platform/speech.dart`: list voices, measure male or female once, make a sentence into sound with word starts; a stand-in voice for Linux and tests. (R18.6, R18.18, R20.1–R20.3) **Done when** tests pass with the stand-in, and on the phone a debug button in Settings speaks line 1 in each of the five languages with its word starts. *Needs you:* that phone check.
- [ ] **11.4 Voice shaper**: `VoiceShaper.kt`, the lowering of R20.5 and word-length fitting. (R18.13, R18.15, R20.5) **Done when** on the phone the lowered Catalan, Romanian and Spanish men match the winning samples of 2026-11-29 by your ear. *Needs you:* the ear check.
- [ ] **11.5 Player and reverb**: `SpeechPlayer.kt` with the playing frame reported to Dart, All voices mixed, Android's built-in reverb. (R18.15, R18.16) **Done when** reverb from none to large hall and All voices work on the phone. *Needs you.*
- [ ] **11.6 Speaker controller**: `state/speaker.dart`: next sentence made while one plays, Play/Pause, Back (two quick taps), Forward, hold (0.6 s, then every 0.25 s), start from a tapped line, stop on leaving. (R18.11, R18.19, R18.22, R18.23) **Done when** tests with the stand-in voice and a fake clock pass.
- [ ] **11.7 Mass screen in Speaker mode**: bottom-row buttons, word highlight, scrolling locked while speaking and free while paused, Play scrolls back. (R18.3, R18.4, R18.21) **Done when** widget tests pass and a Low Mass plays through on the phone. *Needs you:* the phone run.
- [ ] **11.8 Start and voices page**: Training's "Hear the Mass spoken" opens the warning, then today's Mass speaking; `latin_voices_screen.dart` with Priest, Server, People, Play buttons, reverb, the two switches and the missing-voice note. (R18.1, R18.2, R18.7, R18.8, R18.14, R18.16) **Done when** tests pass and the README files and specs match.
- [ ] **11.9 Try it on the phone**: a Low Mass and a High Mass, each voice choice, reverb, Back, Forward, hold, tap a line. (R18.20, Phase A test) *Needs you.*

## M12. Prayers read aloud, first speech release (R7.7, R7.8, R20.5; design §7.5)

*Withdrawn 2026-12-13 (Jason): removed by M21.*

Approved by Jason 2026-11-29. It takes tasks 11.1, 11.3, 11.4 and the reverb part of 11.5 first, then adds:

Jason's go of 2026-12-05: the first release uses the phone's own pitch setting instead of the voice shaper, so 11.3 is reduced to `platform/speech.dart` (no word positions) and 11.4 and 11.5 wait until he has heard the men (design §7.5).

- [x] **12.1 Prayer reader**: `state/prayer_reader.dart`. (R7.7) **Done when** tests with the stand-in voice pass.
- [x] **12.2 Play buttons and voice choice**: `prayer_play_buttons.dart` on each Library prayer; `latin_prayer_voice.dart` in Settings. (R7.7, R7.8) **Done when** widget tests pass and the README files and specs match.
- [ ] ~~**12.3 Try it on the phone**: each of the six voices on a few prayers, in English and Latin.~~ Replaced by M20 (2026-12-05).

 ---
 
 ## Traceability
@@ -212,13 +234,14 @@ Note (2026-11-02): a rough first test build came first, at Jason's request, so h
 | R4 Reading line and rail | 1.3, 3.4, 3.5 |
 | R5 Diagram and posture | 1.5, 5.1–5.5 |
 | R6 Calendar | 2.1–2.3, 6.1–6.3 |
-| R7 Library | 1.7, 7.1–7.4, 12.1–12.3 |
| R7 Library | 1.7, 7.1–7.4, 12.1–12.3 |
 | R8 Auto-silence | 8.1–8.6, 9.9 |
 | R9 Offline content | 1.2, 1.4, 1.6, 1.8, 1.9, 9.1, 9.3 |
 | R10 Accessibility | 0.2, 3.7, 5.5, 9.2 |
 | R11 Licensing | 0.3, 1.6, 1.8, 9.1, 9.6 |
 | R16 Start-up splash | 9.7 |
 | R21 Main menu | 9.8, 9.10 |
| R18 Speaker mode, R20 Speech size | 11.1–11.9 |
 
 ## Things only you can do

---

## M13. Mass screen and Calendar fixes (Jason, 2026-12-04)

Goal: the nine changes from Jason's build 307 phone test. One pull request, after the Mute Phone build merges.

- [x] **13.1 Thickened highlight** (R3.18). **Done when** a test with the real fonts steps Next through a whole Mass with no block skipped (it fails on today's bold), and the current block's height equals its regular height.
- [x] **13.2 Bigger up and down buttons** (R3.19). **Done when** a test finds them the size and spacing of the lower-right buttons.
- [x] **13.3 Collapse silent prayers** (R2.7, R3.17). **Done when** tests show each silent run as one line with bells kept, Next stepping over it as one block, and the switch remembered.
- [x] **13.4 Key panel** (R3.20). **Done when** tests open the key, find the key button unmoved with a close icon, and close it with the button and with the drag bar.
- [x] **13.5 Remove the floating and in-the-text diagrams; diagram switch** (R2.5, R5.4 to R5.9). **Done when** the code, its settings keys and tests are gone, the switch hides and shows the title card's diagram, and an old saved mode reads as on.
- [x] **13.6 Date and kind row on the title card** (R3.2). **Done when** a test finds "Tuesday, Jan 19, 2027 · Modern Mass" in regular weight on one line.
- [x] **13.7 Calendar swipe and year grid** (R6.9). **Done when** tests swipe to the next month, use the arrows, and pick a year from the grid.
- [x] **13.8 Month and year above the day strip** (R1.5). **Done when** a test scrolls the strip across a month end and the label changes.
- [x] **13.11 Settings info pop-up and Diagram key** (R2.5, R2.8). **Done when** tests find the rows' words wrapping at the middle, the (i) button centered on the switch's line, and the key opening centered and closing with its X, in all five styles.
- [x] **13.12 Preparation of the Gifts** (R3.21). **Done when** the modern Mass's rail and the Library show the new name and the Latin Mass still says Offertory.
- [x] **13.13 Latin Gradual named for the season** (R3.22). **Done when** a test finds "Gradual and Tract" on a Lenten Sunday, "Alleluia" in Eastertide and "Gradual and Alleluia" after Pentecost.
- [x] **13.9 Docs**: the mass, calendar, today and settings READMEs kept true. **Done when** the formatter, analyzer, all tests and the covenant check pass.
- [ ] **13.10 Try it on the phone.** *Needs you.*

## Traceability

| Requirement | Tasks |
| --- | --- |
| R1 Today | 3.8, 4.1, 4.4, 2.3 |
| R2 Settings | 3.3, 4.5 |
| R3 Mass screen | 1.4–1.6, 3.1–3.3, 3.6, 3.6a, 4.2, 4.3 |
| R4 Reading line and rail | 1.3, 3.4, 3.5 |
| R5 Diagram and posture | 1.5, 5.1–5.5 |
| R6 Calendar | 2.1–2.3, 6.1–6.3 |
| R7 Library | 1.7, 7.1–7.4, 12.1–12.2, 20.4–20.6 |
| R8 Auto-silence (Mute Phone) | 8.1–8.7, 9.9 |
| R9 Offline content | 1.2, 1.4, 1.6, 1.8, 1.9, 9.1, 9.3 |
| R10 Accessibility | 0.2, 3.7, 5.5, 9.2 |
| R11 Licensing | 0.3, 1.6, 1.8, 9.1, 9.6 |
| R16 Start-up splash | 9.7 |
| R21 Main menu | 9.8, 9.10, 9.11 |
| R18 Speaker mode, R20 Speech size | 11.1–11.9, 20.1–20.3 |
| R22 Theme materials | 10.1–10.10 |

## Things only you can do

| When | What |
| --- | --- |
| M0 | Create the Google Play Console account ($25) and add your father as a tester. |
| M2 | Get one year of a 1962 Ordo for spot-checking, if possible. |
| M4 | Compare one High and one Solemn High Mass against a hand missal. |
| M7 | Review Parts of the Mass texts; choose the image source. |
| M9 | Request the ICEL and USCCB licenses; find a priest or MC to review bells and postures. |

## M14. Our own build number (Jason, 2026-12-05)

- [x] **14.1 Build number file** (R16.3). `BUILD_NUMBER` holds 1; `make packs` copies it into the app's assets; the splash, Settings and About read it there. **Done when** tests show About's two lines ("Build number: 1", then "Android version code: V" or "Local Linux version") and the splash's one line, for a phone build and a computer build.
- [x] **14.2 CI** (R16.3). The APK is named `missal-build-N.apk` from the file; Android's install number stays as it is and is never shown; a check fails any pull request that does not raise `BUILD_NUMBER` above main's. **Done when** the check fails on a branch without the bump and passes with it.
- [ ] **14.3 Try it on the phone**: About and the splash show Build number 1 and the version code; the Beelink shows Build number 1, Local Linux version. *Needs you.*

## M15. Speaker beads (Jason, 2026-12-05)

- [ ] **15.1 Beads in the text** (R3.6, R5.11). Each speaker letter in the Mass text becomes the diagram's bead with its letter, in the diagram's color; the ALL label stays. **Done when** a test shows each speaker's bead in the text takes the same color as in the diagram in all five styles, and the screen reader still says the speaker.
- [ ] **15.2 ALL over the posture figure** (R5.2). The shared ALL label sits above the figure, the posture's name below; the group is centered top to bottom. **Done when** a test shows the space above and below the group is equal.
- [ ] **15.3 Try it on the phone**: beads in the text match the diagram in your style. *Needs you.*

## M16. Reading announcements (Jason, 2026-12-05)

- [x] **16.1 Announcement table and pipeline** (R3.23). `content/lectionary/announcements.yaml` gives every book's wording; the pipeline puts the reader's line before each First and Second Reading. **Done when** tests show the line for each kind of book (prophets, Paul's letters, Acts, Hebrews, the Catholic letters, the daily pages' misspellings), none for the psalm or Gospel, and every First and Second Reading in the pack has one.
- [ ] **16.2 Try it on the phone**: a Sunday and a weekday Mass open both readings with "A reading from ...". *Needs you.*

## M17. English prayers on the phone's named voices (R7.10; design §7.5)

*Withdrawn 2026-12-13 (Jason): removed by M21.*

- [x] **17.1 Voices, pauses and respellings** (R7.10). `content/rules/english_speech.yaml` checked and copied as `english_speech.json`; the reader speaks the named voice, waits the set pauses, joins a lone Amen, respells "blessed"; Settings' "English prayer voice" with samples; a missing voice prompts. **Done when** tests show the voice name, pauses, Amen, respelling, the Settings pick and the prompt.
- [ ] **17.2 Hear it on the emulator or phone**: the Our Father and Hail Mary with the man and the woman; the pauses and bless-ed sound right, and the man and woman are what their names say. *Needs you.*

## M18. Modern Mass gaps (Jason, 2026-12-06)

- [x] **18.1 Content** (R3.24-R3.28). Optional marks and headings, hymn boxes, the priest's introduction, English or Latin chips, the Universal Prayer boxes, Hymn or Said aloud at the Gifts, the Communion and recessional hymns. **Done when** the Dec 8 golden and pack tests pass.
- [x] **18.2 Day rules and Solemn Blessings** (R3.25, R3.26). `content/rules/of_days.yaml`; the 20 blessings read from the Roman Missal. **Done when** tests show the alleluia dismissal in the Easter octave only, the kneel at Christmas, and only the Advent blessing in Advent.
- [x] **18.3 Screen** (R3.8, R3.24, R3.27, R3.29, R5.12). OPTIONAL and headings, hymn boxes (one stop when quiet), the four pill kinds, fixed role colors, the Music bead, the mini key removed. **Done when** widget tests show each, and Next stops once on a quiet hymn box.
- [ ] **18.4 Try it on the phone**: Sunday Mass in Advent: OPTIONAL lines, the Hymn pill at the Gifts, the Advent Solemn Blessing pill in violet. *Needs you.*

## M19. Sung or Said (Jason, 2026-12-07)

- [x] **19.1 One pick for the sung parts** (R3.30, R3.26). Sung or Said chips at the start of the modern Mass; said gives the cantor's lines to the reader and the diagram follows; Sundays and solemnities start on Sung. The Apostles' Creed stays offered at Christmas. **Done when** tests show the default by day, the reader's lines and positions when said, and both Creeds on Christmas.
- [x] **19.2 People and priest colors** (R3.6, R5.2, R5.12). The ℟ bead replaces the ALL label in the text, the diagram and the Key; priest muted crimson; the people's bead the same teal on dark styles; their words a darker teal. **Done when** tests show the bead, the fixed colors and dark equal to light for the priest and people.
- [ ] **19.3 Try it on the phone**: a Sunday starts on Sung with the cantor at the psalm; tap Said and the reader takes it, in the text and the diagram. *Needs you.*

## M20. The app's own voices for the prayers (R7.7–R7.9, R20; design §7.5)

*Withdrawn 2026-12-13 (Jason): removed by M21.*

Jason's go, 2026-12-05; built as Build 10 (2026-12-07). Estimates are hours of Claude's work and tokens.

- [x] **20.1 Voice files script** (R20.5, R20.6). `content/missal_content/voice_files.py` downloads, checks and trims the files; CI runs it and caches the downloads. **Done when** it rebuilds the eight voices from a clean folder and the trimmed Kokoro speaks exactly as the full one.
- [x] **20.2 Word lists** (R20.3). Latin list from our Church Latin rules; English stays on the phone's voices (R7.10). **Done when** every Latin word of every prayer is in the list with sounds the voices know.
- [x] **20.3 Engine, effects and player** (R20.1, R20.2, R20.4). `voice_engine.dart` (Dart plugin, own isolate), `voice_files.dart` (copied out of the APK on first use, option A), `voice_effects.dart`, `sound_player.dart`; the old Latin phone-voice and respelling code removed. **Done when** the Dart route matches the Beelink's Python route on the same files.
- [x] **20.4 Reader, controls, deck and voice list** (R7.7–R7.9). Two voices by ℟, the six round buttons, the shared level slider and voice list, Settings. **Done when** the widget and reader tests pass in all five styles.
- [x] **20.5 Response marks** (R7.9). Hail Mary and Glory Be split; same-split check. **Done when** the pack check passes.
- [ ] **20.6 Try it on the phone**: each voice reads a few prayers in Latin, one and two voices, English on the phone's voices, speed and reverb, the deck buttons, and how fast it starts. *Needs you.*
- [ ] **20.7 One copy of the voices** (R20.5), before the Play Store release (Jason, 2026-12-07: "roll to B when the time is right"). Read the voice files straight from the APK (sherpa-onnx's Android library) or ship them as a Google Play asset pack, so the phone no longer keeps a second copy. **Done when** the phone holds one copy and the voices sound as in Build 10.

## M21. Remove the voices and prayer read-aloud (Jason, 2026-12-13)

Jason's go, 2026-12-13: back out every voice feature to shrink the app (about 248 MB to about 51 MB).

- [x] **21.1 Remove** the prayer reading controls and deck, the Settings voice sections, the Latin engine and voice files, `flutter_tts`, `sherpa_onnx`, `audioplayers`, `path_provider`, the pipeline's voice, word-list and English speech steps, and CI's voice cache. **Done when** the build, analyzer, tests and covenant check pass and specs match. Build 11.
- [x] **21.2 Light audit** (Jason's option B): unused files, packages and pictures; a size report; a phone-only APK beside the emulator one. Build 12. Found: no unreachable Dart files, unused packages or pictures; removed the pipeline's onnx packages, SlideSwitch's track height (only the prayer controls set it) and the committed Python byte code. CI now publishes `missal-build-N.apk` (phones, arm64) and `missal-build-N-emulator.apk` (x86-64), each with the same version code.
- [x] **21.3 Try it on the phone**: prayers open and read as text; Settings has no voice sections; the APK is about 51 MB. *Needs you.*

## M22. Both panels work by their handle (Jason, 2026-12-18)

Jason's go, 2026-12-18: the title card and the key panel each collapse fully to just their own always-visible handle; both follow the finger while held and snap open or closed on release; a tap toggles; the key's eye/close button goes (R3.2, R3.20).

- [x] **22.1 One gesture for both panels** (R3.2, R3.20). The card hides its title, date row and diagram to just the handle under the top bar; the key opens from a handle on the bottom edge; `mass_panels.dart` holds both handles and their drag logic; the eye button and the panel's inner drag bar are removed. **Done when** tests show the whole card gone but the top bar kept, the key opened and closed by its handle with slide and tap, no legend button, and the lower-right row still matching the up/down buttons.
- [ ] **22.2 Try it on the emulator**: slide the title card up by its handle and back down, then tap it; pull the key open from the bottom handle and push it shut; each ends at just its handle and the Mass gets the room. *Needs you.*

## Rosary (R23)

Tasks and their state: [specs/rosary/tasks.md](rosary/tasks.md). Built in one pull request (Build 14): engine port, praying screen, read-aloud, sounds, Choose the Mysteries, closing prayers.

