// Day rules pick the modern Mass's options for the day: the Easter alleluia
// dismissal, the Christmas kneel, the Solemn Blessing of the season (R3.25, R3.26).

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/domain/assembler.dart';
import 'package:missal/domain/model.dart';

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

  List<String> labels(DateTime d, String part) {
    final m = a.mass(d, form: 'OF')!;
    final c = m.sections.singleWhere((s) => s.name == part).items.single;
    return [for (final o in (c as Choice).options) o.label];
  }

  test('Easter Sunday and its octave dismiss with the double alleluia', () {
    for (final d in [DateTime(2027, 3, 28), DateTime(2027, 3, 31)]) {
      final got = labels(d, 'Dismissal');
      expect(got, hasLength(2), reason: '$d');
      expect(got.every((l) => l.contains('alleluia')), isTrue, reason: '$d');
    }
    expect(
      labels(
        DateTime(2027, 4, 11),
        'Dismissal',
      ).any((l) => l.contains('alleluia')),
      isFalse,
    );
  });

  test(
    'Christmas: the Nicene Creed with the kneel, and the Apostles\' Creed',
    () {
      bool kneels(DateTime d) {
        final m = a.mass(d, form: 'OF')!;
        final c = m.sections.singleWhere((s) => s.name == 'Creed').items.single;
        return (c as Choice).options.any(
          (o) => o.when == 'kneel-at-incarnation',
        );
      }

      expect(kneels(DateTime(2026, 12, 25)), isTrue);
      // Only the Nicene Creed has "and became man"; the Apostles' Creed stays (Jason).
      expect(labels(DateTime(2026, 12, 25), 'Creed'), [
        'Nicene Creed',
        'Apostles’ Creed',
      ]);
      expect(kneels(DateTime(2026, 12, 13)), isFalse);
    },
  );

  test('Advent offers only the Advent Solemn Blessing', () {
    final got = labels(DateTime(2026, 12, 13), 'Blessing');
    final solemn = got.where((l) => l.contains('Solemn Blessing')).toList();
    expect(solemn, hasLength(1));
    expect(solemn.single, startsWith('Advent'));
    expect(got.first, 'Simple blessing');
  });

  test('a day with no Solemn Blessing keeps the simple one alone', () {
    final got = labels(DateTime(2027, 2, 17), 'Blessing');
    expect(got.where((l) => l.contains('Solemn Blessing')), isEmpty);
  });
}
