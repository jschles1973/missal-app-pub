// The rosary picture (design "The picture"): background loop, glow on the current node, pointer fingers, sharp
// strand, thumb; or the holder hand behind the crucifix. One camera (scale + offset) places it on screen. R23.
import 'dart:async';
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

/// Draws one view with the hand on [node] (-1 = holder); camera and hand glide when they change, and the current
/// node's glow flares each time [pulse] changes (a new prayer), then holds (Jason B05).
class RosaryPicture extends StatefulWidget {
  const RosaryPicture({
    super.key,
    required this.layers,
    required this.parts,
    required this.camera,
    required this.node,
    required this.dark,
    required this.pulse,
  });
  final ViewLayers layers;
  final RosaryParts parts;
  final RosaryCamera camera;
  final int node, pulse;
  final bool dark;

  @override
  State<RosaryPicture> createState() => _RosaryPictureState();
}

class _RosaryPictureState extends State<RosaryPicture> {
  bool _holding = false; // the holder stays on while the camera zooms in, then the pointer takes over (B04)
  Timer? _swap;

  @override
  void initState() {
    super.initState();
    _holding = widget.node < 0;
  }

  @override
  void didUpdateWidget(RosaryPicture old) {
    super.didUpdateWidget(old);
    if (widget.node < 0) {
      _swap?.cancel();
      _holding = true;
    } else if (old.node < 0 && _holding) {
      _swap?.cancel();
      _swap = Timer(
        const Duration(milliseconds: 650),
        () => mounted ? setState(() => _holding = false) : null,
      );
    }
  }

  @override
  void dispose() {
    _swap?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nodes = widget.layers.plan.nodes;
    final n = nodes[widget.node < 0 ? 0 : widget.node];
    return TweenAnimationBuilder<RosaryCamera>(
      tween: _CameraTween(end: widget.camera),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeInOut,
      builder: (_, cam, _) => TweenAnimationBuilder<Offset>(
        tween: Tween(end: Offset(n.at.x, n.at.y + n.half)),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
        builder: (_, hand, _) => TweenAnimationBuilder<double>(
          key: ValueKey(widget.pulse),
          tween: Tween(begin: 1, end: 0),
          duration: const Duration(milliseconds: 1100),
          curve: Curves.easeOut,
          builder: (_, flare, _) => CustomPaint(
            size: Size.infinite,
            painter: _Painter(
              widget.layers,
              widget.parts,
              cam,
              _holding ? null : n,
              hand,
              widget.dark,
              flare,
            ),
          ),
        ),
      ),
    );
  }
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
  );
  final ViewLayers l;
  final RosaryParts parts;
  final RosaryCamera cam;
  final Node? node;
  final Offset hand; // pointer: the bead's centre x, its bottom y (canvas px)
  final bool dark;
  final double flare; // 1 at a new prayer, easing to 0

  @override
  void paint(Canvas c, Size size) {
    final h = parts.hands, q = Paint()..filterQuality = FilterQuality.medium;
    c.save();
    c.translate(cam.dx, cam.dy);
    c.scale(cam.scale);
    c.drawImage(l.back, Offset.zero, q);
    final n = node;
    if (n == null) {
      // holder (compose_final.holding): palm on the crucifix, slid right, fully behind it
      final palm = h['palm'] as List,
          s = (h['hold_scale'] as num).toDouble(),
          cx = l.plan.crucifixCentre;
      _hand(
        c,
        parts['hand:holder_H2'],
        Offset(
          cx.x - (palm[0] as num) * s + (h['hold_dx'] as num),
          cx.y - (palm[1] as num) * s,
        ),
        s,
        q,
      );
      c.drawImage(l.front, Offset.zero, q);
    } else {
      final g = _glowAt(n);
      _pool(c, g.$1, g.$2);
      // pointer (compose_final.pointing): thumb tip just below the bead, fingers behind, thumb in front
      final tip = h['tip'] as List, s = (h['point_scale'] as num).toDouble();
      final t = Offset(hand.dx + 12 * s, hand.dy + (h['tip_gap'] as num) * s);
      final at = Offset(t.dx - (tip[0] as num) * s, t.dy - (tip[1] as num) * s);
      _hand(c, parts['hand:pointer_P2_fingers'], at, s, q);
      c.drawImage(l.front, Offset.zero, q);
      _shine(c, g.$1, g.$2);
      _hand(c, parts['hand:pointer_P2_thumb'], at, s, q);
    }
    c.restore();
  }

  /// Where the glow sits and how big: on the crucifix itself (the pointer waits beside it), else on the node.
  (Offset, double) _glowAt(Node n) => switch (n.kind) {
    'crucifix' => (
      Offset(l.plan.crucifixCentre.x, l.plan.crucifixCentre.y),
      120.0,
    ),
    'medal' => (Offset(n.at.x, n.at.y), n.half * 1.6 + 30),
    'chain' => (Offset(n.at.x, n.at.y), 45.0),
    _ => (Offset(n.at.x, n.at.y), n.half * 2.2 + 18),
  };

  void _hand(Canvas c, ui.Image img, Offset at, double s, Paint q) {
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
          ..colorFilter = const ColorFilter.mode(
            Color.fromRGBO(0, 0, 0, 0.38),
            BlendMode.srcIn,
          ),
      );
    }
    c.drawImageRect(img, src, dst, q);
  }

  /// Spotlight behind the rosary: dark = warm pool of light; light = the surround dims, the pool lightens.
  void _pool(Canvas c, Offset p, double r) {
    final big = r * 2.4;
    if (dark) {
      final a = (0.42 + 0.35 * flare).clamp(0.0, 1.0);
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
    } else {
      c.drawRect(
        const Rect.fromLTWH(0, 0, canvasW, canvasH),
        Paint()
          ..shader = ui.Gradient.radial(
            p,
            big * 2.5,
            [
              const Color(0x00000000),
              const Color(0x00000000),
              Color.fromRGBO(40, 25, 10, 0.16 + 0.08 * flare),
            ],
            const [0, 0.3, 1],
          ),
      );
      c.drawCircle(
        p,
        big,
        Paint()
          ..shader = ui.Gradient.radial(p, big, [
            Color.fromRGBO(
              255,
              236,
              190,
              (0.55 + 0.35 * flare).clamp(0.0, 1.0),
            ),
            const Color.fromRGBO(255, 236, 190, 0),
          ]),
      );
    }
  }

  /// The current object itself brightens (drawn over the strand), flaring at each new prayer.
  void _shine(Canvas c, Offset p, double r) {
    final a = ((dark ? 0.28 : 0.22) + 0.4 * flare).clamp(0.0, 1.0);
    c.drawCircle(
      p,
      r,
      Paint()
        ..blendMode = BlendMode.screen
        ..shader = ui.Gradient.radial(p, r, [
          Color.fromRGBO(255, 244, 214, a),
          const Color.fromRGBO(255, 244, 214, 0),
        ]),
    );
  }

  @override
  bool shouldRepaint(_Painter o) =>
      o.cam != cam ||
      o.hand != hand ||
      o.l != l ||
      o.node != node ||
      o.dark != dark ||
      o.flare != flare;
}
