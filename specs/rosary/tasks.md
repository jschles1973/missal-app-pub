# Rosary: praying screen — tasks (draft)

Status: **superseded** 2026-12-16 16:30 by Jason's single path (engine port + screen, six rosaries); all ten tasks built in Build 14 except read-aloud B (recorded voices). Original draft: for Jason · 2026-12-16 · C3b. From the approved [requirements](requirements.md) and [design](design.md).
Scope: rosary 18 only, pre-rendered layers (B1), spotlight Medium (C2). Each task ends with its tests passing; nothing is pushed, built or opened as a PR without Jason's go.

## Terms

| Term | Meaning |
| --- | --- |
| Layers | Per view and theme: background (far loop), foreground (sharp strand); WebP. Six views: opening, decades 1–5. |
| Nodes file | `views.json`: each view's node positions on the canvas (crucifix, beads, chain steps, medal), the bead line x and the view's extent. |
| Golden | A saved screenshot a test compares against (light and dark). |

## Tasks

| # | Task | Files | Done when | Size (est.) |
| --- | --- | --- | --- | --- |
| 1 | **Export app assets from the approved renderer** (extends `decades.py`/`compose_final.py`, no new pipeline): for rosary 18 save each view's background and foreground layer (light + dark) as WebP, plus `views.json` with node positions. | `Rosary/pilot_B/tools/render_poc/export_app.py` (small), `app/assets/rosary/18/` | 24 layer files + `views.json` exist; a contact sheet of them matches the gallery; total size reported. | S |
| 2 | **Mystery data**: names, fruits, NABRE verse references; verse texts into the licensed pack; mystery pictures cropped to the frame, WebP. Add the Prayer of St Gertrude to the core pack. | `content/rosary/mysteries.json`, pack build, `app/assets/rosary/mysteries/` | Pack tests pass; 20 pictures present. | S |
| 3 | **Step list** (plain Dart): opening (8 nodes), 5 decades (12 nodes), decade-1 Our Father on the decade-1 view at the medal, 3 mandatory closing prayers at the medal, optional prayers by setting, holder at start and end; mystery group by weekday. | `lib/domain/rosary_steps.dart`, `test/rosary_steps_test.dart` | Tests for count, order, views, nodes, optional prayers. | M |
| 4 | **Hand track maths** (plain Dart): bottom/top stops with BUFFER 50, equal steps, counter-scroll offset, Stage anchors (½ opening, ⅔ announcements). | `lib/domain/hand_track.dart`, `test/hand_track_test.dart` | Node always under the hand; nothing enters the control area; first node at the bottom stop. | S |
| 5 | **Settings**: marker (hand / line pointer); 4 optional-prayer switches; Rosary settings group in ThemedPanel style. | `lib/state/settings.dart`, `lib/features/rosary/rosary_settings.dart`, test | Settings saved and restored; test passes. | S |
| 6 | **Title box** (group, gold line, name + verse beside the museum-framed picture, fruit line) and **prayer box** (SoftPanel 80% feathered, one prayer at a time, ×n counter, 200 ms fade, scroll only inside a too-long prayer, Latin/English per setting). | `lib/features/rosary/title_box.dart`, `prayer_box.dart`, tests | Widget tests + goldens match boards 8 and 9. | M |
| 7 | **Rosary picture**: layers, spotlight Medium on every node, pointer fingers/thumb (or line pointer), holder at start/end, crucifix pointer offset right (no touch), camera for Stage/Pray, crossfade between views. | `lib/features/rosary/rosary_picture.dart`, `lib/data/rosary_views.dart`, tests | Goldens of K1–K5 and a decade frame in both themes; reference K4 dark. | L |
| 8 | **Screen**: step state, Back/Next, Stage ↔ Pray transitions (600 ms), dedication line, menu entry (Library shelf "Rosary" goes live). | `lib/features/rosary/rosary_screen.dart`, `library_screen.dart` edit, tests | The whole rosary can be stepped start to end in a test; screen opens from the Library. | M |
| 9 | **Read-aloud** — only if Jason reconfirms (D): `flutter_tts`, English, auto-advance, behind the `Speech` interface. Otherwise the Play slot stays empty. | `lib/platform/speech.dart`, pubspec, test | Speaks and advances in a test with a fake engine. | S |
| 10 | **Checks and docs**: formatter, analyzer, all tests, covenant check; merge the spec into `specs/requirements.md` (R23) and `specs/design.md`; raise BUILD_NUMBER. | specs, `BUILD_NUMBER` | Everything green locally. Then ask Jason for go to push, PR and build. | S |

S ≈ under an hour of my time, M ≈ 1–2 hours, L ≈ 2–4 hours (rough). App size added: about 2–4 MB (layers + pictures as WebP, estimate; task 1 reports the real figure).

## Order and checkpoints

Tasks 1–2 (assets) and 3–5 (logic) can go in either order; 6–8 need them. I'll show you goldens after task 7 before wiring the full screen in task 8.

## Build 17 (Jason 2026-12-17, done in one pull request)

- [x] 1 Opening prayers screen and intentions switch
- [x] 2 Speech: "pray for us, sinners" (to confirm by ear)
- [x] 3 Word highlight and its switch
- [x] 4 Launch pictures at twice the size
- [x] 5 Sound panel layout, voice picker, Style and Mystery art
- [x] 6 Announcement zoom fits the whole rosary and hand
- [x] 7 Fingers behind the loop where it comes forward
- [x] 8 Glow timing, white glow on light themes, lens flare, rim on dark beads
- [x] 9 Mystery art: Framed, Title card, Full screen
- [x] 10 Closing Sign of the Cross

## Build 19 (Jason 2026-12-18, one pull request)

- [x] 1 Voice picker: one entry per voice, installed only
- [x] 2 "us sinners": no added pause, read as written
- [x] 3 Mystery art changes show at once
- [x] 4 Decades: the hand starts higher, ends where it did
- [x] 5 Glow and flare on the bead, not the finger
- [x] 6 Launch screen redesign, expand window, AI Voice Mode
