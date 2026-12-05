// The people's ALL label: in the Mass text and over the diagram's posture figure (R3.6, R5.2).

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// White capitals on the people's color, so the text and the diagram name the people alike (Jason, 2026-12-05).
class AllLabel extends StatelessWidget {
  const AllLabel({super.key, required this.fontSize, this.semanticsLabel});

  final double fontSize;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: fontSize * 0.57, vertical: 1),
      decoration: BoxDecoration(
        color: t.people,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'ALL',
        semanticsLabel: semanticsLabel,
        style: TextStyle(
          fontFamily: t.uiFont,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: t.paper,
        ),
      ),
    );
  }
}
