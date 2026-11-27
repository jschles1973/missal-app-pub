"""The 1962 calendar, part 3: which Mass wins on a date under the 1960 rubrics.
See README.md in this folder."""
from dataclasses import dataclass, field
import re

from .. import propers
from ..do_data import Context
from .dates import corrections, dow, easter, getweek, leap, monthday, sday
from .directorium import Directorium, _sancti, _tempora


# --- ranks --------------------------------------------------------------------

@dataclass
class Office:
    file: str = ""     # e.g. 'Sancti/12-08', 'Tempora/Adv2-0', 'Commune/C10a'
    rank: list = field(default_factory=list)  # DO's Rank: [title, kind, number, common]
    rule: str = ""
    title: str = ""    # [Officium]

    @property
    def n(self):
        try:
            return float(self.rank[2])
        except (IndexError, ValueError):
            return 0.0

    def __bool__(self):
        return bool(self.file)


class Calendar1962:
    def __init__(self, lib):
        self.lib = lib
        self.dir = Directorium(lib)

    def exists(self, f):
        return self.lib.path("Latin", f + ".txt") is not None

    def office(self, f, d, week):
        """Read a file's Rank, Rule and Officium (officestring with the 1960 tweaks)."""
        ctx = Context(tempus=propers.tempus_of(f"{week}-{dow(d)}") if not week.startswith("Nat") else "Nativitatis",
                      dayofweek=dow(d), month=d.month, dayname=week)
        s = dict(self.lib.sections("Latin", f, ctx))
        if f.startswith("Tempora/") and re.match(r"Tempora/(Pent|Epi)", f) and not re.match(r"Tempora/Pent0[1-5]", f):
            md = monthday(d)
            if md and self.exists(f"Tempora/{md}"):
                s.update(self.lib.sections("Latin", f"Tempora/{md}", ctx))
        rank = (s.get("Rank") or "").strip().splitlines()
        rank = rank[0].split(";;") if rank else []
        if re.search(r"Feria.*?(III|IV) Adv", ";;".join(rank), re.I) and d.day > 16 and len(rank) > 2 \
                and rank[2] == "2.1":
            rank[2] = "4.9"
        fix = corrections()[0].get(f)
        if fix and rank:
            rank = (rank + ["", "", ""])[:max(3, len(rank))]
            rank[2] = str(fix["n"])
            if fix.get("title"):
                rank[0] = fix["title"]
        return Office(f, rank, s.get("Rule", ""), (s.get("Officium") or "").strip())

    def occurrence(self, d):
        """(winner, commemoration, week): the Mass of the day and what it commemorates."""
        y, w, week = d.year, dow(d), getweek(d)
        sd = sday(d)
        trs = self.dir.transfers(y)

        # permanent transfers on this day of the year (Tabulae/Tempora), with Sunday-letter filters
        perm = self.dir.tempora.get(sd, "")
        m = re.search(r"::([a-g])", perm)
        if m:
            perm = perm.replace(m.group(0), "")
            e = easter(y)
            code = e.month * 100 + e.day
            letter = (code - 319 + (1 if e.month == 4 else 0)) % 7
            letters = "abcdefg"
            want = letters[letter - 6] if leap(y) and re.match(r"^(?:01|02-[01]|02-2[01239])", sd) else letters[letter]
            if want not in m.group(1):
                perm = ""
        perms = [(_sancti(p) if not re.search("tempora", p, re.I) else p) for p in perm.split("~") if p]
        perm = perms.pop(0) if perms else ""

        transfers = [p for p in trs.get(sd, "").split("~") if p]
        transfers = [(_sancti(t) if not re.search("tempora", t, re.I) else _tempora(t)) for t in transfers]
        transfervigil, transfer = "", ""
        if transfers:
            if transfers[0].endswith("v") and not self.exists(transfers[0]):
                if not (leap(y) and transfers[0].endswith("02-23v")):
                    transfervigil = transfers.pop(0)[:-1]
            else:
                transfer = transfers.pop(0)

        # temporal
        tday = f"Tempora/{week}" + ("" if week.startswith("Nat") else f"-{w}")
        temp_transfer = trs.get(tday, "") or self.dir.tempora.get(tday, "")
        if "~" in temp_transfer:
            tr = temp_transfer.split("~")
            temp_transfer = tr.pop(0)
            if tr and re.search("Tempora", tr[0], re.I):
                tday = tr.pop(0)
            transfers = transfers or tr
        tfile = temp_transfer if re.search("Tempora", temp_transfer, re.I) else tday
        transfered = ""
        if perm and re.search("tempora", perm, re.I) and not self.dir.transfered(perm, y):
            tfile = perm
        elif re.search("tempora", transfer, re.I):
            tfile = transfer
            transfer = transfers.pop(0) if transfers else ""
        elif self.dir.transfered(tfile, y):
            transfered, tfile = tfile, ""
        T = self.office(tfile, d, week) if tfile and (self.exists(tfile) or re.search(r"Epi0", week, re.I)) else Office()

        # sanctoral
        comms = list(self.dir.kalendar.get(sd, []))
        sfile = comms.pop(0) if comms else ""
        if perm and "Sancti" in perm and not self.dir.transfered(perm, y):
            sfile, comms = perm, perms
        elif "Sancti" in transfer:
            sfile, comms = transfer, transfers
        elif sfile and self.dir.transfered(sfile, y):
            transfered, sfile = sfile, ""
        if d.month == 2 and d.day in (22, 23) and leap(y):
            sfile = "" if "02-23o" in sfile else ("Sancti/02-23r" if "02-23" in sfile else sfile)
            comms = [c for c in comms if "02-23o" not in c]

        S = Office()
        if (sfile and self.exists(sfile)) or not re.search("Tempora", temp_transfer):
            if sfile and self.exists(sfile):
                S = self.office(sfile, d, week)
            if S and re.search(r"in.*octava", S.rank[0] if S.rank else "", re.I) and \
                    re.search(r"Quad\d|Quadp3-[3-6]", T.file):
                nxt = comms.pop(0) if comms else ""
                S = self.office(nxt, d, week) if nxt and self.exists(nxt) else Office()
            if temp_transfer and not re.search("Tempora", temp_transfer):
                tt = _sancti(temp_transfer)
                if self.exists(tt):
                    TT = self.office(tt, d, week)
                    if TT.n >= S.n:
                        comms.insert(0, S.file)
                        S = TT
                    else:
                        comms.insert(0, tt)
            tr0 = T.rank[0] if T.rank else ""
            s_all = ";;".join(S.rank)
            if ((T.n >= 6 and S.n < 6)
                    or (not re.search(r"Dominica(?!.*Trinitatis)|Feria|Sabbato|In Octava", tr0, re.I)
                        and ((T.n >= 6 and S.n < 2.1)
                             or (T.n >= 5 and S.n == 2 and re.search(r"infra octavam|post Octavam Asc|Vigilia Pent",
                                                                     s_all, re.I))))
                    or (re.search("vigil", s_all, re.I) and w == 0 and d.month < 12)
                    or (re.search(r"infra octavam|in octava", s_all, re.I) and (d.month < 12 or d.day < 25))
                    or (w == 0 and ((T.n >= 6 and S.n < 6) or (T.n >= 5 and S.n < 5)))):
                S, comms = Office(), []
            elif ((S.n >= 6 and T.n < 6 and not (T.n in (2.1, 3.9, 4.9) or re.search("Dominica", tr0, re.I)))
                  or (re.search("Dominica", tr0, re.I) and not week.startswith("Nat1") and T.n <= 5
                      and S.n >= 5 and re.search("Festum Domini", S.rule, re.I))):
                T = Office()
        else:
            S = Office()

        # Our Lady on Saturday
        if w == 6 and T.n < 1.4 and S.n < 1.4 and not transfervigil:
            c10 = "C10" + ("a" if week.startswith("Adv") else "b" if d.month == 1 or (d.month == 2 and d.day == 1)
                           else "c" if re.match(r"(Epi|Quad)", week) else "Pasc" if week.startswith("Pasc") else "")
            if T.n == 1.15:
                comms.insert(0, T.file)
            T = Office(f"Commune/{c10}", ["Sanctæ Mariæ Sabbato", "Simplex", "1.3", f"vide {c10}"], "",
                       "Sanctæ Mariæ Sabbato")

        if T.file.startswith("Tempora/Nat1") and d.month == 12 and d.day > 28:
            S = self.office(f"Tempora/Nat{d.day}", d, week)
        elif re.match(r"Adv|Quad", week) and S.n > 6 and "12-24" not in S.file and "Patronus" not in S.rule:
            S.rank[2] = "6.01"
        if re.search(r"Epi1-0", T.file) and S.n == 5.6:
            S.rank[2] = "2.9"

        # which wins
        tr0 = T.rank[0] if T.rank else ""
        if not S.n or S.n <= 1.1 or re.search("Sanctæ Mariæ Sabbato", tr0):
            sanct = False
        elif S.n > T.n:
            sanct = True
        elif re.search("Dominica", tr0, re.I) and not week.startswith("Nat1"):
            sanct = (T.n <= 5 and (S.n >= 6 or (S.n >= 5 and re.search("Festum Domini", S.rule, re.I)))) \
                or bool(re.search("Conceptione Immaculata", S.rank[0] if S.rank else ""))
        elif S.rank[1:2] == ["Vigilia"] and re.search("Advent", tr0) and not re.search(r"Quatt?uor", tr0):
            sanct = True
        else:
            sanct = False

        if sanct:
            win = S
            comm = ""
            if S.n < 7 and "01-01" not in S.file and T.n >= (2.1 if S.n >= 5 else 1.5) \
                    and not (re.search("Sangu", S.rank[0] if S.rank else "", re.I) and re.search(r"Cor[dp]", tr0, re.I)):
                comm = T.file
            elif comms:
                comm = comms[0]
        else:
            if T.n < 1.5 and transfervigil and self.exists(transfervigil):
                T = self.office(transfervigil, d, week)
            win = T
            comm = ""
            if S and self._climit(S, T):
                comm = S.file
            elif comms and not re.search(r"omit.*? commemoratio|No commemoratio", T.rule, re.I):
                if self._climit(self.office(comms[0], d, week) if self.exists(comms[0]) else Office(), T):
                    comm = comms[0]
        return win, comm, week

    def _climit(self, c, winner):
        """climit1960 for the Mass: may this be commemorated?"""
        if not c:
            return False
        if "Sancti" not in c.file:
            return True
        if "7-16" in c.file and "C10" in winner.file:
            return False
        if not re.search(r"Tempora|C10", winner.file, re.I):
            return True
        if re.search("Dominica", ";;".join(winner.rank), re.I):
            return c.n >= 5
        return c.n > 1
