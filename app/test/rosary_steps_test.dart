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
      [for (final x in s.reversed.skip(1).take(3)) x.prayer],
      ['rosaryclose', 'salve', 'salve'],
    );
  });

  test('decade 1 Our Father on the decade-1 view at its first node (the medal); announcements are Stage', () {
    final i = s.indexWhere((x) => x.view == 1);
    expect(s[i].prayer, 'pater');
    expect(s[i].node, 0);
    expect(s[i - 1].mode, RosaryMode.stage);
    expect(s[i - 1].view, 0);
    final d2 = s.indexWhere((x) => x.view == 2);
    expect(
      s[d2].mode,
      RosaryMode.stage,
    ); // decade 2 view appears at its announcement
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

  test('hand track: equal steps, node always under the hand', () {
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
    for (var i = 0; i < ys.length; i++) {
      final t = handTrack(ys, i, 100, 700);
      expect(ys[i] * t.scale + t.dy, closeTo(t.handY, 1e-9));
      expect(t.handY, closeTo(700 - i * 600 / 11, 1e-9));
    }
  });
}
