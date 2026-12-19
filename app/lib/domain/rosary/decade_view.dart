// Rosary engine: decades.py view(d) — the knots of a decade view's two loop branches and its pendant, and the medal
// pose. Decades 2-4: one loop, medal slid to even spacing then walked back until the pendant hangs clear. Task 1.
import 'dart:math' as math;

import 'decade_path.dart';
import 'geometry.dart';
import 'sheet.dart';
import 'spline.dart';

class ViewKnots {
  ViewKnots(this.top, this.bot, this.pend, this.medal, this.medalK);
  final List<Pt> top, bot, pend;
  final Pose medal;
  final double medalK;
}

// Jason's decade-1 re-path (2026-12-15 12:36, drawn on sheet 18's canvas)
const _d1Keep = [98.0, 975.0];
const _d1Outer = [
  [114, 1438],
  [196, 1430],
  [226, 1309],
  [252, 1201],
  [347, 1123],
  [412, 1127],
  [468, 1201],
  [498, 1309],
  [520, 1417],
  [563, 1490],
  [606, 1546],
];
const _d1Medal = [676.0, 1611.0];
const _d1Pend = [
  [602, 1698],
  [546, 1720],
  [503, 1676],
  [460, 1611],
  [421, 1620],
  [395, 1663],
];

List<Pt> _poly(Curve c, int from, int to, {bool rev = false}) {
  const every = 80; // 40 px at step 0.5
  final idx = <int>[];
  if (!rev) {
    for (var i = from; i < to; i += every) {
      idx.add(i);
    }
    idx[idx.length - 1] = to - 1;
  } else {
    for (var i = to - 1; i >= from; i -= every) {
      idx.add(i);
    }
    idx[idx.length - 1] = from;
  }
  return [for (final i in idx) c.p(i)];
}

ViewKnots decadeKnots(DecadePath dp, int d) {
  final g = dp.g.decades[d]!, jt = dp.joinTop(d), jb = dp.joinBot(d);
  final anchors = RosaryGeometry.pts(g['medal_anchors']);
  final anchorMid = mul(add(anchors[0], anchors[1]), 0.5);
  if (g.containsKey('spline_knots')) {
    return _middle(dp, d, g, jt, jb, anchorMid);
  }
  if (d == 1) {
    final out = RosaryGeometry.pts(g['outer_knots']);
    final keep = out.indexWhere((k) => k.x == _d1Keep[0] && k.y == _d1Keep[1]);
    final mk = dp.d1MedalK, cpN = dp.sh.part('CP');
    final c = dp.c18(_d1Medal[0], _d1Medal[1]);
    final m = add(
      c,
      mul(
        sub(
          mul(add(dp.eyeL, dp.eyeR), 0.5),
          pt(dp.sh.w(cpN) / 2, dp.sh.h(cpN) / 2),
        ),
        dp.cpF * mk,
      ),
    );
    final topk = dp.leadIn(jt, true, [
      ...dp.inner(out.sublist(1, keep + 1)),
      for (final q in _d1Outer) dp.c18(q[0] + 0.0, q[1] + 0.0),
    ]);
    final pose = dp.eyesAt(m, mk, 0);
    return ViewKnots(
      [...topk, pose.eL],
      dp.direct(jb, false, pose.eR),
      dp.hangFrom(pose.eB, pose.dn, [
        for (final q in _d1Pend.skip(1)) dp.c18(q[0] + 0.0, q[1] + 0.0),
      ]),
      pose,
      mk,
    );
  }
  final m = mul(add(dp.T(anchors[0]), dp.T(anchors[1])), 0.5);
  final outer = RosaryGeometry.pts(g['outer_knots']);
  final botk = dp.leadIn(
    jb,
    false,
    dp.inner(outer.sublist(1, outer.length - 1).reversed.toList()),
  );
  final pose = dp.eyesAt(m, 1, 0);
  final pk = RosaryGeometry.pts(g['pendant_knots']);
  return ViewKnots(
    dp.direct(jt, true, pose.eR),
    [...botk, pose.eL],
    dp.hangFrom(pose.eB, pose.dn, [for (final k in pk.skip(2)) dp.T(k)]),
    pose,
    1,
  );
}

