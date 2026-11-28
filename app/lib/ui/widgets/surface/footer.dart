// The theme's picture along the foot of the Missal start and Calendar screens, there at once
// (no fade, Jason) and half see-through, behind the content and hidden from TalkBack (R22.8, task 10.9).

import 'package:flutter/material.dart';

import '../../theme/materials.dart';

/// The theme's foot picture, or nothing when the theme has none; place it in a Stack.
class FooterWatermark extends StatelessWidget {
  const FooterWatermark({super.key});

  @override
  Widget build(BuildContext context) {
    final piece = context.material.footer;
    if (piece == null) return const SizedBox.shrink();
    return Positioned(
      left: 0,
      right: 0,
      bottom: 6 + piece.lift,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Opacity(
            opacity: piece.opacity,
            child: Align(
              alignment: piece.alignment,
              child: FractionallySizedBox(
                alignment: piece.alignment,
                widthFactor: piece.widthFactor,
                // It stays in the bottom quarter of the screen (Jason, 2026-11-28).
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * .25,
                  ),
                  child: Image.asset(
                    piece.asset,
                    key: const Key('theme-footer'),
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                    gaplessPlayback: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
