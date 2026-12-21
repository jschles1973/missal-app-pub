// Fades the rosary, not the background, under the prayer box so the words stand out. R23.15.
import 'package:flutter/widgets.dart';

/// Erases part of the rosary drawn below it, in the prayer box's soft-edged shape (Jason 2026-12-20).
class PrayerVeil extends CustomPainter {
  PrayerVeil(this.box, {this.strength = 0.6});
  final Rect box;
  final double strength;
  static const fade = 28.0; // the prayer box's own feathered edge
  @override
  void paint(Canvas c, Size s) {
    if (box.isEmpty) return;
    c.drawRect(
      Rect.fromLTRB(
        -80,
        box.top - fade / 2,
        box.right + fade / 2,
        box.bottom + fade / 2,
      ),
      Paint()
        ..blendMode = BlendMode.dstOut
        ..color = Color.fromRGBO(0, 0, 0, strength)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, fade / 2),
    );
  }

  @override
  bool shouldRepaint(PrayerVeil o) => o.box != box || o.strength != strength;
}
