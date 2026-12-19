// Rosary engine: the opening view. Background loop as stage_dx.py (27 knots snapped to the medal's eyes, size-aware
// spacing, zoom ramp at the medal ends, depth); foreground intro strand placed as compose_eyes/compose_final. Task 1.
import 'dart:math' as math;
import 'dart:typed_data';

import 'bead_pattern.dart';
import 'double_chain.dart';
import 'geometry.dart';
import 'plan.dart';
import 'sheet.dart';
import 'spline.dart';
import 'strand.dart';

const _ramp = 150.0, _grow = 0.35; // stage_dx RAMP, GROW

ViewPlan introPlan(RosarySheet sh, RosaryGeometry g) {
  final ctrl = [...g.ctrl];
  ctrl[0] = sh.mpt(sh.place, 'eyeL');
  ctrl[ctrl.length - 1] = sh.mpt(sh.place, 'eyeR');
  final c = Curve.through(ctrl, samples: 40001);
  final L = c.len;
  double z(double sv) => math.min(1.0, math.min(sv, L - sv) / _ramp);
  double k(double sv) => 1 + _grow * (1 - z(sv));
  // size-aware spacing: centre gap = half + half + 0.35 Ave length, scaled to fill the curve
  final kinds = g.loopKinds;
  final len = {
    for (final kk in {...kinds, 'AB', 'PB'}) kk: sh.along(kk),
  };
  final gap = 0.35 * len['AB']!;
  final w = <double>[len[kinds.first]! / 2 + gap];
  for (var i = 0; i < kinds.length - 1; i++) {
    w.add(len[kinds[i]]! / 2 + len[kinds[i + 1]]! / 2 + gap);
  }
  w.add(len[kinds.last]! / 2 + gap);
  final sum = w.fold(0.0, (a, b) => a + b), fit = math.min(1.0, L / sum);
  // pattern keys: from the medal's right eye = decade 1 Ave 1; a separator = the next decade's Our Father
  final keys = List<BeadKey?>.filled(kinds.length, null);
  var d = 1, n = 0;
  for (var i = kinds.length - 1; i >= 0; i--) {
    if (kinds[i] == 'AB') {
      keys[i] = ave(d, ++n);
      if (n == 10) (d, n) = (d + 1, 0);
    } else {
      keys[i] = paterOf(d);
    }
  }
  final beads = <Sprite>[], items = <(double, String)>[];
  var acc = 0.0;
  for (var i = 0; i < kinds.length; i++) {
    acc += w[i];
    final sv = acc * L / sum, j = c.index(sv), kz = k(sv);
    items.add((sv, kinds[i]));
    beads.add(
      loopBead(sh, kinds[i], keys[i]!, c.p(j), c.t(j), kz * fit, z(sv)),
    );
  }
  // chain: across = offset / k, along = integral of ds / k (links grow both ways)
  final m = c.length,
      kk = Float64List(m),
      zz = Float64List(m),
      al = Float64List(m);
  final f = sh.tileScaleBg(sh.chainW * fit);
  for (var i = 0; i < m; i++) {
    kk[i] = k(c.s[i]);
    zz[i] = z(c.s[i]);
    if (i > 0) al[i] = al[i - 1] + c.step / kk[i - 1] / f;
  }
  final run = ChainRun(c, kk, zz, al, -1, f);
  final dd = DoubleSpec.of(sh);
  if (dd != null) {
    // double chain: Triangles at both medal eyes, an Ex beside each Our Father
    final sp = connectorSpans(dd, sh, run, items, true, true);
    applyDouble(run, dd, sp);
    beads.addAll(connectorSprites(dd, sh, run, sp));
  }
  return _withStrand(
    sh,
    [run],
    beads,
    (len['AB']! > len['PB']! ? len['AB']! : len['PB']!) * fit,
  );
}

