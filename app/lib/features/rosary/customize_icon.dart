// Icon-only Customize Rosary button and shared selection highlight color (Jason 2026-12-21/24, Build 34/35). R23.22.
import 'package:flutter/material.dart';

/// Bright yellow border/glow color for active Mystery cards and selected Customize part tiles (Jason 2026-12-24).
const rosarySelectionColor = Color(0xFFF6D53B);

class RosaryCustomizeButton extends StatelessWidget {
  const RosaryCustomizeButton({
    super.key,
    required this.onPressed,
    this.color,
    this.size = 24,
  });
  final VoidCallback onPressed;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ink = color ?? IconTheme.of(context).color ?? Colors.white;
    return IconButton(
      key: const Key('customize-rosary'),
      tooltip: 'Customize rosary',
      onPressed: onPressed,
      icon: Icon(Icons.edit_square, size: size, color: ink),
    );
  }
}
