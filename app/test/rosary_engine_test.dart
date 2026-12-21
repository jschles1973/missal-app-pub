// Rosary engine (task 1): the Dart port gives the same numbers as the approved Python renderer
// (pilot_B/tools/beadpattern.py, render_poc/decades.py; reference values printed from Python 2026-12-16).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/rosary/bead_pattern.dart';
import 'package:missal/domain/rosary/decade_layout.dart';
import 'package:missal/domain/rosary/geometry.dart';
import 'package:missal/domain/rosary/intro_layout.dart';
import 'package:missal/domain/rosary/sheet.dart';
import 'package:missal/domain/rosary/spline.dart';

Map<String, dynamic> _json(String p) =>
    jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;
RosarySheet _sheet(String id) =>
    RosarySheet(id, _json('assets/rosary/$id/sheet.json'));
final _geo = RosaryGeometry(_json('assets/rosary/geometry.json'));

void main() {
  test('hash and name id match beadpattern.py', () {
    expect(h32([1, 2, 3]), 2901138804);
    expect(h32([0]), 493009611);
    expect(nameId('25b Blue and Fuchsia Glass'), 1847600754);
  });

  test('multicolour patterns match Python bead for bead', () {
    final p = _sheet('25b').pattern;
    expect(
      [
        for (final n in [1, 2, 3]) p.avePart(ave(1, n)),
      ],
      ['ave_glass_01', 'ave_glass_07', 'ave_glass_08'],
    );
    expect(p.avePart(introAve(2)), 'ave_glass_01');
    final v = p.variation(ave(2, 5))!;
    expect(v.bright, closeTo(0.06223, 1e-4));
    expect(v.warm, closeTo(4.13886, 1e-4));
    expect(p.orientation(ave(2, 5))!.turnDeg, closeTo(168.2, 1e-9));
    expect(p.paterPart(3), 'ave_glass_06');
    final g = _sheet('13b').pattern;
    expect(
      [
        for (final n in [1, 2, 3]) g.avePart(ave(1, n)),
      ],
      ['ave_option_cream', 'ave_option_light_blue', 'ave_option_pastel_pink'],
    );
    expect(g.variation(ave(2, 5)), isNull);
  });

  test('fixed patterns: hand-picked decade and intro Aves, Our Fathers in order (Jason 2026-12-19)', () {
    final p = BeadPattern({
      'name': '27c Lent',
      'parts': {'AB': 'ave_black', 'PB': 'paternoster_black'},
      'ave_pattern': 'fixed',
      'decade_sequence': [
        for (var i = 0; i < 10; i++)
          i == 4 || i == 5 ? 'ave_option_violet' : 'ave_black',
      ],
      'intro_sequence_aves': ['ave_black', 'ave_option_violet', 'ave_black'],
      'pater_pattern': 'fixed',
      'pater_palette': ['p0', 'p1', 'p2', 'p3', 'p4', 'p5'],
    });
    expect(
      [for (var n = 1; n <= 10; n++) p.avePart(ave(3, n))],
      [
        ...List.filled(4, 'ave_black'),
        'ave_option_violet',
        'ave_option_violet',
        ...List.filled(4, 'ave_black'),
      ],
    );
    expect(
      [for (var n = 1; n <= 3; n++) p.avePart(introAve(n))],
      ['ave_black', 'ave_option_violet', 'ave_black'],
    );
    expect(
      [for (var d = 0; d <= 5; d++) p.paterPart(d)],
      [
        'p0', 'p1', 'p2', 'p3', 'p4', 'p5', //
      ],
    );
    final w = BeadPattern({
      'name': '26 World Mission',
      'parts': {'AB': 'g', 'PB': 'pg'},
      'ave_pattern': 'by_decade',
      'ave_palette': ['g', 'r', 'w', 'b', 'y'],
      'intro_sequence_aves': ['r', 'w', 'b'],
    });
    expect(w.avePart(introAve(1)), 'r');
    expect(w.avePart(ave(4, 7)), 'b');
  });

  test(
    'double chain (27a): connectors on the strand, the loop and the pendant',
    () {
      final sh = _sheet('27a');
      final intro = introPlan(sh, _geo);
      expect(intro.strandRuns, hasLength(1));
      final cn = intro.strand.where((s) => s.kind == 'CN').map((s) => s.image);
      expect(cn.where((n) => n == 'connector_triangle'), hasLength(2));
      expect(cn.where((n) => n == 'connector_ex'), hasLength(2));
      final r = intro.strandRuns.single;
      expect(r.gate!.contains(0), isTrue); // cut where a connector sits
      expect(r.centre!.reduce((a, b) => a < b ? a : b), lessThan(r.twinS / 2));
      final d2 = decadePlan(sh, _geo, 2);
      expect(d2.beads.where((s) => s.kind == 'CN').length, greaterThan(8));
      expect(d2.chains.every((c) => c.centre != null), isTrue);
    },
  );

  test('spline passes through its knots', () {
    final c = Curve.through([
      pt(0, 0),
      pt(100, 50),
      pt(200, 0),
      pt(300, 80),
      pt(400, 10),
    ]);
    bool near(Pt q) =>
        [for (var i = 0; i < c.length; i++) dist(c.p(i), q)]
            .reduce((a, b) => a < b ? a : b) <
        0.6;
    expect(near(pt(200, 0)) && near(pt(300, 80)), isTrue);
  });

  test(
    'decade layout matches decades.py (sheet 18, medal pose and bead places)',
    () {
      final sh = _sheet('18');
      final d1 = decadePlan(sh, _geo, 1), d3 = decadePlan(sh, _geo, 3);
      expect(d1.fixed[1].tx, closeTo(616.75, 0.5));
      expect(d1.fixed[1].ty, closeTo(1556.6, 0.5));
      expect(d3.fixed[1].tx, closeTo(195.4, 1));
      expect(d3.fixed[1].b, closeTo(-0.3168, 0.005));
      expect(d1.beads.first.at.x, closeTo(744.62, 1.5));
      expect(d1.beads.first.at.y, closeTo(146.03, 1.5));
      expect(d1.beads.length, 43 + 5);
      expect(d1.nodes.length, 13);
      // decades 1-4: node 11 is the chain midpoint between Ave 10 and the top Our Father (Jason 2026-12-21)
      expect(d1.nodes[11].kind, 'chain');
      expect(d1.nodes[12].kind, 'pater');
      expect(
        d1.nodes[11].at.y,
        closeTo((d1.nodes[10].at.y + d1.nodes[12].at.y) / 2, 0.5),
      );
      // decade 5: node 11 is centered on the top chain well above Ave 10 (Jason 2026-12-21)
      final d5 = decadePlan(sh, _geo, 5);
      expect(d5.nodes.length, 12);
      expect(d5.nodes[11].kind, 'chain');
      final ave10Top = d5.nodes[10].at.y - d5.nodes[10].half;
      final medalEyeY = d5.chains.first.curve
          .p(d5.chains.first.curve.length - 1)
          .y;
      expect(d5.nodes[11].at.y, closeTo((ave10Top + medalEyeY) / 2, 15));
    },
  );

  test('every preset lays out all six views with 8, 13 (d1-4) or 12 (d5) hand nodes', () {
    for (final id in ['18', '02', '13a', '09b', '13b', '25b']) {
      final sh = _sheet(id);
      expect(introPlan(sh, _geo).nodes.length, 8, reason: id);
      for (var d = 1; d <= 5; d++) {
        expect(
          decadePlan(sh, _geo, d).nodes.length,
          d < 5 ? 13 : 12,
          reason: '$id decade $d',
        );
      }
    }
  });
}
