// Rosary engine: draws one view's plan into cached pictures (render_poc decades.render / stage_dx): the loop with
// chains warped along their curves (drawVertices + repeated tile), beads, medal and crucifix, blurred by depth in 7
// levels blended by per-curve masks; and the sharp strand. Light theme: soft shadows. Task 1 (engine). The loop
// where it comes forward is kept a third time, to draw over the fingers (Jason 2026-12-17).
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../domain/rosary/plan.dart';
import '../../domain/rosary/sheet.dart';
import '../../domain/rosary/spline.dart';
import 'rosary_parts.dart';

part 'near_loop.dart';
part 'twin_chain.dart';

const _sigFar = 3.5, _levels = 7;

/// Looks of the two themes (stage_dx / compose_final): far dimming and opacity, paper for the loop shadow.
class RosaryLook {
  const RosaryLook({required this.light, required this.paperLum});
  final bool light;
  final double paperLum; // 0-255
  double get dimFar => light ? 1.0 : 0.68;
  double get opaFar => light ? 0.55 : 0.95;
}

Future<ViewLayers> renderView(
  ViewPlan plan,
  RosaryParts parts,
  RosaryLook look, {
  double res = 1,
}) async {
  final w = (canvasW * res).round(), h = (canvasH * res).round();
  Future<ui.Image> shot(void Function(Canvas) draw) {
    final rec = ui.PictureRecorder(), c = Canvas(rec);
    c.scale(res);
    draw(c);
    final pic = rec.endRecording();
    final img = pic.toImage(w, h);
    pic.dispose();
    return img;
  }

  final flat = await shot((c) => _drawFlat(c, plan, parts));
  var back = await shot((c) => _depthBlur(c, plan, parts, flat, look, res));
  flat.dispose();
  if (look.light) {
    final b0 = back;
    back = await shot((c) {
      _loopShadow(c, b0, look.paperLum, res);
      c.save();
      c.scale(1 / res);
      c.drawImage(b0, Offset.zero, Paint());
      c.restore();
    });
    b0.dispose();
  }
  final front = await shot((c) => _drawStrand(c, plan, parts, look.light));
  // the loop where it comes forward to the strand, drawn again over the fingers (Jason 2026-12-17)
  final near = await _nearLayer(plan, parts, back, res);
  return ViewLayers(plan, back, front, near: near?.$1, nearAt: near?.$2);
}

void _drawFlat(Canvas c, ViewPlan plan, RosaryParts parts) {
  for (final f in plan.fixed) {
    _placed(c, f, parts[f.image]);
  }
  for (final r in plan.chains) {
    _chain(c, r, parts.tile);
  }
  for (final b in plan.beads) {
    drawSprite(c, b, parts[b.image]);
  }
}

void _placed(Canvas c, Placed f, ui.Image img, [Paint? paint]) {
  c.save();
  c.transform(
    Float64List.fromList([
      f.a,
      f.c,
      0,
      0,
      f.b,
      f.d,
      0,
      0,
      0,
      0,
      1,
      0,
      f.tx,
      f.ty,
      0,
      1,
    ]),
  );
  c.drawImage(
    img,
    Offset.zero,
    paint ?? (Paint()..filterQuality = FilterQuality.medium),
  );
  c.restore();
}

