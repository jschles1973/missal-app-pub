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
- **Day strip (`day_strip.dart`, R22.13).** A row of days under the top bar, 180 either side of
  today, that swipes a day at a time; the picked day sits on the style's active face and today on
  the same face at 40%. Its ends fade out.
  A small label above it names the month and year of the day in its middle, and changes as it
  scrolls (R1.5).
- **Card buttons.** Back to today, then the calendar, sit at the day card's top right as small
  square `SquareIconButton`s; each keeps a 48-px tap area, with its face leaning toward the other.
- **Silence status.** Under the card's chips, the status and its square schedule button open the
  silence schedule (R8.14). The Mass screen shows no status, so nothing interrupts a Mass.
- **Feast card and controls (R22).** The day sits on a raised card (`day_card.dart`) with the
  theme's corners. The vestment dot on its color chip stays bright, so it shows even on a card
  already in the day's color. One slider (`SlideSwitch`) picks the Mass: English, Low, High or Solemn. Begin Mass carries the theme's mark on both sides; no crucifix (Jason, 2026-11-28). Every style adds a picture at the foot, at most a quarter of the screen tall (R22.8). In Season the top corner branches drape over the card's top corners, drawn in front of it (Jason).
- **No style buttons or Change date (Jason, 2026-11-28).** The style is chosen in Settings only, and
  another day from the day strip or the calendar button.
