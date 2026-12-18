# Missal App: Style Guide

Status: draft 2 for Jason's review · 2026-11-01

This guide sets the shared conventions for how the app looks and what things are called. The requirements, design, and every screen follow it. When a mock-up and this guide disagree, this guide wins until we change it on purpose.

## 1. Text conventions in the Mass

Each convention carries one meaning only, so a reader can decode any line at a glance.

| Signal | Meaning | Example |
| --- | --- | --- |
| **Bold** | Words you (the congregation) say or sing | **And with your spirit.** |
| Plain weight | Words said by the priest, deacon, server, reader or choir | The Lord be with you. |
| Upright (roman) | Latin | Dóminus vobíscum. |
| *Italic* | English (Latin Mass only; the modern Mass is English only and upright) | *The Lord be with you.* |
| Grey-violet text + silent icon | Said silently ("secreto"): you will not hear it | Te ígitur, clementíssime Pater… |
| Aloud icon | Said aloud | Dóminus vobíscum. |
| Sung icon | Sung (High and Solemn High Mass; sung parts of the modern Mass) | Choir or cantor parts |
| Red, small sans-serif | Rubric: what is happening or what to do | *Strike the breast three times.* |
| Red ✠ | Sign of the Cross | in nómine Patris ✠ |
| Red tag in capitals | Posture for the section | KNEEL · STAND · SIT |
| Bell icon(s) + short red label | A bell rings here; one icon per ring, up to three | 🔔🔔🔔 Elevation of the Host |
| CAPITALS, bold | Words of Consecration | HOC EST ENIM CORPUS MEUM |
| ***OPTIONAL;*** on its own line | The parish may leave this box out (modern Mass) | Entrance Antiphon |
| Box edged in the Music color | A hymn, with what happens while it is sung inside | Preparation of the Gifts |

### Marks that lead each line

Every line starts with two marks, inline, before its first word: no column of space is reserved for them, so the text uses the full width of the screen. (In side-by-side mode the marks lead the Latin column.)

1. **Speaker letter**, in red.
2. **Voice icon**, one of three, drawn at about 1.2× the text's cap height:
   - **Aloud** (`icon-aloud`): a head in side profile with three sound lines coming from the mouth.
   - **Silent** (`icon-silent`): a head in side profile with a finger raised to the lips. This is the familiar "hush" sign and reads at a glance; it beats a crossed-out speaker, which looks like a phone setting.
   - **Sung** (`icon-sung`): a pair of eighth notes.

Bell lines start with their bell icons (`icon-bell`): one bell for a single ring, three bells for three rings. The label after them is short and says *when*, not *what*: "Elevation of the Host", "At the genuflection", "Sanctus", "Domine, non sum dignus". The words "the bell rings" are never used, because the icon says it.

Each speaker has one fixed color, the same in every style and season, and the voice icon takes the speaker's color (color = who, shape = how; requirements R5.12): **P** priest, **S** server, **℟** people, **C** choir or cantor, **L** reader, **D** deacon, **Sd** subdeacon, and a note for Music (modern Mass hymns).

The Key panel explains the marks and opens from an always-visible handle on the bottom edge of the screen; there is no key line at the top of the Mass (Jason, 2026-12-06) and no eye button for it (Jason, 2026-12-18).

## 2. Display modes (Latin Mass only)

| Mode | Layout |
| --- | --- |
| Latin only | Latin, upright |
| English only | English, italic |
| Side by side | Latin left column, English right column |
| Over and under | Latin line, with its English italic directly beneath |

The modern Mass always shows English.

## 3. Colors

Colors are design tokens, so a dark theme can redefine every one. The light values are listed.

| Token | Use | Light |
| --- | --- | --- |
| ink | Prayer text | #1f1d1b |
| paper | Page background | #f7f5f1 |
| rubric | Rubrics, speaker letters, posture tags, bells, ✠ | #a3221b |
| silent | Silent prayers | #6a6185 |
| accent | Current position (reading line, rail chip), missal icon | #7a5c1e |
| highlight | Background of the current line | #efe6cf |
| muted | Secondary labels, diagram outlines | #6b6660 |
| server | Server (S) figures in diagrams | #2f5a8a |

