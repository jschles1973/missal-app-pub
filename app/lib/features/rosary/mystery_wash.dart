// The mystery's painting as a soft watercolor wash (Jason 2026-12-17): behind the title card, or full screen
// between the card and the play controls, faded to clear at its edges and tinted toward the theme's page. R23.
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

/// The painting blurred and toned, [tint] over it, clipped so the blur never spills past (no grey border, Jason).
class MysteryWash extends StatelessWidget {
  const MysteryWash({
    super.key,
    required this.asset,
    required this.tint,
    this.tintAlpha = 0.3,
    this.align = Alignment.center,
  });
  final String asset;
  final Color tint;
  final double tintAlpha;
  final Alignment align;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: Stack(
      fit: StackFit.expand,
      children: [
        ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 1.2, sigmaY: 1.2),
          child: ColorFiltered(
            colorFilter: const ColorFilter.matrix([
              0.62, 0.30, 0.08, 0, 12, //
              0.20, 0.72, 0.08, 0, 12,
              0.20, 0.30, 0.50, 0, 12,
              0, 0, 0, 1, 0,
            ]),
            child: Image.asset(asset, fit: BoxFit.cover, alignment: align),
          ),
        ),
        ColoredBox(color: tint.withValues(alpha: tintAlpha)),
      ],
    ),
  );
}

/// Full screen: fills its box top to bottom (sides cropped), fading to clear on all four edges into the page.
class PageWash extends StatelessWidget {
  const PageWash({super.key, required this.asset, required this.page});
  final String asset;
  final Color page;

  @override
  Widget build(BuildContext context) {
    Shader fade(Rect r, Alignment from, Alignment to, List<double> stops) =>
        LinearGradient(
          begin: from,
          end: to,
          colors: const [
            Colors.transparent,
            Colors.white,
            Colors.white,
            Colors.transparent,
          ],
          stops: stops,
        ).createShader(r);
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (r) => fade(
        r,
        Alignment.centerLeft,
        Alignment.centerRight,
        const [0, 0.18, 0.82, 1],
      ),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => fade(
          r,
          Alignment.topCenter,
          Alignment.bottomCenter,
          const [0, 0.1, 0.85, 1],
        ),
        child: Opacity(
          opacity: 0.6,
          child: MysteryWash(
            asset: asset,
            tint: page,
            align: const Alignment(
              -0.25,
              -1,
            ), // the figure, not the cropped-off sides
          ),
        ),
      ),
    );
  }
}
