# Rosary: praying screen — requirements (draft)

Status: **approved** by Jason · 2026-12-15 12:25; closing/optional prayers and glow added 2026-12-16 from his rules · C3b. To be merged into `specs/requirements.md` as R23 with the build.
Related: mock-ups in `~/AI/Missal_App/Rosary/prayer_screen_mockups/` (boards 1–5) · renderer reference `Rosary/pilot_B/tools/render_poc/compose_final.py`.

## Terms used below

| Term | Meaning |
| --- | --- |
| Praying screen | The screen you pray from: one prayer at a time, the rosary picture moving with you. |
| Rosary picture | The rosary drawn by the phone from its parts (beads, chain, centre medal, crucifix), as in the Python renderer. |
| Pendant | The short strand from the centre medal down to the crucifix (the opening prayers). |
| Current bead | The bead of the prayer on screen. |
| Marker | What shows the current bead: the **hand** (holder at start/end, pointer while praying) or a plain **line pointer** (a gold arrow). |
| Highlight | The extra emphasis on the current bead: focus pull + glint, halo, or lift. |
| Mystery group | Joyful, Sorrowful, Glorious or Luminous, by weekday. |
| Dedication | The person or intention the user offers this rosary for (typed by the user). |
| Transport row | Back, Read aloud (play/pause), Next buttons at the foot. |
| Speech A | Read aloud with the phone's own voices (Android/iOS text-to-speech through the `flutter_tts` package). English only. Jason 2026-12-15: build now; may be permanent for English. |
| Speech B | Pre-recorded voices (Google Cloud), including Latin. Later. |
| Stage mode | Stacked layout with no prayer box: the title box on top, the whole rosary fully visible, pinned and fit to the width: dead centre of the screen during the opening (Sign of the Cross, "Opening prayers" title and reading), and with its centre about 2/3 down at the mystery announcements. It never moves within a phase, whatever the title box's size (Jason). Used for the start and each announcement. |
| Pray mode | Side by side: a borderless prayer box on the left, at most 60% of the width (maybe less), about 65% opacity; the rosary sized so a whole view (pendant or decade) fits between the title box and the controls, then scrolled per "Hand track", with the bead line centred in the remaining right 40%, hand partly off screen. All rosary movement happens in this mode. |
| Mystery picture | One per mystery, in a square gilt museum frame (Jason), at the right of the mystery name and verse; the group name and a gold line run full width above it, and the fruit runs on one full-width line below. |
| Rosary view | One of the six drawn configurations: the opening pendant, then decades 1–5. |
| Hand track | Pray-mode motion (Jason, 11:21). The hand moves on a vertical track from **bottom stop** = top of the controls − BUFFER up to **top stop** = bottom of the title box + BUFFER (BUFFER ≈ 50 px, the same at both ends). It moves in equal steps: step = track height ÷ (nodes in the section − 1); 12 nodes in a decade view, 8 in the opening. The rosary scrolls the other way just enough to keep the current node under the hand. On the section's first node (a decade's bottom Our Father bead) both sit at the bottom stop. |
| Theme parts | The app's own pieces: `RaisedSurface`, `ThemedPanel`, `ControlFace`/`RoundButton`, `MarkedDivider`, `ThemedBackground`, `CornerOrnaments`, tokens. |

## How a typical Android/iPhone rosary app does it

Most rosary apps show (from general knowledge, not a fresh survey): mystery title and a picture or art, the prayer text, a bead or decade progress strip, and **audio that reads the prayers** with play/pause and skip. Navigation is tap-to-advance or Next. The visual is usually a static image or a simple bead strip, not a drawn 3-D rosary. **We differ** by drawing the user's own chosen rosary with a hand, which is our signature feature. Audio is the norm in this category. Jason decided (2026-12-15): Speech A (phone voices, English) in this build; Speech B (pre-recorded, incl. Latin) later, behind the same button.

## Requirements (EARS)

