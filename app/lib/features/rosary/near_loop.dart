// The near loop (Jason 2026-12-17): where the loop comes forward to the strand (the medal, the chain into it), a
// copy of the back picture, kept solid, that the rosary picture draws over the fingers and under the thumb. R23.
part of 'view_render.dart';

/// The near layer and where it sits (canvas px), or null when nothing comes forward near the hand.
Future<(ui.Image, Offset)?> _nearLayer(
  ViewPlan plan,
  RosaryParts parts,
  ui.Image back,
  double res,
) async {
  final nb = nearBox(plan);
  if (nb == null) return null;
  final rec = ui.PictureRecorder(), c = Canvas(rec);
  c.scale(res);
  c.translate(-nb.left, -nb.top);
  c.save();
  c.scale(1 / res);
  // solid where it covers a finger: the loop's depth fade made it see-through (alpha x 1.8)
  c.drawImage(
    back,
    Offset.zero,
    Paint()
      ..colorFilter = const ColorFilter.matrix([
        1, 0, 0, 0, 0, //
        0, 1, 0, 0, 0,
        0, 0, 1, 0, 0,
        0, 0, 0, 1.8, 0,
      ]),
  );
  c.restore();
  c.saveLayer(null, Paint()..blendMode = BlendMode.dstIn);
  _nearMask(c, plan, parts);
  c.restore();
  final pic = rec.endRecording();
  final near = await pic.toImage(
    (nb.width * res).ceil(),
    (nb.height * res).ceil(),
  );
  pic.dispose();
  return (near, nb.topLeft);
}

/// How much of the loop sits in front of the fingers: all of it up to mid-depth, none past 3/4 of the way back.
double _nearness(double z) => ((0.75 - z) / 0.2).clamp(0.0, 1.0);

/// Where the near loop can meet the hand (right of the strand, where the fingers reach), or null if nowhere.
Rect? nearBox(ViewPlan plan) {
  final x0 = plan.strandChain.x - 220;
  Rect? box;
  void add(double x, double y, double pad) {
    if (x < x0) return;
    final r = Rect.fromCenter(center: Offset(x, y), width: pad, height: pad);
    box = box?.expandToInclude(r) ?? r;
  }

  for (final r in plan.chains) {
    for (var i = 0; i < r.curve.length; i += 4) {
      if (_nearness(r.z[i]) > 0) {
        add(r.curve.x[i], r.curve.y[i], plan.beadLen * 2);
      }
    }
  }
  for (final f in plan.fixed) {
    if (_nearness(f.z) > 0) add(f.tx, f.ty, 600);
  }
  final b = box?.intersect(const Offset(0, 0) & const Size(canvasW, canvasH));
  return b == null || b.isEmpty ? null : b;
}

/// The near loop's mask: strips along each curve and the fixed parts by shape, alpha = how near they are.
void _nearMask(Canvas c, ViewPlan plan, RosaryParts parts) {
  for (final r in plan.chains) {
    final cv = r.curve, pos = <Offset>[], col = <Color>[];
    for (var j = 0; j < cv.length; j += 4) {
      final hw = plan.beadLen * r.k[j] / 2 + 14, nx = cv.ty[j], ny = -cv.tx[j];
      final a = Color.fromRGBO(0, 0, 0, _nearness(r.z[j]));
      pos
        ..add(Offset(cv.x[j] - nx * hw, cv.y[j] - ny * hw))
        ..add(Offset(cv.x[j] + nx * hw, cv.y[j] + ny * hw));
      col
        ..add(a)
        ..add(a);
    }
    final v = ui.Vertices(ui.VertexMode.triangleStrip, pos, colors: col);
    c.drawVertices(v, BlendMode.dst, Paint()..blendMode = BlendMode.plus);
    v.dispose();
  }
  final grow = ui.ImageFilter.dilate(radiusX: 10, radiusY: 10);
  for (final f in plan.fixed) {
    final w = _nearness(f.z);
    if (w <= 0) continue;
    _placed(
      c,
      f,
      parts[f.image],
      Paint()
        ..imageFilter = grow
        ..blendMode = BlendMode.plus
        ..colorFilter = ColorFilter.mode(
          Color.fromRGBO(0, 0, 0, w),
          BlendMode.srcIn,
        ),
    );
  }
}
