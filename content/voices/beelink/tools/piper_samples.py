"""Pater Noster with Piper voices through sherpa-onnx 2.0.3, Latin IPA fed directly (phoneme_codepoints)."""
import os, sys, json, re, unicodedata, sherpa_onnx, soundfile as sf, numpy as np
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(HERE, "tools"))
from church_latin import word_to_ipa
P = os.path.join(HERE, "piper")
VOICES = json.loads(os.environ["VOICES"]) if "VOICES" in os.environ else {
    "riccardo": "vits-piper-it_IT-riccardo-x_low/it_IT-riccardo-x_low",
    "ugo": "ugo/it_IT-ugo-medium",
    "pau": "vits-piper-ca_ES-upc_pau-x_low/ca_ES-upc_pau-x_low",
    "serena": "serena/it_IT-serena-medium",
    "ona": "vits-piper-ca_ES-upc_ona-medium/ca_ES-upc_ona-medium",
}

def latin_ipa(text):
    def one(m):
        w = m.group(0).lower()
        if "ae" in w or "oe" in w:
            w = w.replace("ae", "æ").replace("oe", "œ")
        ipa = word_to_ipa(w, full=1)          # same rules as the Kokoro word list
        if "æ" in w or "œ" in w:
            ipa = ipa.replace("ɛ", "e")
        return ipa
    return re.sub(r"[^\W\d_]+", one, text)

text = open(os.path.join(HERE, "pater_noster_accented.txt")).read().strip()
ipa = latin_ipa(text)
print(ipa)
for name, stem in VOICES.items():
    base = os.path.join(P, stem)
    j = json.load(open(base + ".onnx.json"))
    known = set(j["phoneme_id_map"])
    missing = sorted({c for c in ipa if c not in known})
    if missing: print(name, "drops unknown symbols:", missing)
    inf = j.get("inference", {})
    tts = sherpa_onnx.OfflineTts(sherpa_onnx.OfflineTtsConfig(model=sherpa_onnx.OfflineTtsModelConfig(
        vits=sherpa_onnx.OfflineTtsVitsModelConfig(model=base + ".onnx", tokens=os.path.join(os.path.dirname(base), "tokens.txt"),
            noise_scale=inf.get("noise_scale", 0.667), noise_scale_w=inf.get("noise_w", 0.8), length_scale=inf.get("length_scale", 1.0)),
        num_threads=4)))
    g = sherpa_onnx.GenerationConfig(); g.sid = 0
    g.phoneme_codepoints = [[ord(c) for c in s if c in known] for s in re.split(r"(?<=[.,])\s+", ipa) if s]
    a = tts.generate("x", g)
    out = os.path.join(HERE, f"pater_noster_piper_{name}.wav")
    sf.write(out, np.array(a.samples), a.sample_rate)
    print(out, f"{len(a.samples)/max(a.sample_rate,1):.1f}s")