1. The praying screen shall run the flow in the table "Praying flow" below, switching between Stage mode and Pray mode with a zoom-and-pan of the rosary and a fade of the text (no hard cuts).
2. The prayer text shall follow the existing Latin/English setting (`LatinMode`: Latin, English, side by side, stacked) and the text-size setting, as the Library prayers do.
2a. Where a mystery is announced, the title box shall show the mystery picture, the verse and "The fruit of the mystery".
3. The prayer box shall show the prayer's name and a counter ("Hail Mary · 1 of 3", "3 of 10"); the Hail Mary text stays in place and only the counter changes (D5).
3a. The prayer box shall show one prayer at a time; the next prayer replaces it with a fast fade (about 200 ms), never by scrolling in from below. A repeated Hail Mary keeps its text in place and only its counter changes (×1, ×2 … ×10) (Jason, 11:01).
3b. When one prayer is longer than the box (for example the Creed in Latin and English), that prayer alone shall scroll inside the box: automatically while reading aloud, otherwise by drag or the up/down buttons, as on the Mass screen (Jason, 11:14).
4. When the user taps Next (or the rosary picture), the app shall move to the next prayer, and the hand shall move one equal step up its track and the rosary shall scroll to keep the current node under it ("Hand track"). Back goes one prayer back.
4a. Decade views 2–5 shall show an Our Father bead at the bottom as well as at the top (decade 5: the medal at the top), so the view changes to the next decade at the announcement, before its Our Father (Jason's preferred order; a change to the current decade design).
5. Where the marker option is **Hand**, the holder hand shall sit behind the crucifix at the start and the end, and the pointer hand shall hold the current bead (fingers behind, thumb in front; constant hand sizes, locked 2026-12-15).
6. Where the marker option is **Line pointer**, a gold arrow in the theme's accent shall point at the current bead, and no hand is drawn.
7. The current bead shall carry the highlight chosen by Jason (board 2), in both themes.
8. The rosary picture shall follow the light/dark theme (cream paper or dark backdrop, contrast-aware loop shadow on light).
9. The screen shall be built from the app's theme parts only; no new colours outside `tokens.dart`.
10. The transport row shall hold Back, Read aloud and Next.
11. When the user taps Read aloud, the app shall read the current prayer's English text with the phone's voice (Speech A), and move to the next prayer when it ends, until paused. Tapping again pauses.
12. While reading aloud in Latin-only mode, the app shall still read the English text (phone voices cannot read Church Latin well); Latin waits for Speech B.
13. The reading code shall sit behind one small speech interface, so Speech B (recorded files) can replace or join it without changing the screen.
14. The first build shall use rosary sheet 18 only, fixed (choosing a rosary comes in step 4).
15. If the dedication is empty, then its line shall be left out.
16. After decade 5 the app shall lead three mandatory closing prayers at the opening view, with the medal pointed to (or held) and glowing: the Hail Holy Queen; "Pray for us, O holy Mother of God. / That we may be made worthy of the promises of Christ."; and the Rosary Prayer ("O God, whose only-begotten Son…") (Jason, 2026-12-16).
17. Where switched on in Rosary settings, the app shall then lead each optional prayer in this order: the Memorare, the Prayer to St Michael the Archangel, the Prayer of St Gertrude, the Prayer for the Faithful Dead. Each has its own on/off switch (Jason, 2026-12-16).
18. Every non-bead step (the crucifix, a prayer on the chain between beads, the medal) shall glow and be pointed to, like a bead (Jason, 2026-12-16).


## Nodes per section (Jason, 11:28)

| Section | Nodes (hand stops, bottom to top) |
| --- | --- |
| Opening (8) | crucifix (Sign of the Cross, Creed) · Our Father bead · Hail Mary ×3 · chain center (Glory Be, First Mystery announcement) · second Our Father bead (First Mystery's Our Father) · medal (closing prayers) (Jason 2026-12-21) |
| Decade (13 in 1–4; 12 in 5) | bottom medal/Our Father bead · Hail Mary ×10 · chain center above 10th Ave (Glory Be, Fatima Prayer) · top Our Father bead (decades 1–4) (Jason 2026-12-21) |

## Praying flow (Jason, 2026-12-15)

| # | Moment | Mode | Rosary view | Marker | Title box | Prayer box |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Start (K1) | Stage | Opening | Holder behind crucifix | Hidden (app bar title only) | Hidden |
| 2 | Opening announced (K2) | Stage | Opening | Holder | "Opening prayers" + verse (read aloud) | Hidden |
| 3 | After a pause: Sign of the Cross, Apostles' Creed (K3) | Pray | Opening, zoomed | Pointer beside the crucifix, moved right so it does not touch it (Jason 11:39) | Slim: group + section | Fades in |
| 4 | Our Father, 3 Hail Marys (Faith, Hope, Charity) (K4), Glory Be on the chain center between the 3rd Ave and 2nd Our Father | Pray | Opening | Pointer on each node (hand track) | Slim | Prayer + counter |
| 5 | First Mystery announced (K5) | Stage | Opening | Pointer stays on that chain center | "First Mystery: …" + verse + fruit of the mystery | Hidden |
| 6 | Our Father (first of decade 1) | Pray | Opening | Pointer on the 2nd Our Father bead, glowing (Jason 2026-12-21) | Full | Our Father |
| 7 | Decade 1 | Pray | **Decade 1** (direct crossfade from Opening) | Pointer glides down to 1st Ave, climbs through 10th Ave, then chain center above 10th Ave | Full (name, verse, fruit, picture) | Hail Mary ×1–×10, then Glory Be and Fatima Prayer on the chain center above 10th Ave |
| 8 | Next mystery announced | Stage | Next decade view, Our Father bead at the bottom | Pointer on that bead | "Second Mystery: …" + verse + fruit | Hidden |
| 9 | Our Father, decade, Glory Be … | Pray | Same decade | As 7 (bottom Our Father, 10 Aves, chain center above 10th Ave) | Full | As 7 |
| 10 | After decade 5: Hail Holy Queen; "Pray for us, O holy Mother of God…"; the Rosary Prayer (all mandatory); then the optional prayers switched on in Settings | Pray | Opening (direct crossfade, no zoom out) | Pointer glides onto the medal, glowing and flaring | "Closing prayers" | One prayer at a time |
| 11 | End | Stage | Opening | Holder behind the crucifix | "Closing prayers" | Hidden |

Rows 8–9 repeat for mysteries 2–5. Music under the announcements is out of scope for now.

## Decisions for Jason

| # | Decision | Options | Recommendation |
| --- | --- | --- | --- |
| D1 | Layout | **Decided (Jason):** Stage = A Stacked, Pray = C Side by side with a translucent borderless box; B dropped. Hail Mary = one copy + counter (D5 decided). | — |
| D7 | Mystery pictures (20) | **Done (Jason 2026-12-15):** 20 painterly images he made, in `Rosary/mystery_art/<group>/<n>_<name>.png` (1254 px square; centre-cropped to the frame). | — |
| D8 | Holder hand covering the dedication line | Solved by the dead-centre opening anchor (Jason 10:56). | — |
| D2 | Current-bead highlight | **Decided: mild spotlight, strength 2 Medium** (board 11; Jason 2026-12-16). Dark: warm pool of light; light: surround dims slightly, pool lightens. No blur. | — |
| D3 | Marker default | **Decided (Jason 11:28): Hand** default; line pointer in Settings. | — |
| D5 | Hail Mary ×10 | **Decided (Jason): one copy + counter 1–10.** | — |
| D6 | Hand during Glory Be / Fatima Prayer | **Stay on the 10th Ave** · move to the chain above | **Stay**: no extra position to draw. |
| D4 | Bible verse translation | **Decided (Jason 11:28): the current US text (NABRE), as at Mass.** Licence: NABRE is copyright CCD/USCCB; per covenant rule 9 the verses live in the licensed content pack, not app code; permission status to be checked with the licensing thread. | — |

## Build effort, the two modes (rough)

| Piece | Effort | Notes |
| --- | --- | --- |
| Stage + Pray layouts | 1× (Column, Stack) | ~250 lines, theme parts only. |
| Zoom-and-pan between modes, text fades | +0.5× | One animated camera transform over the rosary layers. |
| Camera follow per bead | +0.3× | Bead positions come from the renderer's curve. |
| Decade views with an Our Father bead at both ends | +0.5× (renderer) | Change to the fixed decade geometry; 5 views + opening. |

## Feasibility (5 = no problem, 0 = impossible)

| Capability | Score | Why |
| --- | --- | --- |
| Screen layout with theme parts | 5 | The mock-ups are already real Flutter widgets (rendered by a test). |
| Drawing the rosary on the phone (warp, blur, depth) | 3 | Proven in Python; Flutter port of the mesh warp and blur levels still to do. |
| Hand marker with thumb in front | 4 | Three image layers in order; simple in Flutter. |
| Line pointer | 5 | A few painted lines. |
| Focus pull + glint | 4 | Blur layer + a painted glint; cost measured on a real phone later. |
| Moving the marker bead to bead with an animation | 4 | Bead positions come from the renderer's curve. |
| Stage/Pray switch as one zoom-and-pan | 4 | Standard Flutter animation of a transform; the rosary is drawn once and cached. |
| Decade views (not drawn yet) | 3 | The Python renderer does the pendant only so far. |
| Speech A: phone voices, English, auto-advance | 4 | `flutter_tts` is standard; voice quality depends on the phone. Adds one package, well under 1 MB to the app (estimate). |
| Speech B later: recorded voices incl. Latin | 4 | Same button and interface; files add size (to be measured). |

## Open for later steps (not this one)

- App size of the parts: PNG ~29 MB vs WebP ~6–9 MB (estimate). Your call in the Flutter build plan (step 2).
- The decade views are not drawn yet; the key frames (boards 4–5) show the opening pendant only.

## Build 17 (Jason 2026-12-17)

Opening prayers, the speech fix, the word highlight, sharper launch pictures, the sound panel layout and voice
picker, the announcement zoom, fingers behind the forward loop, the glow and lens flare, the mystery art choice and
the closing Sign of the Cross: requirements in `build-17.md`.

## Build 19 (Jason 2026-12-17/18)

The voice picker cleanup, the "us sinners" break, mystery art changing at once, the decade hand start, the glow
on the bead, and the launch screen redesign with its expand window and AI Voice Mode: `build-19.md`.
