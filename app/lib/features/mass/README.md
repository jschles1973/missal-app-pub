# Mass screen

One screen for both forms of the Mass (tasks 3.2, 3.4 to 3.7). What differs between the Latin
Mass and the modern Mass comes from `lib/domain/`, not from this folder.

| File | Holds |
| --- | --- |
| `mass_screen.dart` | The screen's state: building the rows, scrolling, the current line, settings changes. The other files are `part`s of it. |
| `mass_rows.dart` | The parts rail and every row of the text: headings, lines, bells, rubrics, choices, collapsed silent prayers; the current block's look. |
| `mass_diagram.dart` | The sanctuary diagram in the title card, and the reading line's handles. |
| `mass_title_card.dart` | The title card with its date row, the text size and Settings buttons, the up and down buttons and the lower-right buttons. |
| `mass_panels.dart` | Both collapsible panels by their handles: the title card's and the key panel's clip, drag and snap, and double tap to close (R3.2, R3.20). |
| `mass_widgets.dart` | Small widgets: rail chips, the posture tag, the reading line, the key to the marks, a choice's chips. |

The part files hold `extension`s on the screen's state class, so they share its fields. An
extension may not call `setState`, so they call `_update` instead.

## How it behaves

- **Reading line.** It starts at 28% of the text area's height, and the person can slide it;
  the text stays put while it slides (Jason).
  The current line is the last line or bell whose top has reached it. When no line has reached it
  yet (headings, notes and choices fill the space above), the current line is the last one before
  the screen, or the first line at the very top.
- **Where you are (R3.18, LOCKED by Jason).** The block you are on looks bold but is not: its
  regular letters are thickened by two side shadows 0.45 px either way, so its line breaks and
  height never change. Real bold made blocks wrap taller; when the highlight moved on, the text
  below shifted up and Next skipped short blocks such as "The word of the Lord."
  (`test/mass_next_block_test.dart` checks this with the real fonts; the test font hides it). Its
  tinted box has no gold bar and a halo on all four sides (`MissalTokens.currentHalo`): a soft
  dark shadow in the light styles, a compact white glow in the dark ones, whose box is also 5%
  lighter (`currentBox`). The halo is paint only and moves nothing; the Glow switch in Settings
  turns it off (R2.9). The people's words are in their color either way.
- **Up and down (R3.19).** Two round buttons at the top right, the size and spacing of the
  lower-right buttons (`_roundButton`), step to the previous or next text block (spoken, sung or
  silent).
- **Collapse silent prayers (R3.17).** With the Settings switch on, each run of silent lines, with
  the rubrics between them, shows as one line "The priest prays silently." (`domain/silent_runs.dart`);
  bells and spoken lines split a run, and up and down treat the run as one block.
- **Key to the marks (R3.20).** A handle always sits on the bottom edge of the screen; pulling it
  up slides the key panel open above it, pushing it down closes the panel, and a tap toggles.
  A double tap anywhere on the open key or the title card closes it. The key fits without
  scrolling, short entries two to a line, and the reading-line button hides while it is open.
  The panel follows the finger while held and snaps when let go; at rest only the handle shows.
  There is no eye button — the lower-right row keeps just the reading line toggle.
- **Rail and diagram.** Both follow the last row of any kind (heading, note, choice or line) at the
  reading line, so they change as soon as a part's heading scrolls onto it. Tapping a part on the
  rail puts its first line on the reading line.
- **Settings during Mass.** A change shows at once, and the current line stays on the reading line
  (R3.10).
- **Choices (R3.13).** Picking an option swaps its text in place without moving the chips on the
  screen, so the next choice can be made without scrolling back. The pick is remembered per group.
  The picked chip is scrolled into view along its row; the Mass text does not move.
- **Top bar and title card (Jason).** The top bar (back arrow, the screen name "Mass" centered, sound, A−, A+,
  Settings, plain icons laid out like the Missal screen's top row, gear in the same place) always shows. Below it the day's title sits alone on the theme's feast card
  (`RaisedSurface`, with the style's card corners), which never scrolls with the Mass. Under the
  title one narrow regular row gives the date and kind of Mass, e.g. "Tuesday, Jan 19, 2027 ·
  Modern Mass" (R3.2); the rank and silence status are left out (Jason, 2026-11-28). The diagram
  shows only here, when the Settings switch is on (R2.5). Its pull handle hides the whole card —
  title, date row and diagram — to just itself under the top bar (slide up), and brings it back
  (slide down or tap); both panels follow the finger while held and snap on release
  (`mass_panels.dart`). The buttons, the lower-right one
  and every choice's options wear the theme's material (`ControlFace`, `OptionChip`).
- **Text size (Jason).** A−/A+ also scale the labels around the text: the rail, the choice
  options, the title card, the day card, the key panel (`_scaled`, a text scaler of the
  chosen size over the theme's), and the diagram at 60% of that step (`_diagScale`). Rail and
  option chips keep a fixed height and only widen.
- **Text size buttons.** TalkBack reads them by what they do ("Decrease font size").
- **Latin Mass book side.** The book is on the Gospel side from the Gospel to the Communion verse.
- **Mouse (Linux, Jason).** Click-and-drag scrolls the text, the rail and the choice rows, as a
  finger does; the wheel still works. An open hand shows over the text, the rail, the choice rows
  and the diagram, a closed hand while the button is held, and the arrow over the scroll bar, the
  reading line handles and the title card (`ui/widgets/grab_region.dart`). Touch is unchanged.
- **Latin and English.** A thin line that fades at both ends separates the Latin and the English
  of each block: across, over and under; down the middle, side by side (`ui/widgets/hairline.dart`).
  It takes the day's color in the Season style and is grey in every other theme (Jason).
