"""English phone-voice settings: rules/english_speech.yaml checked and copied into the app as
english_speech.json (R7.7, R7.10)."""
import json
import os

import yaml

from .rules import HERE

FILE = "english_speech.json"


def load(path=os.path.join(HERE, "english_speech.yaml")):
    with open(path, encoding="utf-8") as f:
        return yaml.safe_load(f)


def errors(data):
    """Problems that would break the app's English speech; empty when the file is good."""
    out = []
    voices = data.get("voices") or []
    if not voices:
        out.append("english_speech.yaml: no voices")
    for v in voices:
        if not all(v.get(k) for k in ("id", "label", "name")):
            out.append(f"english_speech.yaml: voice {v} needs an id, a label and a name")
        elif not v["name"].endswith("-local"):
            out.append(f"english_speech.yaml: {v['name']} is not an offline voice (-local)")
    for key in ("sentence", "line"):
        ms = (data.get("pauses_ms") or {}).get(key)
        if not isinstance(ms, int) or not 0 <= ms <= 5000:
            out.append(f"english_speech.yaml: pause {key} must be 0 to 5000 ms")
    for word in data.get("words") or {}:
        if word != word.lower() or " " in word:
            out.append(f"english_speech.yaml: word {word!r} must be one lower-case word")
    return out


def write(out_dir, data=None):
    data = data or load()
    with open(os.path.join(out_dir, FILE), "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
