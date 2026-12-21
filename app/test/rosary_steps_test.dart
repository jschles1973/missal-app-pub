// Rosary flow (R23, specs/rosary/requirements.md): step order, views and nodes, weekday groups, hand track.
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/rosary/hand_track.dart';
import 'package:missal/domain/rosary/rosary_steps.dart';

void main() {
  final s = rosarySteps();

  test('opening, five decades, closing, in order', () {
    expect(s.first.node, -1); // holder at the start
    expect(s.last.node, -1); // ...and the end
    expect(s.where((x) => x.prayer == 'ave').length, 3 + 50);
    expect(s.where((x) => x.prayer == 'pater').length, 6);
    expect(s.where((x) => x.prayer == 'fatima').length, 5);
    expect(
      [for (final x in s.reversed.skip(1).take(4)) x.prayer],
      ['sign', 'rosaryclose', 'salve', 'salve'],
    );
  });

  test('opening Glory Be and First Mystery stay on opening view; decade 1 starts at Ave 1 (Jason 2026-12-21)', () {
    final glory = s.firstWhere((x) => x.prayer == 'gloria');
    final i = s.indexOf(glory);
    expect((glory.view, glory.node, glory.mode), (0, 5, RosaryMode.pray));
    expect(
      (s[i + 1].view, s[i + 1].node, s[i + 1].mode),
      (0, 5, RosaryMode.stage),
    );
    expect((s[i + 2].view, s[i + 2].node, s[i + 2].prayer), (0, 6, 'pater'));
    expect((s[i + 3].view, s[i + 3].node, s[i + 3].prayer), (1, 1, 'ave'));
    final d2 = s.indexWhere((x) => x.view == 2);
    expect(s[d2].mode, RosaryMode.stage);
    expect(
      s
          .where((x) => x.view >= 1 && x.prayer == 'ave')
          .map((x) => x.node)
          .toSet(),
      {for (var n = 1; n <= 10; n++) n},
    );
  });

  test('mystery group by weekday', () {
    expect(groupFor(DateTime(2026, 12, 14)), MysteryGroup.joyful); // Monday
    expect(groupFor(DateTime(2026, 12, 15)), MysteryGroup.sorrowful);
    expect(groupFor(DateTime(2026, 12, 16)), MysteryGroup.glorious);
    expect(groupFor(DateTime(2026, 12, 17)), MysteryGroup.luminous);
  });

  test(
    'hand track: node under the hand; the rosary moves down as the hand climbs',
    () {
      final ys = <double>[
        1000,
        900,
        850,
        800,
        700,
        600,
        500,
        400,
        300,
        200,
        150,
        100,
      ];
      final k = trackZoom(ys, 100, 700);
      double? lastDy, lastHand;
      for (var i = 0; i < ys.length; i++) {
        final t = handTrack(ys, i, 100, 700, k);
        expect(ys[i] * k + t.dy, closeTo(t.handY, 1e-9));
        if (lastDy != null) {
          expect(t.handY, lessThan(lastHand!)); // hand up
          expect(t.dy, greaterThan(lastDy)); // rosary down
        }
        (lastDy, lastHand) = (t.dy, t.handY);
      }
      expect(handTrack(ys, 0, 100, 700, k).handY, 700);
      expect(
        handTrack(ys, 11, 100, 700, k).handY,
        closeTo(700 - 0.7 * 600, 1e-9),
      );
    },
  );

  test('optional closing prayers come after the three always prayed, in their order', () {
    final with2 = rosarySteps(optional: {'requiem', 'memorare'});
    final ids = [for (final x in with2.reversed.skip(2).take(5)) x.prayer]
        .reversed
        .toList();
    expect(ids.sublist(ids.length - 3), ['rosaryclose', 'memorare', 'requiem']);
    expect(with2.length, s.length + 2);
  });

  test('optional opening prayers come after the Sign of the Cross, before the Creed, in their order', () {
    final o = rosarySteps(opening: {'morning', 'contrition'});
    final ids = [for (final x in o) x.prayer].whereType<String>().toList();
    expect(ids.take(4), ['sign', 'contrition', 'morning', 'credo']);
    expect(o.length, s.length + 2);
    expect(o[3].node, -1); // said with the holder hand on the crucifix
  });

  test('the rosary ends with the Sign of the Cross on the crucifix, then the end screen (Jason 2026-12-17)', () {
    final end = s[s.length - 2];
    expect((end.prayer, end.node, end.mode), ('sign', -1, RosaryMode.pray));
  });

  test('the three opening Hail Marys carry faith, hope and charity', () {
    expect([for (final x in s) ?x.intention], ['faith', 'hope', 'charity']);
  });

  test(
    'decades: the hand starts higher and ends where it did (Jason 2026-12-17)',
    () {
      const top = 200.0, bottom = 800.0;
      final r = raisedStart(top, bottom);
      final ys = [for (var n = 0; n < 12; n++) 1000.0 - 80 * n];
      const k = 0.5;
      final oldStart = handTrack(ys, 0, top, bottom, k).handY;
      final oldEnd = handTrack(ys, 11, top, bottom, k).handY;
      expect(
        handTrack(ys, 0, top, r.bottom, k, climb: r.climb).handY,
        lessThan(oldStart - 50),
      );
      expect(
        handTrack(ys, 11, top, r.bottom, k, climb: r.climb).handY,
        closeTo(oldEnd, 1e-9),
      );
    },
  );

  test('every decade Glory Be and Fatima Prayer point to node 11 (the chain above Ave 10)', () {
    final s = rosarySteps();
    for (var d = 1; d <= 5; d++) {
      final g = s.firstWhere((x) => x.view == d && x.prayer == 'gloria');
      final f = s.firstWhere((x) => x.view == d && x.prayer == 'fatima');
      expect((g.node, f.node), (11, 11), reason: 'decade $d');
    }
  });
}
