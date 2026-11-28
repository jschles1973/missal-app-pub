// A screen's name in its top row: halfway between beside the back arrow and the middle
// (Jason, 2026-11-27).

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Where a left-aligned title would start: after the back arrow and its gap.
const double _leftStart = 64;

/// [text] in the screen-title style, placed by a parent that centers it, then moved halfway left.
class ScreenTitle extends StatelessWidget {
  const ScreenTitle(this.text, {super.key, this.centered = false});

  final String text;

  /// True keeps it in the middle (the Missal screen, with only back and gear; Jason 2026-11-28).
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final style = screenTitleStyle(context.tokens);
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = MediaQuery.sizeOf(context).width;
    final gap = width / 2 - _leftStart - painter.width / 2;
    painter.dispose();
    return Transform.translate(
      offset: Offset(!centered && gap > 0 ? -gap / 2 : 0, 0),
      child: Text(
        text,
        style: style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