ViewKnots _middle(
  DecadePath dp,
  int d,
  Map<String, dynamic> g,
  Pt jt,
  Pt jb,
  Pt anchorMid,
) {
  final sk = g['spline_knots'] as List;
  final up = RosaryGeometry.pts(sk[0]), lo = RosaryGeometry.pts(sk[1]);
  final comb = [
    ...dp.leadIn(jt, true, dp.inner(up.sublist(1, up.length - 1))),
    dp.T(anchorMid),
    ...dp
        .leadIn(
          jb,
          false,
          dp.inner(lo.sublist(1, lo.length - 1).reversed.toList()),
        )
        .reversed,
  ];
  final c = Curve.through(comb);
  final L = c.len, e = (dp.eyeR.x - dp.eyeL.x).abs() * dp.cpF / 2;
  final st = dp.sequence(d, true), sb = dp.sequence(d, false);
  var loS = 0.25 * L, hiS = 0.85 * L, m = 0.0;
  for (var i = 0; i < 40; i++) {
    m = (loS + hiS) / 2;
    if (dp.branchLam(m - e, st) < dp.branchLam(L - m - e, sb)) {
      loS = m;
    } else {
      hiS = m;
    }
  }
  // ...but the pendant must hang clear of the loop: walk back toward GPT's medal spot until it does
  final need =
      [
        for (var i = 0; i <= pendSeq.length; i++)
          dp.bgPitch(
            i == 0 ? 'CP' : pendSeq[i - 1],
            i == pendSeq.length ? 'CP' : pendSeq[i],
          ),
      ].fold(0.0, (a, b) => a + b) *
      dp.mmPx;
  final drop = math.max(
    (((g['pendant_size'] as List)[1] as num) - (215 + 410) * 0.335) * dp.sy,
    need,
  );
  final cxN = dp.sh.part('CX'),
      cw = dp.sh.w(cxN) * dp.cxF,
      chh = dp.sh.h(cxN) * dp.cxF;
  final tm = dp.T(anchorMid);
  var s0 = 0.0, best = double.infinity;
  var cen = pt(0, 0);
  for (var i = 0; i < c.length; i++) {
    final dd = dist(c.p(i), tm);
    if (dd < best) (best, s0) = (dd, c.s[i]);
    cen = add(cen, c.p(i));
  }
  cen = mul(cen, 1 / c.length);
  final turns =
      d >= 2 &&
      d <= 4; // Jason 2026-12-19: the medal follows the loop in decades 2-4
  Pose pose(double sv) {
    final j = c.index(sv);
    return dp.eyesAt(
      c.p(j),
      1.0,
      turns ? DecadePath.medalTurn(c.t(j), cen, c.p(j)) : 0.0,
    );
  }

  List<Pt> pendFor(double sv, bool bent) {
    final ps = pose(sv), o = add(ps.eB, mul(ps.dn, 14 * dp.sc / 0.81));
    if (!bent) {
      return dp.hangFrom(ps.eB, ps.dn, [
        add(o, pt(0, 0.3 * drop)),
        add(o, pt(0, drop)),
      ]);
    }
    final sx = cen.x > o.x ? 1.0 : -1.0;
    return dp.hangFrom(ps.eB, ps.dn, [
      add(o, pt(sx * 0.15 * drop, 0.25 * drop)),
      add(o, pt(sx * 0.55 * drop, 0.38 * drop)),
      add(o, pt(sx * 0.9 * drop, 0.3 * drop)),
    ]);
  }

  bool clear(double sv, List<Pt> pk) {
    final pp = Curve.through(pk);
    final q = <Pt>[
      for (var i = 0; i < c.length; i += 2)
        if ((c.s[i] - sv).abs() > 2.5 * e + 60) c.p(i),
      for (var i = 0; i < 200; i++) ...[
        pt(lineX - 40, jt.y + (jb.y - jt.y) * i / 199),
        pt(lineX + 40, jt.y + (jb.y - jt.y) * i / 199),
      ],
    ];
    final end = pp.p(pp.length - 1);
    final x0 = end.x - cw / 2 - 14, y0 = end.y - 14, x1 = end.x + cw / 2 + 14;
    final y1 = end.y + chh * (1 - dp.eyeX.y / dp.sh.h(cxN)) + 14;
    if (q.any((p) => p.x > x0 && p.x < x1 && p.y > y0 && p.y < y1)) {
      return false;
    }
    for (var i = 0; i < pp.length; i += 10) {
      final a = pp.p(i);
      for (final b in q) {
        if ((a.x - b.x).abs() <= 22 &&
            (a.y - b.y).abs() <= 22 &&
            dist(a, b) <= 22) {
          return false;
        }
      }
    }
    return true;
  }

  final step = s0 > m ? 8.0 : -8.0;
  var bent = false;
  while (true) {
    if (clear(m, pendFor(m, false))) {
      bent = false;
      break;
    }
    if (clear(m, pendFor(m, true))) {
      bent = true;
      break;
    }
    if ((m - s0).abs() <= 8) break;
    m += step;
  }
  final ps = pose(m);
  final ia = c.index(m - e), ib = c.index(m + e);
  final a = c.p(math.max(0, ia - 40));
  final (topEye, botEye) = dist(a, ps.eL) < dist(a, ps.eR)
      ? (ps.eL, ps.eR)
      : (ps.eR, ps.eL);
  return ViewKnots(
    [..._poly(c, 0, ia), topEye],
    [..._poly(c, ib, c.length, rev: true), botEye],
    pendFor(m, bent),
    ps,
    1,
  );
}
