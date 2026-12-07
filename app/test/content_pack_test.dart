// Reads back the Masses that `make packs` wrote and compares them with the
// mock-up's data (task 1.2): the Python pipeline writes, the app reads.
//
// Run `make packs` in content/ first (CI does).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/domain/model.dart';

void main() {
  final golden = jsonDecode(
    File('../content/tests/golden/dec08.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  void compare(Mass mass, Map<String, dynamic> want) {
    expect(mass.rankLine, want['rank']);
    final sections = want['sections'] as List;
    expect(mass.sections.length, sections.length);
    for (var s = 0; s < sections.length; s++) {
      final ws = sections[s] as Map<String, dynamic>;
      final gs = mass.sections[s];
      expect(gs.name, ws['name']);
      expect(gs.posture, parsePosture(ws['posture'] as String));
      final items = ws['items'] as List;
      expect(gs.items.length, items.length, reason: gs.name);
      for (var i = 0; i < items.length; i++) {
        final w = items[i] as Map<String, dynamic>;
        final g = gs.items[i];
        final where = '${gs.name} #$i';
        expect(g.id, isNotEmpty, reason: where);
        expect(g.up, parsePosture(w['up'] as String?), reason: where);
        switch (g) {
          case Line():
            expect(w['t'], 'line', reason: where);
            expect(g.who, w['who'], reason: where);
            expect(g.voice, parseVoice(w['voice'] as String?), reason: where);
            expect(g.la, w['la'], reason: where);
            expect(g.en, w['en'], reason: where);
            expect(g.consecration, w['consecration'] == true, reason: where);
            expect(g.pos, w['pos'], reason: where);
          case Bell():
            expect(w['t'], 'bell', reason: where);
            expect(g.label, w['en'], reason: where);
            expect(g.rings, w['rings'], reason: where);
          case Cite():
            expect(w['t'], 'cite', reason: where);
            expect(g.en, w['en'], reason: where);
          case Rubric():
            expect(w['t'], 'rub', reason: where);
            expect(g.en, w['en'], reason: where);
          case Mark():
            expect(w['t'], 'mark', reason: where);
            expect(
              g.text.isEmpty ? g.kind : '${g.kind}:${g.text}',
              w['en'],
              reason: where,
            );
          case Choice():
            fail('a pack Mass holds no choices: $where');
        }
      }
    }
    final ids = mass.items.map((i) => i.id).toList();
    expect(ids.toSet().length, ids.length, reason: 'IDs are unique');
  }

  test('1962 Low Mass for Dec 8 reads back from the core pack', () {
    final pack = ContentPack.open('assets/packs/core.sqlite');
    expect(pack.info['id'], 'core');
    final mass = pack.mass('tlm.sanct.12-08.low')!;
    compare(mass, golden['TLM'] as Map<String, dynamic>);
    expect(mass.items.first.id, startsWith('tlm.ord.'));
    expect(
      pack.sources.any((s) => s.restricted),
      isFalse,
      reason: 'core holds no licensed text (R11.2)',
    );
    pack.close();
  });

  test('modern Mass for Dec 8 reads back from its own pack', () {
    final pack = ContentPack.open('assets/packs/of-ordinary-en.sqlite');
    compare(
      pack.mass('of.sanct.12-08', forms: false)!,
      golden['OF'] as Map<String, dynamic>,
    );
    expect(pack.sources.any((s) => s.restricted), isTrue);
    pack.close();
  });

  test('the Penitential Act\'s three forms are one choice (R3.13)', () {
    final pack = ContentPack.open('assets/packs/of-ordinary-en.sqlite');
    final mass = pack.mass('of.sanct.12-08')!;
    final acts = mass.sections.where((s) => s.name == 'Penitential Act');
    expect(acts, hasLength(1));
    expect(mass.sections.where((s) => s.name.contains('~')), isEmpty);
    final c = acts.single.items.single as Choice;
    expect(c.group, 'order.penitential-act');
    expect(c.options.map((o) => o.label), [
      'I confess',
      'Have mercy on us',
      'Lord, have mercy',
    ]);
    expect(
      c.options[0].items.whereType<Line>().any(
        (l) => l.en.startsWith('I confess'),
      ),
      isTrue,
    );
    expect(
      c.options[1].items.whereType<Line>().map((l) => l.en),
      contains('For we have sinned against you.'),
    );
    expect(
      c.options[2].items.whereType<Line>().map((l) => l.en),
      contains('You came to call sinners: Christ, have mercy.'),
    );
    pack.close();
  });

  test('the Order of Mass: its forms, one Eucharistic Prayer pick', () {
    final pack = ContentPack.open('assets/packs/of-ordinary-en.sqlite');
    final mass = pack.mass('of.sanct.12-08')!;
    Choice choice(String part) =>
        mass.sections.singleWhere((s) => s.name == part).items.single as Choice;
    List<String> labels(String part) => [
      for (final o in choice(part).options)
        if (o.when == null) o.label,
    ];
    expect(labels('Greeting'), hasLength(3));
    expect(labels('Creed'), ['Nicene Creed', 'Apostles’ Creed']);
    expect(labels('Mystery of Faith'), hasLength(3));
    expect(labels('Dismissal'), hasLength(4));
    // The Eucharistic Prayer is picked once; later parts follow it, and II shows first.
    final ep = choice('Eucharistic Prayer');
    final follow = [
      choice('Consecration'),
      choice('Offering and Intercessions'),
    ];
    expect(ep.options.map((o) => o.key), ['I', 'II', 'III', 'IV']);
    expect(ep.initial, 'II');
    expect(ep.follows, isFalse);
    for (final c in follow) {
      expect(c.group, ep.group);
      expect(c.follows, isTrue);
      expect(c.options.map((o) => o.key), ['I', 'II', 'III', 'IV']);
    }
    expect(choice('Mystery of Faith').group, isNot(ep.group));
    String first(Choice c, String key) => c.options
        .singleWhere((o) => o.key == key)
        .items
        .whereType<Line>()
        .first
        .en;
    expect(first(follow[0], 'I'), startsWith('On the day before he was'));
    expect(first(follow[0], 'IV'), startsWith('For when the hour had come'));
    expect(
      first(ep, 'III'),
      startsWith('You are indeed Holy, O Lord, and all'),
    );
    // Every form has the words of institution and both elevations.
    for (final o in follow[0].options) {
      expect(
        o.items.whereType<Line>().where((l) => l.consecration),
        hasLength(2),
      );
      expect(o.items.whereType<Bell>(), hasLength(2));
    }
    // The priest's quiet prayers are silent.
    final quiet = mass.sections
        .expand((s) => s.items)
        .whereType<Line>()
        .where((l) => l.en.startsWith('May the Body of Christ keep me'));
    expect(quiet.single.voice, Voice.silent);
    pack.close();
  });

  test('1962 Propers read back from the core pack (task 1.4)', () {
    final pack = ContentPack.open('assets/packs/core.sqlite');
    expect(pack.properCelebrationIds.length, greaterThan(600));
    final dec8 = pack.propers('tlm.sanct.12-08');
    expect(dec8, isNotEmpty);
    final slots = dec8.first.slots;
    expect(slots.keys.first, 'introitus');
    expect(slots.keys.last, 'postcommunio');
    final introit = slots['introitus']!.whereType<Line>().first;
    expect(introit.la, startsWith('Gaudens gaudébo'));
    expect(introit.en, isNotEmpty);
    // Feb 2 needs an Alleluia or a Tract depending on the season.
    expect(pack.propers('tlm.sanct.02-02').length, greaterThan(1));
    expect(pack.propers('no.such.day'), isEmpty);
    pack.close();
  });

  test('the Library prayers read back from the core pack (task 1.7)', () {
    final pack = ContentPack.open('assets/packs/core.sqlite');
    final prayers = pack.prayers;
    expect(prayers.length, greaterThanOrEqualTo(21));
    expect(prayers.first.en, 'Sign of the Cross');
    for (final p in prayers) {
      expect(p.source, isNotEmpty, reason: p.id);
      expect(p.lines, isNotEmpty, reason: p.id);
    }
    final angelus = prayers.firstWhere((p) => p.id == 'angelus');
    expect(angelus.lines.first.who, '℣');
    final pardon = prayers.firstWhere((p) => p.id == 'pardon');
    expect(pardon.la, isNull);
    pack.close();
  });

  test('the 1962 calendar reads back from the core pack (task 2.1)', () {
    final pack = ContentPack.open('assets/packs/core.sqlite');
    final dec8 = pack.day(DateTime(2025, 12, 8))!;
    expect(dec8.celebrationId, 'tlm.sanct.12-08');
    expect(dec8.titleEn, startsWith('Immaculate Conception'));
    expect(dec8.rank, 'I class');
    expect(dec8.color, 'white');
    expect(dec8.commemorationId, 'tlm.temp.adv2-1');
    // Every day's Mass has its Propers in the pack.
    expect(pack.propers(dec8.celebrationId), isNotEmpty);
    final gaudete = pack.day(DateTime(2025, 12, 14))!;
    expect(gaudete.color, 'rose');
    expect(
      pack.propers(pack.day(DateTime(2025, 9, 20))!.celebrationId),
      isNotEmpty,
    );
    expect(pack.day(DateTime(1999, 12, 31)), isNull);
    pack.close();
  });

  test('the modern US calendar reads back from the core pack (task 2.1)', () {
    final pack = ContentPack.open('assets/packs/core.sqlite');
    final souls = pack.day(DateTime(2026, 11, 2), form: 'OF')!;
    expect(souls.celebrationId, 'of.sanct.11-02');
    expect(souls.rank, 'Commemoration');
    expect(souls.sundayCycle, 'A');
    expect(souls.weekdayCycle, 'II');
    // A weekday with optional memorials offers them by name.
    final jan20 = pack.day(DateTime(2026, 1, 20), form: 'OF')!;
    expect(jan20.rank, 'Weekday');
    expect(jan20.color, 'green');
    expect(jan20.options.map((o) => o.id), [
      'of.sanct.01-20a',
      'of.sanct.01-20b',
    ]);
    expect(jan20.options.first.titleEn, startsWith('St Fabian'));
    expect(souls.holyDay, isNull);
    // US holy days: Christmas binds; Aug 15 on a Saturday does not.
    expect(
      pack.day(DateTime(2026, 12, 25), form: 'OF')!.isHolyDayOfObligation,
      isTrue,
    );
    expect(pack.day(DateTime(2026, 8, 15))!.holyDay, 'lifted');
    // The 1962 rows carry no modern cycles.
    expect(pack.day(DateTime(2026, 11, 2))!.sundayCycle, isNull);
    pack.close();
  });

  test('every modern date has its readings (task 1.6a)', () {
    final pack = ContentPack.open('assets/packs/core.sqlite');
    // First Sunday of Advent, Year B: the Gospel is Mark 13:33-37.
    final adv1Day = pack.day(DateTime(2026, 11, 29), form: 'OF')!;
    final adv1 = pack.readings(adv1Day)!;
    expect(adv1.seasons, ['B']);
    expect(adv1.slots.keys.toList(), [
      'first_reading',
      'psalm',
      'second_reading',
      'gospel',
    ]);
    expect((adv1.slots['gospel']!.first as Cite).en, 'Mk 13:33-37');
    // The Responsorial Psalm, from the Douay-Rheims (Psalm 80 is Vulgate 79).
    expect((adv1.slots['psalm']!.first as Cite).en, startsWith('Ps 80:'));
    // A memorial reads the weekday's readings (Jan 26, 2026, cycle II).
    final jan26 = pack.day(DateTime(2026, 1, 26), form: 'OF')!;
    expect(jan26.celebrationId, 'of.sanct.01-26');
    expect(jan26.readingsId, 'of.temp.ot3-1');
    expect(pack.readings(jan26)!.seasons, ['II']);
    // Christmas: the Mass during the Day.
    final xmasDay = pack.day(DateTime(2026, 12, 25), form: 'OF')!;
    final xmas = pack.readings(xmasDay)!;
    expect((xmas.slots['gospel']!.first as Cite).en, startsWith('Jn 1:1-18'));
    pack.close();
  });

  test('a Mass the pack does not have returns null', () {
    final pack = ContentPack.open('assets/packs/core.sqlite');
    expect(pack.mass('no.such.mass'), isNull);
    pack.close();
  });
}
