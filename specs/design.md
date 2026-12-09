# Missal App: Design

Status: **approved** by Jason · 2026-11-01 (v1 is Android only; iPhone is v2)
Implements: [requirements.md](requirements.md) (approved) · Follows: [style-guide.md](style-guide.md)

This document says **how** v1 will be built. Each section names the requirements it serves. Decisions that need your call are marked **Decision** and gathered at the end.

---

## 1. Platform and framework

**Recommendation: Flutter (Dart), one codebase for Android and iPhone.**

| Need | Why Flutter fits |
| --- | --- |
| Android now, iPhone in v2 | One codebase builds both apps, so v2 adds the iPhone build and a few iOS-specific pieces, not a rewrite. |
| Exact control of text layout (reading line, inline speaker marks, interlinear Latin and English) | Flutter draws every pixel itself, so text looks and measures the same on both phones. |
| Sanctuary diagram and posture figures | Drawn with `CustomPainter`, the same vector approach as the mock-up. |
| Offline data | Mature SQLite support (`sqlite3` for the read-only content packs). |
| Restyling (one theme file) | `ThemeData` plus a theme extension holds every token in one file (§9). |

React Native would also work. Flutter is the better fit here because the Mass screen is mostly custom text and drawing, not standard form screens.

Platform-specific code is limited to three small services: silencing the phone, keeping the screen on, and scheduling. Each sits behind an interface (§8).

**Decision D1:** Flutter. Accepted by Jason 2026-11-01.

Known limits: phone features (silence, alarms, Focus) need small Kotlin and Swift pieces behind one interface; background scheduling runs in native code; listening mode (v2) relies on each phone's speech engine; Apple extras like widgets would need Swift; custom drawings need explicit screen-reader labels; Flutter adds about 5–8 MB to the app.

## 2. Architecture

Four layers. Each depends only on the layer below it.

```
UI           screens and widgets: Today, Settings, Scheduler, Mass, Calendar, Library
State        app state and settings (Riverpod providers)
Domain       calendar engine · Mass assembler · prayer and library lookup   ← pure Dart, fully unit-tested
Data/Platform content packs (SQLite) · settings store · silence, wake-lock and alarm services
```

- The **domain layer** has no Flutter imports. It runs in plain Dart tests and could later be reused by a listening mode or a web version.
- **State** uses Riverpod. Settings live in one `SettingsNotifier`, saved on every change (R2.6).

Folder layout:

```
app/        Flutter app (lib/ui, lib/state, lib/domain, lib/data, lib/platform)
content/    source texts and build scripts that produce content packs (Python)
specs/      this spec
```

## 3. Content model (R3, R7, R9, R11)

Texts are stored **by celebration, not by date** (R9.2). The calendar engine turns a date into a celebration ID, and the assembler builds the Mass from that ID.

### 3.1 Entities

| Entity | Key fields |
| --- | --- |
| `Celebration` | `id` (e.g. `tlm.sanct.12-08`, `of.temp.adv2.tue`), `form`, `title`, `rank`, `color`, `propersRef`, `readingsRef` |
| `Ordinary` | One per form and kind: an ordered list of `Section`s with **slots** where propers go (e.g. `{slot: introit}`) |
| `Propers` | Texts that fill the slots for one celebration: introit, collect, readings, gradual, and so on |
| `Readings` (modern Mass) | Keyed by lectionary number, Sunday cycle (A/B/C) and weekday cycle (I/II) |
| `Section` | `id`, `name`, `la`, `rite`, `posture`, `pos`, `items[]` |
| `Item` | One of `line`, `rubric`, `cite`, `bell`, `choice` |
| `Line` | `id` (stable, e.g. `tlm.ord.canon.034`), `who` (P, S, ℟, Ch, L, D, Sd), `voice` (aloud, silent, sung), `la`, `en`, `pos?`, `up?` (your posture), `consecration?` |
| `Bell` | `id`, `label` (short), `rings` (1 or 3) |
| `Choice` | `id`, `group` (e.g. `penitential-act`, `eucharistic-prayer`, `gospel-form`), `label`, `options[]` of (`key`, `label`, `items[]`), `default` (R3.13) |
| `Prayer` | `id`, `group`, `en`, `la`, `lines[]` of (`who`, `la`, `en`), `note` |
| `LibraryEntry` | Parts of the Mass: `id`, `group`, `en`, `la`, `image`, `what`, `you`, `of`, `tlm` |
| `Source` | `text`, `license`, `pack` for every item (R11.1) |

Stable line IDs (R4.7) let a later listening mode or training mode point to an exact line.

**Where the icons come from.** Icons are not stored as separate entities; each is drawn from a field the content already carries:

| On screen | Comes from |
| --- | --- |
| Speaker bead (P, S, ℟, Ch, L, D, Sd, M) | `Line.who` |
| Voice icon: aloud, silent, sung | `Line.voice` |
| Bell icon, one or three bells | `Bell.rings` |
| Posture tag on each part | `Section.posture` |
| Your-posture figure (stand, sit, kneel, walk) | `Line.up`, else `Section.posture` |
| Diagram positions | `Line.pos`, else `Section.pos`, looked up in the position table for the form and kind |
| ✠ cross, words of Consecration | Markers in the text, and `Line.consecration` |

`Bell` is its own item only because a bell is a moment in the Mass with no words of its own, so it needs its own row and ID.

`Choice` holds alternatives the parish chooses between. Each option is an ordinary list of items, so every option gets the same rendering, line IDs, postures and diagram positions as the rest of the Mass. Choices can sit in the Ordinary (Penitential Act A, B or C; Eucharistic Prayers I to IV; memorial acclamations) or in the Propers and readings (long or short Gospel; optional readings).

### 3.2 Latin Mass kinds

The 1962 Ordinary is stored once. Each kind (Low, High, Solemn High) adds an **overlay** that changes items by line ID:

- change `voice` (for example, aloud to sung),
- change `who` (for example, P to D for the Gospel at Solemn High Mass),
- add or remove items (for example, the Asperges before the principal Sunday Mass, R3.11, or the Prayers after Low Mass),
- change `posture` and `pos`, and add the deacon and subdeacon diagram positions (R3.12, R5.1).

The mock-up made High and Solemn High by rule from the Low Mass. The real app uses authored overlays, checked against a hand missal (backlog: release prerequisite).

### 3.3 Content packs (R9, R11)

A content pack is one SQLite file plus a manifest:

```json
{ "id": "of-lectionary-us", "version": "2026.11.0", "form": "OF",
  "license": "USCCB, permission required before release", "sources": ["…"], "sha256": "…" }
```

