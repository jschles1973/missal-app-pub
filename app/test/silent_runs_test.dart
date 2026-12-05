// Collapse silent prayers: which items join a run (R2.7, R3.17, task 13.3).

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/assembler.dart';
import 'package:missal/domain/model.dart';
import 'package:missal/domain/silent_runs.dart';

Line _line(String id, Voice v) =>
    Line(id: id, source: 't', who: 'P', voice: v, la: id, en: id);
Rubric _rubric(String id) => Rubric(id: id, source: 't', en: id);

ItemRow _row(Item i, [int section = 0]) =>
    ItemRow(section, 'altar', Posture.stand, i);

void main() {
  test('silent lines with rubrics between them become one line', () {
    final rows = collapseSilent([
      _row(_line('a', Voice.aloud)),
      _row(_line('s1', Voice.silent)),
      _row(_rubric('r1')),
      _row(_line('s2', Voice.silent)),
      _row(_rubric('after')),
      _row(_line('b', Voice.aloud)),
    ]);
    final items = rows.map((r) => (r as ItemRow).item).toList();
    expect(items.length, 4);
    final run = items[1] as SilentRun;
    expect(run.en, 'The priest prays silently.');
    expect(run.voice, Voice.silent);
    expect(run.items.map((i) => i.id), ['s1', 'r1', 's2']);
    // The rubric after the run's last silent line stays visible.
    expect(items[2].id, 'after');
  });

  test('a bell, a spoken line or a new part splits a run', () {
    final rows = collapseSilent([
      _row(_line('s1', Voice.silent)),
      _row(const Bell(id: 'bell', source: 't', label: 'Bell', rings: 1)),
      _row(_line('s2', Voice.silent)),
      _row(_line('s3', Voice.silent), 1),
    ]);
    final items = rows.map((r) => (r as ItemRow).item).toList();
    expect(items.map((i) => i.runtimeType), [
      SilentRun,
      Bell,
      SilentRun,
      SilentRun,
    ]);
  });
}
