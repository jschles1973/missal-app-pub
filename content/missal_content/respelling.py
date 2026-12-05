"""Latin respelling rules for the phone's voices: rules/latin_respelling.yaml checked and copied
into the app as latin_respelling.json (R18.12, task 11.1)."""
import json
import os
import re

import yaml

from .rules import HERE

FILE = "latin_respelling.json"


def load(path=os.path.join(HERE, "latin_respelling.yaml")):
    with open(path, encoding="utf-8") as f:
        return yaml.safe_load(f)


def errors(data):
    """Problems that would break the app's respelling; empty when the file is good."""
    out = []
    pairs = [("church_latin", p) for p in data.get("church_latin") or []]
    for code, lang in (data.get("languages") or {}).items():
        for key in ("name", "endings", "words", "letters"):
            if key not in lang:
                out.append(f"latin_respelling.yaml: {code} has no {key}")
        pairs += [(code, p) for p in lang.get("letters") or []]
        pairs += [(code, e[1:]) for e in lang.get("endings") or []]
    for where, p in pairs:
        if len(p) != 2:
            out.append(f"latin_respelling.yaml: {where} rule {p} needs a pattern and a replacement")
            continue
        try:
            re.compile(p[0])
        except re.error as e:
            out.append(f"latin_respelling.yaml: {where} pattern {p[0]!r}: {e}")
    return out


def write(out_dir, data=None):
    data = data or load()
    with open(os.path.join(out_dir, FILE), "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
