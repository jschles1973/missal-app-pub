// The text-size icon buttons (A− and A+ as icons), shared by the Mass top bar and Settings (Jason).

import 'package:flutter/material.dart';

/// An icon button TalkBack names by [tooltip] ("Decrease font size") (Jason).
class TextSizeButton extends StatelessWidget {
  const TextSizeButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    label: tooltip,
    onTap: onTap,
    excludeSemantics: true,
    child: IconButton(tooltip: tooltip, icon: Icon(icon), onPressed: onTap),
  );
}
