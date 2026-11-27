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

  /// Every item of [m], options of choices included.
  Iterable<Item> all(Mass m) => m.sections.expand(
    (s) => s.items.expand(
      (i) => i is Choice ? i.options.expand((o) => o.items) : [i],
    ),
  );

  test('Dec 8 is the Mass in the packs, in both forms (task 3.1)', () {
    final dec8 = DateTime(2026, 12, 8);
    final of = a.mass(dec8, form: 'OF')!;
    final low = a.mass(dec8, form: 'TLM')!;
    expect(of.celebrationId, 'of.sanct.12-08');
    expect(of.sections.length, ord.mass('of.sanct.12-08')!.sections.length);
    expect(
      low.sections.length,
      core.mass('tlm.sanct.12-08.low')!.sections.length,
    );
  });

  test('the Order of Mass is shared; Dec 8\'s own texts stay on Dec 8', () {
    final dec8 = ord.mass('of.sanct.12-08')!;
    final ordinary = all(dec8).where((i) => i.id.startsWith('of.ord.'));
    final own = all(dec8).where((i) => i.id.startsWith('of.sanct.12-08.'));
    expect(ordinary.length, greaterThan(200));
    expect(
      own.map((i) => i.id.split('.')[3]).toSet(),
      containsAll(['collect', 'preface', 'universal-prayer']),
    );
    for (final d in [
      DateTime(2026, 11, 4),
      DateTime(2026, 11, 8),
      DateTime(2027, 4, 4),
    ]) {
      for (final form in ['OF', 'TLM']) {
        final m = a.mass(d, form: form)!;
        final leftover = all(m).where(
          (i) =>
              i.id.startsWith('of.sanct.12-08.') ||
              i.id.startsWith('tlm.sanct.12-08.'),
        );
        expect(leftover.map((i) => i.id), isEmpty, reason: '$form $d');
      }
    }
  });

  test('every date of 2026 assembles in both forms', () {
    for (
      var d = DateTime(2026);
      d.year == 2026;
      d = d.add(const Duration(days: 1))
    ) {
      for (final form in ['OF', 'TLM']) {
        final m = a.mass(d, form: form);
        expect(m, isNotNull, reason: '$form $d');
        expect(
          m!.sections.where(
            (s) => s.name == 'Gospel' || s.name == 'Evangelium',
          ),
          isNotEmpty,
          reason: '$form $d',
        );
      }
    }
  });

  test('flatten: postures and positions carry on; choices follow picks', () {
    final m = a.mass(DateTime(2026, 12, 8), form: 'OF')!;
    final rows = flatten(
      m,
      (g) => g == 'order.eucharistic-prayer' ? 'IV' : null,
    );
    final heads = rows.whereType<HeadRow>().toList();
    expect(heads.length, m.sections.length);
    for (final h in heads) {
      expect(h.pos, h.s.pos);
      expect(h.up, h.s.posture);
    }
    // Lines inherit the part's posture unless they change it.
    final walk = rows.whereType<ItemRow>().firstWhere(
      (r) => r.item.up == Posture.walk,
    );
    final next = rows[rows.indexOf(walk) + 1];
    expect(next.up, Posture.walk);
    // One chip row for the Eucharistic Prayer; all three parts show IV.
    final ep = rows.whereType<ChoiceRow>().where(
      (r) => r.choice.group == 'order.eucharistic-prayer',
    );
    expect(ep.single.picked, 'IV');
    final lines = rows
        .whereType<ItemRow>()
        .map((r) => r.item)
        .whereType<Line>()
        .map((l) => l.en);
    expect(
      lines.where((l) => l.startsWith('For when the hour had come')),
      hasLength(1),
    );
    expect(
      lines.where((l) => l.startsWith('At the time he was betrayed')),
      isEmpty,
    );
    // With no pick, the initial form (II) shows.
    final plain = flatten(m, (_) => null);
    expect(
      plain
          .whereType<ChoiceRow>()
          .firstWhere((r) => r.choice.group == 'order.eucharistic-prayer')
          .picked,
      'II',
    );
  });

  group('High Mass (task 4.2)', () {
    List<String> names(Mass m) => [for (final s in m.sections) s.name];
    Section part(Mass m, String name) =>
        m.sections.firstWhere((s) => s.name == name);
    Iterable<Line> lines(Mass m, String name) =>
        part(m, name).items.whereType<Line>();

    test('the Asperges on Sundays, the Vidi aquam in Eastertide', () {
      // Advent Sunday, Easter Sunday 2027 + 1 week, and a Wednesday.
      final advent = a.mass(DateTime(2026, 11, 29), form: 'TLM', kind: 'high')!;
      final easter = a.mass(DateTime(2027, 4, 4), form: 'TLM', kind: 'high')!;
      final weekday = a.mass(DateTime(2026, 11, 4), form: 'TLM', kind: 'high')!;
      expect(names(advent).first, 'Asperges');
      expect(names(advent), isNot(contains('Vidi aquam')));
      expect(names(easter).first, 'Vidi aquam');
      expect(names(easter), isNot(contains('Asperges')));
      expect(names(weekday), isNot(contains('Asperges')));
      expect(names(weekday), isNot(contains('Vidi aquam')));
      // Passion Sunday: no Glory be in the Asperges.
      final passion = a.mass(DateTime(2027, 3, 14), form: 'TLM', kind: 'high')!;
      expect(
        lines(passion, 'Asperges').where((l) => l.la.startsWith('Glória')),
        isEmpty,
      );
      expect(
        lines(advent, 'Asperges').where((l) => l.la.startsWith('Glória')),
        isNotEmpty,
      );
    });

    test('no Prayers after Low Mass, and the rank line says High Mass', () {
      final m = a.mass(DateTime(2026, 11, 29), form: 'TLM', kind: 'high')!;
      expect(m.kind, 'high');
      expect(names(m), isNot(contains('Prayers after Low Mass')));
      expect(m.rankLine, endsWith('High Mass'));
      final low = a.mass(DateTime(2026, 11, 29), form: 'TLM')!;
      expect(names(low), contains('Prayers after Low Mass'));
      expect(names(low), isNot(contains('Asperges')));
    });

    test("the day's Propers are sung by the choir and the priest", () {
      final m = a.mass(DateTime(2026, 11, 29), form: 'TLM', kind: 'high')!;
      final introit = lines(m, 'Introit');
      expect(introit.first.la, startsWith('Ad te levávi'));
      expect(introit.every((l) => l.who == 'Ch'), isTrue);
      expect(introit.every((l) => l.voice == Voice.sung), isTrue);
      final collect = lines(m, 'Collect');
      expect(collect.map((l) => l.voice).toSet(), {Voice.sung});
      expect(lines(m, 'Epistle').first.voice, Voice.sung);
      final gospel = lines(m, 'Gospel');
      expect(gospel.firstWhere((l) => l.la.startsWith('Glória tibi')).who, '℟');
      expect(
        gospel.firstWhere((l) => l.la.startsWith('Per evangélica')).voice,
        Voice.silent,
      );
      // The Kyrie, Sanctus and Agnus Dei are the choir's.
      for (final p in ['Kyrie', 'Sanctus', 'Agnus Dei']) {
        expect(lines(m, p).every((l) => l.who == 'Ch'), isTrue, reason: p);
      }
      // The priest intones the Gloria, the choir continues (a Sunday after Pentecost).
      final pent = a.mass(DateTime(2027, 7, 4), form: 'TLM', kind: 'high')!;
      final gloria = lines(pent, 'Gloria').toList();
      expect(gloria.first.who, 'P');
      expect(gloria.first.voice, Voice.sung);
      expect(gloria[1].who, 'Ch');
    });

    test('the Secret is said silently at every kind of Mass', () {
      for (final kind in ['low', 'high']) {
        final m = a.mass(DateTime(2026, 11, 29), form: 'TLM', kind: kind)!;
        final priest = lines(m, 'Secret').where((l) => l.who == 'P');
        expect(priest, isNotEmpty, reason: kind);
        expect(
          priest.every((l) => l.voice == Voice.silent),
          isTrue,
          reason: kind,
        );
      }
    });

    test("every day's Gospel has its answers, at Low Mass too", () {
      for (final kind in ['low', 'high']) {
        final m = a.mass(DateTime(2026, 11, 29), form: 'TLM', kind: kind)!;
        final la = lines(m, 'Gospel').map((l) => l.la).toList();
        final at = la.indexWhere((l) => l.startsWith('Sequéntia'));
        expect(la[at + 1], startsWith('Glória tibi'), reason: kind);
        expect(la[la.length - 2], startsWith('Laus tibi'), reason: kind);
        expect(la.last, startsWith('Per evangélica'), reason: kind);
      }
    });

    test('Dec 8 at High Mass is the High Mass in the pack', () {
      final m = a.mass(DateTime(2026, 12, 8), form: 'TLM', kind: 'high')!;
      expect(m.id, 'tlm.sanct.12-08.high');
      // Dec 8, 2026 is a Tuesday: no Asperges.
      expect(names(m), isNot(contains('Asperges')));
      expect(lines(m, 'Introit').first.who, 'Ch');
    });
  });

  test('Solemn High Mass: the deacon and subdeacon sing (task 4.3)', () {
    final m = a.mass(DateTime(2026, 11, 29), form: 'TLM', kind: 'solemn')!;
    expect(m.kind, 'solemn');
    expect(m.rankLine, endsWith('Solemn High Mass'));
    Iterable<Line> lines(String name) =>
        m.sections.firstWhere((s) => s.name == name).items.whereType<Line>();
    expect(
      m.sections.map((s) => s.name),
      containsAllInOrder(['Asperges', 'Incensation of the Altar', 'Introit']),
    );
    // The day's Epistle by the subdeacon, its Gospel by the deacon.
    expect(lines('Epistle').first.who, 'Sd');
    final gospel = lines('Gospel').toList();
    expect(gospel.firstWhere((l) => l.la.startsWith('Sequéntia')).who, 'D');
    expect(gospel.first.who, 'D'); // Munda cor
    expect(
      lines('Dismissal').firstWhere((l) => l.la.startsWith('Ite')).who,
      'D',
    );
  });

  test('diagrams in the text: only where something changes (R5.6)', () {
    for (final (form, kind) in [
      ('OF', 'low'),
      ('TLM', 'low'),
      ('TLM', 'solemn'),
    ]) {
      final m = a.mass(DateTime(2027, 7, 4), form: form, kind: kind)!;
      final rows = flatten(m, (_) => null);
      final at = diagramPoints(rows).toList()..sort();
      expect(at, isNotEmpty);
      // The first line gets one; no two in a row are the same.
      final first = rows.indexWhere((r) => r is ItemRow && r.item is Line);
      expect(at.first, lessThanOrEqualTo(first));
      for (var k = 1; k < at.length; k++) {
        final a0 = rows[at[k - 1]], a1 = rows[at[k]];
        expect(
          (a0.pos, a0.up) == (a1.pos, a1.up),
          isFalse,
          reason: '$form $kind row ${at[k]}',
        );
      }
    }
  });

  test('the cycle and holy day lines (task 4.4)', () {
    CalendarDay of(int y, int m, int d) =>
        core.day(DateTime(y, m, d), form: 'OF')!;
    expect(of(2026, 11, 29).cycleLine, 'Year B'); // First Sunday of Advent
    expect(of(2026, 11, 4).cycleLine, 'Year II'); // a memorial
    expect(of(2026, 11, 2).cycleLine, isNull); // All Souls
    expect(core.day(DateTime(2026, 11, 29), form: 'TLM')!.cycleLine, isNull);
    expect(of(2026, 12, 8).holyDayLine, 'Holy Day of Obligation');
    expect(of(2027, 11, 1).holyDayLine, contains('lifted'));
    expect(of(2026, 11, 4).holyDayLine, isNull);
  });

  test('every day from 2025 to 2027 opens a Mass in both forms (6.1-6.3)', () {
    for (
      var d = DateTime(2025);
      d.year < 2028;
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      for (final form in ['OF', 'TLM']) {
        final m = a.mass(d, form: form);
        expect(m, isNotNull, reason: '$form $d');
        expect(m!.sections, isNotEmpty, reason: '$form $d');
      }
    }
  });
}
