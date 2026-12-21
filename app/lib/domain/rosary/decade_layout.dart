// Rosary engine: a decade view's plan (render_poc/decades.py render()): each loop branch zooms from the strand's chain
// end to background size, beads placed by the ramp solvers, pendant with crucifix, turned medal, the sharp decade
// strand (each Ave its pattern), and the 12 hand nodes. Task 1 (engine).
import 'dart:math' as math;
import 'dart:typed_data';

import 'bead_pattern.dart';
import 'decade_path.dart';
import 'decade_view.dart';
import 'double_chain.dart';
import 'geometry.dart';
import 'intro_layout.dart';
import 'plan.dart';
import 'ramp.dart';
import 'sheet.dart';
import 'spline.dart';
import 'strand.dart';

const pendZ = 0.7; // medal + pendant depth

ViewPlan decadePlan(RosarySheet sh, RosaryGeometry g, int d) {
  final dp = DecadePath(sh, g), v = decadeKnots(dp, d);
  final runs = <ChainRun>[], beads = <Sprite>[];
  final fBg = sh.tileScaleBg(sh.chainW * sh.fit);
  for (final up in [true, false]) {
    _branch(sh, dp, d, v, up, fBg, runs, beads);
  }
  final fixed = _pendant(sh, dp, d, v, fBg, runs, beads);
  return _strand(sh, dp, d, runs, beads, fixed, v);
}

/// One loop branch from the strand's chain end to the medal eye, with its beads.
void _branch(
  RosarySheet sh,
  DecadePath dp,
  int d,
  ViewKnots v,
  bool up,
  double fBg,
  List<ChainRun> runs,
  List<Sprite> beads,
) {
  final bigK = sh.zoomK,
      period = sh.tileH * sh.tileScaleFg; // strand px per chain period
  {
    final c = Curve.through(up ? v.top : v.bot);
    final r = Ramp(c.len, bigK, k1: v.medalK);
    var j0 = up
        ? (topPb(d) ? 99 - sh.pbTail : 198)
        : (botPb(d) ? botPbY + sh.pbTail : frameD1);
    j0 +=
        (up ? overlap : -overlap) /
        dp.sc; // the curve starts OVERLAP px inside the strand
    final phase = (j0 % period) / period * sh.tileH, sigma = up ? -1.0 : 1.0;
    final run = _run(c, r, sigma, phase, fBg, (u) => r.z(u));
    runs.add(run);
    final seq = dp.sequence(d, up);
    final dd = DoubleSpec.of(sh);
    if (seq.isEmpty) {
      if (dd != null) _double(dd, sh, run, const [], beads);
      return;
    }
    final keys = _keys(d, up);
    final placed = placeBeads(
      seq,
      r.u,
      r.z,
      longMm - sh.pbTail / fgPpm,
      longMm,
      dp.mmPx,
      dp.bgPitch,
    );
    if (dd != null) {
      // double chain: an Ex beside each Our Father (the strand's end one too), a Triangle at the medal eye
      final jk = (up ? topPb(d) : botPb(d)) ? 'PB' : 'AB';
      _double(dd, sh, run, [
        (jk == 'PB' ? -(sh.pbTail * dp.sc - overlap) : 0.0, jk),
        for (var i = 0; i < seq.length; i++) (r.s(placed.u[i]), seq[i]),
      ], beads);
    }
    for (var i = 0; i < seq.length; i++) {
      final uv = placed.u[i], j = c.index(r.s(uv));
      beads.add(
        loopBead(
          sh,
          seq[i],
          keys[i],
          c.p(j),
          c.t(j),
          r.k(uv) * sh.fit,
          r.z(uv),
        ),
      );
    }
  }
}

/// Pendant: Our Father, 3 Aves, Our Father, then the crucifix hanging from its top eye; returns crucifix and medal.
List<Placed> _pendant(
  RosarySheet sh,
  DecadePath dp,
  int d,
  ViewKnots v,
  double fBg,
  List<ChainRun> runs,
  List<Sprite> beads,
) {
  final bigK = sh.zoomK;
  final c = Curve.through(v.pend), r = Ramp(c.len, bigK, k0: v.medalK);
  double zp(double u) => math.min(pendZ, r.z(u));
  final prun = _run(c, r, 1, 0, fBg, zp);
  runs.add(prun);
  var pu = placeBeads(
    pendSeq,
    r.u,
    (_) => 1.0,
    dp.bgPitch('CP', pendSeq.first),
    0,
    dp.mmPx,
    dp.bgPitch,
  );
  if (d == 1 && pu.lam > 1) {
    // Jason (decade 1): natural spacing, the beads grouped round the string's middle
    final uu = [dp.bgPitch('CP', 'PB') * dp.mmPx];
    for (var i = 0; i < pendSeq.length - 1; i++) {
      uu.add(uu.last + dp.bgPitch(pendSeq[i], pendSeq[i + 1]) * dp.mmPx);
    }
    final shift = r.u / 2 - (uu.first + uu.last) / 2;
    pu = (u: [for (final x in uu) x + shift], lam: 1.0);
  }
  for (var i = 0; i < pendSeq.length; i++) {
    final kind = pendSeq[i];
    final key = kind == 'AB'
        ? introAve(3 - pendSeq.sublist(0, i).where((k) => k == 'AB').length)
        : paterOf(i == 0 ? 1 : 0);
    final uv = pu.u[i], j = c.index(r.s(uv));
    beads.add(
      loopBead(sh, kind, key, c.p(j), c.t(j), r.k(uv) * sh.fit, zp(uv)),
    );
  }
  final dd = DoubleSpec.of(sh);
  if (dd != null) {
    // double chain: Triangles at the medal's bottom eye and at the crucifix eye
    _double(
      dd,
      sh,
      prun,
      [for (var i = 0; i < pendSeq.length; i++) (r.s(pu.u[i]), pendSeq[i])],
      beads,
      start: true,
    );
  }
  final cx = sh.part('CX'), end = c.p(c.length - 1);
  return [
    Placed(
      cx,
      dp.cxF,
      0,
      0,
      dp.cxF,
      end.x - dp.eyeX.x * dp.cxF,
      end.y - dp.eyeX.y * dp.cxF,
      pendZ,
    ),
    Placed(
      sh.part('CP'),
      v.medal.m[0],
      v.medal.m[1],
      v.medal.m[2],
      v.medal.m[3],
      v.medal.m[4],
      v.medal.m[5],
      math.min(pendZ, 1 - (v.medalK - 1) / math.max(bigK - 1, 1e-6)),
    ),
  ];
}

