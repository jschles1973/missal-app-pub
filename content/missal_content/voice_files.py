"""Make the app's voice files from the official downloads in voices/voices.yaml (R20.6, task M20).
Checks every download and result by SHA-256; keeps only the chosen Kokoro speakers; makes Serena's
int8 copy. Usage: python -m missal_content.voice_files [--cache DIR] [--out DIR] [--print-hashes]"""
import argparse
import json
import os
import shutil
import sys
import tarfile

import yaml

from .fetch import download, sha256

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPEC = os.path.join(HERE, "voices", "voices.yaml")
STYLE_BYTES = 510 * 256 * 4  # one Kokoro speaker in voices.bin: 510 x 256 float32 (style_dim)


def fetch_all(spec, cache):
    """Each download in the cache, checked; returns {url: path}."""
    os.makedirs(cache, exist_ok=True)
    paths = {}
    for d in spec["downloads"]:
        path = os.path.join(cache, d["sha256"][:16] + "-" + os.path.basename(d["url"]))
        if not (os.path.exists(path) and sha256(path) == d["sha256"]):
            print(f"fetch {d['url']}", file=sys.stderr)
            download(d["url"], path)
            if sha256(path) != d["sha256"]:
                os.remove(path)
                sys.exit(f"{d['url']}: checksum differs from voices.yaml")
        paths[d["url"]] = path
    return paths


def unpack(spec, paths, out):
    """Copies the files each download contributes into out/<name>/."""
    for d in spec["downloads"]:
        folder = os.path.join(out, d["name"])
        os.makedirs(folder, exist_ok=True)
        if "as" in d:
            shutil.copyfile(paths[d["url"]], os.path.join(folder, d["as"]))
            continue
        with tarfile.open(paths[d["url"]]) as tar:
            for member, name in d["take"].items():
                with tar.extractfile(member) as src, open(os.path.join(folder, name), "wb") as dst:
                    shutil.copyfileobj(src, dst)


def set_metadata(model, values, drop_all=False, seed=False):
    """Rewrites the ONNX model's metadata in place, and with seed fixes its random ops; weights untouched."""
    import onnx
    m = onnx.load(model)
    if drop_all:
        del m.metadata_props[:]
    for i, n in enumerate(x for x in m.graph.node if seed and x.op_type.startswith("Random")):
        n.attribute.append(onnx.helper.make_attribute("seed", float(i + 1)))  # same sound on every launch (R20.4)
    old = {p.key: p for p in m.metadata_props}
    for k, v in values.items():
        if k in old:
            old[k].value = v
        else:
            m.metadata_props.add(key=k, value=v)
    onnx.save(m, model)


def trim_kokoro(folder, keep):
    """voices.bin with only the kept speakers, in order, and the model's speaker list to match."""
    import onnx
    model = os.path.join(folder, "model.onnx")
    meta = {p.key: p.value for p in onnx.load(model, load_external_data=False).metadata_props}
    names = meta["speaker_names"].split(",")
    with open(os.path.join(folder, "voices.bin"), "rb") as f:
        data = f.read()
    if len(data) != len(names) * STYLE_BYTES:
        sys.exit("kokoro voices.bin is not one style per speaker")
    with open(os.path.join(folder, "voices.bin"), "wb") as f:
        for n in keep:
            i = names.index(n)
            f.write(data[i * STYLE_BYTES:(i + 1) * STYLE_BYTES])
    set_metadata(model, {
        "n_speakers": str(len(keep)), "speaker_names": ",".join(keep),
        "id2speaker": ",".join(f"{i}->{n}" for i, n in enumerate(keep)),
        "speaker2id": ",".join(f"{n}->{i}" for i, n in enumerate(keep))}, seed=True)


def piper_tokens(config):
    """sherpa-onnx's tokens.txt from a Piper voice's phoneme map (single symbols only)."""
    ids = json.load(open(config, encoding="utf-8"))["phoneme_id_map"]
    return "".join(f"{k} {v[0]}\n" for k, v in ids.items() if len(k) == 1)


def make_serena(folder):
    """Piper's Serena as sherpa-onnx reads it, then int8 by onnxruntime's standard quantizer."""
    import logging
    from onnxruntime.quantization import QuantType, quantize_dynamic
    logging.getLogger().setLevel(logging.ERROR)  # the quantizer warns about every integer tensor
    model, config = os.path.join(folder, "model.onnx"), os.path.join(folder, "model.onnx.json")
    j = json.load(open(config, encoding="utf-8"))
    set_metadata(model, {
        "model_type": "vits", "comment": "piper", "language": "Italian", "voice": "it",
        "has_espeak": "1", "n_speakers": str(j.get("num_speakers") or 1),
        "sample_rate": str(j["audio"]["sample_rate"])}, drop_all=True)
    with open(os.path.join(folder, "tokens.txt"), "w", encoding="utf-8") as f:
        f.write(piper_tokens(config))
    full = model + ".full"
    os.replace(model, full)
    quantize_dynamic(full, model, weight_type=QuantType.QUInt8)
    os.remove(full)


def manifest(spec, out):
    """voices.json for the app: each voice with the settings the engine and effects need."""
    keep = spec["kokoro_speakers"]
    voices = []
    for v in spec["voices"]:
        v = dict(v)
        if v["engine"] == "kokoro":
            v["sid"], v["model"] = keep.index(v.pop("speaker")), "kokoro"
            v["sample_rate"] = 24000
        else:
            j = json.load(open(os.path.join(out, v["model"], "model.onnx.json"), encoding="utf-8"))
            v["sid"], v["sample_rate"] = 0, j["audio"]["sample_rate"]
            v["length_scale"] = j.get("inference", {}).get("length_scale", 1.0)
        voices.append(v)
    with open(os.path.join(out, "voices.json"), "w", encoding="utf-8") as f:
        json.dump({"voices": voices, "pauses_ms": spec["pauses_ms"]}, f, ensure_ascii=False, indent=1)


def check(spec, out, print_hashes=False):
    """Every made file against its pinned SHA-256."""
    bad = []
    for rel, want in spec["made"].items():
        got = sha256(os.path.join(out, rel))
        if print_hashes:
            print(f"  {rel}: {got}")
        elif got != want:
            bad.append(f"{rel}: made {got}, voices.yaml pins {want or 'nothing'}")
    return bad


def build(cache, out, print_hashes=False):
    spec = yaml.safe_load(open(SPEC, encoding="utf-8"))
    stamp = os.path.join(out, ".made")
    want = sha256(SPEC) + sha256(os.path.abspath(__file__))
    if os.path.exists(stamp) and open(stamp).read() == want and not check(spec, out) and not print_hashes:
        return []
    paths = fetch_all(spec, cache)
    shutil.rmtree(out, ignore_errors=True)
    unpack(spec, paths, out)
    trim_kokoro(os.path.join(out, "kokoro"), spec["kokoro_speakers"])
    make_serena(os.path.join(out, "serena"))
    manifest(spec, out)
    bad = check(spec, out, print_hashes)
    if not bad:
        with open(stamp, "w") as f:
            f.write(want)
    return bad


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--cache", default=os.path.join(HERE, "sources", "voices"))
    ap.add_argument("--out", default=os.path.join(HERE, "..", "app", "assets", "voices"))
    ap.add_argument("--print-hashes", action="store_true")
    a = ap.parse_args()
    bad = build(a.cache, a.out, a.print_hashes)
    for b in bad:
        print(b, file=sys.stderr)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
