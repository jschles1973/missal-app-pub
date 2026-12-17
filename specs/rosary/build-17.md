# Rosary: Build 17 (requirements and design; Jason approved 2026-12-17, "GO")

One batched pull request, Build 17. Everything below was chosen by Jason in the thread on 2026-12-17.
`requirements.md`, `design.md` and `tasks.md` point here for Build 17.

## 1. Opening prayers screen (option A)

**Requirement.** The Opening prayers button on the Rosary launch screen opens a screen laid out like Closing prayers:
a locked "Always prayed" list (Sign of the Cross, Apostles' Creed, Our Father, three Hail Marys, Glory Be),
then "Add after the Sign of the Cross", one saved switch per optional prayer. When switched on, they're said after
the Sign of the Cross and before the Creed, in this fixed order:

| Switch | Pack id | Note on the screen |
| --- | --- | --- |
| Act of Contrition | `contrition` | Sorrow for sin |
| Come, Holy Spirit | `veni` | For light and grace |
| Pardon Prayer (Fatima) | `pardon` | For those who do not believe |
| Morning Offering | `morning` | Offering the day |

Plus one more switch, **Say the intentions aloud** (off by default). When it's on, the voice reads "For an increase
in faith", "hope" and "charity" before each of the three Hail Marys. The labels on screen already show them.

**Design.** `optionalOpening` in `rosary_steps.dart` mirrors `optionalClosing`. `rosarySteps(opening:, closing:)`
inserts the chosen ones as Pray steps on view 0 with the holder hand (node -1). `RosarySound.opening` is saved the
same way as `closing`. The screen reuses `ClosingPrayersScreen`'s layout through a shared
`PrayerChoicesScreen(title, always, optional, notes, set)`, so there's no second copy. Pardon and Morning Offering
have no Latin, so they're read in English in both languages. **About 1 hour.**

## 2. Speech: "pray for us sinners"

**Requirement.** Only the text fed to the voice changes, never the text on screen.

**Design.** `"pray for us sinners": "pray for us, sinners"` in the `say` map of `assets/rosary/responses.json`,
which the reader already applies. The voice reads English only, so the Latin needs nothing. A scan of every English
prayer the rosary uses found one other word pair ending and starting in "s" ("Masses said", St Gertrude), left as is.
**To confirm by ear:** an earlier lesson (steering-reference, 2026-12-16) says a comma makes the voice pause. If the
pause is too long, the same line can respell instead; it's one line of data, no code.

## 3. Word highlight while the voice reads (option A)

**Requirement.** While the voice reads, a soft box surrounds the word being spoken. A saved **Highlight text** switch
in the sound panel (on by default) turns it off. It never shows in the respond part of Leads mode, since you say that
part yourself.

**Design.** `speech.dart` registers flutter_tts's progress handler (Android `onRangeStart`, iOS `willSpeakRange`) and
passes `(start, end)` of each word. Respellings change the text's length, so `_say` keeps an offset map from spoken
text back to shown text. The prayer box draws the box with a `TextPainter` from the word's range, in the theme's gold
at low opacity, with rounded corners. Some phone voices send no word positions; then nothing is highlighted and
nothing breaks. **1 to 1.5 hours.**

## 4. Sharper rosary picture under the magnifier

**Design.** Redraw the launch-screen pictures (`thumb_{light,dark}`) at twice the size with the existing tool
`test/tools/rosary_thumbnails_test.dart` (k 0.4 to 0.8), then crop them to WebP as before. The pictures went
from 548 KB to 1.4 MB in all (about +0.85 MB). **About 30 minutes.**

## 5. Sound panel rework and voice picker (Jason's mock-up, 2026-12-17)

**Layout, top to bottom:** the X in the corner; **READ ALOUD**: Reads everything / Leads, you respond; Highlight text
(its own switch row); **Voice**, a drop-down of the phone's own English voices with a ▶ sample button; Voice speed.
Divider. **SOUNDS**: Music, its Song drop-down, Rain, Water, Wind chimes. Divider. **ROSARY**: Style (the rosary),
**Mystery art** (Framed / Title card / Full screen, item 9).

**Design.** `speech.dart` gains `voices()` (flutter_tts `getVoices`, filtered to English) and `setVoice`. Voices are
listed by locale and a number ("US English · Voice 3"), with "(needs download)" on network-only voices. The choice is
saved as the voice's name, and the phone's default voice is used if it's missing. **About 45 minutes.**

ROSARY > Style is the same rosary choice as on the launch screen; changing one changes the other (assumed, to confirm).

## 6. Zoom out further for each decade's announcement

**Requirement.** At "The Nth Mystery: …" the whole rosary and the whole hand are visible above the play controls.

**Design.** `_fit` in `rosary_camera.dart` measures node centres only. It will measure every bead's and chain's
extent, the crucifix, and the hand's drawn rectangle, then fit that box between the card and the controls.
Test: at every announcement the fitted box lies inside the visible area. **About 30 minutes.**

## 7. Fingers behind the rosary where it crosses to the front

**Requirement.** Wherever the cord, medal or a bead is partway from back to front (first and last decades, the
first Our Father at the medal, Jason's screenshots), the fingers go behind it and the thumb stays on top.

**Design.** `near_loop.dart` keeps a third, small picture per view: the part of the back loop near the strand whose
depth is up to mid-way (fading out by 3/4 of the way back), made solid, drawn after the fingers and before the strand
and thumb. A still of each affected frame (decades 1 and 5, the first Our Father) goes into the
build check. **About 30 to 45 minutes.**

## 8. Glow

- **Timing:** the flare grows as the hand leaves, peaks exactly when the hand lands (0.45 s, the hand's own timer),
  then fades over about a second. **About 20 minutes.**
- **Light and Seasonal themes:** pure white and brighter (mock-up option B). Dark themes stay as they are.
- **Lens flare:** a slight, short horizontal streak (about two bead widths each side at its peak) with a faint
  vertical one and two soft ghosts. It shows only as the hand lands, then fades to nothing while the glow stays.
  Drawn in code, so no files are added. **About 30 minutes for both.**
- **Missing glow on a decade's top Our Father bead:** a picture test showed the cause. The glow's wash turned the
  dark Our Father bead a dull grey and its halo sat behind the bead and the hand. The glow now also draws a bright
  rim around the bead, which shows on dark beads, and it rides with the hand from bead to bead.

## 9. Mystery art (Jason's locks, 2026-12-17)

A saved **Mystery art** choice in the sound panel:

- **Framed:** today's look (the gilt frame in the card).
- **Title card (default):** no frame. The painting fills the card, softened, aimed at its top portion, under a wash
  of the card colour that is strongest on the left, where the text is.
- **Full screen:** the card stays plain with no frame. The painting fills the area from just below the card to just
  above the play controls, 12 px in from the sides. It's zoomed to fill top to bottom (cropped at the sides, shifted to
  keep the figure), faded to clear on all four edges, with no border. The prayer panel becomes see-through (opacity
  0.8 to 0.4). The painting is tinted toward the theme's page colour, so it reads as a wash on light, Seasonal and
  dark themes alike.

**Design.** `mystery_wash.dart` (`MysteryWash`, `PageWash`; the blur is clipped to its box, which removes the grey
edge lines from the mock-up). The prayer box moved from `rosary_screen.dart` to `rosary_texts.dart` to keep the
screen under 500 lines. In Title card mode the card's gold double border stays on top of the painting. Stills on a light, Seasonal and dark theme go into the build check. **About 1 hour.**

## 10. Closing Sign of the Cross

After the last closing prayer, the hand goes back to holding the crucifix and the Sign of the Cross is prayed. Then
Begin again and Exit appear. That's one Pray step (view 0, node -1) before the final Stage step. **About 15 minutes.**

## Tests and checks

Each item comes with a test (covenant rule 6): step-list tests for 1 and 10; a reader test for 2 (the shown text
is unchanged, the spoken text has the comma); an offset-mapping test for 3; settings save-and-load tests for 1, 3, 5
and 9; camera-fit tests for 6. Pictures for 7, 8 and 9 come from picture tests, never a desktop run. Then the
emulator, with a warning in the thread before I touch it. `BUILD_NUMBER` goes up by 1.

**Total: about 8 to 9 hours of work**, one pull request.
