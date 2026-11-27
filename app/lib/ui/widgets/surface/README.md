# Surface: the theme's materials on screen (R22)

Shared pieces that draw a theme's material, set in `ui/theme/materials.dart`. Design §9.1 has
the full description; this note covers why they are built as they are.

- **`background.dart`, `ThemedBackground`.** Every route sits on it (a page transition in
  `theme.dart` wraps each page), so scaffolds are transparent. Layers, back to front: the page
  gradient with its repeating texture, the watermark, the screen corners, then the screen. All but
  the screen ignore taps and are hidden from TalkBack. The Mass screen passes `ornaments: false`
  and gets the texture only, so the long text stays clean (R22.11); Parchment's paper (`watermarkDuringMass`) stays. A full-screen watermark gets a plain top bar over it (`theme-top-bar`) behind the standard top row.
- **`raised.dart` (and its part `faces.dart`).** `RaisedSurface` is the raised card or button with the gold double border.
  Flutter has no inner shadow, so a light-to-dark gradient over the surface gives the padded
  look. Its role picks the colors: `card` (the feast card, in the day's color on Season and
  Vespers), `control` (menu buttons, switch sides) and `action` (Begin Mass). Parchment adds the
  day's color as a ribbon down the card's left edge; Linen adds a dashed stitch inside the action
  button. `ThemedSwitch` is the two- or three-way picker; each side is a button for TalkBack, with
  "selected" on the chosen one, and at least 48 pixels tall. `ControlFace` is a small button's
  face in the control material (the Mass screen's round buttons, the Change date button); `OptionChip`
  is one option of a Mass choice, on that face or in the active color when picked.
- **`slide_switch.dart`, `SlideSwitch`.** A two- or three-position slider whose thumb slides to the
  tapped or dragged label: the Calendar timeline's switches (R6.8). Each label is a button for TalkBack.
- **`footer.dart`, `FooterWatermark`.** Linen's altar cloth, Season's picture and Vespers' chalice along the foot of the Missal start and Calendar screens only (Jason). It shows at once (no fade, Jason) at about half opacity, so it reads as a watermark behind the content.
- **`ornaments.dart`.** The marks (star, four diamonds, or Season's small picture for the day from `season-buttons/`) beside Begin Mass and in the
  dividers, the crucifix (`Crucifix`, a small picture), and the corners: Season's branch for the day (Jason's drawings face
  the bottom-left corner and are flipped for the others), Parchment's curls at the top only, and
  Linen's small brackets inside the feast card. Season's two top screen branches sit 125 pixels below the safe area, so they drape over the feast card's top corners (the Missal start screen draws them a second time in front of the card, `overCard`) and, at the same place, the calendar's top edge. The bottom two sit 36 pixels up, level with the foot picture's lower edge, clear of Android's navigation buttons.

Pictures live in `app/assets/themes/`, whose README lists where each came from.
