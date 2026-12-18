# Rosary: Build 19 (from Jason's Build 17 test, 2026-12-17; approved "Go" 2026-12-18)

Jason confirmed these work: the new rosary settings, the word highlight, the rosary choice, the voice picker (with the
problems in item 1), and the painting as the title card's watermark.

| # | Item | Rough cost | Smalloe? |
| --- | --- | --- | --- |
| 1 | Voice picker: no repeats, no voices that aren't downloaded | ~30 min | Yes |
| 2 | "us sinners": between running together and the long comma pause | ~10 min, plus Jason listening | Yes |
| 3 | Changing the mystery art during a rosary shows at once | ~15 min | Yes, with a test |
| 4 | Decades: start the hand higher, end where it ends now | ~30–45 min | No (camera, needs stills) |
| 5 | Bug: the glow and flare sit on the finger, not the bead | ~15–20 min | Possible, but needs stills |
| 6 | Rosary launch screen redesign, with the expand window (Jason, 2026-12-17/18) | ~2–2.5 h | No (layout, mock-up first) |

Total: about 4–4.5 hours, one pull request (Build 19; Build 18 is Smalloe's cantor-bead change).

## 1. Voice picker cleanup

**Now:** Android lists each voice more than once (the same voice as `-local` and `-network`) and includes voices
that aren't on the phone.
**Change:** in `PhoneSpeech.voices()` (`app/lib/platform/speech.dart`), drop voices whose `features` include
`notInstalled`, keep one entry per voice (prefer `-local` over `-network`), and sort by language. The "(needs
download)" label then goes away. Test: a stand-in list with duplicates and a not-installed voice gives one clean
entry each.

## 2. "us sinners" pause

**Now:** "pray for us, sinners" pauses too long; without the comma it runs together ("usinners").
**Change:** one line in `app/assets/rosary/responses.json` (`say`). Candidates for Jason to hear, from the
smallest gap up: "pray for uss sinners" (respelled, no pause), "pray for us - sinners" (a short break on most
voices). Smalloe can build each and Jason picks by ear. No code.

## 3. Mystery art takes effect at once

**Now:** a new choice shows from the next prayer on.
**Change:** the rosary screen rebuilds when the sound settings change (it listens to `RosarySound` for the art too),
so the title card and the full-screen painting switch immediately. Test: change `art` mid-rosary, pump once, and
the title box shows the new look.

## 4. Decade hand start height

**Now:** at the start of a decade the hand sits too low, mostly off the lower right of the screen.
**Change:** in `rosary_camera.dart` the hand's bottom stop rises (about 15% of the track), and its climb shortens so
the end point at the decade's top stays exactly where it is now. The hand travels a little less, which Jason said
is fine. Test: `handTrack` end height unchanged, start height higher. Stills of a decade's start and end before
the build.

## 5. Bug: glow and flare on the finger (Jason, 2026-12-17)

**Cause:** in Build 17 the glow rides with the gliding hand (`_glowAt(n, hand)` in `rosary_picture.dart`), so on the
way it sits on the fingertip, not the bead.
**Change:** the glow and flare stay on the new bead from the start; only their strength follows the hand, growing
as it travels and peaking as it lands (the timing Jason asked for). Test: the glow's centre is the node's centre
at every moment of the move. Stills at the start, middle and end of a move.

## 6. Rosary launch screen redesign (Jason, 2026-12-17 22:44 CT; mock-up `launch-mockup.png`)

Top to bottom, in the launch-screen pattern (style guide §9):
- **Choose Mysteries and Prayers** (was two sections): the four mystery cards; under them **Mystery art**
  (Framed / Title card / Full screen, the same saved setting as in the sound panel); then the inline label
  **Prayers** with two buttons, icon + "Opening" and icon + "Closing". The old Choose Prayers section goes.
- **Choose the Rosary (Jason, 2026-12-18, second version):** one row of the rosary's own parts, left to right:
  the crucifix, the opening chain with its five beads (Our Father, three Hail Marys, the Glory Be gap, Our
  Father), then the medal, laid on their sides and drawn to scale from the sprite sheet; ‹ › at the ends. The box
  is only as tall as the row (about 96 px). No press-and-hold magnifier any more.
- **Expand (Jason, 2026-12-18):** a small square button with an expand icon in the box's top right corner opens a
  modal window, roughly square, the phone's width less a small margin each side (about 392 x 392 px on a 412 px
  screen), centred, framed in the theme's card style, with a ✕ to close. At the top, a drop-down to pick the
  rosary by name; in the middle, the whole rosary as on the old launch screen (the intro picture), fully inside the
  window, with large ‹ › arrows and a left/right swipe; at the bottom, the rosary's name. Press and hold zooms in;
  moving the finger moves the rosary (faster than the finger, so the whole of it can be reached); letting go
  returns to the normal zoom, centred. A choice there is the same setting as everywhere else.
- **Reading Options:** the label **AI Voice Mode** and a three-way rocker **Off | Leader | Full**, saved
  (Jason, 2026-12-18). Off is new: the whole rosary, every screen, silent; the user moves on with the forward
  button. Leader = "Leads, you respond"; Full = "Reads everything" (both as now).
- No caption with the rosary's name: the picture is enough; the name stays in the rosary settings drop-down.
- **More Settings** (opens the rosary settings panel, not the app's Settings) and **Begin Rosary**, each a big
  full-width button on its own row, as tall as Begin Mass (56 px).
- **No scrolling (Jason, 2026-12-18):** the whole screen fits the emulator's app area (412 x 904) with the
  standard 16 px around each divider and the foot picture clear of the buttons.
Style guide §9's description of the Rosary launch screen changes with it. Tests: each control is there and does
what it says (tap Opening, Closing, More Settings; set the rocker; Begin starts with that voice mode).

## Done (2026-12-18)

All six are in, with tests. Notes from the build:
- Item 2: no added pause after "us" at all; the voice reads "us sinners" as it will (Jason's list, 2026-12-17).
- Item 6: the row pictures (`assets/rosary/<id>/strip.webp`, 188 KB for all six) are drawn by
  `test/tools/rosary_thumbnails_test.dart` (`STRIPS=1`) from each rosary's own parts at the strand's scale. AI Voice
  Mode is saved; Off is the default (as before: silent until the play button). In the expand window a touch must last
  0.28 s before it magnifies, so a quick sideways swipe changes the rosary instead.

