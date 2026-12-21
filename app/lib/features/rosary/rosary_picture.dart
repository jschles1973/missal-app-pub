// The rosary picture (design "The picture"): background loop, glow on the current node, pointer fingers, sharp
// strand, thumb; or the holder hand behind the crucifix. One camera (scale + offset) places it on screen. R23.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../domain/rosary/plan.dart';
import '../../domain/rosary/spline.dart';
import '../../domain/rosary/sheet.dart';
import 'rosary_parts.dart';

/// Which part a picture draws: everything, all but the light (it goes over the prayer box), or only the light.
enum PictureLayer { all, under, light }

/// Canvas px -> screen px.
class RosaryCamera {
  const RosaryCamera(this.scale, this.dx, this.dy);
  final double scale, dx, dy;
  static RosaryCamera lerp(RosaryCamera a, RosaryCamera b, double t) =>
      RosaryCamera(
        ui.lerpDouble(a.scale, b.scale, t)!,
        ui.lerpDouble(a.dx, b.dx, t)!,
        ui.lerpDouble(a.dy, b.dy, t)!,
      );
  @override
  bool operator ==(Object other) =>
      other is RosaryCamera &&
      other.scale == scale &&
      other.dx == dx &&
      other.dy == dy;
  @override
  int get hashCode => Object.hash(scale, dx, dy);
}

class _CameraTween extends Tween<RosaryCamera> {
  _CameraTween({super.end});
  @override
  RosaryCamera lerp(double t) => RosaryCamera.lerp(begin!, end!, t);
}

/// One view (or two crossfading) under ONE hand on [node] (-1 = holder); camera and hand glide; glow flares on [pulse].
class RosaryPicture extends StatefulWidget {
  const RosaryPicture({
    super.key,
    required this.layers,
    required this.parts,
    required this.camera,
    required this.node,
    required this.dark,
    required this.pulse,
    this.hands = true,
    this.glide = const Duration(milliseconds: 650),
    this.from,
    this.fromCamera,
    this.fromNode,
    this.mix = 1,
    this.layer = PictureLayer.all,
  });
  final PictureLayer layer; // the light over the prayer box (Jason 2026-12-20)
  final ViewLayers?
  from; // the view fading out under the one hand (Jason 2026-12-20)
  final RosaryCamera? fromCamera; // steady camera for [from] during a direct Pray crossfade (Jason 2026-12-21)
  final int? fromNode; // previous node in [from] for screen-space hand glide during a direct crossfade
  final double mix; // 0 = only [from], 1 = only [layers]
  final bool
  hands; // false: the full-screen viewer, the rosary alone (Jason 2026-12-19)
  final Duration glide; // how long the camera takes to reach a new place
  final ViewLayers layers;
  final RosaryParts parts;
  final RosaryCamera camera;
  final int node, pulse;
  final bool dark;

  @override
  State<RosaryPicture> createState() => _RosaryPictureState();
}

