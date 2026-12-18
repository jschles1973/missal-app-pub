# Rosary: praying screen — design (draft)

Status: **approved** by Jason 2026-12-16 (A); updated the same day with his closing-prayer rules, B1 (pre-rendered rosary 18) and C2 (spotlight medium) · C3b. Follows the approved [requirements](requirements.md). Merges into `specs/design.md` with the build.

## Terms used below

| Term | Meaning |
| --- | --- |
| Step | One moment of the rosary: which prayer, which node the hand is on, Stage or Pray mode, which view. The whole rosary is a fixed list of about 80 steps. |
| View | One of the six drawn rosary configurations: opening pendant, decades 1–5 (from the renderer thread). |
| Layer | One transparent picture of a view: background (far loop, blurred), foreground (sharp strand). The hand goes between them. |
| Node | A hand stop in a view: 8 in the opening, 12 in a decade (requirements, "Nodes per section"). |
| Camera | The one transform (scale + offset) that places the rosary layers on screen; animated between Stage and Pray. |
| Speech | The read-aloud service behind one small interface: phone voices now (flutter_tts), recorded voices later. |

## How a typical Android/iPhone developer builds this

A step list (state machine) drives the screen; the picture is a `Stack` of images moved by an `AnimatedBuilder` (Flutter) or `ZStack` with `withAnimation` (SwiftUI); text swaps with `AnimatedSwitcher`; read-aloud with the platform TTS engine (`flutter_tts` wraps both Android TextToSpeech and iOS AVSpeechSynthesizer). We do the same. The only unusual part is our rosary picture, which is pre-rendered layers plus a hand, not a single image.

## Where the code goes (covenant: features under `app/lib/features/`, files ≤ 500 lines)

| File | Job | Size (est.) |
| --- | --- | --- |
| `domain/rosary_steps.dart` | Plain Dart: builds the ordered step list from the day's mystery group (Mon/Sat Joyful … per the rubric), opening, 5 decades, closing. No Flutter. | ~200 |
| `domain/hand_track.dart` | Plain Dart: hand track and counter-scroll maths (bottom stop, top stop, equal steps, rosary offset). | ~80 |
| `features/rosary/rosary_screen.dart` | The screen: holds the current step, Back/Next/Read aloud, picks Stage or Pray layout, runs the transitions. | ~250 |
| `features/rosary/title_box.dart` | Title box: group, gold line, mystery name + verse beside the framed picture, fruit line (museum frame). | ~150 |
| `features/rosary/prayer_box.dart` | Prayer box: SoftPanel ground (80%, feathered), prayer text per `LatinMode`, ×n counter, fade between prayers, scroll only inside a too-long prayer. | ~200 |
| `features/rosary/rosary_picture.dart` | The picture: background layer, fingers, foreground layer, thumb, spotlight; camera transform; crossfade between views; line-pointer option. | ~250 |
| `data/rosary_views.dart` | Loads each view's layers and geometry (node positions, extent) from assets. | ~120 |
| `platform/speech.dart` | `Speech` interface + `PhoneSpeech` (flutter_tts): speak, pause, on-finished → Next. | ~100 |
| `state/settings.dart` (edit) | New settings: marker = hand / line pointer; four optional closing prayers on/off (Memorare, St Michael, St Gertrude, Faithful Dead). | +25 |
| `features/rosary/rosary_settings.dart` | The Rosary settings group, in the app's ThemedPanel style, opened from the gear. | ~120 |

Texts: prayers come from the existing core pack (`prayer`, `prayer_line`): Hail Holy Queen with its versicle ("Pray for us…"), the Rosary Prayer, Memorare, St Michael, Eternal Rest are already there. **To add to the pack:** the Prayer of St Gertrude (public domain, English; no traditional Latin). I'm reading "Prayer for the Faithful Dead" as Eternal Rest unless Jason says otherwise. Mystery names, fruits and verse references live in a data file `content/rosary/mysteries.json`; the NABRE verse texts go in the licensed content pack (covenant rule 9), never in code. Pictures: `assets/rosary/mysteries/<group>/<n>.webp` (from `Rosary/mystery_art/`).

## The picture, step by step

