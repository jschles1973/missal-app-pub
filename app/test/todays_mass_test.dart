import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/domain/model.dart';
import 'package:missal/domain/todays_mass.dart';

void main() {
  final core = ContentPack.open('assets/packs/core.sqlite');
  final ord = ContentPack.open('assets/packs/of-ordinary-en.sqlite');
  final ordinary = ord.mass(ord.massIds.first)!;

  Mass on(DateTime d) {
    final day = core.day(d, form: 'OF')!;
    return todaysModernMass(
      ordinary,
      day,
      core.readings(day),
      licensed: ord.readings(day),
      missal: ord.propers(
        'of.missal.${day.celebrationId.replaceFirst('of.', '')}',
      ),
    );
  }

  Section part(Mass m, String name) =>
      m.sections.firstWhere((s) => s.name == name);

  test('Dec 8 is the full Mass as it is, its choices cut to the day', () {
    final m = on(DateTime(2026, 12, 8));
    expect(m.sections.map((s) => s.name), ordinary.sections.map((s) => s.name));
  });

  test('the reader announces each reading by its book (R3.23)', () {
    // First Sunday of Advent, Year B: Isaiah, then 1 Corinthians.
    final m = on(DateTime(2026, 11, 29));
    List<String> said(String name) =>
        part(m, name).items.whereType<Line>().map((l) => l.en).toList();
    expect(
      said('First Reading').first,
      'A reading from the Book of the Prophet Isaiah.',
    );
    expect(
      said('Second Reading').first,
      'A reading from the first Letter of Saint Paul to the Corinthians.',
    );
  });

  test('a Sunday: today\'s readings, Gloria and Creed', () {
    // First Sunday of Advent, Year B: no Gloria in Advent; the Creed.
    final m = on(DateTime(2026, 11, 29));
    final names = m.sections.map((s) => s.name).toList();
    expect(names, isNot(contains('Gloria')));
    expect(names, contains('Creed'));
    final gospel = part(m, 'Gospel').items;
    // The cite reads 'Mk 13:33-37' (stand-in) or 'Mark 13:33-37' (Lectionary).
    expect(
      gospel.whereType<Cite>().single.en,
      matches(r'^(Mk|Mark) 13:33-37$'),
    );
    expect(
      gospel.whereType<Line>().map((l) => l.en),
      contains('A reading from the holy Gospel according to Mark.'),
    );
    final psalm = part(m, 'Responsorial Psalm').items;
    expect(psalm.whereType<Cite>().first.en, matches(r'^(Ps|Psalm) 80:'));
    // The Lectionary's own psalm: the refrain, then stanza and refrain.
    final lines = psalm.whereType<Line>().toList();
    expect(lines.first.who, '℟');
    expect(lines.first.en, startsWith('Lord, make us turn to you'));
    expect(lines[1].who, 'Ch');
    expect(lines[2].en, lines.first.en);
    // Dec 8's own prayer is gone.
    expect(
      part(m, 'Collect').items.whereType<Line>().map((l) => l.en),
      isNot(contains(startsWith('O God, who by the Immaculate Conception'))),
    );
  });

  test('a weekday: no Gloria, no Creed, no second reading', () {
    final m = on(DateTime(2026, 1, 27)); // Tuesday, 3rd week in OT
    final names = m.sections.map((s) => s.name).toList();
    expect(names, isNot(contains('Gloria')));
    expect(names, isNot(contains('Creed')));
    expect(names, isNot(contains('Second Reading')));
    expect(part(m, 'First Reading').items.whereType<Cite>(), isNotEmpty);
  });

  test('the Gospel Acclamation of the day, where the pack has it', () {
    final day = core.day(DateTime(2026, 11, 2), form: 'OF')!;
    final lic = ord.readings(day);
    var acc = part(on(DateTime(2026, 11, 2)), 'Gospel Acclamation').items;
    // All Souls offers several acclamations: check the first.
    final choice = acc.whereType<Choice>().firstOrNull;
    if (choice != null) acc = choice.options.first.items;
    if (lic != null && lic.slots.containsKey('acclamation')) {
      final lines = acc.whereType<Line>().toList();
      expect(lines.first.who, '℟');
      expect(lines.first.en, startsWith('Alleluia'));
      expect(lines.last.en, lines.first.en);
    } else {
      expect(acc.whereType<Rubric>().last.en, contains('not in the app yet'));
    }
  });

  test('every date of 2027 assembles with a Gospel', () {
    for (var d = DateTime(2027, 1, 1); d.year == 2027;) {
      final m = on(d);
      expect(part(m, 'Gospel').items, isNotEmpty, reason: d.toIso8601String());
      d = DateTime(d.year, d.month, d.day + 1);
    }
  });

  test('All Souls: every permitted reading is a choice (R3.13)', () {
    final day = core.day(DateTime(2026, 11, 2), form: 'OF')!;
    final lic = ord.readings(day);
    if (lic == null || !lic.slots.containsKey('gospel~1')) {
      return; // a pack built without the Lectionary texts
    }
    final m = on(DateTime(2026, 11, 2));
    Choice choice(String name) =>
        part(m, name).items.whereType<Choice>().single;
    final gospel = choice('Gospel');
    expect(gospel.options.length, greaterThan(10));
    expect(gospel.options.first.label, contains('6:37-40'));
    // Each option is a whole Gospel: its own "according to ..." line.
    final luke = gospel.options.firstWhere((o) => o.label.startsWith('Lk'));
    final intro = luke.items.whereType<Line>().where(
      (l) => l.en.startsWith('A reading from the holy Gospel'),
    );
    expect(intro.single.en, contains('Luke'));
    expect(choice('First Reading').options.length, greaterThan(5));
    expect(choice('Responsorial Psalm').options.length, greaterThan(5));
    expect(choice('Second Reading').options.length, greaterThan(10));
    // The note that any readings from 668 and 1011-1016 may be used.
    expect(
      part(m, 'First Reading').items.whereType<Rubric>().first.en,
      contains('1011-1016'),
    );
    // An option whose text is missing says so.
    final missing = [
      for (final n in ['First Reading', 'Second Reading', 'Gospel'])
        ...choice(n).options.where((o) => o.missing),
    ];
    for (final o in missing) {
      expect(
        o.items.whereType<Rubric>().last.en,
        contains('not in the app yet'),
      );
    }
  });

  test('the day\'s own prayers, antiphons and Preface (Roman Missal)', () {
    if (ord.propers('of.missal.temp.advent-1').isEmpty) {
      return; // a pack built without the Roman Missal
    }
    // First Sunday of Advent: one Mass, its own Collect and antiphons.
    final m = on(DateTime(2026, 11, 29));
    final collect = part(m, 'Collect').items;
    expect(collect.whereType<Line>().first.en, 'Let us pray.');
    expect(collect.whereType<Line>().last.en, 'Amen.');
    expect(
      collect.whereType<Rubric>().where((r) => r.en.contains('not in the app')),
      isEmpty,
    );
    final entrance = part(m, 'Entrance').items;
    expect(entrance.whereType<Line>().where((l) => l.who == 'Ch'), isNotEmpty);
    final preface = part(m, 'Preface').items;
    expect(preface.whereType<Line>().first.en, 'The Lord be with you.');
    expect(
      preface.whereType<Line>().any((l) => l.en.startsWith('It is truly')),
      isTrue,
    );
    // All Souls: three Masses, one pick for all of them, and Prefaces.
    final souls = on(DateTime(2026, 11, 2));
    final c = part(souls, 'Collect').items.whereType<Choice>().single;
    expect(c.options.map((o) => o.label), ['Mass 1', 'Mass 2', 'Mass 3']);
    expect(c.group, endsWith('.mass'));
    final p = part(souls, 'Preface').items.whereType<Choice>().single;
    expect(p.options.length, 5);
    expect(p.options.first.label, startsWith('Preface I for the Dead'));
    // Christmas: four Masses.
    final xmas = part(on(DateTime(2026, 12, 25)), 'Collect');
    expect(xmas.items.whereType<Choice>().single.options.length, 4);
  });

  test('the Preface dialogue comes before its choices (Jason, 2026-11-28)', () {
    if (ord.propers('of.missal.sanct.11-02').isEmpty) {
      return; // a pack built without the Roman Missal
    }
    final items = part(on(DateTime(2026, 11, 2)), 'Preface').items;
    final choice = items.indexWhere((i) => i is Choice);
    final dialogue = items.indexWhere(
      (i) => i is Line && i.en == 'The Lord be with you.',
    );
    expect(dialogue, greaterThanOrEqualTo(0));
    expect(dialogue, lessThan(choice));
  });
}
