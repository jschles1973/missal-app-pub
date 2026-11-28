# Mass screen

One screen for both forms of the Mass (tasks 3.2, 3.4 to 3.7). What differs between the Latin
Mass and the modern Mass comes from `lib/domain/`, not from this folder.

| File | Holds |
| --- | --- |
| `mass_screen.dart` | The screen's state: building the rows, scrolling, the current line, settings changes. The other files are `part`s of it. |
| `mass_rows.dart` | The parts rail and every row of the text: headings, lines, bells, rubrics, choices, diagrams in the text. |
| `mass_diagram.dart` | The sanctuary diagram: docked under the title card, floating over the text, or in the text, and dragging it. |
| `mass_title_card.dart` | The title card, its pull handle, the text size and Settings buttons, and the lower-right buttons. |
| `mass_widgets.dart` | Small widgets: rail chips, the posture tag, the reading line, the key to the marks, a choice's chips. |

The part files hold `extension`s on the screen's state class, so they share its fields. An
extension may not call `setState`, so they call `_update` instead.

## How it behaves

- **Reading line.** It starts at 28% of the text area's height, and the person can slide it;
  the text stays put while it slides (Jason).
  The current line is the last line or bell whose top has reached it. When no line has reached it
  yet (headings, notes and choices fill the space above), the current line is the last one before
  the screen, or the first line at the very top.
- **Where you are (Jason).** Only the highlighted block (the one you are on) is bold, even the
  consecration, which stays in capitals; the people's words are
  in their color either way. Small round up and down buttons hug the top right, over the top of the
  shortened scroll bar, and step to the previous or next text block (spoken, sung or silent).
- **Rail and diagram.** Both follow the last row of any kind (heading, note, choice or line) at the
  reading line, so they change as soon as a part's heading scrolls onto it. Tapping a part on the
  rail puts its first line on the reading line.
- **Settings during Mass.** A change shows at once, and the current line stays on the reading line
  (R3.10).
- **Choices (R3.13).** Picking an option swaps its text in place without moving the chips on the
  screen, so the next choice can be made without scrolling back. The pick is remembered per group.
  The picked chip is scrolled into view along its row; the Mass text does not move.
- **Diagram drag (Jason).** Dragging moves the diagram live: over the title card it docks there,
  below the card's bottom edge it floats under the finger. The setting follows when the finger
  lifts, so it starts there next time. When the screen closes, the floating spot is saved as it is
  then, since the text area may have changed size after the drop.
- **Top bar and title card (Jason).** The top bar (back arrow, the screen name "Mass" centered, sound, A−, A+,
  Settings, plain icons laid out like the Missal screen's top row, gear in the same place) always shows. Below it the day's title sits alone on the theme's feast card
  (`RaisedSurface`, with the style's card corners), which never scrolls with the Mass; the form,
  date, rank and silence status are left out (Jason, 2026-11-28). Its pull handle hides the docked
  diagram (push up) and brings it back (pull down or tap); the title stays. The buttons, the lower-right ones
  and every choice's options wear the theme's material (`ControlFace`, `OptionChip`), as does
  the floating diagram when solid.
- **Text size (Jason).** A−/A+ also scale the labels around the text: the rail, the choice
  options, the title card, the day card, the key sheet (`_scaled`, a text scaler of the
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
