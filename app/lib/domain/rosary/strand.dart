// Rosary engine: the sharp foreground strand (build_fixed's fixed geometry): chain at the bead line, Our Fathers and
// Aves at fixed strand px, sized at 9 px/mm, then scaled onto the canvas. Intro and decade strands. Task 1.
import 'bead_pattern.dart';
import 'plan.dart';
import 'sheet.dart';
import 'spline.dart';

/// Maps strand px (chain top = y 0, line x = 0) to canvas px.
typedef ToCanvas = Pt Function(double x, double y);

class StrandBuilder {
  StrandBuilder(this.sh, this.to, this.sc);
  final RosarySheet sh;
  final ToCanvas to;
  final double sc; // canvas px per strand px
  final sprites = <Sprite>[];
  final nodes = <Node>[];

  double _aveFactor() => sh.fgPx('AB', sh.part('AB'));

  /// An Ave of pattern position [key] at strand y.
  Sprite ave(double y, BeadKey key) {
    final p = sh.pattern;
    final name = p.avePart(key);
    final knot = BeadPattern.isKnot(name);
    final s = Sprite(
      name,
      to(0, y),
      _aveFactor() * sc,
      orient: knot ? null : p.orientation(key),
      vary: knot ? null : p.variation(key),
    );
    sprites.add(s);
    nodes.add(Node(s.at, sh.h(name) * s.scale / 2, 'ave'));
    return s;
  }

  /// An Our Father of decade [d] (0 = the first) at strand y, sized by its own part.
  Sprite pater(double y, int d) {
    final name = sh.pattern.paterPart(d);
    final s = Sprite(name, to(0, y), sh.fgPx('PB', name) * sc, kind: 'PB');
    sprites.add(s);
    nodes.add(Node(s.at, sh.h(name) * s.scale / 2, 'pater'));
    return s;
  }

  /// The chain from strand y0 to y1; tile row 0 sits at strand y 0, as build_fixed repeats it from the top.
  StraightChain chain(double y0, double y1) {
    final f = sh.tileScaleFg; // strand px per tile px
    final a = to(0, y0), b = to(0, y1);
    return StraightChain(a.x, a.y, b.y, f * sc, (y0 / f) % sh.tileH);
  }

  /// A part (medal, crucifix) with its eye [eye] (part px) at strand point (0, y).
  Placed hang(String kind, Pt eye, double y) {
    final name = sh.part(kind), f = sh.fgPx(kind, name) * sc;
    final at = to(0, y);
    return Placed(name, f, 0, 0, f, at.x - eye.x * f, at.y - eye.y * f, 0);
  }
}
