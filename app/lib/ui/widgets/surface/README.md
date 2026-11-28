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
  face in the control material (the Mass screen's round buttons, the Missal card's square buttons); `OptionChip`
  is one option of a Mass choice, on that face or in the active color when picked.
- **`slide_switch.dart`, `SlideSwitch`.** A slider whose thumb slides to the tapped or dragged label:
  the Calendar's switches (R6.8) and the Missal screen's Mass picker. The track is a `ControlFace`
  and the thumb one in the active colors, so it matches every other control (Jason, 2026-11-28). Each label is a button for TalkBack.
- **`footer.dart`, `FooterWatermark`.** Each style's picture along the foot of the Missal start and Calendar screens only (Jason). It shows at once (no fade, Jason) and never takes more than the bottom quarter of the screen.
- **`ornaments.dart`.** The marks (star, four diamonds, or Season's small picture for the day from `season-buttons/`) beside Begin Mass and in the
  dividers, the crucifix (`Crucifix`, a small picture), and the corners: Season's branch for the day (Jason's drawings face
  the bottom-left corner and are flipped for the others), Parchment's curls at the top only, and
  Linen's small brackets and Vespers' gold stitching inside the cards. Season's branches sit in the screen's own corners (Jason, 2026-11-28); the Missal start screen draws the top two in front of the card (`overCard`).

Pictures live in `app/assets/themes/`, whose README lists where each came from.
