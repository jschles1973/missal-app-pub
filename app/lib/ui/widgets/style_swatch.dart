// One style's round swatch: its page color and pattern, its first letter in its own font, and
// its usual border (Jason, R22). Used on the Missal start screen and in Settings.

import 'package:flutter/material.dart';

import '../theme/materials.dart';
import '../theme/tokens.dart';

/// [name]'s first letter on [m]'s page in [t]'s text font; [selected] grows it and thickens the rim.
class StyleSwatch extends StatelessWidget {
  const StyleSwatch({
    super.key,
    required this.name,
    required this.t,
    required this.m,
    this.selected = false,
    this.size = 30,
  });

  final String name;
  final MissalTokens t;
  final ThemeMaterial m;
  final bool selected;
  final double size;

  @override
  Widget build(BuildContext context) {
    final d = selected ? size + 4 : size;
    return Container(
      width: d,
      height: d,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: m.edge, width: selected ? 3 : 1.6),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [m.pageHi, m.pageLo],
        ),
        image: DecorationImage(
          image: AssetImage(m.texture),
          repeat: ImageRepeat.repeat,
        ),
        boxShadow: [
          BoxShadow(color: m.shadow, blurRadius: 3, offset: const Offset(0, 1)),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        name.substring(0, 1),
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontFamily: t.textFont,
          fontSize: d * 0.55,
          height: 1,
          fontWeight: FontWeight.w700,
          color: t.ink,
        ),
      ),
    );
  }
}
