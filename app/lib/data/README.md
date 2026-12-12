# Data layer

Content packs (read-only SQLite via `sqlite3`) and their manifests (design §3.3).
The packs are built by `content/` (`make packs`) into `assets/packs/`.

## Rules in `content_pack.dart`

- **Readings (task 1.6a):** a set that names the day's cycles wins over one that names fewer; a
  set with no cycle is read every year.
- **Forms of one part (R3.13):** sections stored as "Penitential Act~I confess", "Penitential
  Act~Have mercy on us", ... become one part holding a Choice between the forms. A form named
  `name~label@group` shares its pick with every part whose forms name the same group: the first
  such part shows the chips, later ones follow it (the Eucharistic Prayer chosen once covers the
  Consecration and what follows the acclamation). A label starting with `*` is the form shown
  before any pick.
- **Day rules (R3.25, R3.26):** a label ending in `#rule` is offered only on the days that rule
  in `content/rules/of_days.yaml` matches; `#!rule` also hides, on those days, the everyday
  form of the same name, or every everyday form if none has it (the Christmas Nicene Creed
  replaces only the plain Nicene Creed; the Easter dismissals replace all the everyday ones). The rules travel in the
  of-ordinary-en pack under `day_rules`; `domain/day_rules.dart` applies them.
- **Marks (R3.24, R3.27):** an item with `t = mark` carries layout only: `head:<text>` (a small
  heading), `optional` (OPTIONAL; on the next box), `music` and `end` (a hymn box around them).

## Latin voice data (`latin_voice_data.dart`)

Reads, once per run, `assets/voices/voices.json` (the voices, their speakers and the pauses, from
`make voices`), `assets/packs/latin_sounds.json` (Piper's sounds for each accented word) and the
words of `assets/packs/latin_words.txt` (Kokoro's list), plus each Piper voice's symbols, so a
word the engine would skip is caught (R20.3).
