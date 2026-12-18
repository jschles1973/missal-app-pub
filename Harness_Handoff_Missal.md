# Harness handoff (Missal App): reproducing the workflow with a local model

What another agent harness (for example one driving a local model) needs in order to
build, test and change this project the way it has been done so far.

Written 2026-11-25 (music section and the per-thread index in section 7 added the same day) from a cloud session checked out at `main` 3636b20 (PR #66).

Every item carries one tag:

- **[Verified in files/logs]**: seen in a repo file, a config file, the project's shared files, or a thread's message history during this session.
- **[Inferred from context]**: taken from project memory notes or the coordinator's summary, not confirmed in a file.

No secrets appear in this file. Where a secret exists, only its name is given.

---

## 1. MCP Servers & External Connectors

**The repository configures no MCP servers.** There is no `.mcp.json`, no `.claude/`
folder, and no `~/.claude/settings.json` that adds one. [Verified in files/logs]

All of the tools below came from the hosted environment this project runs in
(Claude's hosted projects harness on claude.ai). They are **platform tools, not repo
config**, and a new harness will not get them by cloning the repo.

| Tool or integration | What it was used for | Scope | Tag |
|---|---|---|---|
| Project coordinator + thread tools (`hearthbot`) | Chat with Jason, progress checklists, decision cards, one thread per task | Platform (claude.ai project) | [Verified in files/logs] (present in this session's tool list) |
| GitHub MCP server (`mcp__github__*`) | Branches, pull requests, CI results, releases | Platform, limited to `jschles1973/Missal_App` | [Verified in files/logs] (tool list) |
| `gh` CLI | Code search only in sessions; in CI it downloads and publishes releases | CI: GitHub Actions token. Sessions: platform proxy | [Verified in files/logs] (`.github/workflows/app.yml`) |
| Artifacts (claude.ai pages) | Mock-ups, voice sample pages, scorecards, guides for Jason and his father | Platform | [Verified in files/logs] (tool list; links in project memory) |
| Claude Docs | Shared documents | Platform | [Verified in files/logs] (tool list) |
| Remote sessions / triggers (`claude-code-remote`) | Scheduled wake-ups, PR watching, session control | Platform | [Verified in files/logs] (tool list) |
| Remote devices (`remote-devices`) | Folder access and commands on Jason's own computer | Platform, linked per thread | [Verified in files/logs] (tool list) |
| Project memory (`/tmp/claude/memory/team/silo/`) | Rules and decisions that carry across threads | Platform, shared by the project | [Verified in files/logs] |
| Project shared folder (`/mnt/project-files/`) | Files handed to Jason and between threads | Platform | [Verified in files/logs] |
| Claude in Chrome, built-in browser | Available, no sign it was used for this project | Platform | [Inferred from context] |

**External services the work reaches (no MCP, plain network):**

| Service | Used for | Tag |
|---|---|---|
| GitHub (git, Releases, Actions) | Code, CI, beta APK release `latest-build`, private release `lectionary-texts`, release `reference-missal-1962` (scan of the 1962 Missal) | [Verified in files/logs] (workflow file); scan release [Inferred from context] |
| raw.githubusercontent.com / github.com | Pinned public-domain sources (Divinum Officium, Douay-Rheims, Vulgate, Clementine Vulgate, Lectionary psalm texts) | [Verified in files/logs] (`content/sources.lock.json`) |
| archive.org | Roman Missal 2011 text (modern Propers); 1961 chant books | [Verified in files/logs] for the Missal URL in `content/sources.lock.json`; chant books [Inferred from context] |
| bible.usccb.org | Daily Lectionary readings (licensed, dev/beta only). Fetched slowly by script; the site's bot check must never be bypassed | [Verified in files/logs] (`content/tools/README.md`) |
| catholic-resources.org (Felix Just's indexes) | Cross-check of reading choices | [Verified in files/logs] (`content/tools/README.md`) |
| huggingface.co | Download of Piper voice models | [Inferred from context] |
| Web search | Licensing pages, competitor apps, trademark checks, Mass-times research | [Verified in files/logs] (thread histories) |
| trademarkia, WIPO, USPTO | Name checks for "Quinidore" (USPTO blocked at first) | [Verified in files/logs] (thread histories) |
| Felix Just's Catholic Resources, Archdiocese of Louisville | Reading choices and funeral readings | [Verified in files/logs] (thread histories) |
| github.com libraries (SkyRainCho LatinTTS, Tlousky and LatinLingo classical-latin-tts) | Latin voice experiments | [Verified in files/logs] (thread histories) |
| Google Translate, Gemini (used by Jason, not by the agent) | Latin voice comparison and trademark cross-checks | [Verified in files/logs] (thread histories) |
| YouTube, App Store | Blocked in the cloud; not used | [Verified in files/logs] (thread histories) |
| storage.googleapis.com, pub.dev | Flutter SDK and Dart packages in cloud sessions | [Verified in files/logs] (thread histories) |
| Google Play Console | Future store listing (personal account, waiting on ID approval) | [Inferred from context] |

---

## 2. Skills, Hooks, Slash Commands & Subagents

**The project defines none of its own.** There is no `.claude/` folder in the repo:
no custom skills, hooks, commands or subagents. [Verified in files/logs]

What the cloud container had, all supplied by the platform and not by this project:

- **Hooks** in `~/.claude/launcher-settings.json`: `SessionStart`
  (`session-start-setup-script-failure.sh`), `UserPromptSubmit`
  (`user-prompt-submit-reply-reminder.py`), `PostToolUse` (`posttooluse-status-nudge.sh`),
  `Stop` (`stop-hook-git-check.sh`, `stop-hook-reply-gate.py`). They remind the agent to
  reply in the thread and to commit its work. They do nothing project-specific.
  [Verified in files/logs]
- **Skills** in `~/.claude/skills/`: Anthropic's built-in set (pdf, docx, xlsx, pptx, docs,
  deep-research, skill-creator, browser and computer-use skills, and others) plus
  `session-start-hook`. None were written for this project. [Verified in files/logs]
- **Subagents**: none defined. Project rules discourage them because of cost. [Inferred from context]

**What a new harness must reproduce instead.** The project's real "configuration" is
written rules, not tooling:

1. `CLAUDE.md` in the repo root: the code covenant (file size, comment length, feature
   folders, layers, names, tests, specs, secrets). [Verified in files/logs]
2. `tools/covenant_check.py` and `tools/covenant_allowlist.txt`: enforce covenant rules
   1 and 2 on every build. The allowlist may only shrink. [Verified in files/logs]
3. Project instructions (efficiency rule): offer 2 or 3 options with rough cost, build
   time, complexity, size and upkeep before committing to one; recommend the cheapest
   good-enough one. [Verified in files/logs] (project settings in this session)
4. Working rules from project memory. Put these into the new harness's system prompt:
   [Inferred from context]
   - Spec-driven: requirements, then design, then tasks, Jason approving each step. Specs in `specs/`.
   - Never push a branch, open a PR or start a build until Jason himself says go. One PR at a time; he merges after green CI. Small tweaks wait for the next approved PR.
   - Built-in first: check what Android and iPhone already provide before building anything.
   - Mock up UI changes first. When iterating, change only what Jason names.
   - Never suggest licensing as the fix for content gaps. Name sources in full, no acronyms.
   - Give Jason full copy-paste commands for test runs on his Beelink.
   - Each new unit includes a capabilities note with a Feasibility Score (0 to 5).
   - Explain plainly, one concept at a time, no SQL analogies.

---

## 3. CLI Tools, Runtimes & Local Scripts

### Runtimes and SDKs

| Item | Version or note | Tag |
|---|---|---|
| Flutter (stable) | 3.47.9 in CI | [Verified in files/logs] (`app.yml`) |
| Dart SDK | `^3.13.7` | [Verified in files/logs] (`app/pubspec.yaml`) |
| Java (Temurin) | 17, for Android builds | [Verified in files/logs] (`app.yml`) |
| Python | 3.12 in CI; Jason's Beelink has 3.10, so content code must stay 3.10-compatible | 3.12 [Verified in files/logs]; 3.10 [Inferred from context] |
| PyYAML | 6.0.3, the pipeline's only Python package | [Verified in files/logs] (`content/requirements.txt`) |
| Android SDK / Gradle | From Flutter's Android project; signing in `app/android/app/build.gradle.kts` | [Verified in files/logs] |
| Linux desktop target | `app/linux/`; Beelink needs clang, cmake, GTK dev packages and `libstdc++-12-dev` | Folder [Verified in files/logs]; packages [Inferred from context] |
| poppler `pdftotext`, `pdftoppm` | Reading USCCB calendar PDFs and the 1962 Missal scan | [Verified in files/logs] (`content/tools/README.md`) |

### Content pipeline (run from `content/`)

```
pip install -r requirements.txt
make fetch     # download pinned sources into content/sources/ (SHA-256 checked)
make test      # pipeline tests: python3 -m unittest discover -s tests -t . -v
make packs     # build packs into ../app/assets/packs, fails if any line ID would change
make ids       # accept line ID changes on purpose and update ids.lock.json (commit it)
make clean
```

[Verified in files/logs] (`content/Makefile`, `content/README.md`)

Outputs: `app/assets/packs/core.sqlite` (public domain, 1962) and
`app/assets/packs/of-ordinary-en.sqlite` (licensed modern English, kept separate).
Pack file names [Inferred from context]; the output folder is [Verified in files/logs].

Hand-run tools in `content/tools/` (the build does not run them): `usccb_golden.py`,
`usccb_pages.py` (`needed`, `fetch`, `bible`, `extract`, `crosscheck`),
`usccb_readings.py`. Exact commands are in `content/tools/README.md`. [Verified in files/logs]

### App (run from `app/`)

```
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter run -d linux                          # desktop test on the Beelink
flutter build apk --release --build-number=N
flutter build appbundle --release --build-number=N
```

[Verified in files/logs] (`app.yml`, `app/README.md`)

### Covenant check (repo root)

```
python3 tools/covenant_check.py                    # fails the build on a violation
python3 tools/covenant_check.py --write-allowlist  # only to shrink the list
```

[Verified in files/logs]

### Media, audio and voice tools (outside the repo)

These are experiment tools for the Latin voices. They live in the shared project folder,
not the repo, and the app does not use them yet.

| Tool | Where / how | Tag |
|---|---|---|
| Piper TTS (Python `piper` package: `PiperVoice`, `SynthesisConfig`, `EspeakPhonemizer`) | `/mnt/project-files/listen-speaker/latin-samples-*/tools/make_samples.py` | [Verified in files/logs] |
| Voices: Piper `it-riccardo_fasol-x-low`, Ugo, Catalan `ca-upc_pau-x-low`, Serena, Ona; LatinLingo Classical Latin model | Downloaded from Hugging Face into scratch; not kept | [Inferred from context] |
| `church_latin.py` (our Latin to IPA rules, `text_to_ipa`) | Same tools folders | [Verified in files/logs] |
| `make_samples.py`, `make_b2.py` to `make_b5.py`, `make_line3.py`, `build_page.py` | Same tools folders | [Verified in files/logs] |
| ffmpeg: `ffmpeg -y -loglevel error -i X.wav -b:a 48k X.mp3`; filter `aresample 44.1k, aexciter amount 2, treble +3 dB` | Called from the scripts above | Command [Verified in files/logs]; filter chain [Inferred from context] |
| numpy, audiotsm (WSOLA time stretch) | Imported by the scripts | [Verified in files/logs] |
| Praat via `parselmouth` (pitch, lowering voices, singing tests) | `sing_line.py`, `sung_vibrato.py`, `sung_hold.py`, `lower_voice.py`, `sync_voices.py`, `make_locked.py` | [Inferred from context]; most of these lived in a scratch folder and are gone |
| Locked voice control files | `/mnt/project-files/listen-speaker/locked-voice/align_seed.onnx`, `control_seed.onnx` | [Verified in files/logs] |
| Reverb impulse files `voices/room_ir.wav`, `voices/chapel_ir.wav` | Scratch, not kept | [Inferred from context] |

### Screenshots and video (outside the repo)

| Tool | Where / how | Tag |
|---|---|---|
| Xvfb + xdotool with Flutter Linux build | Cloud screenshots of the running app | [Inferred from context] |
| `shots_test.dart` widget-test screenshots | `/mnt/project-files/sizzle-reel/tools/`; copy into `app/shots/` (never commit), run `flutter test shots/shots_test.dart` from `app/` with `SHOTS_OUT` (and `FLUTTER_ROOT`) set | File [Verified in files/logs]; env usage partly [Inferred from context] |
| Playwright + Chromium, ffmpeg | `frames.js`, `video.js` render the sizzle reel to MP4 | [Verified in files/logs] |
| `addcross.py` | Patches the font for screenshots (EB Garamond lacks the cross glyph) | File [Verified in files/logs] |
| `reel.html` | The animated reel page that `frames.js` and `video.js` render frame by frame | [Verified in files/logs] (`/mnt/project-files/sizzle-reel/reel.html`) |

### Music for the sizzle reel (outside the repo)

Organ music for the 87-second sizzle reel, made in code from a score, with no samples
and no music software. Everything is in `/mnt/project-files/sizzle-reel/tools/music/`.

| Item | What it is | Tag |
|---|---|---|
| `o-god-beyond-all-praising-organ-score.png` | The organ score Jason sent: "O God Beyond All Praising" (Holst's THAXTED), arranged by Edwin Hernandez, B-flat major, 3/4, quarter = 69 | File [Verified in files/logs]; arranger and key [Verified in files/logs] (script header) / [Inferred from context] |
| `thaxted-1921-curwen.pdf` | Public-domain 1921 Curwen printing of THAXTED from archive.org (item 31761040735383), used for the first melody | File [Verified in files/logs]; archive.org item [Inferred from context] |
| `organ.py` | Organ synthesizer in numpy (organ stops, reverb, fades, normalize to -1 dBFS) plus three original organ pieces. Run: `python3 organ.py a\|b\|c OUT.wav` | [Verified in files/logs] |
| `thaxted.py` | First version: THAXTED for synthesized strings, woodwinds and horns. Run: `python3 thaxted.py OUT.wav` | [Verified in files/logs] |
| `thaxted_organ.py` | The final music: the score Jason sent, typed in note by note (melody, alto, bass), played with the chorale organ from `organ.py`. Run: `python3 thaxted_organ.py OUT.wav` | [Verified in files/logs] |
| Jason's form, built into `thaxted_organ.py` | Intro = only the lower two staves from score measure 8 beat 3 to measure 16 beat 2 (24 beats), then the whole piece from the pick-up with the tune. Tempo is computed so the high D of bar 23 lands on the finale's flash (78.9 s); about quarter = 69.55, final B-flat chord about 81.5 s | Code [Verified in files/logs]; exact tempo and times [Inferred from context] |
| Loudness, building to full organ at the flash | `level()` in `thaxted_organ.py` | [Verified in files/logs] |
| Mastering (v8b and later): high-pass 45 Hz, -4 dB at 90 Hz, limiter, 256 kbps AAC. Fixes the bass-heavy sound Jason heard on speakers after the YouTube upload. Use this for all future music | Rule [Inferred from context]; the v11 video's audio is AAC at about 250 kbps, 44.1 kHz [Verified in files/logs] (ffprobe) |
| Putting the music on the video | ffmpeg joins `video.js`'s silent MP4 and the mastered audio | [Inferred from context] |
| Results | `missal-sizzle-reel-v7-*` (strings, organ chorale, organ chant, silent), `v7-holst-organ`, `v8`, `v8b`, `v9`, `v10`, `v11-holst-organ.mp4` (latest) in `/mnt/project-files/sizzle-reel/` | [Verified in files/logs] |

Needs only Python 3 with numpy, and ffmpeg. [Verified in files/logs] (imports)

How the work went, so a new harness can repeat it: read the score image, type each staff
as `(note, beats)` lists, check that each staff adds up to the same number of beats
(the script asserts this), fit the tempo to the video's key moment, render a WAV, master
it with ffmpeg, join it to the video, then let Jason listen and change only what he names.
[Inferred from context]

---

## 4. Environment Variables, Paths & Auth (No Secrets)

### Environment variables

| Name | Purpose | Tag |
|---|---|---|
| `BETA_KEYSTORE_BASE64` | GitHub Actions secret: the beta signing key, base64. CI decodes it to a temp file | [Verified in files/logs] |
| `BETA_KEYSTORE_PASSWORD` | GitHub Actions secret: store and key password, read by Gradle | [Verified in files/logs] |
| `BETA_KEYSTORE_PATH` | Set by CI to the decoded keystore; without it, builds use the debug key | [Verified in files/logs] |
| `GH_TOKEN` | Set by CI from `github.token` for `gh release` calls | [Verified in files/logs] |
| `MISSAL_USCCB_JSON` | Optional path to `usccb-readings.json` (default `content/sources/usccb-readings.json`) | [Verified in files/logs] (`content/missal_content/build.py`) |
| `SHOTS_OUT`, `FLUTTER_ROOT` | Screenshot harness only | [Verified in files/logs] (`shots_test.dart` header) / [Inferred from context] |

**Never copy anything from `/mnt/project-files/beta-signing/`** into the repo, logs or a
handoff. Key alias is `beta`. [Verified in files/logs] (alias in `build.gradle.kts`)

### Paths

| Path | What | Tag |
|---|---|---|
| `content/sources/` | Downloaded sources, not committed | [Verified in files/logs] |
| `content/sources/usccb-readings.json` | Licensed Lectionary texts; from the private `lectionary-texts` release | [Verified in files/logs] |
| `app/assets/packs/` | Built content packs | [Verified in files/logs] |
| `specs/` | `requirements.md`, `design.md`, `tasks.md`, `style-guide.md`, `backlog.md` | [Verified in files/logs] |
| `~/Missal_App` on the Beelink | Jason's local clone | [Inferred from context] |
| `/mnt/project-files/` | Shared folder (sources, voice samples, logo, mock-ups) | [Verified in files/logs] |

No virtualenv is set up by the repo; CI uses the system Python. [Verified in files/logs]

### Accounts and services (setup steps only)

1. **GitHub**: repo `jschles1973/Missal_App` is private. The harness needs push access
   to feature branches only; any agent merges once CI is green and another agent has reviewed it (AGENTS.md, Merges and peers). Repo secrets `BETA_KEYSTORE_BASE64` and
   `BETA_KEYSTORE_PASSWORD` already exist. [Verified in files/logs]
2. **Release `lectionary-texts`**: Jason uploads `usccb-readings.json` to it through the
   GitHub web page. CI downloads it. [Inferred from context]
3. **Release `latest-build`**: CI recreates it on every push to `main`; testers install
   the APK from it. [Verified in files/logs]
4. **Google Play Console**: personal account, not finished. [Inferred from context]
5. **Network allowlist** for the agent: github.com, raw.githubusercontent.com,
   archive.org, bible.usccb.org, huggingface.co (and its CDN), pub.dev, Google Maven,
   PyPI. [Inferred from context]

---

## 5. Verification & CI/Test Loop

### Before handing work back (agent side)

1. Content change: from `content/`, `make test packs`. [Verified in files/logs]
2. App change: from `app/`, `flutter pub get`, then `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze`, `flutter test`. [Verified in files/logs]
3. From the repo root: `python3 tools/covenant_check.py`. [Verified in files/logs]
4. Every new rule, screen or fix ships with a test; a bug fix ships with a test that fails without the fix (CLAUDE.md rule 6). [Verified in files/logs]
5. If the change alters something in `specs/design.md` or a README, update it in the same PR (rule 7). [Verified in files/logs]
6. `test/architecture_test.dart` checks that `app/lib/domain/` has no Flutter imports. [Verified in files/logs]
7. Optional visual check: run the Linux build under Xvfb and screenshot it. [Inferred from context]

### CI (`.github/workflows/app.yml`, on PRs and on pushes to `main`)

Runs in this order, any failure stops the build. [Verified in files/logs]

1. Covenant check.
2. Download `usccb-readings.json` from release `lectionary-texts` (skips with a note if missing).
3. `pip install -r requirements.txt` then `make test packs`.
4. Flutter 3.47.9: `pub get`, format check, `analyze`, `test`.
5. Decode the beta key (only when the secret is available, so not on PRs).
6. `flutter build apk --release` and `flutter build appbundle --release`, build number = run number.
7. Upload both as a 7-day artifact.
8. On `main` only: replace release `latest-build` with `missal-build-<run>.apk`.

### Jason's manual test on the Beelink (after CI is green)

[Inferred from context] (from project memory)

```
cd ~/Missal_App && git checkout -- . && git pull
# when the readings file changed: download usccb-readings.json from the
# lectionary-texts release into content/sources/
cd content && make packs && cd ../app && flutter run -d linux
```

On a phone: install the APK from the `latest-build` release.

### Process gate

Jason gives the go, the agent pushes one branch and opens one PR, CI goes green, Jason
tests, then any agent merges after another agent's review (AGENTS.md, Merges and peers).

---

## 6. Gaps & Verification Needed

Check these by hand before relying on them.

1. **Session transcripts**: only this session's own transcript was on disk. Earlier work was
   reconstructed from the 24 thread histories (section 7) and project memory, not from the
   original sessions' tool logs, so exact commands inside those sessions are often missing.
2. **Missing voice scripts**: `make_locked.py`, `sing_line.py`, `sung_vibrato.py`,
   `sung_hold.py`, `lower_voice.py`, `sync_voices.py`, `b2_fit.py` and the reverb files
   `room_ir.wav`, `chapel_ir.wav` lived in temporary scratch folders and are likely gone.
   Only the `latin-samples-1` to `-11` tool folders and `locked-voice/` survive. Rebuilding
   the round-23 voices may need these recreated.
3. **Voice model sources**: exact download links and versions of the Piper voices and the
   LatinLingo model are not recorded in any file.
4. **Python packages for voice work** (`piper-tts`, `onnxruntime`, `numpy`, `audiotsm`,
   `praat-parselmouth`) have no requirements file and no pinned versions.
5. **Beelink setup**: Linux build packages, Flutter version on the Beelink, and Python 3.10
   are from memory notes only.
6. **Screenshot setup**: the exact Xvfb and xdotool commands were not saved.
7. **Network allowlist**: the full list of allowed hosts lives in the cloud environment
   settings, not in the repo.
8. **Release `reference-missal-1962`** (the Missal scan) and how to download it are from
   memory notes only.
9. **Local model limits**: this workflow leaned on a large context window (long specs,
   whole-file reads) and on platform tools for chat, decisions and PR watching. A local
   harness needs its own way to ask Jason for approval and to read CI results, for
   example the `gh` CLI with a personal token.
10. **Music scripts point at a deleted folder**: `thaxted_organ.py` loads `organ.py` from
    `/tmp/claude-0/music/organ.py`, a temporary folder that no longer exists. Change that
    line to the `organ.py` next to it before running.
11. **Music steps that were never saved**: the exact ffmpeg mastering command (high-pass,
    bass cut, limiter, AAC) and the command that joined the audio to the video are only
    described in memory notes. They must be rewritten from the settings in section 3.
12. **Score transcription**: the notes in `thaxted_organ.py` were read from the score image
    by eye. Compare them against the score before reusing them.
13. **This checkout**: the cloud clone started on an old commit (f8928d5) and was moved to
    `main` 3636b20 before writing. Re-check paths if `main` has moved since.

---

## 7. Per-thread index: how each piece of work was done

This section comes from reading the full message history of all 24 threads in the project
(2026-11-01 to 2026-11-25). Items tagged [Verified in files/logs] were seen in those thread
histories or in the files named. "Page" means a claude.ai Artifact page; "PR" means a pull
request on `jschles1973/Missal_App`.

### Approaches used in every thread

- **Spec first.** Questions and answers, then requirements (EARS style, R1 to R21), design,
  tasks, each approved by Jason before code. Specs live in `specs/`. [Verified in files/logs]
- **Mock-up before build.** Clickable HTML pages for screens, or screenshots rendered from the
  real app widgets, in light and dark themes. Jason picks on a decision card, then it is built.
  [Verified in files/logs]
- **Decision cards** for every choice that changes the goal (for example "Run Divinum
  Officium's own engine" vs "Rewrite their rules in Python"; Jason chose Python).
  [Verified in files/logs]
- **One PR per change, green CI, another agent reviews, any agent merges.** The agent watches CI and reports "green and
  ready to merge". [Verified in files/logs]
- **Coordinator relays.** Bug reports and ideas from Jason in the project chat were passed to
  the thread that owned the work. [Verified in files/logs]
- **When a site was blocked**, the agent asked Jason to upload the file, publish it as a
  GitHub release, or add the domain to the cloud environment. A running thread keeps the
  network it started with, so new domains need a new thread. [Verified in files/logs]
- **No OCR was available** in the cloud. Scanned PDFs were read page by page as images
  (`pdftoppm`), or Jason sent screenshots. [Verified in files/logs]

### Build the app to match the mock-ups (Nov 1 to 6, the main build thread)

- Research: licensing pages of the International Commission on English in the Liturgy and the
  USCCB (web search), then Jason's rule that licensing is not pursued for the beta.
  [Verified in files/logs]
- Pages: Mass primer (`WAXXMRWeEQDeaWoWaysAhM`), clickable main-screen mock-up v0 to v4
  (`TeZyUTDDUhvLL7ZyjUK89E`, plain HTML with color tokens `--ink`, `--paper`, `--rubric`,
  `--accent`), missal app landscape (`CpAXyjTU5efKJaNviGoRmF`, from store listings by web
  search), dad's test sheet (`CzQoMJi1ZxuHpdfKtu4NSK`), header status mock-up rounds 1 to 4
  (`UWNeDY9XXu2MaysNmU3wru`), labelled diagrams (`MDjyme9quoVCNXpDi6sNjW`), floor plan
  (`C7XvbACoxufHyduzgnmRjd`), fixed-plan diagram (`8fbEPqifr2if4DYRU65Dxh`). [Verified in files/logs]
- Spec PRs #1 to #3 (requirements R1 to R11, backlog, design, tasks M0 to M9). [Verified in files/logs]
- M0 (PR #4): Flutter skeleton, one theme file, bundled fonts, CI building an APK. PR #5: the
  `latest-build` release. PR #15: one beta signing key from repo secrets. [Verified in files/logs]
- M1 content pipeline: mock-up texts came from the Divinum Officium data files (never typed
  from memory); PR #7 ports Divinum Officium's rules to Python (679 celebrations); PR #8 puts
  postures, bells and silent prayers in `content/rules/tlm.yaml`; PR #9 adds 23 Library prayers
  and a 30 MB size check. [Verified in files/logs]
- M2 calendars: PR #10 (1962, precomputed in Python), PR #11 (modern US, `content/calendar/of_us.yaml`),
  PR #12 (golden files). The 1962 check used Jason's screenshots of the Calendarium and the
  US pages (1116 to 1131) of a scanned 1962 Missal PDF he published as a GitHub release; four
  Divinum Officium errors were found and fixed. The modern check used USCCB calendar PDFs
  for 2026 to 2028 (later 2019, 2023, 2024) read with `pdftotext`. [Verified in files/logs]
- Readings: the LitCal project library was tried first and was mostly empty, so citations came
  from the USCCB PDFs (PR #13), psalms from the pinned psalm source (PR #14); Douay-Rheims and
  Vulgate were stand-ins until the real Lectionary import. [Verified in files/logs]
- App screens PRs #14, #16 (Linux target, home, Settings), #17 (diagram pull-down, calendar,
  Library), #19 (silent icon redrawn to Jason's mock-up), #20, #21 (1962 Prefaces), #22
  (reading choices, using Felix Just's indexes), #24 (response colors and voice icons), #28
  (Roman Missal prayers, Python 3.10 fix), #30 (Penitential Act forms), #31, #34 (drag lag,
  header, themes), #39 (High and Solemn High Mass), #43 to #49 (safe area, auto-silence in
  Kotlin, About, accessibility, Communion and cantor). [Verified in files/logs]
- Screenshots for Jason: Flutter widget tests rendering PNGs into
  `/mnt/project-files/screenshots/` (themes, header, choices, people-dark/light). Theme colors
  were darkened until every theme passed a contrast check. [Verified in files/logs]
- Beelink setup given to Jason: `sudo apt install git gh make python3-yaml curl xz-utils clang
  cmake ninja-build pkg-config libgtk-3-dev`, Flutter 3.47.9 tarball from
  storage.googleapis.com, `gh auth login`, `libstdc++-12-dev` fix, `sqlitebrowser` to look in
  the packs. [Verified in files/logs]

### Import the real Lectionary texts

- `content/tools/usccb_pages.py` fetches bible.usccb.org daily pages slowly (20 s apart, with
  retries) in background runs that stop at the 2-hour limit and resume; RSS feed used where
  pages were refused; never bypass the bot check. [Verified in files/logs]
- Felix Just's Catholic Resources indexes for "or" choices and Lectionary numbers.
  Archdiocese of Louisville funeral readings PDF. [Verified in files/logs]
- Output `usccb-readings.json` goes to the private `lectionary-texts` release (Jason created
  it in 7 steps), never into git. PRs #18, #23, #25, #26, #32. [Verified in files/logs]
- archive.org pages opened but downloads come from `*.archive.org`, which had to be allowed
  separately. Roman Missal EPUB saved to `/mnt/project-files/sources/roman-missal-2011/`. [Verified in files/logs]

### Import modern Mass prayers from Roman Missal

- Source: the archive.org "FULL TEXT" (djvu text) of the Roman Missal 2011, pinned in
  `content/sources.lock.json`. Parsed in Python into 606 of 620 celebrations; about 70
  citations retyped by hand; retries added for archive.org (PR #27). [Verified in files/logs]

### Guide Jason through the code base

- Code tour page (`Kr2Xqmqrwfg2BzHLbeYWVJ`), CI/CD crash course page (`Bwyr6SD8TNnoS8W1DeaddB`),
  plain explanation of `app.yml` and the packs. [Verified in files/logs]
- Code covenant PR #50 (`CLAUDE.md`, `tools/covenant_check.py`, allowlist), then one refactor
  per PR: #53, #55, #61 (feature folders), #62, #63 (one-line comments). [Verified in files/logs]
- CI minutes advice: APK only on main, Gradle cache, drop the `.aab`; keep the repo private.
  [Verified in files/logs]

### Audit CI red vs. green run history

- GitHub MCP `actions_list` over 159 runs: 128 green, 6 red, 25 cancelled. Storage-full reds
  fixed by deleting 99 old artifacts and making the artifact upload optional. [Verified in files/logs]

### Measure app quality

- Scorecard page (`WnLWjEz81pr1Um8bjLZRxD`): `flutter test --coverage` (94%), Python
  `coverage` (82%), a secrets scan of all 153 commits, a dependency vulnerability check, PR and
  CI history, 1,128 USCCB days and the 1962 calendar 2000 to 2100 cross-checked. [Verified in files/logs]

### Polish Mass view dividers, brief mode and dragging

- PRs #56, #58, #60; polish page (`Qm1hgpHi2dQkF84PG8RJaL`); about 170 brief phrases kept in a
  content rule file (data, not code); grab cursors for mouse dragging. [Verified in files/logs]

### Fix wait10 text and auto-silence event check

- PR #57; Flutter SDK downloaded into the cloud to run 281 app tests and 97 pipeline tests.
  [Verified in files/logs]

### Redesign the sanctuary diagram

- Option A and B mock-ups in all five themes, made as HTML by `screenshots/diagram/mockup_gen.py`
  and rendered to PNG by `shot.js` (Playwright). Built in PR #35 (225 tests). Later plan page
  generated by `diagram-plan/gen.py`. [Verified in files/logs]

### Design a new app icon

- Four hand-written SVG options, a decision card, then PR #29 (Android adaptive and Linux icons).
  [Verified in files/logs]

### Design a splash screen / sizzle reel

- Splash options page (`CmpFCSZjAg2neas7FciFXg`) and reel page (`Quzt99R5nJEk91GZSKSfE8`).
  [Verified in files/logs]
- Reel drafts 1 to 11: real app screens from `shots_test.dart`, chip swipes as frame-by-frame
  flipbooks, `reel.html` animated in the browser, captured by Playwright (`frames.js`,
  `video.js`) and joined with ffmpeg `libx264`. `addcross.py` (fontTools) added the cross glyph
  to EB Garamond. [Verified in files/logs]
- Music: organ arrangement synthesized with numpy from the THAXTED score (see section 3), cut
  to Jason's form for the reel. [Verified in files/logs]
- Chalice redrawn (angled, shaded brass) as SVG, giving PR #51 (icon) and PR #52 (splash and
  version line). YouTube upload advice given in text. [Verified in files/logs]

### Design the Quinidore Labs logo

- Logo page (`FJ4eforACCUZBhXhUTiuoB`) with rounds 1 to 3 of SVG swatches, a sortable 28-row
  symbols table, light and dark versions. PIL scripts `aquinore-logo/add_q4.py`, `add_q5.py`
  composed the sheets. Final files in `/mnt/project-files/aquinore-logo/final/`. [Verified in files/logs]
- Name and trademark checks: web search, the trademarkia mirror, a WIPO PDF, and Jason's own
  cross-checks with Gemini. USPTO sites were blocked at first, then allowed for later threads.
  [Verified in files/logs]

### Add the new logo to the splash screen

- Mock-ups drawn over a real splash screenshot (`splash/quinidore/splash-mock-v2.png`);
  R16, design 6.1, task 9.7; PR #64, with Flutter installed in the cloud to run the tests.
  [Verified in files/logs]

### Add listen and speaker Mass modes (Latin voices)

- Requirements R17 to R20 in PR #65 (approved); design not started. [Verified in files/logs]
- 23 voice rounds on the samples page (`R1XertRxgPd6qRoZUXk1dt`) and the all-rounds page
  (`DaQsu4u1R3AqfjuqWwnaPn`). In order: [Verified in files/logs]
  - Rounds 1 to 5: Piper Italian Riccardo reading Church Latin through `church_latin.py`
    (our own Latin to IPA rules); longer vowels, gaps between words, tapped R's, speed.
  - Rounds 6 to 13: variant "B" tuned line by line (`make_b2.py` to `make_b5.py`, `make_line3.py`),
    WSOLA time stretch with audiotsm, ffmpeg exciter and treble.
  - Round 14: the "locked" setup (speed 1.3, timing noise 0, minimum vowel lengths, seeded
    texture), saved as `locked-voice/align_seed.onnx` and `control_seed.onnx`.
  - Round 16: best Riccardo ("Locked A") plus sung tests with Praat (parselmouth) pitch
    control, following Liber Usualis tone rules.
  - Rounds 17 to 22: other voices (Catalan Pau and Ona, Italian Serena, Ugo, Paola, Giorgio,
    Leonardo, Aurora, a Spanish reader, Kokoro Nicola, LatinLingo latin0/latin1, Agricola, La
    Classica, English voices), voices lowered with Praat "Change gender", group voices synced
    with MFCC and DTW (`sync_voices.py`), reverb from impulse files.
  - Round 23: the eight chosen voices on all ten lines.
- Libraries tried from GitHub and Hugging Face: SkyRainCho LatinTTS, Tlousky
  classical-latin-tts, LatinLingo classical-latin-tts. A LibriVox voice swap was considered and
  not done. [Verified in files/logs]
- Comparisons: Jason's recordings of Google Translate and Gemini speaking Latin, captured on
  the Beelink with `ffmpeg -f pulse -i "$(pactl get-default-sink).monitor"`. YouTube was blocked
  in the cloud, so Jason downloads Mass videos himself. [Verified in files/logs]
- Built-in-first rethink: phone voice test page (`KMQAwN9k92QzqbUc82vchm`) using the browser's
  Web Speech API (`speechSynthesis`) with Italian voices and Latin respelled. [Verified in files/logs]

### Build the app's main menu

- Mock-ups page, then PR #66 (R21, R8.14, tasks 9.8 to 9.10, 307 tests), builds 161 and 163;
  PR #67 (Latin primer icon). [Verified in files/logs]

### Plan Mass-times map and other new features

- Web research on MassTimes, iMass and OpenStreetMap; requirements R12 to R15 in PR #33.
  [Verified in files/logs]

### Check missal apps for a phone silencer

- Web search of store listings; the App Store site was blocked. [Verified in files/logs]

### Ask about licensing the English Mass texts

- Five letters drafted on a page (`7Jd2xMoax4UdxUJ4UJjQk1`) after web search of the publishers'
  permission pages. Jason later ruled licensing out for the beta. [Verified in files/logs]

### Write resume blurb

- Page (`TxxFVysc8Lp6GnaBPewHBo`); the app was built and 8 fresh screenshots taken; a zip of
  images; new tabs were blocked inside the page, so a same-page lightbox was used. [Verified in files/logs]

### Get the latest APK onto Jason's phone

- Links to the `latest-build` release; download in Chrome, not an in-app browser; builds 157
  and 159 (67 MB). [Verified in files/logs]

### Set up a Google Play Console account

- A guide document, then step by step from Jason's screenshots. Parked until Google approves
  his ID. [Verified in files/logs]

### Show the repo's CLAUDE.md, Find a list of Gloria musical settings

- Read-only answer; the Gloria search was stopped at Jason's request. [Verified in files/logs]

### Document the workflow (this thread)

- Read the repo, the platform settings in `~/.claude/`, the shared folder and all 24 thread
  histories (through the thread tools, saved and merged with a small Python script), then wrote
  this file. Nothing was pushed. [Verified in files/logs]
