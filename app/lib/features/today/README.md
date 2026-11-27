# Today screen

The opening screen (R1.1, style guide §8.3): the day, the form, Settings and Begin Mass. Another
date can be picked to read ahead or look back.

- **Season color.** When the day or form changes, the new season's color is set after the current
  frame, so Settings and the Calendar open in it. A day tapped in the Calendar keeps its own color
  while the Calendar is open.
- **Kind of Latin Mass.** The saved kind is used only if the picker still offers it; otherwise Low
  Mass.
- **Back to the menu.** The Today screen opens from the main menu's Missal button (R21.3), so it
  shows a back arrow at the left of its top row whenever there is a screen below it (R21.8).
- **Silence status.** Here, and only here, tapping the status opens the silence schedule
  (R8.14). On the Mass screen it stays a plain label, so nothing interrupts a Mass in progress.
- **Feast card and controls (R22).** The day sits on a raised card (`day_card.dart`) with the
  theme's corners. The vestment dot on its color chip stays bright, so it shows even on a card
  already in the day's color. The form and kind pickers are two- and three-way switches; the
  selected side looks pressed in. Begin Mass carries the theme's mark on both sides, and a small
  small crucifix ends the screen (Jason's picture, `assets/themes/marks/`). Linen, Season and Vespers add a faint picture at the foot (R22.8). In Season the top corner branches drape over the card's top corners, drawn in front of it (Jason).
- **Style buttons and Change date (Jason).** Change date sits on a beveled rectangle in the theme's control
  material. On the same row, right-aligned, five small round buttons (`style_picker.dart`), one
  per style, each half page color and half selected color, switch the style (light or dark) at once.
