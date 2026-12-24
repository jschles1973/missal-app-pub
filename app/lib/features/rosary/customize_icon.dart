// Icon-only Customize Rosary button (Jason 2026-12-21, Build 34): standard pencil-on-box edit icon; placed in Rosary
// Settings, the large Choose Rosary popup window, and the full-screen rosary viewer. R23.20, R23.22.
import 'package:flutter/material.dart';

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