class _RosaryPictureState extends State<RosaryPicture> {
  @override
  Widget build(BuildContext context) {
    final nodes = widget.layers.plan.nodes;
    final n = nodes[widget.node < 0 ? 0 : widget.node];
    return TweenAnimationBuilder<RosaryCamera>(
      tween: _CameraTween(end: widget.camera),
      duration: widget.glide,
      curve: Curves.easeInOut,
      builder: (_, cam, _) => TweenAnimationBuilder<Offset>(
        tween: Tween(end: Offset(n.at.x, n.at.y + n.half)),
        // a longer glide while the views crossfade: the hand travels to the new view's bead
        duration: Duration(milliseconds: widget.from == null ? 450 : 750),
        curve: Curves.easeInOut,
        // holder and pointer swap at once, so it reads as one hand (Jason 2026-12-20)
        builder: (_, hand, _) => TweenAnimationBuilder<double>(
          key: ValueKey(widget.pulse),
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 450 + 1100),
          builder: (_, t, _) {
            final direct = widget.from != null && widget.fromCamera != null;
            final drawCam = direct ? widget.camera : cam;
            final drawHand = direct
                ? _screenHand(
                    widget.from!,
                    widget.fromCamera!,
                    widget.fromNode ?? 0,
                    n,
                    drawCam,
                    widget.mix,
                  )
                : hand;
            return CustomPaint(
              size: Size.infinite,
              painter: _Painter(
                widget.layers,
                widget.parts,
                drawCam,
                n,
                drawHand,
                widget.dark,
                flareAt(t),
                widget.node < 0 ? 1 : 0,
                widget.hands,
                widget.from,
                widget.fromCamera,
                widget.mix,
                widget.layer,
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The flare (Jason 2026-12-17): grows over the hand's 0.45 s trip, peaks as it lands, fades over 1.1 s; [t] 0..1.
double flareAt(double t) {
  const rise = 450 / 1550;
  return t < rise
      ? Curves.easeIn.transform(t / rise)
      : 1 - Curves.easeOut.transform((t - rise) / (1 - rise));
}

/// Where the glow sits and how big: on the new node from the start, never on the gliding finger (Jason 2026-12-17).
(Offset, double) glowSpot(Node n, Pt crucifix) => switch (n.kind) {
  'crucifix' => (Offset(crucifix.x, crucifix.y), 120.0),
  'medal' => (Offset(n.at.x, n.at.y), n.half * 1.6 + 30),
  'chain' => (
    Offset(n.at.x, n.at.y),
    60.0,
  ), // the Glory Be: a bead's light (Jason 2026-12-20)
  _ => (Offset(n.at.x, n.at.y), n.half * 2.2 + 18),
};

/// Screen-space hand glide from [from]'s node under [fc] to [to] under [tc], returned in [tc]'s canvas coords.
Offset _screenHand(
  ViewLayers from,
  RosaryCamera fc,
  int fromNode,
  Node to,
  RosaryCamera tc,
  double mix,
) {
  final nodes = from.plan.nodes;
  final fn = nodes[fromNode.clamp(0, nodes.length - 1)];
  final p0 = Offset(
    fc.dx + fn.at.x * fc.scale,
    fc.dy + (fn.at.y + fn.half) * fc.scale,
  );
  final p1 = Offset(
    tc.dx + to.at.x * tc.scale,
    tc.dy + (to.at.y + to.half) * tc.scale,
  );
  final p = Offset.lerp(p0, p1, mix)!;
  return (p - Offset(tc.dx, tc.dy)) / tc.scale;
}

class _Painter extends CustomPainter {
  _Painter(
    this.l,
    this.parts,
    this.cam,
    this.node,
    this.hand,
    this.dark,
    this.flare,
    this.hold,
    this.hands,
    this.from,
    this.fromCam,
    this.mix,
    this.layer,
  );
  final ViewLayers l;
  final RosaryParts parts;
  final RosaryCamera cam;
  final Node node;
  final Offset hand; // pointer: the bead's centre x, its bottom y (canvas px)
  final bool dark;
  final double flare; // 1 at a new prayer, easing to 0
  final double hold; // 1 = holder hand, 0 = pointer hand
  final bool hands; // false: only the glow is drawn, no hand
  final ViewLayers? from; // crossfading out
  final RosaryCamera? fromCam; // optional steady camera for [from]
  final double mix; // the current view's share of the crossfade
  final PictureLayer layer;

  /// Runs [draw] in camera [k]'s canvas coordinates.
  void _in(Canvas c, RosaryCamera k, VoidCallback draw) {
    c.save();
    c.translate(k.dx, k.dy);
    c.scale(k.scale);
    draw();
    c.restore();
  }

  @override
  void paint(Canvas c, Size size) {
    final h = parts.hands;
    if (layer == PictureLayer.light) {
      return _in(c, cam, () => _light(c));
    }
    final f = from, fc = fromCam ?? cam;
    if (f != null && mix < 1) _in(c, fc, () => _img(c, f.back, 1 - mix));
    final n = node, point = 1 - hold;
    final palm = h['palm'] as List,
        hs = (h['hold_scale'] as num).toDouble(),
        cx = l.plan.crucifixCentre;
    final holdAt = Offset(
      cx.x - (palm[0] as num) * hs + (h['hold_dx'] as num),
      cx.y - (palm[1] as num) * hs,
    );
    final tip = h['tip'] as List, s = (h['point_scale'] as num).toDouble();
    final t = Offset(hand.dx + 12 * s, hand.dy + (h['tip_gap'] as num) * s);
    final at = Offset(t.dx - (tip[0] as num) * s, t.dy - (tip[1] as num) * s);
    _in(c, cam, () {
      _img(c, l.back, f == null ? 1 : mix);
      final g = _glowAt(n);
      if (point > 0) _pool(c, g.$1, g.$2, point * (fromCam == null ? 1 : mix));
      if (hold > 0 && hands) {
        _hand(c, parts['hand:holder_H2'], holdAt, hs, hold);
      }
      if (point > 0 && hands) {
        _hand(c, parts['hand:pointer_P2_fingers'], at, s, point);
      }
    });
    if (f != null && mix < 1) {
      _in(c, fc, () {
        _near(c, f, 1 - mix);
        _img(c, f.front, 1 - mix);
      });
    }
    _in(c, cam, () {
      _near(c, l, f == null ? 1 : mix);
      _img(c, l.front, f == null ? 1 : mix);
      if (point > 0 && hands) {
        _hand(c, parts['hand:pointer_P2_thumb'], at, s, point);
      }
      if (layer == PictureLayer.all) _light(c);
    });
  }

  /// The current piece's shine and lens flare, over the thumb (and, on the praying screen, over the prayer box).
  void _light(Canvas c) {
    final point = 1 - hold;
    if (point <= 0) return;
    final g = _glowAt(node);
    _shine(c, g.$1, g.$2, point, node.kind == 'chain' ? 18 : node.half);
    _lensFlare(c, g.$1, g.$2, point);
  }

  /// One layer at opacity [a] (the crossfade between two views).
  void _img(Canvas c, ui.Image img, double a) {
    if (a <= 0) return;
    c.drawImage(
      img,
      Offset.zero,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, a.clamp(0.0, 1.0)),
    );
  }

  /// The loop where it comes forward: in front of the fingers, behind the thumb (Jason 2026-12-17).
  void _near(Canvas c, ViewLayers v, double a) {
    final near = v.near;
    if (near == null || a <= 0) return;
    c.save();
    c.translate(v.nearAt!.dx, v.nearAt!.dy);
    c.scale(v.back.width > 0 ? canvasW / v.back.width : 1);
    _img(c, near, a);
    c.restore();
  }

  (Offset, double) _glowAt(Node n) => glowSpot(n, l.plan.crucifixCentre);

  void _hand(Canvas c, ui.Image img, Offset at, double s, double a) {
    final src = Offset.zero & Size(img.width.toDouble(), img.height.toDouble()),
        dst = at & Size(img.width * s, img.height * s);
    if (!dark) {
      // light theme: the hand's soft drop shadow (compose_final.put)
      c.drawImageRect(
        img,
        src,
        dst.shift(const Offset(7, 10)),
        Paint()
          ..imageFilter = ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6)
          ..colorFilter = ColorFilter.mode(
            Color.fromRGBO(0, 0, 0, 0.38 * a),
            BlendMode.srcIn,
          ),
      );
    }
    c.drawImageRect(
      img,
      src,
      dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(0, 0, 0, a),
    );
  }

  /// Spotlight behind the rosary: dark = warm pool; light = dimmed surround, pure white pool (Jason 2026-12-17).
  void _pool(Canvas c, Offset p, double r, double k) {
    final big = r * 2.4, f = flare * k;
    if (dark) {
      final a = ((0.42 + 0.35 * f) * k).clamp(0.0, 1.0);
      c.drawCircle(
        p,
        big,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(p, big, [
            Color.fromRGBO(255, 214, 140, a),
            const Color.fromRGBO(255, 214, 140, 0),
          ]),
      );
      return;
    }
    c.drawRect(
      const Rect.fromLTWH(-4 * canvasW, -4 * canvasH, 9 * canvasW, 9 * canvasH),
      Paint()
        ..shader = ui.Gradient.radial(
          p,
          big * 2.5,
          [
            const Color(0x00000000),
            const Color(0x00000000),
            Color.fromRGBO(30, 26, 34, (0.16 + 0.08 * f) * k),
          ],
          const [0, 0.3, 1],
        ),
    );
    c.drawCircle(
      p,
      big,
      Paint()
        ..shader = ui.Gradient.radial(p, big, [
          Color.fromRGBO(255, 255, 255, ((0.8 + 0.2 * f) * k).clamp(0.0, 1.0)),
          const Color.fromRGBO(255, 255, 255, 0),
        ]),
    );
  }

  /// The current object brightens (over the strand) and gets a bright rim, which also shows on dark beads.
  void _shine(Canvas c, Offset p, double r, double k, double half) {
    final rgb = dark ? (255, 244, 214) : (255, 255, 255);
    Color col(double a) =>
        Color.fromRGBO(rgb.$1, rgb.$2, rgb.$3, a.clamp(0.0, 1.0));
    final a = ((dark ? 0.22 : 0.18) + 0.3 * flare) * k;
    c.drawCircle(
      p,
      r,
      Paint()
        ..blendMode = BlendMode.screen
        ..shader = ui.Gradient.radial(p, r, [col(a), col(0)]),
    );
    if (half <= 0) return; // the crucifix: glow only, no ring
    final rim = (0.35 + 0.35 * flare) * k, edge = half / r;
    c.drawCircle(
      p,
      r,
      Paint()
        ..blendMode = BlendMode.screen
        ..shader = ui.Gradient.radial(
          p,
          r,
          [col(0), col(0), col(rim), col(0)],
          [0, edge * 0.8, edge * 1.05, math.min(1, edge * 1.6)],
        ),
    );
  }

  /// A slight lens flare (Jason 2026-12-17): short streaks and two ghosts that fade with the flare; the glow stays.
  void _lensFlare(Canvas c, Offset p, double r, double k) {
    final f = flare * k;
    if (f <= 0.01) return;
    final a = (dark ? 0.55 : 0.7) * f;
    void streak(double len, double thick, double alpha, {bool up = false}) {
      c.save();
      c.translate(p.dx, p.dy);
      if (up) c.rotate(math.pi / 2);
      c.scale(1, thick / len);
      c.drawCircle(
        Offset.zero,
        len,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = ui.Gradient.radial(
            Offset.zero,
            len,
            [
              Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0)),
              Color.fromRGBO(255, 250, 240, (alpha * 0.3).clamp(0.0, 1.0)),
              const Color(0x00FFFFFF),
            ],
            const [0, 0.35, 1],
          ),
      );
      c.restore();
    }

    streak(r * 1.3, r * 0.08, a);
    streak(r * 0.7, r * 0.06, a * 0.5, up: true);
    for (final (d, rr) in [(-1.6, 0.22), (1.2, 0.14)]) {
      final g = p + Offset(d * r * 0.7, d * r * 0.45);
      c.drawCircle(
        g,
        r * rr,
        Paint()
          ..blendMode = BlendMode.screen
          ..shader = ui.Gradient.radial(g, r * rr, [
            Color.fromRGBO(255, 255, 255, 0.18 * f),
            const Color(0x00FFFFFF),
          ]),
      );
    }
  }

  @override
  bool shouldRepaint(_Painter o) =>
      o.cam != cam ||
      o.hand != hand ||
      o.l != l ||
      o.node != node ||
      o.dark != dark ||
      o.flare != flare ||
      o.hold != hold ||
      o.hands != hands ||
      o.from != from ||
      o.fromCam != fromCam ||
      o.mix != mix ||
      o.layer != layer;
}
