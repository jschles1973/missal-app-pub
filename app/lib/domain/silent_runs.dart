// Collapse silent prayers (R2.7, R3.17): each run of silent lines, with the
// rubrics between them, shown as one line. Pure Dart.

import 'assembler.dart';
import 'model.dart';

/// One line standing for a run of silent prayers; [items] are the run's own.
class SilentRun extends Line {
  const SilentRun({required super.id, required this.items})
    : super(
        source: 'missal-app',
        who: 'P',
        voice: Voice.silent,
        la: words,
        en: words,
      );

  final List<Item> items;

  static const words = 'The priest prays silently.';
}

bool _silent(MassRow r) =>
    r is ItemRow && r.item is Line && (r.item as Line).voice == Voice.silent;

// Rubrics and citations join a run only between its silent lines; a bell or spoken line ends it (Jason).
bool _between(MassRow r) =>
    r is ItemRow && (r.item is Rubric || r.item is Cite);

/// [rows] with each run of silent lines in one section replaced by a [SilentRun].
List<MassRow> collapseSilent(List<MassRow> rows) {
  final out = <MassRow>[];
  var k = 0;
  while (k < rows.length) {
    final first = rows[k];
    if (!_silent(first)) {
      out.add(first);
      k++;
      continue;
    }
    var last = k; // the run's last silent line
    for (var j = k + 1; j < rows.length; j++) {
      final r = rows[j];
      if (r.section != first.section) break;
      if (_silent(r)) {
        last = j;
      } else if (!_between(r)) {
        break;
      }
    }
    final run = [
      for (final r in rows.sublist(k, last + 1)) (r as ItemRow).item,
    ];
    out.add(
      ItemRow(
        first.section,
        first.pos,
        first.up,
        SilentRun(id: 'silent.${run.first.id}', items: run),
      ),
    );
    k = last + 1;
  }
  return out;
}
