// A thin rule between the Latin and the English of one text block (Latin Mass
// over-and-under and side-by-side layouts); it fades out at both ends.
import 'package:flutter/material.dart';

/// A tapered hairline, horizontal or vertical, in [color].
class Hairline extends StatelessWidget {
  const Hairline({
    super.key,
    required this.color,
    this.vertical = false,
    this.thickness = 0.8,
    this.gap = 6,
  });

  final Color color;
  final bool vertical;
  final double thickness;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final fade = LinearGradient(
      begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
      end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
      colors: [
        color.withValues(alpha: 0),
        color,
        color,
        color.withValues(alpha: 0),
      ],
      stops: const [0, 0.15, 0.85, 1],
    );
    final line = DecoratedBox(decoration: BoxDecoration(gradient: fade));
    return ExcludeSemantics(
      child: Padding(
        padding: vertical
            ? EdgeInsets.symmetric(horizontal: gap)
            : EdgeInsets.symmetric(vertical: gap),
        child: vertical
            ? SizedBox(width: thickness, child: line)
            : SizedBox(height: thickness, width: double.infinity, child: line),
      ),
    );
  }
}
