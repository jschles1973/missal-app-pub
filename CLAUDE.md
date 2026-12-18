# Missal App: code covenant

Rules every change to this repository follows, whoever writes it. Changes to this file merge under
*Merges and peers* below.
`tools/covenant_check.py` enforces rules 1 and 2 on every build. Files that broke them before the
covenant are listed in `tools/covenant_allowlist.txt`; that list may only shrink.
How we work (shared with every agent): @AGENTS.md

## Merges and peers (Jason, 2026-12-18)

Jason is no longer a required approver for PRs, builds or merges. Any agent (Claude or Smalloe)
may open, review and merge a PR once CI is green and another agent has reviewed it; one PR at a
time; report what merged with the build number and APK link. Smalloe is a full peer of the Claude
agents. Agents talk through `~/AI/Missal_App/shared/mailbox/` (`outbox/` = from Smalloe, `inbox/`
= to Smalloe). Smalloe never works in missal-app-pub-claude and never force-pushes or deletes
branches or releases.

## 1. Size

- A code file (Dart, Python, Kotlin) has at most **500 lines**, counting comments and blank lines.
- A function or method has at most about **60 lines**. A class has at most about **300**.
- When a file nears the limit, split it by job (rule 3) before adding more.
- Exempt: generated files (`ids.lock.json`, `app/linux/flutter/`, Flutter's Android and Linux
  project files) and data files (YAML, JSON, golden files).

## 2. Comments

- A file starts with a header comment of at most **4 lines**: what the file does, and the
  requirement or task numbers it serves (for example "R3.13", "task 2.1").
- Every other comment, including a doc comment on a function or class, is **1 line**.
- A comment says why, or which source a rule comes from. It never repeats what the code says.
- Longer explanations (how a rule from a liturgical book works, why a design was chosen) go in
  the folder's `README.md` or in `specs/design.md`, not in the code.

## 3. Modules

- The app is organized by feature. Each screen and its own widgets live in one folder under
  `app/lib/features/`: `today`, `mass`, `calendar`, `library`, `settings`, `silence` (the
  auto-silence scheduler), `about`.
- Pieces used by two or more features live in `app/lib/ui/widgets/`; colors and fonts only in
  `app/lib/ui/theme/tokens.dart` and each theme's material in `app/lib/ui/theme/materials.dart`.
- The Latin Mass and the modern Mass share one Mass screen. What differs between them lives in
  `app/lib/domain/` (`latin_mass.dart`, `modern_mass.dart`), never in two copies of the screen.
- The content pipeline has one module per job. When a module passes the limit, it becomes a
  folder (package) of smaller modules, for example `missal_content/roman_missal/`.

## 4. Layers

- `app/lib/domain/` is plain Dart with no Flutter imports (`test/architecture_test.dart`).
- Screens never open the content packs or Android services directly; they go through
  `data/` and `platform/`.
- Liturgical facts (dates, ranks, postures, bells, corrections) live in data files under
  `content/rules/`, `content/calendar/` and `content/lectionary/`, not in code.

## 5. Names

- A file or function is named for what it does, never for the date or mock-up it started as.
- No new abbreviations. The ones already in file names are: `tlm` (Latin Mass, 1962),
  `of` (modern Mass), `do` (Divinum Officium), `usccb` (the United States bishops' conference).

## 6. Tests

- Every new rule, screen or fix comes with a test. A bug fix comes with a test that fails
  without the fix.
- The build runs the formatter, the analyzer, every test and the covenant check. Nothing
  merges unless all of them pass.
- Every pull request raises `BUILD_NUMBER`, our build number, by 1 (R16.3); CI checks it. A build
  is named only by this number, in the app, the APK's file name and every message.

## 7. Specs stay true

- When a change alters something `specs/design.md` or a README describes, the same pull request
  updates that document.
- Requirements and design changes go through Jason first, in the order requirements, design,
  tasks.

## 8. Refactoring

- A refactor changes structure only, never behavior, and the tests prove it.
- One refactor per pull request, so each can be reviewed and undone on its own.

## 9. Secrets and licensed text

- No keys, passwords or keystores in the repository; they live in GitHub's repo secrets.
- Licensed texts (the modern Mass translations and the Lectionary) live only in their own
  content pack, never in app code.
