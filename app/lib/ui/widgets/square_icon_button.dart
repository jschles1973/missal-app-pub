// A small square button in the theme's control material holding one icon (Missal day strip,
// silence schedule; Jason 2026-11-28).

import 'package:flutter/material.dart';

import '../theme/materials.dart';
import 'surface/raised.dart';

/// A [size]-square face with a 48-px tap area; [tooltip] is read by TalkBack.
class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.size = 36,
    this.align = Alignment.center,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final double size;

  /// Where the face sits in its 48-px tap area; two buttons lean together to sit close (R10.1).
  final Alignment align;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      label: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Align(
            alignment: align,
            child: SizedBox.square(
              dimension: size,
              child: ControlFace(
                radius: 8,
                child: Icon(
                  icon,
                  size: size * 0.55,
                  color: context.material.controlInk,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