void _double(
  DoubleSpec dd,
  RosarySheet sh,
  ChainRun run,
  List<(double, String)> items,
  List<Sprite> beads, {
  bool start = false,
}) {
  final sp = connectorSpans(dd, sh, run, items, start, true);
  applyDouble(run, dd, sp);
  beads.addAll(connectorSprites(dd, sh, run, sp));
}

ChainRun _run(
  Curve c,
  Ramp r,
  double sigma,
  double phase,
  double fBg,
  double Function(double) zf,
) {
  final m = c.length,
      k = Float64List(m),
      z = Float64List(m),
      al = Float64List(m);
  for (var i = 0; i < m; i++) {
    final u = r.uAt(c.s[i]);
    k[i] = r.k(u);
    z[i] = zf(u);
    al[i] = phase + sigma * u / fBg;
  }
  return ChainRun(c, k, z, al, sigma, fBg);
}

/// Pattern keys matching DecadePath.sequence (decades.seq_keys).
List<BeadKey> _keys(int d, bool up) => [
  if (up)
    for (var h = d + 1; h <= 5; h++) ...[
      for (var n = 1; n <= 10; n++) ave(h, n),
      if (h != 5) paterOf(h + 1),
    ]
  else
    for (var h = d - 1; h >= 1; h--) ...[
      for (var n = 10; n >= 1; n--) ave(h, n),
      if (h > 1) paterOf(h),
    ],
];

ViewPlan _strand(
  RosarySheet sh,
  DecadePath dp,
  int d,
  List<ChainRun> runs,
  List<Sprite> beads,
  List<Placed> fixed,
  ViewKnots v,
) {
  final b = StrandBuilder(
    sh,
    (x, y) => pt(lineX + x * dp.sc, dp.a1y + (y - ave1) * dp.sc),
    dp.sc,
  );
  final double y0 = topPb(d) ? 99 - sh.pbTail : 198.0,
      y1 = (botPb(d) ? botPbY + sh.pbTail : frameD1).toDouble();
  final chain = b.chain(y0, y1);
  final dd = DoubleSpec.of(sh);
  ChainRun? srun;
  if (dd != null) {
    final t = strandRun(
      dd,
      sh,
      b.to(0, y0),
      b.to(0, y1),
      sh.tileScaleFg * dp.sc,
      [
        if (topPb(d)) (99 - y0, 'PB'),
        for (var n = 10; n >= 1; n--) (297 + 144.0 * (10 - n) - y0, 'AB'),
        if (botPb(d)) (botPbY - y0, 'PB'),
      ],
      dp.sc,
      (y0 / sh.tileScaleFg) % sh.tileH,
    );
    b.sprites.addAll(t.sprites);
    srun = t.run;
  }
  // nodes bottom to top: bottom Our Father (decade 1: medal), Aves 1-10, Glory Be chain, top Our Father (decades 1-4)
  if (d == 1) {
    final cp = sh.part('CP'), m = v.medal.m;
    final w = sh.w(cp) / 2, h = sh.h(cp) / 2;
    b.nodes.add(
      Node(
        pt(m[0] * w + m[1] * h + m[4], m[2] * w + m[3] * h + m[5]),
        h * v.medalK * dp.cpF,
        'medal',
      ),
    );
  } else {
    b.pater(botPbY, d);
  }
  for (var n = 1; n <= 10; n++) {
    b.ave(297 + 144.0 * (10 - n), ave(d, n));
  }
  if (d < 5) {
    // Glory Be & Fatima Prayer on the chain center between Ave 10 (297) and top Pater (99) (Jason 2026-12-21)
    b.nodes.add(Node(b.to(0, 198), 0, 'chain'));
    b.pater(99, d + 1);
  } else {
    // Decade 5: center of the chain section above Ave 10 leading to the medal (Jason 2026-12-21)
    b.nodes.add(
      Node(
        _d5ChainMid(b.nodes.last, b.to(0, 198), runs.first.curve),
        0,
        'chain',
      ),
    );
  }
  final plan = ViewPlan(
    chains: runs,
    beads: beads,
    fixed: fixed,
    strandChain: chain,
    strand: b.sprites,
    nodes: b.nodes,
    beadLen: math.max(dp.lenAB, dp.lenPB) * sh.fit,
    crucifixCentre: pt(fixed[0].tx, fixed[0].ty),
  );
  if (srun != null) plan.strandRuns.add(srun);
  return plan;
}

/// Arc-length midpoint of decade 5's top chain from Ave 10's top edge through [jt] up to the medal eye.
Pt _d5ChainMid(Node ave10, Pt jt, Curve top) {
  final topEdge = ave10.at.y - ave10.half;
  final seg1 = math.max(0.0, topEdge - jt.y);
  final seg2 = math.max(0.0, top.len - overlap);
  final half = (seg1 + seg2) / 2;
  if (half <= seg1) return pt(ave10.at.x, topEdge - half);
  return top.p(top.index(overlap + half - seg1));
}
