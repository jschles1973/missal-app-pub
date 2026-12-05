import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/domain/latin_mass.dart';
import 'package:missal/domain/model.dart';

void main() {
  final core = ContentPack.open('assets/packs/core.sqlite');
  final low = core.mass('tlm.sanct.12-08.low')!;

  Mass massOn(DateTime date) {
    final day = core.day(date, form: 'TLM')!;
    final propers = variantFor(core.propers(day.celebrationId), day.season);
    final preface = core.propers(prefaceId(propers?.preface));
    return todaysLatinMass(
      low,
      day,
      propers,
      preface: preface.isEmpty ? null : preface.first.slots['prefatio'],
    );
  }

  String prefaceOf(Mass m) => m.sections
      .expand((s) => s.items)
      .whereType<Line>()
      .firstWhere((l) => l.la.startsWith('Vere dignum'))
      .la;

  test('the day\'s Preface is in the Latin Mass', () {
    // Christmas: the Preface of the Nativity.
    expect(prefaceOf(massOn(DateTime(2026, 12, 25))), contains('incarnáti'));
    // A Sunday after Pentecost: the Preface of the Trinity.
    expect(
      prefaceOf(massOn(DateTime(2027, 7, 4))),
      contains('unigénito Fílio tuo'),
    );
    // The Nativity of Our Lady: her Preface with the feast's word.
    expect(
      prefaceOf(massOn(DateTime(2027, 9, 8))),
      contains('Et te in Nativitáte'),
    );
  });

  test('every day of 2027 has a Preface and no note in its place', () {
    for (
      var d = DateTime(2027);
      d.year == 2027;
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      final m = massOn(d);
      expect(prefaceOf(m), isNotEmpty, reason: '$d');
      final notes = m.sections
          .expand((s) => s.items)
          .whereType<Rubric>()
          .where((r) => r.id == 'today.preface');
      expect(notes, isEmpty, reason: '$d');
    }
  });

  test('the Gradual\'s part is named for the season (R3.22)', () {
    List<String> names(DateTime d) =>
        massOn(d).sections.map((s) => s.name).toList();
    // Second Sunday of Lent 2027, Second Sunday after Easter, a Sunday after Pentecost.
    expect(names(DateTime(2027, 2, 21)), contains('Gradual and Tract'));
    expect(names(DateTime(2027, 4, 11)), contains('Alleluia'));
    expect(names(DateTime(2027, 7, 4)), contains('Gradual and Alleluia'));
    expect(gradualName('Offertory', 'Lent'), 'Offertory');
  });
}