| Pack | Contents | License status |
| --- | --- | --- |
| `core` | Calendar tables, 1962 Ordinary and Propers, Latin of both forms, Douay-Rheims, prayers | Public domain |
| `of-ordinary-en` | Current English Order of Mass and Propers | ICEL: license before release |
| `of-lectionary-us` | US Lectionary readings | USCCB: license before release |
| `library` | Parts of the Mass entries and images | Ours, plus image licenses |

Licensed text never lives in app code (R11.2). During development and the family beta we use the licensed modern texts exactly as a parish would, but always inside their own packs (`of-ordinary-en`, `of-lectionary-us`), never hard-coded in screens or tests. That keeps public release a packaging step: before the app is available commercially, the licenses are granted (R11.3) or those packs are left out and the modern Mass shows public-domain stand-ins.

Size: about 8 to 10 MB of text uncompressed, 2 to 3 MB compressed, so well under the 30 MB limit (R9.5). All packs ship inside the app (R9.1, R9.3). The manifest format already allows a later update service (R9.6, v2).

### 3.4 Content pipeline

The Python scripts from the mock-up (`tlm.py`, `of_build.py`, `voice.py`) move to `content/` and grow into a pipeline:

1. **Import** sources: Divinum Officium (1962), the licensed modern texts once obtained, prayers.
2. **Normalize** into the model above, giving each line a stable ID.
3. **Tag** voice, speaker, posture, position and bells (rules plus hand corrections in YAML).
4. **Validate**: every Latin line has its English partner; no orphan slots; every item has a source.
5. **Build** the SQLite packs and manifests.

The modern Mass's reading announcements (R3.23) come from `content/lectionary/announcements.yaml`, one line per book. When the US Lectionary texts go into the of-ordinary-en pack, the pipeline adds the reader's line "A reading from ..." right after each First and Second Reading's citation, so the app shows and speaks it like any other line. The Gospel's announcement is still made by the app (`todays_mass.dart`).

## 4. Calendar engine (R1, R6)

Decided 2026-11-02 (Jason): the calendar rules are written once, in Python, in the content pipeline. The pipeline works out every date from 2000 through 2100 for each form and stores the result in the `core` pack (`calendar` and `calendar_title` tables, about 5 MB for both forms). The app only looks dates up, with `ContentPack.day(date, form:)`.

- **1962:** `content/missal_content/calendar1962/` ports Divinum Officium's occurrence rules for the 1960 rubrics. That covers the temporal cycle from Easter and Advent, the sanctoral calendar, DO's transfer tables by Easter date, the 1960 precedence rules, Our Lady on Saturday, the September Ember days and commemorations. On top of the 1960 calendar sit the 19 feasts of DO's United States calendar (`Tabulae/Kalendaria/NC.txt`, "Rubrics 1960 - 2020 USA"; Jason's choice, 2026-11-02), e.g. St Frances Cabrini on Nov 13 with St Didacus commemorated. A US feast has its own ID (`tlm.sanct.11-13n`), so the Missal's saint keeps its texts. A day stores one commemoration. Every date's Mass has its Propers in the pack; the build fails otherwise.
- **Modern Mass (US):** `content/missal_content/calendar_of.py`, our own rules from the Universal Norms on the Liturgical Year (the Table of Liturgical Days) and the USCCB's particular norms: Epiphany on the Sunday from Jan 2 to 8, the Baptism on the Monday when Epiphany is Jan 7 or 8, Ascension and Corpus Christi on Sundays. The saints are in `content/calendar/of_us.yaml`. Solemnities that lose their day are transferred (with the fixed rules for St Joseph, the Annunciation and St John the Baptist); memorials on privileged weekdays, and two obligatory memorials on one day, become optional. A weekday's optional memorials are stored as `options` for the priest's choice. The current calendar is used for every year; only last year to next year is checked (task 2.2).
- **Modern Mass readings (stand-ins, task 1.6a):** `content/missal_content/lectionary.py`. Which readings are read comes from `content/lectionary/of_us.yaml`: US Lectionary citations by celebration and cycle, generated from the USCCB's yearly calendars. The texts are Douay-Rheims and the Vulgate, mapped from NAB to Vulgate verse numbers where they differ. Each date's `readings_id` names whose readings are read: the weekday's on a memorial, the celebration's own on a solemnity or feast. The app picks the variant matching the day's cycles (`ContentPack.readings`). The Responsorial Psalm is read the same way (Hebrew to Vulgate psalm numbers). The licensed Lectionary (1.6b) replaces the texts and adds the psalm refrains.
- **Output** for any date: celebration ID, Latin and English title, rank, color, season and commemoration (1962), or optional memorials and the Lectionary cycles A/B/C and I/II (modern Mass), and the US holy-day flag (`holy_day`: obligation, or lifted when Jan 1, Aug 15 or Nov 1 is a Saturday or Monday; `holydays.py`, the same for both forms).

The data covers far more than the "previous year through next year" the app shows (R6.2), so that range stays a UI limit.

**Testing:** unit tests for the tricky cases (transfers, All Souls on a Sunday, Holy Family and Holy Name, Ember days). Golden files for 2025 through 2030, checked against the published USCCB Ordo and a 1962 Ordo, are task 2.2.

## 5. Mass assembler (R3, R4, R5)

Input: date, form, kind. Output: a flat list of render items.

1. Calendar engine → celebration.
2. Load the Ordinary for the form, apply the kind overlay.
3. Fill each slot from the celebration's Propers and readings, choosing the right cycle.
4. Expand each `Choice` using the user's remembered pick for its `group`, else its `default`, and keep a choice-control row where it begins.
5. Flatten into a list where each line and bell carries its section index, diagram position and your posture (inherited from the section unless the line overrides it, R5.3).

The assembler is pure and fast (well under 50 ms), so the app can rebuild the Mass when settings change.

## 6. Screens (R1, R2, R3, R6, R7, R8)

Navigation is a simple stack that starts at the main menu (§6.2): Menu → (Today · Training · Library · Settings · About), and Today → Settings → (Scheduler · Calendar · Library). The Mass screen opens from Today or from a calendar day. It has no links into other screens (R3.4).

