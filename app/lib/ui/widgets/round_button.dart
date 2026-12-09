// The floating round button of the Mass screen and the prayers' deck (R3.20, R7.7): the standard
// control face as a circle around an icon button.

import 'package:flutter/material.dart';

import '../theme/materials.dart';
import 'surface/raised.dart';

/// A round button, 8 px from the one on its left; [onTap] null greys it out.
class RoundButton extends StatelessWidget {
  const RoundButton({
    super.key,
    required this.tip,
    required this.icon,
    required this.onTap,
    this.buttonKey,
    this.gap = 8,
  });

  /// The icon button's own key, for tests that read its state.
  final Key? buttonKey;

  final String tip;
  final IconData icon;
  final VoidCallback? onTap;
  final double gap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(left: gap),
    child: ControlFace(
      radius: 999,
      child: Material(
        type: MaterialType.transparency,
        child: IconButton(
          key: buttonKey,
          tooltip: tip,
          icon: Icon(icon, color: context.material.controlInk),
          onPressed: onTap,
        ),
      ),
    ),
  );
}
