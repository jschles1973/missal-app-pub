import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/domain/model.dart';
import 'package:missal/domain/voice_marks.dart';

void main() {
  test('every part the Roman Missal gives music for may be sung or said', () {
    final pack = ContentPack.open('assets/packs/of-ordinary-en.sqlite');
    final mass = pack.mass('of.sanct.12-08')!;
    bool any(String name) {
      final s = mass.sections.firstWhere((s) => s.name == name);
      final lines = [
        for (final i in s.items)
          if (i is Choice) ...i.options.expand((o) => o.items) else i,
      ].whereType<Line>();
      return lines.any((l) => saidOrSung(name, l));
    }

    for (final name in [
      'Entrance',
      'Greeting',
      'Penitential Act',
      'Kyrie',
      'Gloria',
      'Collect',
      'First Reading',
      'Gospel',
      'Creed',
      'Universal Prayer',
      'Preparation of the Gifts',
      'Prayer over the Offerings',
      'Preface',
      'Sanctus',
      'Eucharistic Prayer',
      'Consecration',
      'Mystery of Faith',
      'Offering and Intercessions',
      'Doxology and Amen',
      "Lord's Prayer",
      'Sign of Peace',
      'Agnus Dei',
      'Communion',
      'Prayer after Communion',
      'Blessing',
      'Dismissal',
    ]) {
      expect(any(name), isTrue, reason: name);
    }
    final offertory = mass.sections
        .firstWhere((s) => s.name == 'Preparation of the Gifts')
        .items
        .whereType<Line>();
    expect(
      offertory
          .where((l) => l.en.startsWith('Blessed are you'))
          .any((l) => saidOrSung('Preparation of the Gifts', l)),
      isFalse,
    );
    final silent = mass.sections
        .expand((s) => s.items)
        .whereType<Line>()
        .where((l) => l.voice == Voice.silent);
    expect(silent, isNotEmpty);
    expect(
      silent.any((l) => saidOrSung('Preparation of the Gifts', l)),
      isFalse,
    );
    pack.close();
  });

  test('an icon starts each part and each response of the people', () {
    // Penitential Act said, then a sung Kyrie with the people in the same voice.
    final icons = voiceIcons({
      0: null,
      1: ('P', 'aloud'),
      2: ('℟', 'aloud'),
      3: ('℟', 'aloud'),
      4: ('P', 'aloud'),
      5: ('℟', 'aloud'),
      6: null,
      7: ('P', 'either'),
      8: ('℟', 'either'),
      9: ('P', 'either'),
      10: ('℟', 'either'),
      11: ('℟', 'silent'),
    });
    expect(icons.keys, [1, 2, 5, 7, 8, 10, 11]);
    expect(icons[11], 'silent');
  });
}
