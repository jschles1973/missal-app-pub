// Sung or Said: one pick sets who leads the antiphons, psalm and Alleluia,
// and where the diagram puts them (R3.30).

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/domain/assembler.dart';
import 'package:missal/domain/model.dart';
import 'package:missal/domain/sung_or_said.dart';

void main() {
  late ContentPack core, ord;
  late Assembler a;
  setUpAll(() {
    core = ContentPack.open('assets/packs/core.sqlite');
    ord = ContentPack.open('assets/packs/of-ordinary-en.sqlite');
    a = Assembler(core: core, ordinary: ord);
  });
  tearDownAll(() {
    core.close();
    ord.close();
  });

  /// The rows of [part] on [d], with the pick [saved] (null = the day's default).
  List<MassRow> part(DateTime d, String name, [String? saved]) {
    final m = a.mass(d, form: 'OF')!;
    final si = m.sections.indexWhere((s) => s.name == name);
    return flatten(
      m,
      (g) => g == sungOrSaidGroup ? saved : null,
    ).where((r) => r.section == si).toList();
  }

  Iterable<Line> lines(List<MassRow> rows) =>
      rows.whereType<ItemRow>().map((r) => r.item).whereType<Line>();

  test('one chip row, at the start of the Mass; Sunday sung, weekday said', () {
    String initial(DateTime d) {
      final m = a.mass(d, form: 'OF')!;
      final rows = flatten(m, (_) => null).whereType<ChoiceRow>();
      final c = rows.where((r) => r.choice.group == sungOrSaidGroup);
      expect(c, hasLength(1));
      expect(m.sections[c.single.section].name, 'Entrance');
      return c.single.picked;
    }

    expect(initial(DateTime(2026, 12, 13)), 'Sung');
    expect(initial(DateTime(2026, 12, 25)), 'Sung');
    expect(initial(DateTime(2026, 12, 16)), 'Said');
  });

  test('sung: the cantor leads the psalm at the ambo', () {
    final rows = part(DateTime(2026, 12, 13), 'Responsorial Psalm');
    expect(lines(rows).map((l) => l.who), contains('Ch'));
    expect(rows.first.pos, 'ambo-psalm');
    final alleluia = part(DateTime(2026, 12, 13), 'Gospel Acclamation');
    expect(alleluia.first.pos, 'ambo-psalm');
  });

  test(
    'said: the reader takes every cantor line, aloud, and the diagram follows',
    () {
      for (final name in sungOrSaidParts) {
        final rows = part(DateTime(2026, 12, 13), name, 'Said');
        expect(lines(rows).where((l) => l.who == 'Ch'), isEmpty, reason: name);
        expect(
          lines(rows).where((l) => l.who != 'M' && l.voice == Voice.sung),
          isEmpty,
          reason: name,
        );
      }
      final psalm = part(DateTime(2026, 12, 13), 'Responsorial Psalm', 'Said');
      expect(lines(psalm).map((l) => l.who), contains('L'));
      expect(psalm.first.pos, 'ambo');
    },
  );

  test('the pick leaves the rest of the Mass, and hymns, as they are', () {
    final gloria = part(DateTime(2026, 12, 13), 'Gloria', 'Said');
    expect(gloria, isEmpty, reason: 'no Gloria in Advent');
    final hymn = lines(part(DateTime(2026, 12, 13), 'Entrance', 'Said'));
    expect(
      hymn.where((l) => l.who == 'M').every((l) => l.voice == Voice.sung),
      isTrue,
    );
    final latin = a.mass(DateTime(2026, 12, 13), form: 'TLM')!;
    expect(sungOrSaidPick(latin, (_) => null), isNull);
  });
}