Liturgical colors (calendar tints and vestment dots): green #3f7d4e, violet #6a4a8c, rose #c66f8c, white/gold #c9a646, red #b3322a, black #2b2b2b.

## 4. Type

| Role | Face | Notes |
| --- | --- | --- |
| Prayer text | EB Garamond (serif) | Default 19 pt; A−/A+ steps of 2 pt from 15 to 31 pt |
| Interface, rubrics, labels | Source Sans 3 (sans-serif) | Rubrics at about 0.7× the prayer size |

Diagram labels and captions scale with the text size.

## 5. Diagram symbols

| Symbol | Meaning |
| --- | --- |
| Red circle **P** with a notch | Priest; the notch points the way he faces (toward the altar or the people) |
| Blue circle **S** | Server |
| Green circle **L** | Reader (modern Mass) |
| Gold book | Where the missal (or Lectionary) is |
| Rectangle at top | Altar (Latin Mass: against the wall, with tabernacle) |
| Dashed lines | Altar steps |
| Small rectangle at right | Credence table |
| Line with a gap at bottom | Altar rail |
| Small rounded rectangle | Chair (modern Mass) |
| Box at left | Ambo (modern Mass) |

### Your posture figure

A small side-view stick figure is attached to the left edge of every diagram. It shows what you, the congregation, do now:

| Figure | Name |
| --- | --- |
| Upright figure | `posture-stand` |
| Seated figure | `posture-sit` |
| Kneeling figure | `posture-kneel` |
| Kneeling figure, arrow, walking figure | `posture-walk` (going up to Communion) |

The diagram setting is Off, In the text, Floating solid, or Floating see-through. A floating diagram can be dragged, and its minimize control (`icon-minimize`) shrinks it to a small diagram icon (`icon-diagram`) in the upper-right corner of the text; tapping that icon restores it. There is no corner icon when the diagram is Off or In the text.

## 6. Icons

The app uses one line-icon set, drawn at 16 to 24 px with the same stroke weight. Icon names are kebab-case. Placeholders are named for what they will show.

- Interface icons: `icon-settings`, `icon-calendar`, `icon-library`, `icon-diagram`, `icon-minimize`, `icon-sound-on`, `icon-sound-off`.
- Margin icons: `icon-aloud`, `icon-silent`, `icon-sung`, `icon-bell`.
- Posture figures: `posture-stand`, `posture-sit`, `posture-kneel`, `posture-walk`.
- Library shelves: `icon-parts`, `icon-hymnal`, `icon-prayers`, `icon-saints`, `icon-rosary`, `icon-catechism`.
- Library images (one per part of the Mass), for example `image-kyrie-eleison`, `image-confiteor`, `image-consecration`.

- Rosary launch screen (Jason's art, 2026-12-17, `app/assets/rosary/icons/`): `icon-prayers-opening` (praying hands and a sun), `icon-prayers-closing` (praying hands and a crescent moon), `icon-rosary` (rosary silhouette, Jason's 11.svg). All three are tinted with the theme's ink. The hands are a PNG; an SVG replaces it if one turns up.

