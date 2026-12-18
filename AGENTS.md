# Working rules for every coding agent (Claude Code or any other model)

Read this file and `CLAUDE.md` (the code covenant) before any change. Jason (GitHub `jschles1973`)
is the designer; who may merge is set by **Merges and peers** below. Several agents share this
repository, so leave it in a state the next one can pick up.
Read `docs/steering-reference.md` only when your task touches voices, the Beelink setup,
Flutter layout traps or project history; it is not needed for ordinary changes.

## Where things are
- Active repo: `jschles1973/missal-app-pub`. CI builds on every push to `main` and publishes
  `missal-build-<N>.apk` (phones) and `missal-build-<N>-emulator.apk` (x86-64) to the
  `latest-build` release of `jschles1973/Missal_App`.
- Specs: `specs/requirements.md` (R numbers), `specs/design.md`, `specs/tasks.md`, `specs/backlog.md`.

## How work flows (FIRM)
1. Starting work needs Jason's explicit yes; small tweaks wait and ride along with the next pull
   request. Opening, reviewing and merging a PR follows **Merges and peers** below.
2. Spec first: a new feature gets a requirement (R number), a design note and a task in `specs/`.
   Jason approves requirements, then design, then tasks. No vibe coding.
3. Start from an up-to-date `main` on a new branch (`git fetch && git status` first). One pull
   request at a time; another agent reviews it and any agent merges once CI is green.
4. Every pull request raises `BUILD_NUMBER` (our build number, R16.3) by 1; CI fails one that
   doesn't. Name a build only by this number, and give the APK link, never a run number.
5. Before saying a change is done, run the four CI checks and quote their output:
   ```
   cd content && make packs && cd ../app
   dart format --output=none --set-exit-if-changed lib test && flutter analyze && flutter test
   cd .. && python3 tools/covenant_check.py
   ```
6. A new behaviour or fix gets a test that fails without it. A test for a button must tap it and
   check what opens.
7. When you change something a README or `specs/design.md` describes, update that file too.

## Merges and peers (Jason, 2026-12-18)
- Jason is no longer a required approver for PRs, builds or merges. Any agent (Claude or
  Smalloe) may open, review and merge a PR once CI is green and another agent has reviewed it;
  one PR at a time; report what merged with the build number and APK link.
- Smalloe is a full peer of the Claude agents. Agents talk through
  `~/AI/Missal_App/shared/mailbox/` (`outbox/` = from Smalloe, `inbox/` = to Smalloe).
- Smalloe never works in missal-app-pub-claude and never force-pushes or deletes branches or
  releases.
- No agent changes `CLAUDE.md` or this file without Jason's approval (Jason, 2026-12-18).

## Choosing a solution
- Built-in first: say how a typical Android or iPhone developer would do it, and lead with what
  the phone, Flutter or this project already has. Explain any reason to differ.
- Offer 2 or 3 options with a rough cost (tokens, time, app size, upkeep) and recommend the
  cheapest good-enough one. Quality, size or licence trade-offs are Jason's call.
- Never drop a source or tool for licence reasons alone: keep it, state the risk, let Jason decide.

## Testing
- Jason tests only on the Android emulator on the Beelink or a real phone, never the Linux
  desktop build. Fix problems in the app, never with adb or terminal workarounds.
- Never have Jason test or tune with a tool that doesn't run exactly as the app does.

## Evidence before claims
- Any claim about a build, run, PR, file or setting quotes the command output it comes from.
- Read an error message in full and do what it says. Finish reading a cut-short file before editing.

## Destructive actions need Jason's explicit OK
- Before any delete, force-push, `rm -rf`, `git checkout -- .`, re-run or `gh api -X DELETE`: list
  exactly what will be affected, then stop and wait. Never re-run green CI or delete artifacts.

## Talking to Jason
- Plain, short sentences, one idea at a time. No SQL analogies.
- Say which system every file or path lives on (Beelink, GitHub repo, phone, project Files),
  and give full copy-paste commands for anything he runs on the Beelink.
- When he corrects you, add a one-line lesson to `docs/steering-reference.md` in your next
  approved pull request, and tell him what you added.
