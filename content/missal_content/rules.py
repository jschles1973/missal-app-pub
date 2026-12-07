"""Tagging rules and hand corrections, kept in YAML under content/rules/ (task 1.5).

Each rule counts its matches, so the build reports coverage and stale rules."""
import os

import yaml

HERE = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "rules")


def _list(v):
    return v if isinstance(v, list) else [v]


class Rules:
    def __init__(self, name):
        self.name = name
        with open(os.path.join(HERE, f"{name}.yaml"), encoding="utf-8") as f:
            self.data = yaml.safe_load(f)
        self.hits = {}  # rule label -> number of items it set

    # --- sections ---------------------------------------------------------
    def section(self, sid):
        s = self.data["sections"][sid]
        return {"name": s["name"], "la": s["la"], "rite": self.data["rites"][s["rite"]],
                "posture": s["posture"], "pos": s["pos"], "items": []}

    def section_name(self, sid):
        return self.data["sections"][sid]["name"]

    def get(self, key, default=None):
        return self.data.get(key, default)

    # --- matching ---------------------------------------------------------
    def matches(self, when, item, section_name):
        la = item.get("la") or ""
        for k, v in when.items():
            if k == "section":
                if section_name not in [self.section_name(s) for s in _list(v)]:
                    return False
            elif k == "starts":
                if not la.startswith(tuple(_list(v))):
                    return False
            elif k == "en_starts":
                if not (item.get("en") or "").startswith(tuple(_list(v))):
                    return False
            elif k == "not_starts":
                if la.startswith(tuple(_list(v))):
                    return False
            elif k == "text":
                if la != v:
                    return False
            elif k == "not_text":
                if la == v:
                    return False
            elif k == "en":
                if item.get("en") != v:
                    return False
            elif k == "who":
                if item.get("who") not in _list(v):
                    return False
            else:
                raise ValueError(f"{self.name}.yaml: unknown condition {k!r}")
        return True

    def hit(self, label):
        self.hits[label] = self.hits.get(label, 0) + 1

    # --- voice ------------------------------------------------------------
    def tag_voice(self, mass):
        """Set `voice` on every line; returns {item id(): rule label} for coverage."""
        set_by = {}
        for sec in mass["sections"]:
            started = {}
            for item in sec["items"]:
                if item["t"] != "line" or item.get("fixed_voice"):
                    continue
                item["voice"] = "aloud"
                for n, rule in enumerate(self.data.get("voice", [])):
                    after = rule.get("after")
                    if after and not started.get(n):
                        if self.matches(after, item, sec["name"]):
                            started[n] = True
                        continue
                    if self.matches(rule["when"], item, sec["name"]):
                        item["voice"] = rule["set"]
                        label = f"voice #{n + 1} ({rule['set']})"
                        set_by[id(item)] = label
                        self.hit(label)
        return set_by

    # --- corrections ------------------------------------------------------
    def correct(self, mass):
        for n, rule in enumerate(self.data.get("corrections", [])):
            for sec in mass["sections"]:
                for item in sec["items"]:
                    if self.matches(rule["when"], item, sec["name"]):
                        item.update(rule["set"])
                        self.hit(f"correction #{n + 1}")

    def unused(self):
        """Labels of rules that matched nothing."""
        labels = [f"voice #{n + 1} ({r['set']})" for n, r in enumerate(self.data.get("voice", []))]
        labels += [f"correction #{n + 1}" for n in range(len(self.data.get("corrections", [])))]
        labels += [f"trigger #{n + 1}" for n in range(len(self.data.get("triggers", [])))]
        labels += [f"genuflection #{n + 1}" for n in range(len(self.data.get("genuflections", [])))]
        return [x for x in labels if not self.hits.get(x)]