Source to decide: a free icon library, our own SVGs, or PNGs you generate. Every image needs a known license before release (the source of Jason's rosary art is still to be noted).

## 7. Terms (lexicon of the app)

Use these words in the interface, and don't use the ones in the last column.

| Use | Meaning | Avoid |
| --- | --- | --- |
| Modern Mass | Mass of the 1970 Roman Missal (Ordinary Form) | Novus Ordo (in the interface), New Mass |
| Latin Mass (1962) | Mass of the 1962 Roman Missal | TLM, Extraordinary Form (in the interface) |
| Low Mass, High Mass, Solemn High Mass | The three ways the Latin Mass is celebrated (High Mass is also called Sung Mass) | Missa lecta etc. (allowed as subtitles) |
| Part | One named part of the Mass, such as the Kyrie | Section, block |
| Rite | A group of parts, such as Introductory Rites or Mass of the Faithful | Phase |
| Rubric | An instruction printed in red | Note, cue |
| Propers | Texts that change by day | Variable parts |
| Ordinary | Texts that stay the same | Fixed parts |
| Reading line | The gold line marking where you are (can be turned off) | Reading line, cursor, pointer |
| Your posture | What you do now: stand, sit, kneel, or walk to Communion | Position (that word is for the diagram) |
| Rail | The row of part names under the title | Tabs, index |
| Library | Reference material outside the Mass, reached from Settings | Lexicon (the Lexicon is one shelf of the Library, "Parts of the Mass") |
| Main menu | The app's first screen (Missal, Training, Library, Settings, About, Exit); the Home button returns here (R21) | Start page |
| Launch screen | The screen before a usage event (a Mass, a Rosary) that asks the choices needed right before it starts; it ends with a Begin button (Jason, 2026-12-17) | Start screen, setup page, Today (for the Mass's launch screen) |
| Settings | The one screen holding every choice | Options, preferences |

## 8. Interaction rules

1. Nothing inside the Mass text opens another screen.
2. The Mass screen shows only the title bar (back, the sound button, A−/A+), the rail, the text, and the optional diagram or its corner icon.
3. The Mass launch screen shows only the date, the Mass form, Settings and Begin Mass. Every other choice lives in Settings.
4. The page itself never scrolls. Only the text area scrolls.
5. Touch targets are at least 40 px.

## 9. Launch screens (Jason, 2026-12-17)

A launch screen precedes a usage event (a Mass, a Rosary) and asks only the choices needed right before it starts. Every launch screen follows one pattern:

1. The standard top bar: Home (rule 10.1) then back on the left, the screen's name, the Settings gear on the right (the Rosary adds its sound slider before the gear).
2. A series of choices, top to bottom. Each choice sits under a centred heading "Choose the …" set between two thin gold rules, "—— Choose the Date ——" (text font, 21; widget `LaunchHeading` in `app/lib/ui/widgets/launch.dart`).
3. Choices are separated by the gold marked divider with the same space above and below every divider (`LaunchDivider`, 16 px each side). The Mass keeps its divider between the day strip and the day card.
4. Each choice uses the app's standard controls: cards, the slide switch, raised buttons, or a card with the day card's corner ornaments holding a drop-down. A chosen card gets a gold ring, and its name turns red and underlined (gold on dark cards).
5. A divider, then the big raised Begin button ("Begin Mass", "Begin Rosary") with the theme's marks.
6. The theme's foot picture along the bottom, as on the Mass launch screen. The page is solid (nothing of the next screen shows through).
7. Controls of the usage event itself (play, back, next) never appear on a launch screen.

Current launch screens: Mass Selection, the Mass's launch screen (Choose the Date, Choose the Mass form, Begin Mass); Rosary, fitting one phone screen without scrolling (Jason 2026-12-18): Choose Mysteries and Prayers (four cards in a row; Mystery art: Framed, Title card or Full screen; Prayers: Opening and Closing buttons, each opening a list of saved switches); Choose the Rosary (its opening laid on its side: crucifix, five beads, medal; ‹ › to step through the rosaries; an expand button in the corner opens a near-square window with a drop-down of names, the whole rosary with large ‹ › and swipes, press and hold to magnify, and the name below); Reading Options (AI Voice Mode: Off, Leader, Full); More Settings (the rosary settings); Begin Rosary.

## 10. Home button (Jason, 2026-12-17)

1. Every screen two or more levels below the main menu shows a Home button in its top bar, which returns straight to the main menu. A screen one level below the main menu has none: its back arrow already does that.
2. A screen reached at different depths (Settings, About) follows the depth it was opened at, so the app decides from the screen's actual depth, not from a fixed list (`RouteDepth` and `NavLeading` in `app/lib/ui/widgets/home_button.dart`). Home sits first, left of the back arrow.
3. With the planned Missal and Devotions menus (main menu > Missal > Mass Selection; main menu > Devotions > Rosaries and Chaplets > Rosary), both launch screens are two or more levels deep and show Home.

