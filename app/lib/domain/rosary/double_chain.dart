// Rosary engine: Jason's double chain (27a-e, locked 2026-12-19), as render_poc/double_bg.py and tools/double_chain.py.
// One twin-chain tile on the usual line; an Ex beside each Our Father and a Triangle at each medal or crucifix eye;
// the chain is cut where a connector sits and each chain tapers in to meet the connector's arm ends.
import 'dart:math' as math;
import 'dart:typed_data';

import 'plan.dart';
import 'sheet.dart';
import 'spline.dart';

/// The locked measures, in tile px (= exported part px for the chain and connectors).
class DoubleSpec {
  DoubleSpec._(Map<String, dynamic> m)
    : s = (m['S'] as num).toDouble(),
      cw = (m['CW'] as num).toDouble(),
      taper = (m['taper'] as num).toDouble(),
      exE = ((m['connector_ex'] as Map)['E'] as num).toDouble(),
      triE = ((m['connector_triangle'] as Map)['E'] as num).toDouble(),
      triRing = ((m['connector_triangle'] as Map)['ring_row'] as num)
          .toDouble();
  final double s, cw, taper, exE, triE, triRing;

  static DoubleSpec? of(RosarySheet sh) =>
      sh.cfg['construction'] == 'double_chain'
      ? DoubleSpec._(sh.cfg['double'] as Map<String, dynamic>)
      : null;
}

/// A connector's stretch of the curve (canvas px along it) and the spacing of its arm ends (tile px).
typedef Span = ({double a, double b, String kind, double e});

/// Connectors along a run: an Ex between each Our Father and Ave, Triangles at the ends asked for.
List<Span> connectorSpans(
  DoubleSpec d,
  RosarySheet sh,
  ChainRun r,
  List<(double, String)> items,
  bool startTri,
  bool endTri,
) {
  final c = r.curve, out = <Span>[];
  double kAt(double sv) => r.k[c.index(sv)] * r.tileScale;
  final arm = sh.h('connector_triangle') - d.triRing;
  if (startTri) out.add((a: 0, b: arm * kAt(0), kind: 'tri0', e: d.triE));
  for (var i = 0; i + 1 < items.length; i++) {
    final (s1, k1) = items[i];
    final (s2, k2) = items[i + 1];
    if (k1 != k2 && {k1, k2}.containsAll(['PB', 'AB'])) {
      final sc = (s1 + s2) / 2, h = sh.h('connector_ex') * kAt(sc);
      out.add((a: sc - h / 2, b: sc + h / 2, kind: 'ex', e: d.exE));
    }
  }
  if (endTri) {
    final l = c.len;
    out.add((a: l - arm * kAt(l), b: l, kind: 'tri1', e: d.triE));
  }
  return out;
}

double _sm(double u) {
  final v = u.clamp(0.0, 1.0);
  return v * v * (3 - 2 * v);
}

/// Sets the run's per-sample chain centres and gate from its connectors.
void applyDouble(ChainRun r, DoubleSpec d, List<Span> spans) {
  final c = r.curve, n = c.length;
  final cen = Float64List(n)..fillRange(0, n, d.s / 2);
  final g = Uint8List(n)..fillRange(0, n, 1);
  for (var i = 0; i < n; i++) {
    final sv = c.s[i], t = d.taper * r.k[i] * r.tileScale;
    for (final p in spans) {
      if (sv > p.a && sv < p.b) g[i] = 0;
      final dd = sv <= p.a ? p.a - sv : (sv >= p.b ? sv - p.b : -1.0);
      if (dd >= 0 && dd < t) {
        cen[i] = math.min(cen[i], p.e / 2 + (d.s / 2 - p.e / 2) * _sm(dd / t));
      }
    }
  }
  r
    ..centre = cen
    ..gate = g
    ..twinS = d.s
    ..chainHalf = d.cw / 2 + 2;
}

/// The connector pictures: rows along the tangent; a Triangle pivots on its ring.
List<Sprite> connectorSprites(
  DoubleSpec d,
  RosarySheet sh,
  ChainRun r,
  List<Span> spans,
) {
  final c = r.curve, out = <Sprite>[];
  for (final p in spans) {
    final sv = p.kind == 'ex'
        ? (p.a + p.b) / 2
        : (p.kind == 'tri0' ? p.a : p.b);
    final j = c.index(sv), scale = r.tileScale * r.k[j];
    var turn = math.atan2(c.ty[j], c.tx[j]) - math.pi / 2;
    var at = c.p(j);
    final name = p.kind == 'ex' ? 'connector_ex' : 'connector_triangle';
    if (p.kind != 'ex') {
      if (p.kind == 'tri1') turn += math.pi;
      final dy =
          (sh.h(name) / 2 - d.triRing) *
          scale; // image centre, from the ring, along the arms
      at = pt(at.x - math.sin(turn) * dy, at.y + math.cos(turn) * dy);
    }
    out.add(Sprite(name, at, scale, turn: turn, z: r.z[j], kind: 'CN'));
  }
  return out;
}

/// A straight sharp strand run from strand y0 to y1 (canvas points a, b), with its connectors.
({ChainRun run, List<Sprite> sprites}) strandRun(
  DoubleSpec d,
  RosarySheet sh,
  Pt a,
  Pt b,
  double tileScale,
  List<(double, String)> itemsStrandPx,
  double sc,
  double phaseTile, {
  bool startTri = false,
  bool endTri = false,
}) {
  final c = Curve.through([a, b], samples: 4001);
  final n = c.length, k = Float64List(n)..fillRange(0, n, 1.0);
  final z = Float64List(n), al = Float64List(n);
  for (var i = 0; i < n; i++) {
    al[i] = phaseTile + c.s[i] / tileScale;
  }
  final r = ChainRun(c, k, z, al, 1, tileScale);
  final items = [for (final (y, kind) in itemsStrandPx) (y * sc, kind)];
  final sp = connectorSpans(d, sh, r, items, startTri, endTri);
  applyDouble(r, d, sp);
  return (run: r, sprites: connectorSprites(d, sh, r, sp));
}