| Screen | Notes |
| --- | --- |
| **Today** | Date, title, season, rank, color, cycles; Modern / Latin ▾ picker with Low, High, Solemn High (R1.2); Settings; Begin Mass. |
| **Settings** | Text size with sample; diagram (4 options); Latin display (4); reading line; keep screen on; auto-silence (Off, On, Scheduled) with Scheduler link; Library links (R2). |
| **Scheduler** | List of rules: weekday chips, start and end time, remove; Add a time (R8.2). |
| **Mass** | Title bar, rail, text area, diagram or corner icon (§7). |
| **Calendar** | Month grid with season tint, feast dots, and a key showing only the colors in view; timeline grouped by season; day sheet with Open this Mass (R6). |
| **Library** | Shelves; Parts of the Mass; Prayers with search (R7). |

### 6.1 Start-up splash (R16)

The splash lives in `lib/ui/splash/` and keeps what PR #52 built: the navy gradient, the chalice image, the turning beams and the tap to skip. All sizes are in points of a 540-wide design, scaled to the phone, as today.

| From the top | What | Look |
| --- | --- | --- |
| 29% | Chalice under the beams | Unchanged |
| 58% | MISSAL | Unchanged (EB Garamond, wide spacing, cream) |
| just under MISSAL | "Two Forms. One Mass. One App." | EB Garamond italic, 26 pt, cream at 85% |
| about 90 pt above the foot | Maker's line, one centered row: FROM, the sun mark, QUINIDORE LABS (Jason, 2026-11-07) | FROM in Source Sans 3, 18 pt, wide spacing, cream at 75%; the final "for dark backgrounds" mark, 60 pt square, gold; QUINIDORE LABS in EB Garamond capitals, 25 pt, wide spacing, cream |
| 28 pt above the foot | Version X (build N) | Source Sans 3, 12 pt (was 14), cream at 60% |

- **Timing (R16.4, R16.5).** The chalice, MISSAL and the tagline show from the start, and the beams grow in from 0.1 s to 1.1 s, as today. The maker's line (FROM, mark, name) fades in from 0.8 s to 1.6 s. The splash still holds 2.8 s, then fades out in 0.5 s, so about 3 s in all.
- **No animations (R16.6).** Everything shows at once and the beams stand still.
- **Screen reader (R16.7).** One label for the whole splash: "Missal. Two Forms. One Mass. One App. From Quinidore Labs." The version is left out of it, so the reader doesn't spell out a build number every launch.
- **Our build number (R16.3).** `BUILD_NUMBER` at the repository's root holds it; `make packs` copies it into `app/assets/packs/build.json`, so the APK and a computer's `flutter run` read the same number (`platform/app_version.dart`). On Android the app adds the version code from the package; elsewhere it says "Local Linux version". CI names the APK with it and fails a pull request that does not raise it.
- **The mark.** `assets/splash/quinidore-mark.svg` is a copy of the final mark (`quinidore-mark-dark-bg.svg`) with its embedded file metadata removed, drawn with `flutter_svg`, which the app already uses. Its gold comes from the file itself; any new colors go in `SplashColors` in `tokens.dart`.
- **Files.** The maker's line is its own small widget, `maker_line.dart`, so `splash.dart` stays well under the size limits and its build function is split under 60 lines.
- **App icon and Android's own start-up screen (R16.8, R16.9).** No change: the launcher icon and the Android 12 splash keep the chalice on the splash navy.
- **Tests.** The splash shows the tagline and the maker's line; the maker's line is hidden at the start and fully shown after 1.6 s; with animations off it shows at once; the screen reader label is the R16.7 sentence. The existing tests (version, fade out, tap to skip) stay.

### 6.2 Main menu (R21)

Approved look: Jason's mock-up 3, the centered list (2026-11-22). Mock-ups: https://claude.ai/artifact/U92b8KLNWftnSxPu3xqLwb

| From the top | What | Look |
| --- | --- | --- |
| top | Chalice | `assets/splash/chalice.png`, 56 pt, centered |
| under it | MISSAL | Text font, 32 pt, semibold, wide spacing, ink |
| under it | Today's date, then the celebration title for the chosen form (two lines) | 15 pt, muted, centered; a title that is too long wraps, never cut |
| 28 pt below | Five buttons: Missal, Training, Library, Settings, About | Full width less 40 pt each side, 56 pt tall, 12 pt apart, 12 pt corners, 21 pt text. Missal is filled in the accent color (the main action); the other four are chrome with a hairline border |
| foot | Exit | 160 pt wide, 48 pt tall, rounded, hairline border, muted text |

- **Files.** A new feature folder `app/lib/features/menu/`: `main_menu_screen.dart` (the menu), `training_screen.dart` (R21.4) and `README.md`. Each stays well under 500 lines.
- **First screen (R21.1).** `app.dart` makes `MainMenuScreen` the home in place of `TodayScreen`. The menu opens the content packs once and hands the same opened packs to every screen it opens, so the Today screen does not open them again.
- **Date and title (R21.2).** Today's date uses `TodayScreen.formatDate`; the title comes from the same calendar call the Today screen makes, for the chosen form. Until the packs are open, the title line is blank; if they fail to open, the menu still shows and its buttons still work, as the Today screen does today.
- **Buttons (R21.3, R21.6).** Each pushes one screen: Missal pushes `TodayScreen`; Library pushes `LibraryScreen`, unchanged (Jason, 2026-11-22: same shelves and look, an icon then a title and description); Settings pushes `SettingsScreen` (with its Calendar and Library links, as from Today); About pushes `AboutScreen`. Buttons that need the packs wait for them, as the Today screen's Calendar and Library buttons do now.
- **Training (R21.4, R21.5).** A plain screen titled "Training" with four rows in the Library's look (icon, then title and description), each marked "Coming soon", greyed and not tappable: "Hear the Mass spoken" (speaker mode, R18), "Responses" (the priest's line spoken, you answer as Server or People), "Latin primer" (how Church Latin sounds) and "Quizzes" (what happens next, what you do now). The last three are in the backlog. Each row's action is filled in when that feature is built.
- **Exit (R21.7).** `SystemNavigator.pop()`, Flutter's standard way to close an Android app; it does the same as Back on the menu. On Linux it does nothing, so for Beelink testing the window is closed as usual.
- **Back (R21.8, R21.9).** Android's Back pops one screen, as now. The Today screen, which has no app bar, gets a back arrow at the left of its top row when there is a screen below it; the Mass screen already has one. No home shortcut.
- **Settings gear (R21.11).** One shared widget, `ui/widgets/settings_button.dart` (`SettingsIconButton`), in each screen's app bar actions; on the menu, which has no app bar, it sits at the top right, drawn after the list so the list does not take its taps. From Today it passes the Calendar and Library links, as the old Today gear did.
- **Theme and text size (R21.10).** Colors and fonts from `context.tokens` only; sizes scale with the text-size setting. Each button's text is its spoken label; the chalice is hidden from TalkBack.
- **Tests.** The app opens on the menu; the menu shows the date, the title and the five buttons in order and Exit; each button opens its screen and Back returns to the menu; Back from the Mass screen returns to Today, then to the menu; Training's item is shown as coming soon and does not open. Existing tests that start on the Today screen are pointed at the Today screen directly or tap Missal first.
- **Size note.** `today_screen.dart` is at 490 of its 500 lines. If the back arrow pushes it over, the date formatting moves out into `features/today/date_format.dart` in a separate refactor pull request first (covenant rule 8).

