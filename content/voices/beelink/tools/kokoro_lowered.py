"""Kokoro voice pitched down like Ona: speak faster by 1/f, play at sample rate * f. Usage: voice sid f"""
import os, sys, sherpa_onnx, soundfile as sf, numpy as np
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
M = os.path.join(HERE, "model/kokoro-int8-multi-lang-v1_0/")
name, sid, f = sys.argv[1], int(sys.argv[2]), float(sys.argv[3])
eng = M + ("lexicon-gb-en.txt" if name.startswith("b") else "lexicon-us-en.txt")
tts = sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(
    kokoro=sherpa_onnx.OfflineTtsKokoroModelConfig(model=M + "model.int8.onnx", voices=M + "voices.bin",
        tokens=M + "tokens.txt", lexicon=eng + "," + os.environ.get("LATIN_LEX", os.path.join(HERE, "latin_lexicon.txt"))), num_threads=4)))
a = tts.generate(open(os.path.join(HERE, "pater_noster.txt")).read().strip(), sid=sid, speed=float(os.environ.get('SPEEDUP','1')) / f)
out = os.path.join(HERE, f"pater_noster_{name}_lower{int(round(f*100))}{os.environ.get('TAG','')}.wav")
sf.write(out, np.array(a.samples), int(a.sample_rate * f)); print(out)
