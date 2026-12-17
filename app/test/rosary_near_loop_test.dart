// Fingers behind the rosary where it comes forward (Jason 2026-12-17): decades 1 and 5 keep a near layer that
// covers the medal and the chain into the strand, so they're drawn over the fingers.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/rosary/decade_layout.dart';
import 'package:missal/domain/rosary/geometry.dart';
import 'package:missal/domain/rosary/sheet.dart';
import 'package:missal/features/rosary/view_render.dart';

Map<String, dynamic> _json(String p) =>
    jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final sheet = RosarySheet('18', _json('assets/rosary/18/sheet.json'));
  final geo = RosaryGeometry(_json('assets/rosary/geometry.json'));

  test(
    'decade 1: the medal under the first Our Father is in the near layer',
    () {
      final p = decadePlan(sheet, geo, 1);
      final medal = p.nodes.first;
      expect(medal.kind, 'medal');
      expect(nearBox(p)!.contains(Offset(medal.at.x, medal.at.y)), isTrue);
    },
  );

  test('decade 5: the chain where the loop meets the top of the strand is in the near layer', () {
    final p = decadePlan(sheet, geo, 5);
    final top = Offset(p.strandChain.x, p.strandChain.y0);
    expect(nearBox(p)!.contains(top), isTrue);
  });
}
