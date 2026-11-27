# The 1962 calendar

Which Mass is said on each date (task 2.1, R6.1). A Python port of Divinum Officium's occurrence
rules (`horascommon.pl` `occurrence`, `Date.pm`, `Directorium.pm`) for the 1960 rubrics and the Mass
only. Divinum Officium's Perl is never run. The pipeline computes every date in a range and stores
the result in the pack, so the app only looks dates up (decision of 2 November 2026).

| File | Holds |
| --- | --- |
| `dates.py` | Our corrections to Divinum Officium's data, and date arithmetic: Easter, Advent, weeks |
| `directorium.py` | Divinum Officium's tables: transfers and the files for each date |
| `occurrence.py` | Ranks, and which Mass wins on a date |
| `rows.py` | What the app shows: title, rank, class, color and season for each date |

For each date the result names the Divinum Officium file of the winning Mass, its rank number, and
the first commemoration, if any. `days()` turns that into the rows the app shows.

Our corrections to Divinum Officium's data, taken from the 1962 Missal's Calendarium, are in
`calendar/tlm_1962.yaml`.

A celebration with no Propers entry yet (a transferred feast, Our Lady on Saturday, a file used
only for a commemoration) is listed with the seasons it falls in, so its Propers can be built. When
a commemorated saint's file shares its date with the day's feast (for example St Praxedes on 21
July), its ID gets `.c`.
