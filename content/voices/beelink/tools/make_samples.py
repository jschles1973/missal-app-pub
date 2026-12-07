"""Make Latin samples with sherpa-onnx + the exact Kokoro multi-lang int8 model the app would bundle."""
import os, sys, sherpa_onnx, soundfile as sf, numpy as np
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
M = os.path.join(HERE, "model/kokoro-int8-multi-lang-v1_0/")
VOICES = {"bm_george": 26, "bm_lewis": 27, "am_michael": 16, "am_fenrir": 14,
          "im_nicola": 36, "if_sara": 35, "af_bella": 2, "bf_emma": 21,
          "ef_dora": 28, "em_alex": 29, "em_santa": 53, "pf_dora": 42, "pm_alex": 43, "pm_santa": 44}
TEXT = open(os.path.join(HERE, sys.argv[1] if len(sys.argv) > 1 else "passage.txt")).read().strip()
TAG = sys.argv[2] if len(sys.argv) > 2 else ""
KEEP = sys.argv[3].split(",") if len(sys.argv) > 3 else list(VOICES)
LATIN_LEX = os.path.join(HERE, "latin_lexicon.txt")

def engine(lexicons):
    cfg = sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(
        kokoro=sherpa_onnx.OfflineTtsKokoroModelConfig(
            model=M + "model.int8.onnx", voices=M + "voices.bin", tokens=M + "tokens.txt",
            lexicon=",".join(lexicons)), num_threads=4))
    return sherpa_onnx.OfflineTts(cfg)

engines = {}
for name, sid in ((n, VOICES[n]) for n in KEEP):
    eng_lex = M + ("lexicon-gb-en.txt" if name.startswith("b") else "lexicon-us-en.txt")
    for kind, lex in ((("latin", [eng_lex, LATIN_LEX]),) if TAG else (("plain", [eng_lex]), ("latin", [eng_lex, LATIN_LEX]))):  # last lexicon wins
        key = (kind, eng_lex)
        if key not in engines:
            engines[key] = engine(lex)
        a = engines[key].generate(TEXT, sid=sid, speed=1.0)
        out = os.path.join(HERE, f"{TAG}_{name}.wav" if TAG else f"{name}_{kind}.wav")
        sf.write(out, np.array(a.samples), a.sample_rate)
        print(f"{out}  {len(a.samples)/a.sample_rate:.1f}s")
