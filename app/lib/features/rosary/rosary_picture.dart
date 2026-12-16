// The rosary picture (design "The picture"): background loop, spotlight on the current node, pointer fingers, sharp
// strand, thumb; or the holder hand behind the crucifix. One camera (scale + offset) places it on screen. R23.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../domain/rosary/plan.dart';
import '../../domain/rosary/sheet.dart';
import 'rosary_parts.dart';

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
}

class _CameraTween extends Tween<RosaryCamera> {
  _CameraTween({super.end});
  @override
  RosaryCamera lerp(double t) => RosaryCamera.lerp(begin!, end!, t);
}

class _OffsetTween extends Tween<Offset> {
  _OffsetTween({super.end});
}

/// Draws one view with the hand on [node] (-1 = holder); camera and hand glide when they change.
class RosaryPicture extends StatelessWidget {
  const RosaryPicture({
    super.key,
    required this.layers,
    required this.parts,
    required this.camera,
    required this.node,
    required this.dark,
  });
  final ViewLayers layers;
  final RosaryParts parts;
  final RosaryCamera camera;
  final int node;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    const d = Duration(milliseconds: 600);
    final n = node < 0 ? null : layers.plan.nodes[node];
    final at = n == null ? Offset.zero : Offset(n.at.x, n.at.y + n.half);
    return TweenAnimationBuilder<RosaryCamera>(
      tween: _CameraTween(end: camera),
      duration: d,
      curve: Curves.easeInOut,
      builder: (_, cam, _) => TweenAnimationBuilder<Offset>(
        tween: _OffsetTween(end: at),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
        builder: (_, hand, _) => CustomPaint(
          size: Size.infinite,
          painter: _Painter(layers, parts, cam, n, hand, dark),
        ),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  _Painter(this.l, this.parts, this.cam, this.node, this.hand, this.dark);
  final ViewLayers l;
  final RosaryParts parts;
  final RosaryCamera cam;
  final Node? node;
  final Offset hand; // pointer: the bead's centre x, its bottom y (canvas px)
  final bool dark;

  @override
  void paint(Canvas c, Size size) {
    final h = parts.hands, q = Paint()..filterQuality = FilterQuality.medium;
    c.save();
    c.translate(cam.dx, cam.dy);
    c.scale(cam.scale);
    c.drawImage(l.back, Offset.zero, q);
    final n = node;
    if (n != null) _spot(c, Offset(n.at.x, n.at.y));
    if (n == null) {
      // holder (compose_final.holding): palm on the crucifix, slid right, fully behind it
      final palm = h['palm'] as List,
          s = (h['hold_scale'] as num).toDouble(),
          cx = l.plan.crucifixCentre;
      final img = parts['hand:holder_H2'];
      _hand(
        c,
        img,
        Offset(
          cx.x - (palm[0] as num) * s + (h['hold_dx'] as num),
          cx.y - (palm[1] as num) * s,
        ),
        s,
        q,
      );
      c.drawImage(l.front, Offset.zero, q);
    } else {
      // pointer (compose_final.pointing): thumb tip just below the bead, fingers behind, thumb in front
      final tip = h['tip'] as List, s = (h['point_scale'] as num).toDouble();
      final t = Offset(hand.dx + 12 * s, hand.dy + (h['tip_gap'] as num) * s);
      final at = Offset(t.dx - (tip[0] as num) * s, t.dy - (tip[1] as num) * s);
      _hand(c, parts['hand:pointer_P2_fingers'], at, s, q);
      c.drawImage(l.front, Offset.zero, q);
      _hand(c, parts['hand:pointer_P2_thumb'], at, s, q);
    }
    c.restore();
  }

  void _hand(Canvas c, ui.Image img, Offset at, double s, Paint q) {
    final dst = at & Size(img.width * s, img.height * s);
    if (!dark) {
      // light theme: the hand's soft drop shadow (compose_final.put)
      c.drawImageRect(
        img,
        Offset.zero & Size(img.width.toDouble(), img.height.toDouble()),
        dst.shift(const Offset(7, 10)),
        Paint()
          ..imageFilter = ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6)
          ..colorFilter = const ColorFilter.mode(
            Color.fromRGBO(0, 0, 0, 0.38),
            BlendMode.srcIn,
          ),
      );
    }
    c.drawImageRect(
      img,
      Offset.zero & Size(img.width.toDouble(), img.height.toDouble()),
      dst,
      q,
    );
  }

  /// Spotlight Medium (board 11, Jason C2): dark = warm pool of light; light = surround dims, pool lightens.
  void _spot(Canvas c, Offset p) {
    const r = 95.0;
    if (dark) {
      c.drawCircle(
        p,
        r,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = ui.Gradient.radial(p, r, const [
            Color(0x40FFD58A),
            Color(0x00FFD58A),
          ]),
      );
    } else {
      c.drawRect(
        const Rect.fromLTWH(0, 0, canvasW, canvasH),
        Paint()
          ..shader = ui.Gradient.radial(
            p,
            r * 3,
            const [Color(0x00000000), Color(0x00000000), Color(0x14000000)],
            const [0, 0.33, 1],
          ),
      );
      c.drawCircle(
        p,
        r,
        Paint()
          ..shader = ui.Gradient.radial(p, r, const [
            Color(0x40FFFFFF),
            Color(0x00FFFFFF),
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
      o.dark != dark;
}