1. **Layers come from the renderer thread**, one background and one foreground per view and theme, plus a geometry file (node positions on the canvas, extent, line x). This build uses sheet 18 only.
2. **Draw order:** background → spotlight (strength 2 Medium; on every node, bead or not: crucifix, chain step, medal) → pointer fingers → foreground → thumb. With the line pointer: background → spotlight → foreground → arrow.
3. **Stage mode camera:** fit the canvas width to the screen; rosary centre at 1/2 the screen height in the opening, 2/3 at announcements; never moves within a phase.
4. **Pray mode camera:** scale so a whole view fits the hand track; x so the bead line sits in the middle of the right 40%; y from the hand-track rule: the hand is at `bottom − i × step`, the rosary offset puts node *i* under it.
5. **Transitions:** Stage ↔ Pray = the camera animates (about 600 ms, ease in/out) and the prayer box fades; view change (e.g. decade 1 → 2) = 400 ms crossfade of the layers while the hand slides to the new first node; prayer change = 200 ms text fade.

## Options for shipping the rosary pictures (first build: sheet 18 only)

| Option | How | App size (est.) | Effort | Notes |
| --- | --- | --- | --- | --- |
| **A. Pre-rendered layers (recommended now)** | Python renders 6 views × 2 layers × 2 themes; the app shows them. | sheet 18 ≈ 3–5 MB PNG, ≈ 1–2 MB WebP | Lowest | Matches what you approved in Python exactly. |
| B. Renderer in the app | Port the warp/blur renderer to Dart, draw from parts on the phone, cache. | parts ≈ 29 MB PNG / 6–9 MB WebP for all sheets | ~3× A | Needed later for the Choose/Customize step (users pick parts). |
| C. A now, B in step 4 | Ship A for this build; port the renderer when customizing arrives. | as A, then B | A now | **Recommended**: fastest to a working screen; nothing thrown away (B reuses the same geometry). |

**Your call (from the coordinator's list): PNG vs WebP.** WebP is about a third of the size with no visible loss at these sizes; PNG is simpler to inspect. I recommend WebP.

## Speech (option A — to reconfirm: read-aloud was removed from the app on Dec 14)

`flutter_tts` reads the English text of the current prayer; when it finishes, the screen moves to the next step and reads on until paused. A repeated Hail Mary is read again each time. Latin-only mode still reads English. Recorded voices (option B, later) implement the same `Speech` interface. Package size: small (well under 1 MB, estimate).

## Tests (covenant rule 6)

| Test | Checks |
| --- | --- |
| `rosary_steps_test` | Step count and order; 8 opening nodes, 12 per decade; mystery group by weekday; Glory Be on the top Our Father bead; first Our Father of decade 1 on the decade-1 view at the medal; three mandatory closing prayers at the medal; optional prayers only when switched on, in order. |
| `hand_track_test` | Hand at bottom stop on node 0, top stop on the last node; equal steps; the current node always under the hand; nothing below the controls. |
| `rosary_screen_test` | Stage ↔ Pray switching per the flow table; title box full in decades; prayer box one prayer at a time; ×n counter. |
| `prayer_box_test` | Long prayer scrolls inside the box; a new prayer never scrolls in. |
| Golden images | Light and dark, opening and decade, against the approved mock-ups (reference: K4 dark). |

## Feasibility (5 = no problem, 0 = impossible)

| Capability | Score | Why |
| --- | --- | --- |
| Step list, layouts, title box, prayer box | 5 | Plain Flutter with the app's own theme parts; already mocked as real widgets. |
| Camera and hand-track animation | 5 | One animated transform; maths is small and testable. |
| Layer crossfade between views | 5 | Two images fading. |
| Spotlight | 5 | A painted radial gradient. |
| Read aloud with phone voices | 4 | Standard plugin; voice quality varies by phone. |
| Decade views looking right | 3 | Depends on the renderer thread's results. |
| On-device renderer (option B, later) | 3 | Mesh warp + blur levels in Dart; speed on a real phone unmeasured. |

## Open

- The build waits for the renderer thread's six views of sheet 18.

## Build 17 (Jason 2026-12-17)

Design of each Build 17 item, with its files: `build-17.md`.

## Build 19 (Jason 2026-12-17/18)

Design of each Build 19 item, with its files: `build-19.md`.