/// A loop bead (stage_dx): pattern part, hole-filled copy when round, turned along the cord when not round.
Sprite loopBead(
  RosarySheet sh,
  String kind,
  BeadKey key,
  Pt at,
  Pt t,
  double zoom,
  double z,
) {
  final p = sh.pattern;
  var name = sh.part(kind), f = sh.bgPx(kind, name) * zoom;
  Orientation? o;
  Variation? v;
  if (kind == 'AB') {
    name = p.avePart(key);
    if (!BeadPattern.isKnot(name)) {
      (o, v) = (p.orientation(key), p.variation(key));
    }
  } else if ({'series', 'multi', 'fixed'}.contains(sh.cfg['pater_pattern'])) {
    name = p.paterPart(key.d);
    f = sh.bgPx('PB', name) * zoom;
  }
  final turn = sh.rotate.contains(name)
      ? math.atan2(t.y, t.x) - math.pi / 2
      : 0.0;
  return Sprite(
    sh.loopImage(name),
    at,
    f,
    turn: turn,
    orient: o,
    vary: v,
    z: z,
    kind: kind,
  );
}

ViewPlan _withStrand(
  RosarySheet sh,
  List<ChainRun> runs,
  List<Sprite> beads,
  double beadLen,
) {
  final sc = sh.scale,
      ox = (sh.place['ox'] as num).toDouble(),
      oy = (sh.place['oy'] as num).toDouble();
  // strand frame: chain top at (210, 330), crucifix eye at 330 + 1080
  final b = StrandBuilder(
    sh,
    (x, y) => pt(ox + (210 + x) * sc, oy + (330 + y) * sc),
    sc,
  );
  final cpEye = sh.mpt(sh.fgEyes, 'CP'), cxEye = sh.mpt(sh.fgEyes, 'CX');
  final strandRuns = <ChainRun>[];
  final cp = b.hang('CP', cpEye, 0), cx = b.hang('CX', cxEye, 1080);
  final chain = b.chain(0, 1080);
  final cxc = sh.mpt(sh.fgEyes, 'CX_centroid');
  final cruc = pt(cx.a * cxc.x + cx.tx, cx.d * cxc.y + cx.ty);
  final cxName = sh.part('CX'), cpName = sh.part('CP');
  // nodes bottom to top: crucifix, Our Father, 3 Aves (Faith, Hope, Charity), Glory Be on the chain, Our Father, medal
  b.nodes.add(
    Node(pt(cruc.x + sh.w(cxName) * cx.a * 0.5 + 18, cruc.y), 0, 'crucifix'),
  ); // beside it, not touching (Jason 11:39)
  b.pater(882, 0);
  for (var j = 2; j >= 0; j--) {
    b.ave(396 + 144.0 * j, introAve(3 - j));
  }
  b.nodes.add(Node(b.to(0, 297), 0, 'chain'));
  b.pater(198, 1);
  b.nodes.add(
    Node(
      pt(cp.a * sh.w(cpName) / 2 + cp.tx, cp.d * sh.h(cpName) / 2 + cp.ty),
      sh.h(cpName) * cp.d / 2,
      'medal',
    ),
  );
  final dd = DoubleSpec.of(sh);
  if (dd != null) {
    final t = strandRun(
      dd,
      sh,
      b.to(0, 0),
      b.to(0, 1080),
      sh.tileScaleFg * sc,
      [(198, 'PB'), (396, 'AB'), (540, 'AB'), (684, 'AB'), (882, 'PB')],
      sc,
      0,
      startTri: true,
      endTri: true,
    );
    b.sprites.addAll(t.sprites);
    strandRuns.add(t.run);
  }
  final plan = ViewPlan(
    chains: runs,
    beads: beads,
    fixed: const [],
    strandChain: chain,
    strand: b.sprites,
    nodes: b.nodes,
    beadLen: beadLen,
    crucifixCentre: cruc,
  );
  plan.strandFixed.addAll([cp, cx]);
  plan.strandRuns.addAll(strandRuns);
  return plan;
}
