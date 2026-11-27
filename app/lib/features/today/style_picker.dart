// Small round buttons on the Missal start screen, one per style, to change it before Mass
// (R22, Jason 2026-11-27).

import 'package:flutter/material.dart';

import '../../state/settings.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/style_swatch.dart';

/// One style: its name, whether it is dark, and its material for the swatch.
typedef _Style = (
  String name,
  bool dark,
  ThemeMaterial m,
  Enum value,
  MissalTokens t,
);

/// Linen, Parchment, Season, Vespers and Night Chapel; a tap switches at once.
class StylePicker extends StatelessWidget {
  const StylePicker({super.key, required this.settings});

  final Settings settings;

  List<_Style> _styles() {
    final day = settings.seasonColor;
    return [
      (
        'Linen',
        false,
        ThemeMaterial.linen,
        LightStyle.linen,
        MissalTokens.light,
      ),
      (
        'Parchment',
        false,
        ThemeMaterial.parchment(day),
        LightStyle.parchment,
        MissalTokens.parchment,
      ),
      (
        'Season',
        false,
        ThemeMaterial.season(day, settings.seasonMotif),
        LightStyle.season,
        MissalTokens.season(day),
      ),
      (
        'Vespers',
        true,
        ThemeMaterial.vespers,
        DarkStyle.vespers,
        MissalTokens.dark,
      ),
      (
        'Night Chapel',
        true,
        ThemeMaterial.nightChapel,
        DarkStyle.nightChapel,
        MissalTokens.nightChapel,
      ),
    ];
  }

  void _pick(_Style s) => settings.update((x) {
    x.theme = s.$2 ? ThemeChoice.dark : ThemeChoice.light;
    if (s.$4 case final LightStyle l) x.lightStyle = l;
    if (s.$4 case final DarkStyle d) x.darkStyle = d;
  });

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final now = dark ? settings.darkStyle : settings.lightStyle;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final s in _styles()) _swatch(s, s.$2 == dark && s.$4 == now),
      ],
    );
  }

  // The style's swatch in a 48-pixel tap area (TalkBack).
  Widget _swatch(_Style s, bool on) => Tooltip(
    message: '${s.$1} style',
    child: Semantics(
      button: true,
      selected: on,
      label: '${s.$1} style',
      excludeSemantics: true,
      child: InkResponse(
        key: Key('style-${s.$1}'),
        radius: 22,
        onTap: () => _pick(s),
        child: SizedBox.square(
          dimension: 44,
          child: Center(
            child: StyleSwatch(name: s.$1, t: s.$5, m: s.$3, selected: on),
          ),
        ),
      ),
    ),
  );
}
