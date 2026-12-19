// Rosary engine: drawing Jason's double chain (27a-e, 2026-12-19): two chains on one line, cut at the connectors.
part of 'view_render.dart';

/// Double chain: each chain on its own line (centre per sample), drawn only where the gate is open.
void _twin(Canvas c, ChainRun r, ui.Image tile) {
  const every = 4;
  final cv = r.curve,
      cen = r.centre!,
      g = r.gate!,
      pos = <Offset>[],
      tex = <Offset>[];
  final mid = tile.width / 2, hw = r.chainHalf;
  for (final side in [-1.0, 1.0]) {
    final tx0 = mid + side * r.twinS / 2 - hw,
        tx1 = mid + side * r.twinS / 2 + hw;
    Offset? pa, pb;
    double? ya;
    for (var i = 0; i < cv.length; i += every) {
      final f = r.tileScale * r.k[i], nx = cv.ty[i], ny = -cv.tx[i];
      final o = side * cen[i] * f, h = hw * f;
      final a = Offset(cv.x[i] + nx * (o - h), cv.y[i] + ny * (o - h));
      final b = Offset(cv.x[i] + nx * (o + h), cv.y[i] + ny * (o + h));
      if (g[i] == 1 && pa != null) {
        final y0 = ya!, y1 = r.along[i];
        pos.addAll([pa, pb!, a, pb, b, a]);
        tex.addAll([
          Offset(tx0, y0),
          Offset(tx1, y0),
          Offset(tx0, y1),
          Offset(tx1, y0),
          Offset(tx1, y1),
          Offset(tx0, y1),
        ]);
      }
      if (g[i] == 1) {
        (pa, pb, ya) = (a, b, r.along[i]);
      } else {
        (pa, pb, ya) = (null, null, null);
      }
    }
  }
  if (pos.isEmpty) return;
  final v = ui.Vertices(ui.VertexMode.triangles, pos, textureCoordinates: tex);
  final shader = ImageShader(
    tile,
    TileMode.clamp,
    TileMode.repeated,
    Matrix4Identity.list,
    filterQuality: FilterQuality.medium,
  );
  c.drawVertices(v, BlendMode.srcOver, Paint()..shader = shader);
  v.dispose();
}