/// The chain texture bent along the curve: across = offset / k (sigma picks the side), along = the run's tile rows.
void _chain(Canvas c, ChainRun r, ui.Image tile) {
  if (r.centre != null) return _twin(c, r, tile);
  const every = 4; // vertices every 2 px of curve
  final cv = r.curve, pos = <Offset>[], tex = <Offset>[];
  final hw0 = tile.width / 2 * r.tileScale;
  for (var i = 0; i < cv.length; i += every) {
    _quad(cv, r, i, hw0, tile, pos, tex);
  }
  if ((cv.length - 1) % every != 0) {
    _quad(cv, r, cv.length - 1, hw0, tile, pos, tex);
  }
  final v = ui.Vertices(
    ui.VertexMode.triangleStrip,
    pos,
    textureCoordinates: tex,
  );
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

void _quad(
  Curve cv,
  ChainRun r,
  int i,
  double hw0,
  ui.Image tile,
  List<Offset> pos,
  List<Offset> tex,
) {
  final nx = r.sigma * cv.ty[i], ny = -r.sigma * cv.tx[i];
  final hw = hw0 * r.k[i] * (r.widen?[i] ?? 1.0);
  pos
    ..add(Offset(cv.x[i] - nx * hw, cv.y[i] - ny * hw))
    ..add(Offset(cv.x[i] + nx * hw, cv.y[i] + ny * hw));
  tex
    ..add(Offset(0, r.along[i]))
    ..add(Offset(tile.width.toDouble(), r.along[i]));
}

/// A bead: centred, turned along the cord, then its own orientation and colour nudge (beadpattern).
void drawSprite(Canvas c, Sprite s, ui.Image img, {Paint? paint}) {
  c.save();
  c.translate(s.at.x, s.at.y);
  if (s.turn != 0) c.rotate(s.turn);
  final o = s.orient;
  if (o != null) {
    if (o.turnDeg != 0) c.rotate(-o.turnDeg * math.pi / 180);
    c.scale(o.flipX ? -1 : 1, o.flipY ? -1 : 1);
  }
  c.scale(s.scale);
  final p = paint ?? (Paint()..filterQuality = FilterQuality.medium);
  final v = s.vary;
  if (v != null && paint == null) {
    p.colorFilter = ColorFilter.matrix(varyMatrix(v.bright, v.warm, v.sat));
  }
  c.drawImage(img, Offset(-img.width / 2, -img.height / 2), p);
  c.restore();
}

/// beadpattern.apply_variation as a colour matrix: saturation about the grey mean, brightness, warmth (R up, B down).
List<double> varyMatrix(double bright, double warm, double sat) {
  final s = 1 + sat, b = 1 + bright, g = (1 - s) / 3;
  return [
    b * (s + g), b * g, b * g, 0, warm, //
    b * g, b * (s + g), b * g, 0, 0,
    b * g, b * g, b * (s + g), 0, -warm,
    0, 0, 0, 1, 0,
  ];
}

class Matrix4Identity {
  static final list = Float64List.fromList([
    1,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    1,
  ]);
}

/// Depth blur: level i (blur 3.5 i/6, dimmed and faded by its depth) is kept where each curve's depth is near i/6.
void _depthBlur(
  Canvas c,
  ViewPlan plan,
  RosaryParts parts,
  ui.Image flat,
  RosaryLook look,
  double res,
) {
  final bounds = const Offset(0, 0) & const Size(canvasW, canvasH);
  for (var i = 0; i < _levels; i++) {
    final z = i / (_levels - 1), sig = _sigFar * z;
    final dim = 1 - (1 - look.dimFar) * z, opa = 1 - (1 - look.opaFar) * z;
    c.saveLayer(bounds, Paint()..blendMode = BlendMode.plus);
    final p = Paint()
      ..colorFilter = ColorFilter.matrix([
        dim,
        0,
        0,
        0,
        0,
        0,
        dim,
        0,
        0,
        0,
        0,
        0,
        dim,
        0,
        0,
        0,
        0,
        0,
        opa,
        0,
      ]);
    if (sig > 0) {
      p.imageFilter = ui.ImageFilter.blur(sigmaX: sig * res, sigmaY: sig * res);
    }
    c.save();
    c.scale(1 / res);
    c.drawImage(flat, Offset.zero, p);
    c.restore();
    c.saveLayer(bounds, Paint()..blendMode = BlendMode.dstIn);
    _mask(c, plan, parts, i);
    c.restore();
    c.restore();
  }
}

double _weight(double z, int i) =>
    math.max(0.0, 1 - (z * (_levels - 1) - i).abs());

/// Level i's mask: a strip along each curve with alpha = the level's share of its depth; medal/crucifix by shape.
void _mask(Canvas c, ViewPlan plan, RosaryParts parts, int i) {
  for (final r in plan.chains) {
    final cv = r.curve, pos = <Offset>[], col = <Color>[];
    for (var j = 0; j < cv.length; j += 4) {
      final hw = plan.beadLen * r.k[j] / 2 + 14, nx = cv.ty[j], ny = -cv.tx[j];
      final a = Color.fromRGBO(0, 0, 0, _weight(r.z[j], i));
      pos
        ..add(Offset(cv.x[j] - nx * hw, cv.y[j] - ny * hw))
        ..add(Offset(cv.x[j] + nx * hw, cv.y[j] + ny * hw));
      col
        ..add(a)
        ..add(a);
    }
    final v = ui.Vertices(ui.VertexMode.triangleStrip, pos, colors: col);
    c.drawVertices(v, BlendMode.dst, Paint()..blendMode = BlendMode.src);
    v.dispose();
  }
  final grow = ui.ImageFilter.dilate(radiusX: 10, radiusY: 10);
  for (final f in plan.fixed) {
    for (final mode in [BlendMode.dstOut, BlendMode.plus]) {
      c.saveLayer(null, Paint()..blendMode = mode);
      final w = mode == BlendMode.plus ? _weight(f.z, i) : 1.0;
      _placed(
        c,
        f,
        parts[f.image],
        Paint()
          ..imageFilter = grow
          ..colorFilter = ColorFilter.mode(
            Color.fromRGBO(0, 0, 0, w),
            BlendMode.srcIn,
          ),
      );
      c.restore();
    }
  }
}

/// Light theme (compose_final.loop_shadow): shadow only where the loop is close to the paper's tone.
void _loopShadow(Canvas c, ui.Image back, double paper, double res) {
  const k = 255 / 210;
  final off1 = 255 + 255 * paper / 70, off2 = 255 - 255 * paper / 70;
  c.save();
  c.translate(5, 6);
  c.scale(1 / res);
  c.saveLayer(
    null,
    Paint()
      ..imageFilter = ui.ImageFilter.blur(sigmaX: 4 * res, sigmaY: 4 * res)
      ..colorFilter = const ColorFilter.mode(
        Color.fromRGBO(60, 45, 30, 0.55),
        BlendMode.srcIn,
      ),
  );
  c.drawImage(
    back,
    Offset.zero,
    Paint()
      ..colorFilter = ColorFilter.matrix([
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        -k,
        -k,
        -k,
        0,
        off1,
      ]),
  );
  c.drawImage(
    back,
    Offset.zero,
    Paint()
      ..colorFilter = ColorFilter.matrix([
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        0,
        k,
        k,
        k,
        0,
        off2,
      ])
      ..blendMode = BlendMode.dstIn,
  );
  c.drawImage(back, Offset.zero, Paint()..blendMode = BlendMode.dstIn);
  c.restore();
  c.restore();
}

void _drawStrand(Canvas c, ViewPlan plan, RosaryParts parts, bool light) {
  void all(Paint? p) {
    for (final f in plan.strandFixed) {
      _placed(c, f, parts[f.image], p);
    }
    for (final r in plan.strandRuns) {
      _twin(c, r, parts.tile);
    }
    final ch = plan.strandChain, t = parts.tile;
    if (plan.strandRuns.isEmpty) {
      c.save();
      c.translate(ch.x, ch.y0);
      c.scale(ch.scale);
      final rect = Rect.fromLTWH(
        -t.width / 2,
        0,
        t.width.toDouble(),
        (ch.y1 - ch.y0) / ch.scale,
      );
      final m = Float64List.fromList([
        1,
        0,
        0,
        0,
        0,
        1,
        0,
        0,
        0,
        0,
        1,
        0,
        -t.width / 2,
        -ch.phase,
        0,
        1,
      ]);
      final paint = p ?? (Paint()..filterQuality = FilterQuality.medium);
      c.drawRect(
        rect,
        Paint.from(paint)
          ..shader = ImageShader(
            t,
            TileMode.clamp,
            TileMode.repeated,
            m,
            filterQuality: FilterQuality.medium,
          ),
      );
      c.restore();
    }
    for (final s in plan.strand) {
      drawSprite(c, s, parts[s.image], paint: p);
    }
  }

  if (light) {
    // soft drop shadow so the strand sits on paper (compose_final.shadow: blur 6, 38 %, offset 7,10)
    c.save();
    c.translate(7, 10);
    c.saveLayer(
      null,
      Paint()
        ..imageFilter = ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6)
        ..colorFilter = const ColorFilter.mode(
          Color.fromRGBO(0, 0, 0, 0.38),
          BlendMode.srcIn,
        ),
    );
    all(null);
    c.restore();
    c.restore();
  }
  all(null);
}
