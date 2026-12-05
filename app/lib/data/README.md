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

## Latin respelling rules (`respelling_rules.dart`)

Reads `assets/packs/latin_respelling.json`, which `make packs` writes from
`content/rules/latin_respelling.yaml`, once per run (R18.12).
