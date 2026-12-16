// Rosary engine: where each decade view's loop, medal and pendant go (render_poc/decades.py view()): GPT v5's knots
// mapped onto our canvas, round lead-ins from the strand, the medal slid to even spacing and turned in decades 3-4,
// the pendant hanging (or lying across) clear of the loop; decade 1 is Jason's re-path. Task 1 (engine).
import 'dart:math' as math;

import 'geometry.dart';
import 'ramp.dart';
import 'sheet.dart';
import 'spline.dart';

const topY = 210.0, overlap = 3.0;
const ave1 = 297.0 + 144 * 9,
    botPbY =
        ave1 +
        198; // strand px from the chain top: Ave 1 (lowest), bottom Our Father
const frameD1 = ave1 + 99; // decade 1's chain length (no bottom Our Father)
const pendSeq = ['PB', 'AB', 'AB', 'AB', 'PB'];
bool topPb(int d) => d < 5;
bool botPb(int d) => d >= 2;

class Pose {
  Pose(this.eL, this.eR, this.eB, this.dn, this.m);
  final Pt eL, eR, eB, dn;
  final List<double> m; // a, b, c, d, tx, ty: part px -> canvas
}

class DecadePath {
  DecadePath(this.sh, this.g) {
    sc = sh.scale;
    a1y = topY + ave1 * sc;
    sy = sc * shortMm * fgPpm / 100;
    sx = (lineX - 40) / (lineX - 76);
    mmPx = bgPpm * sh.fit;
    lenAB = sh.along('AB');
    lenPB = sh.along('PB');
    gap = 0.35 * lenAB;
    final cp = sh.part('CP'), cx = sh.part('CX');
    cpF = sh.mm('CP') * mmPx / sh.h(cp);
    cxF = sh.mm('CX') * mmPx / sh.h(cx);
    eyeL = sh.mpt(sh.measured, 'EYE_L');
    eyeR = sh.mpt(sh.measured, 'EYE_R');
    eyeB = sh.mpt(sh.measured, 'EYE_B');
    eyeX = sh.mpt(sh.measured, 'EYE_X');
    d1MedalK = 1 + 0.5 * (sh.zoomK - 1);
  }
  final RosarySheet sh;
  final RosaryGeometry g;
  late final double sc,
      a1y,
      sy,
      sx,
      mmPx,
      lenAB,
      lenPB,
      gap,
      cpF,
      cxF,
      d1MedalK;
  late final Pt eyeL, eyeR, eyeB, eyeX;

  double bgPitch(String a, String b) {
    double l(String k) =>
        k == 'AB' ? lenAB / bgPpm : (k == 'PB' ? lenPB / bgPpm : 0);
    return l(a) / 2 + l(b) / 2 + gap / bgPpm;
  }

  /// v5 px -> canvas: stretched above y 200 (round top corner) and below y 1000 (longer strand at the bottom).
  Pt T(Pt p) {
    var y = p.y <= 1000 ? p.y : 1000 + (p.y - 1000) * 1.65;
    y = y >= 200 ? y : 200 - (200 - y) * 1.62;
    return pt(lineX + (p.x - lineX) * sx, a1y + (y - 1215) * sy);
  }

  static const _sc18 = 0.8108108108108109;
  static final _a1y18 = 170 + ave1 * _sc18;

  /// A point Jason drew on sheet 18 -> this sheet's canvas (relative to Ave 1).
  Pt c18(double x, double y) =>
      pt(lineX + (x - lineX) * sc / _sc18, a1y + (y - _a1y18) * sc / _sc18);

  Pt joinTop(int d) =>
      pt(lineX, a1y - (ave1 - (topPb(d) ? 99 - sh.pbTail : 198)) * sc);
  Pt joinBot(int d) =>
      pt(lineX, a1y + ((botPb(d) ? botPbY + sh.pbTail : frameD1) - ave1) * sc);

  List<Pt> inner(List<Pt> kn) => [
    for (final k in kn)
      if (k.x < 745) T(k),
  ];

  /// The loop leaves the strand in one wide quarter-circle turn (Jason 2026-12-15 12:38).
  List<Pt> leadIn(Pt j, bool up, List<Pt> knots) {
    final near = knots.where((k) => k.x > j.x - 450).map((k) => k.y);
    final r = (up ? j.y - near.reduce(math.min) : near.reduce(math.max) - j.y)
        .clamp(60.0, 230.0);
    final kept = [
      for (final k in knots)
        if (!(k.x > j.x - r - 10 && (up ? k.y < j.y + 50 : k.y > j.y - 50))) k,
    ];
    final sg = up ? -1.0 : 1.0, c = pt(j.x - r, j.y);
    return [
      pt(j.x, j.y - sg * overlap),
      j,
      for (var i = 1; i < 7; i++)
        pt(
          c.x + r * math.cos(math.pi / 2 * i / 6),
          c.y + sg * r * math.sin(math.pi / 2 * i / 6),
        ),
      ...kept,
    ];
  }

  List<Pt> direct(Pt j, bool up, Pt eye) {
    final dir = up ? -1.0 : 1.0,
        lead = math.min(30 * sc / 0.81, 0.35 * dist(eye, j));
    return [pt(j.x, j.y - dir * overlap), pt(j.x, j.y + dir * lead), eye];
  }

  /// Medal pose: its top eyes' midpoint at [m], zoom [mk], turned [th] radians.
  Pose eyesAt(Pt m, double mk, double th) {
    final f = cpF * mk,
        mid = mul(add(eyeL, eyeR), 0.5),
        c = math.cos(th) * f,
        s = math.sin(th) * f;
    final tx = m.x - (c * mid.x - s * mid.y),
        ty = m.y - (s * mid.x + c * mid.y);
    Pt P(Pt q) => pt(c * q.x - s * q.y + tx, s * q.x + c * q.y + ty);
    return Pose(P(eyeL), P(eyeR), P(eyeB), pt(-math.sin(th), math.cos(th)), [
      c,
      -s,
      s,
      c,
      tx,
      ty,
    ]);
  }

  /// The medal turns so its top-eye line follows the loop; its bottom eye points down (or into the loop).
  static double medalTurn(Pt t, Pt cen, Pt at) {
    var th = math.atan2(t.y, t.x);
    final dn = pt(-math.sin(th), math.cos(th));
    final flip =
        dn.y < -0.05 || (dn.y.abs() <= 0.05 && dot(sub(cen, at), dn) < 0);
    if (flip) th += math.pi;
    return (th + math.pi) % (2 * math.pi) - math.pi;
  }

  List<Pt> hangFrom(Pt eB, Pt dn, List<Pt> rest) => [
    eB,
    add(eB, mul(dn, 14 * sc / 0.81)),
    ...rest,
  ];

  List<String> sequence(int d, bool up) => [
    if (up)
      for (var x = d + 1; x <= 5; x++) ...[
        ...List.filled(10, 'AB'),
        if (x < 5) 'PB',
      ]
    else
      for (var x = d - 1; x >= 1; x--) ...[
        ...List.filled(10, 'AB'),
        if (x > 1) 'PB',
      ],
  ];

  double branchLam(double L, List<String> seq) {
    final r = Ramp(L, sh.zoomK);
    return placeBeads(seq, r.u, r.z, 11.0, longMm, mmPx, bgPitch).lam;
  }
}
