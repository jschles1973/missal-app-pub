// The standard top bar for screens drawn without an AppBar: 60 tall, back arrow, the screen's
// name, buttons on the right, and the one fixed line under it (Jason, R22).

import 'package:flutter/material.dart';

import '../theme/materials.dart';
import '../theme/tokens.dart';
import 'home_button.dart';

/// [title] (a ScreenTitle) over a row of an optional back arrow and [actions].
class TopBar extends StatelessWidget {
  const TopBar({
    super.key,
    required this.title,
    required this.actions,
    this.back = true,
  });

  final Widget title;
  final List<Widget> actions;
  final bool back;

  @override
  Widget build(BuildContext context) => Container(
    height: topBarHeight,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      border: Border(bottom: topBarLine(context.material)),
    ),
    child: Stack(
      alignment: Alignment.center,
      children: [
        title,
        Row(
          children: [if (back) const NavLeading(), const Spacer(), ...actions],
        ),
      ],
    ),
  );
}
