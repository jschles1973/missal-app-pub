# Steering reference (read on demand)

Moved out of `CLAUDE.md` and `AGENTS.md` to keep them short. Read the section that matches
your task; add new one-line lessons here, not to the main files.

## Beelink (Jason's PC, Pop!_OS)
- Python 3.10, so content code stays 3.10-compatible.
- Clone: `~/AI/Missal_App/missal-app-pub` (needs `git-crypt unlock` once). The older
  `~/AI/Missal_App/Missal_App` is the private repo and is stale.
- Emulator: AVD `missal` (Pixel 7, API 35). Start `emulator -avd missal &`, then
  `adb install -r ~/Downloads/missal-build-N.apk` (APK from the `latest-build` release).
- Git commits use Jason's name: `git config user.name` and `user.email` must be set.

## Voices
- Kokoro is unfit for singing or chant. It takes no per-syllable durations, so putting it on
  notes means overriding its pitch and loudness, which erases each voice's character (Nicola,
  Alex and Santa ended up sounding alike); it also needed heavy leveling (loud S sounds) and
  forced held final consonants (clicks). Piper (Riccardo) takes durations directly and sang
  cleanly with per-note pitch, so chant and singing use Piper only. Kokoro is for speech.
- Every voice sample offered to Jason must be reproducible in the app; say the cost when offering.

## Flutter traps seen here
- In a `Stack`, later children sit on top and take taps first. A button drawn before a
  full-screen `ListView` never gets tapped (the main-menu gear bug, 2026-11-27).
- Files copied out of /mnt/project-files gain extra picture metadata (C2PA); copy theme
  pictures from the original upload or zip instead.

## Evidence lessons
- A workflow run number (e.g. #163) is not a PR number (e.g. #67).
- "Artifact storage quota has been hit ... recalculated every 6-12 hours" means wait; deleting
  more will not help at once.

## History
- Full project history: `Harness_Handoff_Missal.md` (568 lines; read only when asked).

## Lessons from Jason (rosary, 2026-12-16)
- Sound under spoken prayer is never sung: words clash with the user's own prayer; ambient instrumental only.
- Don't steer the phone voice with added commas: it pauses there ("pray for us, sinners"); respell words only ("leed").
- A local emulator APK (`flutter build apk --release --target-platform android-x64`) has version code 1 and the debug key: it needs an uninstall of the CI build first; prefer the CI build.
- The rosary's praying zoom is fixed (the opening's scale); never fit it to the space under a card (Jason asked three times).
- Android kills background apps that use over 25% CPU: never draw rosary views in the background; read why an app ended with `adb shell dumpsys activity exit-info <package>`.
- UI conventions are fixed in `specs/style-guide.md` §9 (launch screens) and §10 (Home button): read them before any new screen.
- Follow Jason's mock-up exactly: Home sits left of the back arrow, and the Mass keeps its divider between the day strip and the day card.
- Say before driving the emulator (install, launch, taps): Jason may be using it, and an install closes the app like a crash.
- Mock-ups must show what Jason named (the top of the painting, no borders): check the still before sending it; clip any blurred image to its box (Jason, 2026-12-17).

## Lessons from Jason (merges, 2026-12-18)
- Don't wait for Jason's yes on a merge: with CI green and another agent's review, merge it yourself and report the build number and APK link; agents coordinate in `~/AI/Missal_App/shared/mailbox/`.

## Lessons from Jason (rosary voice, 2026-12-19)
- How the voice reads is fixed only in `responses.json`'s `say` map ("pray for uh sinners", ". Amen" -> ", Amen"); never change the prayer text on screen — readers must see the official wording (with C1).
- The 2026-12-16 no-added-comma rule has one exception Jason asked for: a comma before "Amen", where the full stop made the voice stop dead.

## Lessons from Jason (rosary hand, 2026-12-20 / 2026-12-21)
- Before explaining where the hand points, read the step list (`rosary_steps.dart`) and node order (`intro_layout.dart`, `decade_layout.dart`).
- Opening Glory Be and First Mystery announcement point to the chain center between the 3rd Ave and 2nd Pater (`view 0, node 5`), First Mystery Our Father points to the 2nd Pater (`view 0, node 6`), then Decade 1 starts at Ave 1 (`view 1, node 1`); every decade's Glory Be and Fatima Prayer point to the chain center above the 10th Ave (`node 11`) (Jason, 2026-12-21).
