// The big raised button with the theme's marks (as Begin Mass): Begin Rosary, Begin Again?, Exit. R23.
import 'package:flutter/material.dart';

import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/ornaments.dart';
import '../../ui/widgets/surface/raised.dart';

/// The big raised button with the theme's mark on each side, as Begin Mass (R22.7).
class ActionButton extends StatelessWidget {
  const ActionButton({
    super.key,
    required this.label,
    required this.onTap,
    this.twoLines = false,
  });
  final String label;
  final VoidCallback onTap;
  final bool twoLines; // half width: the words wrap inside the usual height (Jason 2026-12-20)

  static Widget _fit(Widget w) => FittedBox(fit: BoxFit.scaleDown, child: w);

  /// Two lines shrunk into the height of one invisible line, so the button keeps its height.
  Widget _wrapped(TextStyle style) => Stack(
    alignment: Alignment.center,
    children: [
      SizedBox(
        width: double.infinity,
        child: Opacity(opacity: 0, child: Text('Ag', style: style)),
      ),
      Positioned.fill(
        child: _fit(
          Text(
            _wrap(label),
            textAlign: TextAlign.center,
            style: style.copyWith(height: 1.05),
          ),
        ),
      ),
    ],
  );

  /// Breaks a long label at the space nearest its middle.
  static String _wrap(String s) {
    final mid = s.length ~/ 2;
    var best = -1;
    for (var i = 0; i < s.length; i++) {
      if (s[i] == ' ' && (best < 0 || (i - mid).abs() < (best - mid).abs())) {
        best = i;
      }
    }
    return best < 0 ? s : '${s.substring(0, best)}\n${s.substring(best + 1)}';
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens, m = context.material;
    final style = TextStyle(
      fontFamily: t.textFont,
      fontSize: 22,
      fontWeight: FontWeight.w700,
      color: m.actionInk,
    );
    return RaisedSurface(
      role: SurfaceRole.action,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ThemeMarkIcon(mark: m.mark, color: m.markColor),
          SizedBox(width: twoLines ? 6 : 16),
          Flexible(
            child: twoLines ? _wrapped(style) : _fit(Text(label, style: style)),
          ),
          SizedBox(width: twoLines ? 6 : 16),
          ThemeMarkIcon(mark: m.mark, color: m.markColor, mirror: true),
        ],
      ),
    );
  }
}
