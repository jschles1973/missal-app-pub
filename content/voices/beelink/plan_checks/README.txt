plan_checks/  -  listening material for "Plan: better-sounding prayers", step 2 (made 2026-12-06 on the Beelink)
sherpa-onnx 2.0.3, same model files as the approved samples. A fresh engine for every render. No commits, no app changes.
Full numbers: summary.json.  Scripts: tools/ (run with ../.venv/bin/python from plan_checks/tools).

GEORGE (as approved, from the surviving approved file pater_noster_bm_george_lower93_tighter1_tuumB_faster.wav):
  Kokoro bm_george sid 26, speed 1.08/0.93 (Jason's "speed the lowered voices up a little" = SPEEDUP 1.08),
  played at 24000*0.93 Hz, tighter1 shelf (-3 dB at 300 Hz, +2 dB at 4 kHz), tuum = "t ˈ u w u m".
DORA: Kokoro ef_dora sid 28, speed 1.0.   RICCARDO: Piper it_IT-riccardo-x_low, uncompressed.

CHECK 1  check1_sound_codes/   (BLIND: _1 / _2 per pair; the key is in private/check1_key.json - don't open before listening)
  pater_*, ave_* = the whole prayer; credo_long_* = the Credo's longest sentence ("Et in Iesum Christum ... mórtuos.");
  unknown_* = "Benedícat vos omnípotens Deus, Pater, et Fílius, et Spíritus Sanctus." (benedicat, vos, filius, sanctus are
  not in today's word list). One of each pair = today's route (text + word list), the other = new route (our codes for
  the whole sentence, commas kept). Listen for: missing words, wrong words, pauses at commas.
  list_today_*.txt = the word list used for today's route (every word in content/prayers/prayers.yaml).

CHECK 4  check4_piper/   (BLIND: riccardo_pater_1 / _2; key in private/check4_key.json)
  One = randomness off (noise 0 / 0), the other = today's default (0.667 / 0.8). Lengths matched (17.43 s vs 17.54 s)
  by slowing the noise-off one, so compare voice texture only.

CHECK 2  check2_expert/rows/   (NOT blind: the file name says whose version it is)
  rowNN_<word>_ours.wav = our rules; _wikipron / _latineloquamur / _openipa = that source's version, all in George's voice.
  22 rows, worst first. Listen for which version sounds right to you, row by row.
  disagreements.tsv = every real disagreement (word, source, ours, theirs, rule); compare_summary.json = counts.
  dl/ = the downloaded sources (WikiPron TSV, Latineloquamur CSV + portal TXT, openipa page data).
  openipa/ = the cloned repo (AGPL 3, unmodified); openipa_js/ = its Latin code transpiled to run here.
