// Launch screens (Jason 2026-12-17, style guide §9): a series of choices, each under a "Choose the …" heading set
// between two gold rules, separated by the gold marked divider with equal space above and below.
import 'package:flutter/material.dart';

import '../theme/materials.dart';
import '../theme/tokens.dart';
import 'surface/ornaments.dart';

/// A choice's heading between two gold rules, such as "—— Choose the Date ——".
class LaunchHeading extends StatelessWidget {
  const LaunchHeading(
    this.text, {
    super.key,
    this.singleLine = false,
    this.bottom = 12,
  });
  final String text;
  final bool singleLine;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens, m = context.material;
    Widget rule() => Expanded(
      child: Container(height: 1, color: m.edge.withValues(alpha: 0.8)),
    );
    final label = Text(
      text,
      maxLines: singleLine ? 1 : null,
      textAlign: TextAlign.center,
      style: TextStyle(fontFamily: t.textFont, fontSize: 21, color: t.ink),
    );
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Row(
        children: [
          rule(),
          ConstrainedBox(
            // wraps rather than push the rules off a narrow screen (no LayoutBuilder: the Mass page measures it)
            constraints: BoxConstraints(
              maxWidth:
                  MediaQuery.sizeOf(context).width - (singleLine ? 68 : 96),
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: singleLine ? 10 : 14),
              child: singleLine
                  ? FittedBox(fit: BoxFit.scaleDown, child: label)
                  : label,
            ),
          ),
          rule(),
        ],
      ),
    );
  }
}

/// The divider between two choices, with the launch screens' fixed spacing.
class LaunchDivider extends StatelessWidget {
  const LaunchDivider({super.key, this.space = defaultSpace});
  static const defaultSpace = 16.0;
  final double space;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: space),
    child: const MarkedDivider(),
  );
}
