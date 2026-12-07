Latin voice samples made with sherpa-onnx 2.0.3 (same version as the Flutter sherpa_onnx package)
and the kokoro-int8-multi-lang-v1_0 model files the app would bundle. Not in git (.git/info/exclude).

<voice>_plain.wav  = the passage as ordinary text. sherpa-onnx 2.0 no longer uses espeak-ng, so any word
                     missing from the English lexicon is SKIPPED (silent). This is what the app would do.
<voice>_latin.wav  = same text, with latin_lexicon.txt (Church Latin IPA from tools/church_latin.py)
                     listed LAST in the lexicon setting. Last file wins, so its pater/es/in/et replace English.

Speaker ids: bm_george 26, bm_lewis 27, am_michael 16, am_fenrir 14, im_nicola 36, if_sara 35, af_bella 2, bf_emma 21

Rebuild: .venv/bin/python -I tools/build_lexicon.py passage_accented.txt latin_lexicon.txt
         .venv/bin/python -I tools/make_samples.py

2026-12-05: pater_noster_<voice>.wav = full Pater Noster (pater_noster.txt), 5 voices.
  Word list now built with: tuum/tua as two beats (tu-um), ae = clear "e" (cælis = CHE-lis, not CHEL).
  Rebuild: .venv/bin/python -I tools/build_lexicon.py pater_noster_accented.txt latin_lexicon.txt
           .venv/bin/python -I tools/make_samples.py pater_noster.txt pater_noster im_nicola,if_sara,bm_george,am_michael,bf_emma

pater_noster_piper_<voice>.wav = November Piper shortlist (riccardo, ugo, pau, serena, ona) through the same
  sherpa-onnx 2.0.3, Latin IPA fed straight in (phoneme_codepoints). No pitch/S filters applied.
  Rebuild: .venv/bin/python -I tools/piper_samples.py   (voices in piper/; serena+ugo got sherpa metadata added)

LOCKED (Jason, 2026-12-05): George = Kokoro bm_george (sid 26), pitch factor 0.93 (speed 1/0.93, play at 24000*0.93 Hz),
  tighter1 filter (low shelf -3 dB at 300 Hz, high shelf +2 dB at 4 kHz, tools/fuller.py),
  tuum = "t ˈ u w u m" (tuum_variants/lex_B.txt). File: pater_noster_bm_george_lower93_tighter1_tuumB.wav

SIZE TEST (2026-12-05):
  Kokoro trimmed to 6 voices: trimmed/voices6.bin (3.0 MB; sids 0 george,1 nicola,2 em_alex,3 em_santa,4 ef_dora,5 if_sara)
    + trimmed/model.int8.onnx (same weights, metadata n_speakers=6). Output is bit-identical to the full set (tools/trim_check.py).
    Kokoro total ~112 MB (model 109 + voices 3 + tokens + latin lexicon).
  Piper compressed (int8): riccardo 7.5 MB (sherpa release), ona 17.7 MB (sherpa release), serena 18.4 MB (made with
    onnxruntime quantize_dynamic, piper/serena-int8). Piper total ~44 MB. Listen: *_int8*.wav

FINAL LINEUP (Jason, 2026-12-05):
  Women: ef_dora (Kokoro), Ona (Piper ca_ES-upc_ona-medium int8, ORIGINAL pitch and tone), Serena (Piper it_IT-serena-medium int8)
  Men:   bm_george (Kokoro, 0.93 pitch + tighter1 + tuum "t ˈ u w u m"), em_alex, em_santa, im_nicola (Kokoro),
         Riccardo (Piper it_IT-riccardo-x_low, UNCOMPRESSED; int8 sounded wrong)
  Dropped: Sara, Emma, Michael, Fenrir, Bella, Lewis, Pau, Ugo, pm_* (same as em_*).
  Size: Kokoro ~112 MB (model 109 + 5 voices 2.5) + Piper ~56 MB (20 + 18 + 18) = ~168 MB, plus engine ~15-20 MB.

DECIDED (Jason, 2026-12-05 14:21): Ona = original int8 (no pitch/EQ). All 8 voices ship inside the app.
  All Android (flutter_tts / phone) voices are to be removed from the app.

2026-12-05 (later): two listening sets, nothing approved changed.
  noise_off/  Pater Noster, Ona int8 / Serena int8 / Riccardo full: <v>_approved_01 (model's own noise settings),
              <v>_noiseoff_01 and _02 (noise_scale=0, noise_scale_w=0). noiseoff_01 == noiseoff_02 bit for bit.
              Rebuild: .venv/bin/python -I tools/noise_off_samples.py
  english_us/ English Hail Mary + Glory Be, Kokoro, US lexicon only (no Latin): af_heart 3, af_bella 2, af_nicole 6,
              af_sarah 9, am_adam 11, am_michael 16, am_eric 13; bm_george with GB lexicon + 0.93 pitch + tighter1.
              Rebuild: .venv/bin/python -I tools/english_us.py
  english_fix/ (2026-12-05 evening) English with vs without eSpeak. sherpa-onnx 2.0.3 has no espeak inside, so
              espeak-ng 1.52 (the .so already in ~/.local espeakng_loader, via ctypes: tools/espeak_ipa.py) makes IPA from
              the Kokoro download's espeak-ng-data (19 MB), fed to the voices as phoneme_codepoints.
              espeak_<v>_*.wav = eSpeak; noespeak_<v>_*.wav = copies of english_us/ (word list). *_A_weakforms = word list +
              english_weak_forms_us/gb.txt. Rebuild: tools/english_espeak.py
  english_fix/latin/ espeak 'la' (classical) vs our Church Latin list, 2 lines; Piper noise off in both.
              Rebuild: tools/latin_espeak_vs_lexicon.py
  Note: Kokoro in 2.0.3 is not bit-identical on a 2nd call to the same engine (a few samples differ); a fresh engine repeats the 1st call exactly.
  ENGLISH PICKS (Jason, 2026-12-05 21:06): George, Eric (am_eric sid 13), Sarah (af_sarah sid 9), if they can be made to sound natural.
