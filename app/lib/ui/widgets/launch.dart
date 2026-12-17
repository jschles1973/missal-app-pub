// Launch screens (Jason 2026-12-17, style guide §9): a series of choices, each under a "Choose the …" heading set
// between two gold rules, separated by the gold marked divider with equal space above and below.
import 'package:flutter/material.dart';

import '../theme/materials.dart';
import '../theme/tokens.dart';
import 'surface/ornaments.dart';

/// A choice's heading between two gold rules, such as "—— Choose the Date ——".
class LaunchHeading extends StatelessWidget {
  const LaunchHeading(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens, m = context.material;
    Widget rule() => Expanded(
      child: Container(height: 1, color: m.edge.withValues(alpha: 0.8)),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          rule(),
          ConstrainedBox(
            // wraps rather than push the rules off a narrow screen (no LayoutBuilder: the Mass page measures it)
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width - 96,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: t.textFont,
                  fontSize: 21,
                  color: t.ink,
                ),
              ),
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
  const LaunchDivider({super.key});
  static const space = 16.0;

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: space),
    child: MarkedDivider(),
  );
}
