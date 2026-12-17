// Announcement zoom (Jason 2026-12-17): every decade view, cords to crucifix, fits between the card and controls.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/rosary/decade_layout.dart';
import 'package:missal/domain/rosary/geometry.dart';
import 'package:missal/domain/rosary/sheet.dart';
import 'package:missal/domain/rosary/view_fit.dart';

Map<String, dynamic> _json(String p) =>
    jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final sheet = RosarySheet('18', _json('assets/rosary/18/sheet.json'));
  final geo = RosaryGeometry(_json('assets/rosary/geometry.json'));

  test(
    'the box holds every cord sample, bead and node of each decade view',
    () {
      for (var d = 1; d <= 5; d++) {
        final p = decadePlan(sheet, geo, d);
        final b = viewBox(p, pad: 0);
        bool inside(double x, double y) =>
            x >= b.x0 && x <= b.x1 && y >= b.y0 && y <= b.y1;
        for (final c in p.chains) {
          for (var i = 0; i < c.curve.length; i++) {
            expect(inside(c.curve.x[i], c.curve.y[i]), isTrue);
          }
        }
        for (final s in [...p.beads, ...p.strand]) {
          expect(inside(s.at.x, s.at.y), isTrue);
        }
      }
    },
  );

  test('fitInto puts the box inside the screen area, centred', () {
    const b = (x0: 0.0, y0: 0.0, x1: 1000.0, y1: 2000.0);
    final f = fitInto(b, 8, 300, 404, 830);
    expect(f.scale * 2000, closeTo(530, 1e-9)); // height-bound on a phone
    expect(f.dy, closeTo(300, 1e-9));
    final left = f.dx, right = f.dx + f.scale * 1000;
    expect(left, greaterThanOrEqualTo(8));
    expect(right, lessThanOrEqualTo(404));
    expect((left + right) / 2, closeTo(206, 1e-9));
  });
}
