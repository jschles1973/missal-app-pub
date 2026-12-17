// The big raised button with the theme's marks (as Begin Mass): Begin Rosary, Begin Again?, Exit. R23.
import 'package:flutter/material.dart';

import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/ornaments.dart';
import '../../ui/widgets/surface/raised.dart';

/// The big raised button with the theme's mark on each side, as Begin Mass (R22.7).
class ActionButton extends StatelessWidget {
  const ActionButton({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens, m = context.material;
    return RaisedSurface(
      role: SurfaceRole.action,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ThemeMarkIcon(mark: m.mark, color: m.markColor),
          const SizedBox(width: 16),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: t.textFont,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: m.actionInk,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          ThemeMarkIcon(mark: m.mark, color: m.markColor, mirror: true),
        ],
      ),
    );
  }
}
