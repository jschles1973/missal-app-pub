// The theme's background behind every screen: page gradient, repeating texture,
// watermark and screen corners, all behind the content and hidden from TalkBack
// (R22.3, R22.8, R22.9, R22.11, design §9.1, task 10.4).

import 'package:flutter/material.dart';

import '../../theme/materials.dart';
import '../../theme/tokens.dart';
import 'ornaments.dart';

/// [child] on the theme's material; [ornaments] false leaves out corners and most watermarks.
class ThemedBackground extends StatelessWidget {
  const ThemedBackground({
    super.key,
    required this.child,
    this.ornaments = true,
  });

  final Widget child;

  /// Off on the Mass screen, so the long text stays clean (R22.11).
  final bool ornaments;

  @override
  Widget build(BuildContext context) {
    final m = context.material;
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: DecoratedBox(
                key: const Key('theme-page'),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [m.pageHi, m.pageLo],
                  ),
                  image: DecorationImage(
                    image: AssetImage(m.texture),
                    repeat: ImageRepeat.repeat,
                    alignment: Alignment.topLeft,
                  ),
                ),
              ),
            ),
          ),
        ),
        if ((ornaments || m.watermarkDuringMass) && m.watermark.isNotEmpty)
          Positioned.fill(
            key: const Key('theme-watermark'),
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Stack(
                  fit: StackFit.expand,
                  children: [for (final w in m.watermark) _piece(context, w)],
                ),
              ),
            ),
          ),
        // A full-screen watermark: the standard top bar covers it in the plain page (Jason).
        if (_fullScreen(m))
          Positioned(
            key: const Key('theme-top-bar'),
            left: 0,
            right: 0,
            top: 0,
            height: MediaQuery.paddingOf(context).top + topBarHeight,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: m.pageHi,
                  image: DecorationImage(
                    image: AssetImage(m.texture),
                    repeat: ImageRepeat.repeat,
                    alignment: Alignment.topLeft,
                  ),
                  border: Border(bottom: topBarLine(m)),
                ),
              ),
            ),
          ),
        if (ornaments)
          const Positioned.fill(
            key: Key('theme-corners'),
            child: CornerOrnaments(),
          ),
        child,
      ],
    );
  }

  bool _fullScreen(ThemeMaterial m) =>
      (ornaments || m.watermarkDuringMass) &&
      m.watermark.any((w) => w.widthFactor == null);

  Widget _piece(BuildContext context, WatermarkPiece w) {
    final image = Image.asset(
      w.asset,
      fit: w.widthFactor == null ? BoxFit.fill : BoxFit.contain,
      excludeFromSemantics: true,
    );
    return Opacity(
      opacity: w.opacity,
      child: w.widthFactor == null
          ? image
          : Align(
              alignment: w.alignment,
              child: FractionallySizedBox(
                widthFactor: w.widthFactor,
                child: image,
              ),
            ),
    );
  }
}
