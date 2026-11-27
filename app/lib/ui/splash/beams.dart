// The splash's light: a soft glow on the host and 24 slowly turning beams.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

class BeamsPainter extends CustomPainter {
  BeamsPainter({
    required this.center,
    required this.unit,
    required this.angle,
    required this.beams,
  });

  /// The host's center; beams and glow start here.
  final Offset center;

  /// One point of the 540-wide design.
  final double unit;

  /// Beam rotation in radians.
  final double angle;

  /// Beam opacity, 0 to 1.
  final double beams;

  @override
  void paint(Canvas canvas, Size size) {
    final reach = 560 * unit;
    if (beams > 0) {
      for (var i = 0; i < 24; i++) {
        final a = angle + i * math.pi / 12;
        final half = (i.isOdd ? 12 : 24) * unit;
        final alpha = (i.isOdd ? .07 : .12) * beams;
        final tip = center + Offset(math.sin(a), -math.cos(a)) * reach;
        final side = Offset(math.cos(a), math.sin(a)) * half;
        final path = Path()
          ..moveTo(center.dx, center.dy)
          ..lineTo(tip.dx - side.dx, tip.dy - side.dy)
          ..lineTo(tip.dx + side.dx, tip.dy + side.dy)
          ..close();
        final c = SplashColors.beam.withValues(alpha: alpha);
        final paint = Paint()
          ..shader = RadialGradient(
            colors: [c, c, c.withValues(alpha: 0)],
            stops: const [0, .15, 1],
          ).createShader(Rect.fromCircle(center: center, radius: reach));
        canvas.drawPath(path, paint);
      }
    }
    final r = 76 * unit;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            SplashColors.glow.withValues(alpha: .7),
            SplashColors.glow.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );
  }

  @override
  bool shouldRepaint(BeamsPainter old) =>
      old.angle != angle || old.beams != beams || old.center != center;
}
