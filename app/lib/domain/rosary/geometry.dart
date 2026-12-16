// Rosary engine: the shared layout data (assets/rosary/geometry.json): the intro loop's 27 knots, its 54 bead kinds,
// and GPT v5's five decade layouts (knots in v5 px), which decade_layout.dart maps onto our canvas. Task 1.
import 'spline.dart';

class RosaryGeometry {
  RosaryGeometry(Map<String, dynamic> j)
    : ctrl = [for (final q in j['ctrl'] as List) _p(q)],
      loopKinds = [for (final k in j['loop_kinds'] as List) k as String],
      decades = {
        for (final e in (j['decades'] as Map<String, dynamic>).entries)
          int.parse(e.key): e.value as Map<String, dynamic>,
      };
  final List<Pt> ctrl;
  final List<String> loopKinds;
  final Map<int, Map<String, dynamic>> decades;

  static Pt _p(Object? q) =>
      pt(((q as List)[0] as num).toDouble(), (q[1] as num).toDouble());
  static List<Pt> pts(Object? l) => [for (final q in l as List) _p(q)];
  static Pt p(Object? q) => _p(q);
}
