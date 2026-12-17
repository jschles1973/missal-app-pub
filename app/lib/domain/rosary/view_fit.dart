// Rosary engine: the whole drawn extent of a view (cords, beads, strand, medal, crucifix) and the camera that fits
// a box between the title card and the play controls (Jason 2026-12-17: announcements show the whole rosary). R23.
import 'dart:math' as math;

import 'plan.dart';

/// An axis-aligned box in canvas px.
typedef Box = ({double x0, double y0, double x1, double y1});

Box unionBox(Box a, Box b) => (
  x0: math.min(a.x0, b.x0),
  y0: math.min(a.y0, b.y0),
  x1: math.max(a.x1, b.x1),
  y1: math.max(a.y1, b.y1),
);

/// Everything [p] draws, grown by [pad] (about a bead) so sprites drawn around their centres stay inside.
Box viewBox(ViewPlan p, {double? pad}) {
  final xs = <double>[], ys = <double>[];
  void add(double x, double y) {
    xs.add(x);
    ys.add(y);
  }

  for (final c in p.chains) {
    for (var i = 0; i < c.curve.length; i++) {
      add(c.curve.x[i], c.curve.y[i]);
    }
  }
  for (final b in [...p.beads, ...p.strand]) {
    add(b.at.x, b.at.y);
  }
  for (final f in [...p.fixed, ...p.strandFixed]) {
    add(f.tx, f.ty);
  }
  for (final n in p.nodes) {
    add(n.at.x, n.at.y);
  }
  add(p.strandChain.x, p.strandChain.y0);
  add(p.strandChain.x, p.strandChain.y1);
  final g = pad ?? p.beadLen;
  return (
    x0: xs.reduce(math.min) - g,
    y0: ys.reduce(math.min) - g,
    x1: xs.reduce(math.max) + g,
    y1: ys.reduce(math.max) + g,
  );
}

/// Scale and offset that fit [b] inside the screen rectangle [l, t, r, bottom], centred.
({double scale, double dx, double dy}) fitInto(
  Box b,
  double l,
  double t,
  double r,
  double bottom,
) {
  final k = math.min((r - l) / (b.x1 - b.x0), (bottom - t) / (b.y1 - b.y0));
  return (
    scale: k,
    dx: (l + r) / 2 - k * (b.x0 + b.x1) / 2,
    dy: (t + bottom) / 2 - k * (b.y0 + b.y1) / 2,
  );
}
