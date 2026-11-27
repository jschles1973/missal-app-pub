"""The 1962 calendar, part 2: Divinum Officium's tables (port of Directorium.pm).
See README.md in this folder."""
from dataclasses import dataclass, field
import functools
import os
import re

from .. import propers
from ..do_data import Library
from .dates import VERSION_TAG, easter, leap


# --- directorium (Tabulae) ----------------------------------------------------

@dataclass
class Directorium:
    lib: Library
    _transfers: dict = field(default_factory=dict)

    @functools.cached_property
    def kalendar(self):
        """mm-dd -> [file, commemorated files...] (Sancti/ paths)."""
        out = {}
        for k, (main, comm, _title, _rank) in propers.kalendar_1960(self.lib).items():
            out[k] = [_sancti(f) for f in [main] + comm if f]
        return out

    @functools.cached_property
    def tempora(self):
        """Tabulae/Tempora/Generale.txt rows for 1960: key -> value."""
        out = {}
        for line in open(os.path.join(self.lib.root, "Tabulae", "Tempora", "Generale.txt"), encoding="utf-8"):
            row, _, ver = line.strip().partition(";;")
            if "=" not in row or row.startswith("#"):
                continue
            if not ver or re.search(VERSION_TAG, ver):
                k, v = row.split("=", 1)
                out[k] = v
        return out

    def _transfer_file(self, name, filt):
        path = os.path.join(self.lib.root, "Tabulae", "Transfer", f"{name}.txt")
        if not os.path.exists(path):
            return []
        lines = open(path, encoding="utf-8").read().splitlines()
        r1 = re.compile(r"^(?:Hy|seant)?(?:01|02-[01]|02-2[01239]|dirge1)")
        r2 = re.compile(r"^(?:Hy|seant)?(?:01|02-[01]|02-2[01239]|.*=(01|02-[01]|02-2[0123])|dirge1)")
        if filt == 1:
            return [l for l in lines if not r2.search(l)]
        if filt == 2:
            return [l for l in lines if r1.search(l)]
        return lines

    def transfers(self, year):
        """This year's transfer table (load_transfers): key -> value."""
        if year in self._transfers:
            return self._transfers[year]
        e = easter(year)
        code = e.month * 100 + e.day
        letter = (code - 319 + (1 if e.month == 4 else 0)) % 7
        letters = "abcdefg"
        isleap = leap(year)
        lines = self._transfer_file(letters[letter], 1 if isleap else 0)
        lines += self._transfer_file(str(code), 1 if isleap else 0)
        if isleap:
            lines += self._transfer_file(f"{code}bis", 0)
            nxt = code + 1
            if nxt == 332:
                nxt = 401
            lines += self._transfer_file(letters[letter - 6], 2)
            lines += self._transfer_file(str(nxt), 2)
        out = {}
        for l in lines:
            row, _, ver = l.partition(";;")
            row, ver = row.strip(), ver.strip()
            if not row or row.startswith("#") or "=" not in row:
                continue
            if not ver or re.search(rf"\b{VERSION_TAG}\b", ver):
                k, v = row.split("=", 1)
                out[k] = v
        self._transfers[year] = out
        return out

    def transfered(self, f, year):
        """If file `f` is moved away from its date this year, where to (DO's `transfered`)."""
        s = re.sub(r"^Sancti/", "", f)
        if not s:
            return ""
        folder = s.split("/")[0] + "/" if "/" in s else ""
        for key, val in self.transfers(year).items():
            if not val or re.search(r"dirge|Hy", key, re.I):
                continue
            if re.search("Tempora", val, re.I) and not re.search(r"Epi1-0", val, re.I):
                continue
            if not val.startswith(key) and ((re.search(re.escape(val), s, re.I) and val.startswith(folder))
                                            or re.search(re.escape(s), val, re.I)) \
                    and not re.search(r"v\s*$", val, re.I):
                return key
        return ""


def _sancti(f):
    if f.startswith("../"):
        return f[3:]
    return f if re.match(r"(?i)tempora|sancti|commune", f) else f"Sancti/{f}"


def _tempora(f):
    return f if f.startswith("Tempora/") else "Tempora/" + re.sub(r"^Tempora/", "", f)