**Feasibility:** every part scores 5. The only care point is the Today screen's size limit, handled above.

### 6.3 Tappable silence status (R8.14)

- The status line is one shared widget, `SilenceStatusLine` in `app/lib/ui/widgets/silence_status.dart`. Only the Today screen shows it, on the day card under the chips (`opensSchedule`); the Mass screen shows none (Jason, 2026-11-28: nothing interrupts a Mass in progress).
- On the Today screen the status text (48 px tall) and a small square schedule button (`SquareIconButton`) beside it both push `ScheduleScreen`, the same scheduler screen Settings opens. Back pops it, returning to the Today screen.
- TalkBack reads the status as now, then, on the Today screen only, "Double-tap to open the silence schedule".
- The look does not change: no underline or arrow, so the header stays calm.
- **Tests.** Tapping the status or its button on the Today screen opens the scheduler and Back returns; the Mass screen has no status.

**Feasibility:** 5, a tap handler on one widget.

## 7. The Mass screen in detail (R3, R4, R5)

### 7.1 Text list

- One scrolling list of render items. The page itself never scrolls (R3.3).
- Each line starts with its speaker and voice icon inline, before the first word; no column is reserved, so text uses the full width (style guide §1). The speaker is the diagram's own bead (`speakerBeadSvg` in `sanctuary/drawing.dart`, without the facing arrow), so text and diagram share one drawing and one set of theme colors; the people's ℟ bead (an R with a stroke, drawn, since the fonts have no ℟) also sits over the diagram's posture figure (R3.6, R5.11).
- Latin display modes switch the text column between Latin, English, side by side, and over and under.
- Text size changes in 2 pt steps (R3.10). The current line's ID is remembered and scrolled back under the reading line after the change.
- **Choices (R3.13).** A `Choice` shows as a small row of labeled chips where the variation begins, for example "Penitential Act: A · B · C" or "Gospel: Long · Short". A chip row is used rather than a slider because it reads clearly with three or more options and needs one tap. Tapping a chip swaps that option's lines in place, keeps the current line on the reading line, and saves the pick per group. The chips change only the text in place, never open a screen (R3.4).
- **Marks and hymn boxes (R3.24, R3.27).** The content carries layout marks as items of their own (`t: mark`): `head:Entrance Antiphon` draws a small plain heading, `optional` puts "OPTIONAL;" before the next box's bead, and `music` ... `end` wrap a hymn box. The screen reads the marks once (`features/mass/mass_marks.dart`) and gives each row its box and optional flag, so the content says what is optional and the screen only draws it. A hymn box whose lines inside are all silent is one stop for Next and Previous.
- **Day rules (R3.25, R3.26).** An option's section name may end in `#rule` (offered only on the rule's days) or `#!rule` (on those days it replaces the everyday option of the same name, or, if none has it, every everyday option). The rules live in `content/rules/of_days.yaml` and travel in the of-ordinary-en pack; `domain/day_rules.dart` trims each choice for the day. The Solemn Blessings are read from the Roman Missal at build time, so their text stays in the licensed pack.
- **Sung or Said (R3.30).** `domain/sung_or_said.dart` adds one Choice with empty options at the start of the Entrance; `flatten` reads its pick and, when Said, gives the cantor's lines in the four parts to the reader, aloud, and moves the diagram from `ambo-psalm` to `ambo` (Sung puts the Alleluia at `ambo-psalm`). One pick, no copies of the texts.
- **Pills (R3.29).** One `OptionChip` with three optional touches: `color` (Music color for Hymn, the day's color for a seasonal option), `icon` (the note) and `ring` (Latin or Greek).
- **Role colors (R5.12).** `RoleColors` in `ui/theme/tokens.dart` holds one light and one dark value per speaker, outside every style; `speakerColor` uses them for beads, diagram figures and the voice icons.
- **Why one custom renderer.** Every Mass, across the three-year Sunday cycle, the two-year weekday cycle, both forms and all three Latin kinds, is the same structured data, so one renderer lays out any of them. There is no per-day layout or formatting work: the variety lives in the content, not in the screen code.

The Mass has about 300 to 600 rows, so the list can lay out everything once and keep each row's top offset. That is the mock-up's method, and it is fast enough on phones. If profiling shows otherwise, switch to a lazy list with measured heights.

### 7.2 Reading line and current line (R4)

- The reading line sits at 28% of the text area's height.
- On each scroll frame, a binary search over row offsets finds the row under the line. That row becomes the current line.
- The current line drives the rail highlight, the diagram, and (later) listening mode.
- With the reading line off (R4.2), the line and highlight are hidden, but the current line is still tracked for the diagram.
- Top and bottom padding let the first and last lines reach the line (R4.3).

### 7.3 Diagram and your posture (R5)

- The sanctuary diagram (`app/lib/ui/widgets/sanctuary/`) draws one fixed plan (Jason, 2026-11-05): the back wall, high altar with tabernacle and cross, sanctuary lamp and altar rail never move. The middle differs by form: three deep altar steps and altar cards for the Latin Mass; the forward altar, ambo and chair for the modern Mass; a credence table in both for the washing of hands. No zooming. Every person is a lettered circle with a white arrow inside for the way they face. Positions live in `positions.dart`; the Latin Mass Missal moves to the Gospel side from the Gospel to the Communion verse. The posture figure uses the people's color.
- `PostureFigure` draws stand, sit, kneel, and walk, attached to the left of the diagram, with the people's ℟ bead above it and the posture's name below, centered as one group (R5.2).
- **On / off** (Jason, 2026-12-04): the diagram lives only in the Mass screen's title card; the switch in Settings hides it (R2.5, R5.7). The floating, see-through and in-the-text modes, dragging and minimizing were removed with their code; a saved old mode reads as on.
- **Mass screen fixes (2026-12-04):** the current block is thickened with two 0.45 px side shadows in its own ink at regular weight, so layout is identical to the other blocks (R3.18; EB Garamond has a weight axis only, no grade axis). Silent runs collapse to one row when the rows are built (R3.17). The key is an in-screen panel under the lower-right buttons, not a modal sheet (R3.20). The Calendar month view is a `PageView`; the year grid is Flutter's `YearPicker` themed through `DatePickerThemeData` (R6.9). The day strip's label follows the middle day (R1.5).

### 7.4 Speaker mode, Phase A (R18, R20)

Speaker mode reads the Mass aloud with the phone's own voices and highlights each word (R18). Phase A speaks the Latin Mass (Low and High, sung parts spoken) and the modern Mass in English. Approved by Jason 2026-11-29. **Note 2026-12-05:** Speaker mode will use the app's own engine and voices of §7.5 instead of the phone's voices, respelling and voice shaper below; this section is rewritten for them before Speaker mode is built.

**How a sentence becomes sound**

```
Line text ─▶ sentences ─▶ respelling ─▶ phone voice ─▶ voice shaper ─▶ player ─▶ speaker
 (domain)    (domain)     (domain)     (Kotlin)       (Kotlin)        (Kotlin, reverb)
                                          │ word positions
                                          └────────────▶ highlight (Mass screen)
```

| Piece | Where | What it does |
| --- | --- | --- |
| Sentences | `domain/speech_plan.dart` | Turns the assembled Mass into a list of sentences: who speaks, the text, and each word's place in the line, so a highlight can find it. Skips rubrics, silent prayers when R18.7 is off, and marks the people's lines as "wait" when R18.8 is off. Splits at full stops, colons, semicolons, question marks; a comma makes a pause, not a new sentence (R18.17). |
| Respelling | `domain/latin_respelling.dart` + `content/rules/latin_respelling.yaml` | Writes a Latin sentence the way each voice language (Catalan, Spanish, Romanian) would read it as Church Latin (R18.12): rules per language in the YAML file (first an Italian-style Church Latin for all, such as æ and œ to *e* and *j* to *i*; then each language's own letters, such as Spanish *ch* for a soft *c* and Romanian *sh* for *sc* before e or i), accents turned grave on the stressed vowel. `make packs` checks the YAML and copies it into the app as `latin_respelling.json`. Each respelled word keeps its link to the Latin word for the highlight. |
| Phone speech | `platform/speech.dart` + Android `Speech.kt` | A method channel to Android's built-in speech (`TextToSpeech`): lists the voices for the five languages and English; makes one sentence into sound in memory (`synthesizeToFile`), returning the sound and the start of each word from `onRangeStart`, which gives the sound frame of each word. Where a voice gives no word positions, word starts come from the gaps of silence in the sound. On Linux, a stand-in voice returns silence at a speaking pace, so the screen and all logic run on the Beelink. |
| Male or female | `Speech.kt` | Each voice is measured once, on first use, by the pitch of a test sentence: above 165 Hz is a woman. The result is saved, so it is measured only once per phone. |
| Voice shaper | Android `VoiceShaper.kt` | Lowers a woman's voice to a man by R20.5: the WORLD method (free, open-source C++ code built for Android), which rebuilds the voice from its pitch, throat shape and breath; each of the six voices rebuilt at its own pitch, throat and speed from the table in R20.5 (the men also get extra breath above 1.5 kHz and a tiny seeded pitch wobble). Chosen over Praat-style overlap-add and Rubber Band by Jason's ear (2026-11-29); the tuning page's JavaScript version of the rebuild is the reference for the Kotlin port. Also fits each word to a shared length for All voices, from the word starts the phone reports (R18.15). Fixed settings, no randomness, so a line sounds the same every time (R18.13). |
| Player and reverb | Android `SpeechPlayer.kt` | Plays the sound with `AudioTrack` and reports the playing frame to Dart about 30 times a second. Reverb uses Android's built-in `EnvironmentalReverb` on the player, from none to a large hall (R18.16); built in, so no echo file ships. All voices: the shaped voices are mixed into one sound before playing. |
| Speaker controller | `state/speaker.dart` | The queue: makes the next sentence while the current one plays (R18.19); Play, Pause, Back, Forward and press-and-hold (0.6 s wait, then one sentence every 0.25 s, R18.22); start from a tapped line (R18.23); stops when the Mass screen closes (R18.11). Plain Dart over the platform piece, so it is tested with the stand-in voice. |
| Mass screen | `features/mass/speaker_bar.dart`, `features/mass/mass_rows.dart` | Bottom row: Back, Play/Pause, Forward beside the existing buttons (R18.3). The spoken word is drawn in the highlight color; the list keeps the spoken line on the reading line and ignores the user's scrolling while speaking; while paused, scrolling is free and Play scrolls back (R18.21). |
| Start | `features/menu/training_screen.dart` | "Hear the Mass spoken" becomes tappable; it shows the warning (R18.2), then opens today's Mass in the chosen form, in Speaker mode. |
| Voices page | `features/settings/latin_voices_screen.dart` | Priest (men only), Server, People (one voice or All voices), each with a Play button; reverb slider; a note and a button to the phone's speech settings when a language's voice data is missing (R18.14, R20.3). Choices saved in `state/settings.dart`. The page also has the two switches of R18.7 and R18.8. |

**Choosing voices.** The voices page lists, for each voice language, the phone's real voices and each female voice's lowered man, named plainly, for example "Catalan, man (lowered)". Default Priest: the first male voice in the order Catalan, Romanian, Spanish, a real man before a lowered one; Server: the next one; People: All voices. English (modern Mass) uses the phone's English voices, one per speaker, by the same rule.

**Pronunciation fixes.** Words a voice still says wrong go in the YAML file as per-language word fixes, as `pronunciations.json` did for the samples. Each fix is checked by ear by Jason.

**Tests.** Respelling: each language's rules on the ten sample lines give the expected spellings. Speech plan: rubrics and silent prayers skipped as set, people's lines marked, sentences split right. Controller: with the stand-in voice, play, pause, back (two taps), forward, hold timing with a fake clock, start from a tapped line, stop on leaving. Mass screen: highlight moves word by word, scroll ignored while speaking and free while paused. The Kotlin pieces are checked on the phone by Jason against the lowered samples, since Android's voices do not run on the build machine.

**Feasibility (5 = no problem):** speech plan and respelling 5; phone speech with word positions 4 (`onRangeStart` is standard but some voices skip it, hence the silence fallback); voice shaper 3 (our own code, must match the samples by ear); built-in reverb 4 (supported on most phones; if a phone lacks it, the slider is hidden); controller and screen 5.

### 7.5 Prayers read aloud (R7.7–R7.10, R20)

Rewritten 2026-12-05 for the app's own voices (R20). The Latin pieces of 2026-11-29 that used Android's voices (`domain/latin_voices.dart`, `domain/latin_respelling.dart`, `data/respelling_rules.dart`, the respelling YAML and its JSON) are removed; `flutter_tts` and `platform/speech.dart` stay for English (R7.10).

**How a sentence becomes sound**

```
prayer line ─▶ sentences ─▶ word sounds ─▶ sherpa-onnx ─▶ voice effects ─▶ player
 (state)       (state)      (data: word     (platform,     (domain: pitch,    (platform)
                             lists)          own isolate)   shelves, reverb)
```

| Piece | Where | What it does |
| --- | --- | --- |
| Voice files | `content/missal_content/voice_files.py` + `content/voices/voices.yaml` → `app/assets/voices/` (git-ignored) | Downloads the official Kokoro (multi-language v1.0, int8) and Piper files, checks each by its pinned SHA-256, keeps only the five chosen Kokoro voices in `voices.bin` (output unchanged), sets the model's speaker count to match, seeds Kokoro's two random nodes (unseeded, they made each launch sound slightly different), and makes Serena's int8 copy with onnxruntime's standard quantizer. Every made file is pinned by SHA-256 too. Writes `voices.json` (voices, speakers, pauses). Run by `make voices` (part of `make packs`) and by CI (downloads cached). |
| Word lists | `content/missal_content/latin_words.py` (with `church_latin.py`, the Beelink rules) → `app/assets/packs/latin_words.txt`, `latin_sounds.json` | `latin_words.txt` is Kokoro's word list for every Latin word of the Library prayers (plain spelling, capitals kept); `latin_sounds.json` gives Piper the sounds of each accented word (æ and œ as closed e). Word fixes per engine in `content/rules/latin_word_fixes.yaml` (Kokoro *tuum* = "t ˈu w u m"). The build fails on a word whose sound a voice lacks. No Dart port of the Latin rules is needed: every Latin word the app can read is in the lists. |
| Engine | `platform/voice_engine.dart`, `platform/voice_files.dart` | The sherpa-onnx 2.0.3 Dart plugin on every platform, on its own long-lived isolate so the screen never stalls; it keeps Kokoro and the last Piper voice loaded. The plugin needs real file paths, so Build 10 copies the voice files out of the APK on first use (`CopiedVoiceFiles`, redone when the build changes; Jason's option A, 2026-12-07); tests and the Beelink read the made folder (`FolderVoiceFiles`). Before the Play Store release this moves to one copy: the Android (Kotlin) library reading from the APK, or a Play asset pack (task 20.7). Kokoro reads through the word list; Piper gets the sounds as phoneme codes. Piper's timing randomness is set to 1e-9, because the engine treats 0 as "use the default" (R20.4). |
| Voice effects | `domain/voice_effects.dart` | Plain Dart: George's pitch (play-rate change, R20.2) and his two shelf filters (RBJ biquads, as `fuller.py`); reverb from none to a large church, a fixed algorithm with no randomness, so the result is the same every time. Speed goes to the engine. |
| Player | `platform/sound_player.dart` | Plays the finished sound from memory with the `audioplayers` plugin. |
| Prayer reader | `state/prayer_reader.dart` | Splits the prayer into sentences, gives ℟ lines to the response voice when Two voices is on (R7.9), makes the next sentence while one plays, and answers the six deck buttons: Back to start, Rewind and Fast forward (one sentence), Play, Stop, To end (R7.7). Stops when the prayer closes. |
| Reading controls | `features/library/prayer_reading_controls.dart`, `prayer_deck.dart` | Read in and Voices sliders side by side (`SlideSwitch` gains a track height, 36 here, so they match the option chips), the Readers row of option chips, and the floating row of six round buttons (the Mass screen's round button, moved to `ui/widgets/round_button.dart` to be shared). Mock-ups: project Files, voices-ship folder, v3. |
| Voice list | `ui/widgets/voice_list.dart` | Used by the prayer screen and Settings: the voices for the language, theme text colors (not the list tile's defaults, which turned red in Vespers), a speaker button for the sample; the chosen row shows Speed and Reverb, their tracks level with the row's centre. The level slider is a new shared part, `ui/widgets/surface/level_slider.dart`, built from `ControlFace`. Choices and per-voice settings saved in `state/settings.dart`. |
| Response marks | `content/prayers/prayers.yaml` | Hail Mary and Glory Be split into a line and a ℟ line; a pack check makes sure each prayer's Latin and English have the same lines. |
| Phone speech | `platform/speech.dart` (the `flutter_tts` plugin over Android's `TextToSpeech`) | Speaks one sentence at a time in a locale with a pitch and pace; says whether the phone has a language's voice data, and opens the phone's speech settings through `missal/platform` (R20.3). Linux and tests get a stand-in that waits as long as speaking would. |
| English speech | `domain/english_speech.dart` + `content/rules/english_speech.yaml` (shipped as `english_speech.json`) | The two named offline Google voices (Man, Woman), the app's pauses (700 ms after a sentence, 500 ms between lines, nothing after the last), and respelled words. Cuts at full stops, question and exclamation marks only, because a cut at a comma or semicolon makes the voice fall early; a lone "Amen" joins the sentence before, which is said too high on its own. `platform/speech.dart` sets Google's engine (`com.google.android.tts`) on every phone, picks the voice by name, and checks it is installed and needs no network. |

**Tests.** The pack checks above (every word in its list with known sounds; Latin and English split alike; the Pater Noster list equals the approved Beelink list). The reader with a stand-in engine: sentence order, two voices by ℟, each deck button, stop on close. Widget tests: Read in hidden without Latin; all controls the same height; slider track centred on the row; voice names in theme colors in all five styles. Effects: a fixed input gives a fixed output. `latin_engine_test.dart` runs the real engine on the made files: every voice speaks, and a fresh start says a sentence exactly as before. Before the build, the Dart route was checked against the Beelink's Python route on the same files: all eight voices within 1/32,000 of full scale (George within 4).

**Size.** About 168 MB of voices and 15–20 MB of engine inside the APK (arm64 and x86-64 only). Build 10 copies the voices out on first use, so the phone holds about 168 MB more until task 20.7 brings it to one copy.

**Feasibility (5 = no problem):** voice files script 5; word lists 5; engine on the phone 4 (official Android library; speed on a real phone not yet measured, so it is the first thing tried); effects 5; controls and list 5; reader 5.

## 8. Platform services (R8, R10.5)

### 8.1 Auto-silence

Three modes, kept on the phone (R8.1): **Off**, **On**, **Scheduled**. The sound button on the Mass screen toggles between On and Off and always overrides the schedule (R8.8, R8.9).

| Piece | Android | iPhone |
| --- | --- | --- |
| Mode | Saved in the app's native storage, so the Kotlin side reads it with the app closed and after a restart. | **Apple gives apps no way to silence the phone.** See below. |
| Silence / restore | Done once (R8.3, R8.4). First a snapshot (JSON in the app's private storage) of Do Not Disturb, the ringer mode and the ring, notification, media and alarm volumes; then Do Not Disturb "Total silence", ringer silent, every volume to zero. Nothing watches the phone afterward. Restore writes the snapshot back and deletes it. A second silence while one is running keeps the first snapshot. | Same limit. |
| Scheduled | One exact alarm at a time (`AlarmManager`) for the next start or end of any time; when it fires, the phone is silenced if a time is running and restored if not, then the next alarm is armed. Re-armed after a restart, a time change or an app update; any other broadcast to the receiver is ignored. A notification with the app's icon at each start and end (R8.11); Android 13 and later ask once for permission to show notifications. | Same limit. |
| On | Silenced once when the mode becomes On; no background service. | Same limit. |

If permission is missing, the app forces the mode to Off and shows how to allow it (R8.12, R8.17; §8.4).

**The iPhone limit (v2).** iOS doesn't let apps switch Focus or silent mode themselves. The user can set up iOS to do it automatically, and the app walks them through it once:

| Mode | iPhone approach (one-time guided setup) |
| --- | --- |
| Scheduled | A Focus schedule in iOS Settings matching the app's rules (for example a "Mass" Focus, Sundays 6 a.m. to 1 p.m.). The app shows the steps with a link to Settings, and sends a quiet reminder at the start time as a backup. |
| On, and the sound button | The button opens instructions for Control Center (Focus), since the app can't switch it itself. |

The app checks whether the setup was done (by asking the user) and offers it again if it wasn't. R8 is met on iOS through this setup. Add a note to R8 saying so.

### 8.2 Keep the screen on

Use `wakelock_plus` while the Mass screen is open, when the setting is on (R10.5).

### 8.3 Settings store

All settings and scheduler rules are saved in `shared_preferences` as one versioned JSON object. No account is needed (R2.6).

### 8.4 Mute Phone check (R8.15–R8.21)

The check follows Jason's flowchart ([mute-phone-logic.png](mute-phone-logic.png), final, 2026-11-30): permission first, then the mode, then the scheduled times. Options weighed:

| Option | Where the check lives | Cost | Verdict |
| --- | --- | --- | --- |
| A | One plain-Dart function, `decideMute(...)` in `app/lib/domain/mute_check.dart`, for the screen; Silence.kt gets only the background half (no permission: force Off and notify; otherwise mute or unmute as now) | Smallest: about 1 day of work, most of it tests; no new packages | **Chosen**: the flowchart's table becomes one tested function |
| B | All of it in Kotlin; Dart asks the phone for the message | About 1.5x the work; Kotlin is harder to test here | Not chosen |
| C | Run Dart in the background from the alarm | About 2–3x; a new package, more battery and upkeep | Not chosen |

- **Input:** permission (from `SilenceService.status()`), mode, the times, now, whether the app muted the phone (the snapshot exists), and the remembered "forced off from" (`on`, `scheduled` or none; saved in Settings).
- **Output:** the action (mute, unmute if the app muted, or none), whether to force the mode to Off, the pop-up (if any), the message's two lines, its tone (plain, caution, warning) and the button (the schedule icon, or the word button "Turn on" or "Allow"). Every row of R8.19 is one test.
- **Events (R8.16):** `AutoSilence` runs the check at launch, on every Settings change and when the app resumes; Silence.kt runs its half at each alarm and after a restart, a time change or an app update. Permission taken away with the app closed is found at the next alarm; the notification then says "Mute forced off".
- **Forced off:** set when the check forces Off; when permission returns the mode goes back to it and the mark is cleared (R8.17). The pop-up lives in `ui/widgets/mute_news.dart`, shown by the Missal card or the Settings panel, whichever sees it first.
- **Colors:** two new tokens in `tokens.dart`, `warning` and `caution`, in each of the five styles.
- **Size:** `silence_status.dart` keeps the drawing; the wording moves into `mute_check.dart`, so neither nears 500 lines.

**Feasibility:** 5. Everything uses what the app and Android already have.

## 9. Theme: one file for look and feel (R10, style guide)

All colors, fonts, sizes, corner radii and spacing live in `lib/ui/theme/tokens.dart`, mirroring the style guide's tokens:

```dart
const light = MissalTokens(
  ink: Color(0xFF1F1D1B), paper: Color(0xFFF7F5F1), rubric: Color(0xFFA3221B),
  silent: Color(0xFF7A7194), accent: Color(0xFF7A5C1E), highlight: Color(0xFFEFE6CF),
  textFont: 'EB Garamond', uiFont: 'Source Sans 3', radius: 12, …);
const dark = MissalTokens(…);
```

- Widgets read tokens through `Theme.of(context).extension<MissalTokens>()` and never hard-code a color or font.
- Changing the look means editing one file. Both themes are checked for WCAG AA contrast by a unit test (R10.1).
- The app follows the phone's light or dark setting (R10.2).
- Fonts (EB Garamond, Source Sans 3) are bundled under the SIL Open Font License, so they work offline.

### 9.1 Theme materials and ornaments (R22)

Each theme gains a **material**: the look of its surfaces, kept beside the tokens in `lib/ui/theme/materials.dart` so `tokens.dart` stays under 500 lines. Values come from the approved mock-ups and the stylesheet Jason supplied (2026-11-27).

| Material field | What it holds |
| --- | --- |
| page (high, low) | the background gradient |
| texture | a small repeating picture (woven navy, linen, fine paper, soft paper, dark grain), tiled with `ImageRepeat.repeat` |
| edge, rim light, rim dark, shadow | the gold double border and the raised or pressed-in shading |
| control, action, active (high, low each) | switch segments, the Begin Mass button, a selected segment |
| card ink, chip background and ink | text on cards and chips |
| mark | star, four diamonds, or Season's small picture for the day (`assets/themes/season-buttons/`, flipped on the right), with its color |
| corners | none, Linen card brackets, Vespers gold stitch corners on its cards (`vespersStitch`), Parchment berry curls (top only), or Season branches (all four screen corners) |
| watermark | none, or a list of pictures each pinned to an edge (Night Chapel: window low in the middle, a candle near each bottom corner; Parchment: the paper sheet, stretched) |
| footer | one picture along the foot of the Missal start and Calendar screens (Vespers: the gold chalice and host; Linen: the IHS altar cloth, 1.6 times the screen's width so the emblem reads large; Season: the season's picture; Parchment: the open Missal in pencil and watercolor; Night Chapel: the votive candles), drawn by `FooterWatermark` at once (no fade), never taller than a quarter of the screen |

- **Day's color (R22.6).** `LiturgicalPalette` in `materials.dart` holds the six main and deep-shadow pairs. Season takes card and selected-segment colors from it, while Vespers is a fixed navy and red palette (Jason); the Parchment ribbon and every color dot do too. The existing `seasonal()` wrapper passes the day's color in.
- **Season branch (R22.5).** `domain/season_motif.dart` (plain Dart) picks the motif from the `CalendarDay`: Requiem, then Pentecost, then rose Sundays, then the season (Advent, Christmas, Lent with Septuagesima and Passiontide, Easter), then red feasts (palm), else olive. The rule and its sources are in `domain/README.md`.
- **Shared widgets** in `lib/ui/widgets/surface/`:
  - `ThemedBackground`: gradient, tiled texture, watermark and screen corners, each behind the content and excluded from TalkBack. `corners` and `watermark` flags are off on the Mass screen, except Parchment's paper (`watermarkDuringMass`) (R22.11).
  - `RaisedSurface`: cards and the Begin Mass button. Two nested borders draw the gold double line; a light top gradient and a dark bottom gradient stand in for inner shadows, which Flutter lacks.
  - `ThemedSwitch` and `ThemedChip`: the two- and three-way switches and the chips, drawn the same way.
  - `FooterWatermark`: the foot picture; the Missal start and Calendar screens place it under their content.
  - `ThemeMark` and `CornerOrnaments`: Season's branches sit in the screen's own corners (`seasonTopInset` and `seasonBottomInset` are 0, Jason 2026-11-28), about 78 by 70 pixels, and the Missal start screen draws the top pair in front of the card; Vespers' stitch corners (gold quatrefoil and cross, running-stitch trails) by `_StitchPainter`; stars and diamonds by `CustomPainter`; season branches and sprigs from Jason's SVGs through `flutter_svg` (already in the app). The SVGs face bottom-left and are flipped for the other corners.
- **Assets** in `app/assets/themes/`: five texture tiles (about 20 KB each, made once by `tools/make_textures.py` so they can be remade), three Night Chapel pieces and the Parchment sheet (about 180 KB), nine season SVGs (about 110 KB), the Linen cloth and nine season foot pictures (about 350 KB, WebP). Their source is recorded per R11.1.
- **Fonts** do not change (R22.10).
- **Tests.** The contrast test also checks card ink on all six day colors and switch text on control and active colors in every theme; widget tests check that corners and watermark are off on the Mass screen and hidden from TalkBack; a unit test covers the motif rule.

## 10. Accessibility (R10)

- Touch targets are at least 40 px (R10.3).
- Voice and bell icons carry labels for screen readers, such as "Priest, said silently" (R10.4).
- The app's own text size setting (15 to 31 pt) is the main control. The system text scale also applies outside the Mass screen.

## 11. Testing

| Level | What |
| --- | --- |
| Unit (domain) | Calendar golden files 2025–2030 for both forms; assembler output per form and kind; precedence and transfer cases. |
| Content validation | Pipeline checks: Latin and English pairs, sources, stable IDs unchanged between builds. |
| Widget | Reading-line tracking, text-size keep-place, diagram modes, settings persistence. |
| Device | Auto-silence on a real Android phone, including reboot and the permission-denied path; iPhone guidance flow. |
| Beta | Family testers with a short checklist and an in-app "Send feedback" email link. |

## 12. Build and beta distribution

- **CI:** GitHub Actions runs tests on every push and builds an Android App Bundle.
- **Android beta:** Google Play Console, internal testing track. Costs $25 once; testers get updates through the Play Store.
- **iPhone beta:** TestFlight. Needs the Apple Developer Program ($99 a year). Apple's build tool, Xcode, runs only on a Mac, so builds use either your own Mac or a cloud Mac. Codemagic connects to the GitHub repo (the code stays on GitHub), builds both apps, and uploads to TestFlight and Google Play. GitHub Actions' macOS runners are the alternative, but use free minutes quickly and need more signing setup.
- **Version numbers:** the app version and each content pack's version are shown in About (R9.4).

**Decision D3 (settled):** v1 is Android only, so no iPhone build setup now. In v2, iPhone builds will use Jason's own Mac (Codemagic stays a fallback).

## 13. Requirements traceability

| Requirement | Design sections |
| --- | --- |
| R1 Today screen | §4, §6 |
| R2 Settings | §6, §8.3, §9 |
| R3 Mass screen | §3, §3.1 (Choice), §5, §7.1 |
| R4 Reading line and rail | §7.2 |
| R5 Diagram and your posture | §3.2, §7.3 |
| R6 Calendar | §4, §6 |
| R7 Library | §3.1, §6 |
| R8 Auto-silence (Mute Phone) | §6.3, §8.1, §8.4 |
| R9 Offline content | §3.3, §3.4 |
| R10 Accessibility and comfort | §8.2, §9, §10 |
| R11 Licensing | §3.3 |
| R16 Start-up splash | §6.1 |
| R21 Main menu | §6, §6.2 |
| R22 Theme materials | §9.1 |
| R18 Speaker mode, R20 Speech size | §7.4 |

## 14. Decisions for you

| # | Question | Recommendation |
| --- | --- | --- |
| D1 | Framework | Flutter (accepted 2026-11-01) |
| D2 | Auto-silence on iPhone | One-time guided setup: Focus schedule and Shortcuts automations, plus a reminder; note added to R8. Built in v2. |
| D3 | iPhone builds | Moot for v1 (Android only). v2: Jason's Mac |

## 15. Risks

| Risk | Mitigation |
| --- | --- |
| Calendar mistakes | Golden-file tests against published Ordos; a beta checklist item to compare against the parish bulletin. |
| Authoring High and Solemn High overlays is detailed work | Start with Low Mass and the modern Mass; add the overlays once checked against a hand missal. |
| Licenses not granted in time | Packs are separate, so a release can ship public-domain packs first. |
| Android restrictions on exact alarms | Request the exact-alarm permission and fall back to a notification if it is denied. |
