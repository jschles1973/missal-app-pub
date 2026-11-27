// The Mass assembler (design §5, task 3.1): calendar, Ordinary, the day's Propers and
// readings, then rows with section, diagram position and posture (R5.3). Pure Dart.
// The steps are in README.md.

import '../data/content_pack.dart';
import 'latin_mass.dart';
import 'model.dart';
import 'todays_mass.dart';

/// Builds the Mass of any date from the two packs.
class Assembler {
  const Assembler({required this.core, required this.ordinary});

  /// Calendar, 1962 Ordinary and Propers, stand-in readings.
  final ContentPack core;

  /// The modern Order of Mass, the Roman Missal's Propers, the Lectionary.
  final ContentPack ordinary;

  /// The Mass of [date] in [form] ('OF' or 'TLM'); an unheld [kind] falls back to Low Mass.
  Mass? mass(DateTime date, {required String form, String kind = 'low'}) {
    final day = core.day(date, form: form);
    if (day == null) return null;
    if (form == 'TLM') {
      final template =
          core.mass('tlm.sanct.12-08.$kind') ??
          core.mass('tlm.sanct.12-08.low');
      if (template == null) return null;
      final propers = variantFor(core.propers(day.celebrationId), day.season);
      final preface = core.propers(prefaceId(propers?.preface));
      return todaysLatinMass(
        template,
        day,
        propers,
        preface: preface.isEmpty ? null : preface.first.slots['prefatio'],
      );
    }
    final ids = ordinary.massIds;
    if (ids.isEmpty) return null;
    return todaysModernMass(
      ordinary.mass(ids.first)!,
      day,
      core.readings(day),
      licensed: ordinary.readings(day),
      missal: ordinary.propers(
        'of.missal.${day.celebrationId.replaceFirst('of.', '')}',
      ),
    );
  }
}

/// One row of a flattened Mass.
sealed class MassRow {
  const MassRow(this.section, this.pos, this.up);

  /// Index of the row's section in the Mass.
  final int section;

  /// Diagram position and posture here: the section's until an item changes them (R5.3).
  final String pos;
  final Posture up;
}

/// The start of a rite (Introductory Rites, ...).
class RiteRow extends MassRow {
  const RiteRow(super.section, super.pos, super.up, this.name);
  final String name;
}

/// A part's heading.
class HeadRow extends MassRow {
  const HeadRow(super.section, super.pos, super.up, this.s);
  final Section s;
}

/// A choice's chips (R3.13); its picked option's items follow as [ItemRow]s.
class ChoiceRow extends MassRow {
  const ChoiceRow(super.section, super.pos, super.up, this.choice, this.picked);
  final Choice choice;
  final String picked;
}

/// A line, rubric, citation or bell.
class ItemRow extends MassRow {
  const ItemRow(super.section, super.pos, super.up, this.item);
  final Item item;
}

/// The option shown for [c]: [saved] if valid, else its initial option, else the first.
String pickFor(Choice c, String? saved) {
  if (c.options.any((o) => o.key == saved)) return saved!;
  return c.options.any((o) => o.key == c.initial)
      ? c.initial!
      : c.options.first.key;
}

/// [mass] as rows: headings, choice chips (not for followers), each picked option's items.
List<MassRow> flatten(Mass mass, String? Function(String group) saved) {
  final out = <MassRow>[];
  final sections = mass.sections;
  final skip = skippedParts(mass, saved);
  var pos = sections.isEmpty ? '' : sections.first.pos;
  var up = sections.isEmpty ? Posture.stand : sections.first.posture;
  String? rite;
  void item(int si, Item i) {
    pos = i.pos ?? pos;
    up = i.up ?? up;
    out.add(ItemRow(si, pos, up, i));
  }

  for (var si = 0; si < sections.length; si++) {
    final s = sections[si];
    if (skip.contains(si)) continue;
    if (s.rite != rite) {
      rite = s.rite;
      out.add(RiteRow(si, pos, up, s.rite));
    }
    pos = s.pos;
    up = s.posture;
    out.add(HeadRow(si, pos, up, s));
    for (final i in s.items) {
      if (i is Choice) {
        final key = pickFor(i, saved(i.group));
        if (!i.follows) out.add(ChoiceRow(si, pos, up, i, key));
        for (final o in i.options.where((o) => o.key == key)) {
          for (final j in o.items) {
            item(si, j);
          }
        }
      } else {
        item(si, i);
      }
    }
  }
  return out;
}

/// Parts left out by a pick: the Kyrie after the "Lord, have mercy" form of the Penitential Act.
Set<int> skippedParts(Mass mass, String? Function(String group) saved) {
  final sections = mass.sections;
  var invoked = false;
  final out = <int>{};
  for (var si = 0; si < sections.length; si++) {
    final s = sections[si];
    if (s.name == 'Kyrie' && invoked) out.add(si);
    for (final c in s.items.whereType<Choice>()) {
      if (s.name != 'Penitential Act') continue;
      final key = pickFor(c, saved(c.group));
      invoked = c.options.any(
        (o) => o.key == key && o.label == 'Lord, have mercy',
      );
    }
  }
  return out;
}

/// Rows that get a diagram in the text (R5.6): where position or posture changes.
Set<int> diagramPoints(List<MassRow> rows) {
  final out = <int>{};
  (String, Posture)? shown;
  for (var k = 0; k < rows.length; k++) {
    final r = rows[k];
    if (r is! ItemRow || (r.item is! Line && r.item is! Bell)) continue;
    if ((r.pos, r.up) == shown) continue;
    shown = (r.pos, r.up);
    out.add(k);
  }
  return out;
}
