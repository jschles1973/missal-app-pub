# Working rules for every coding agent (Claude Code, Kilo, AiderDesk, any model)

Read this file and `CLAUDE.md` (the code covenant) before any change. Jason (GitHub `jschles1973`)
is the designer and the only one who approves and merges. Several agents share this repository,
so leave it in a state the next one can pick up.

## Where things are
- GitHub: `jschles1973/Missal_App`. `main` is the released app; CI builds the APK on every push to
  `main` and publishes it to the `latest-build` release as `missal-build-<our build number>.apk` (phones, arm64) and `missal-build-<our build number>-emulator.apk` (x86-64).
- Jason's Beelink clone: `~/AI/Missal_App` (Pop!_OS, Python 3.10, so content code stays
  3.10-compatible).
- Specs: `specs/requirements.md` (R numbers), `specs/design.md`, `specs/tasks.md`, `specs/backlog.md`.
- Handoff notes with the full history: `Harness_Handoff_Missal.md`.

## How work flows (FIRM)
1. Spec first: a new feature or behaviour gets a requirement line (R number), a design note and a
   task in `specs/` in the same change. Jason approves requirements, then design, then tasks.
2. No new branch push, pull request or CI build until Jason himself says "go" for that work.
   Small tweaks wait and ride along with the next approved pull request.
3. Start from an up-to-date `main`: `git fetch origin && git checkout main && git pull`. Never base
   work on an old `claude/project-thread-*` branch; those are finished history.
4. Work on a new branch, never on `main`. One pull request at a time; Jason merges after green CI.
   Every pull request raises `BUILD_NUMBER` (our build number, R16.3) by 1; CI fails one that
   doesn't. Name a build to Jason only by this number, never by a run number or version code.
5. Commit under Jason's name, not "Your Name": `git config user.name` / `user.email` must be set.
6. Before saying a change is done, run all four checks the CI runs, and quote their output:
   ```
   cd app && dart format --output=none --set-exit-if-changed lib test && flutter analyze && flutter test
   cd .. && python3 tools/covenant_check.py
   ```
   `flutter test` needs the content packs: `cd content && make packs` first.
7. A new behaviour or fix gets a test that fails without it. A test for a button must tap it and
   check what opens; checking that the button exists is not enough.
8. When you change something a README or `specs/design.md` describes, update that file too.

## Covenant reminders (details in CLAUDE.md)
- Code files at most 500 lines; functions about 60.
- File header comment at most 4 lines; every other comment, doc comments included, is ONE line.
- Screens live in `app/lib/features/<feature>/`; shared widgets in `app/lib/ui/widgets/`; colors
  and fonts only in `app/lib/ui/theme/tokens.dart` and `app/lib/ui/theme/materials.dart`.

## Flutter traps seen here
- In a `Stack`, later children sit on top and take taps first. A button drawn before a
  full-screen `ListView` never gets tapped (the main-menu gear bug, 2026-11-27).
- Files copied out of /mnt/project-files gain extra picture metadata (C2PA); copy theme
  pictures from the original upload or zip instead.

## Voice engines (Jason, 2026-12-05)
- Kokoro is unfit for singing or chant. It takes no per-syllable durations, so putting it on
  notes means overriding its pitch and loudness, which erases each voice's character (Nicola,
  Alex and Santa ended up sounding alike); it also needed heavy leveling (loud S sounds) and
  forced held final consonants (clicks). Piper (Riccardo) takes durations directly and sang
  cleanly with per-note pitch, so chant and singing use Piper only. Kokoro is for speech.

## Evidence before claims
- Any claim about a build, run, PR, version, file or setting must quote the command output it
  comes from. Never state these from memory.
- A workflow run number (e.g. #163) is not a PR number (e.g. #67).
- Read an error message in full and do what it says. "Artifact storage quota has been hit ...
  recalculated every 6-12 hours" means wait; deleting more will not help at once.
- If a file read comes back cut short, keep reading to the end before editing or concluding.

## Destructive actions need Jason's explicit OK
- Before any delete, force-push, `rm -rf`, `git checkout -- .`, re-run or `gh api -X DELETE`: list
  exactly what will be affected, then stop and wait for Jason's OK.
- Do not re-run green CI runs, and do not delete Actions artifacts or runs.

## Talking to Jason
- Plain, short sentences, one idea at a time. No SQL analogies.
- For any solution offer 2 or 3 options, including what Android, Linux or this project already
  has, with a rough cost (tokens, time, app size, upkeep). Recommend the cheapest good-enough one.
- Give full copy-paste commands for anything he runs on the Beelink.
- When he corrects you or something fails, add a one-line lesson under "Flutter traps" or
  "Evidence" above in your next approved pull request, and tell him what you added.
