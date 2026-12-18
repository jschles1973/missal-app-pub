// The glow sits on the bead, not the finger (Jason 2026-12-17): its place depends only on the node.
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/rosary/plan.dart';
import 'package:missal/domain/rosary/spline.dart';
import 'package:missal/features/rosary/rosary_picture.dart';

void main() {
  test('the glow is centred on the bead, and peaks when the hand lands', () {
    final bead = Node(pt(700, 900), 20, 'ave');
    expect(glowSpot(bead, pt(0, 0)).$1, const Offset(700, 900));
    expect(flareAt(0), 0);
    expect(flareAt(450 / 1550), closeTo(1, 1e-9)); // the hand's 0.45 s trip
    expect(flareAt(1), closeTo(0, 1e-9));
  });
}
