import 'package:flutter/material.dart';

import '../../state/settings.dart';
import '../widgets/surface/background.dart';
import '../widgets/surface/raised.dart';
import 'materials.dart';
import 'tokens.dart';

/// The Material theme from the tokens and material, so stock widgets match our own.
ThemeData buildTheme(MissalTokens t, ThemeMaterial m) {
  final scheme = ColorScheme(
    brightness: t.brightness,
    primary: t.accent,
    onPrimary: t.paper,
    secondary: t.rubric,
    onSecondary: t.paper,
    error: t.rubric,
    onError: t.paper,
    surface: t.paper,
    onSurface: t.ink,
    surfaceContainerHighest: t.chrome,
    outline: t.line,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: t.uiFont,
    // Every page sits on the theme's material, drawn by the page transition (R22.3).
    scaffoldBackgroundColor: Colors.transparent,
    extensions: [t, m],
  );
  return base.copyWith(
    // The standard top bar on the theme's page, with a fine gold rule (Jason).
    appBarTheme: AppBarTheme(
      backgroundColor: m.pageHi,
      foregroundColor: t.ink,
      toolbarHeight: topBarHeight,
      shape: Border(bottom: topBarLine(m)),
      // Every screen's name, centered, in the Missal screen's style (Jason).
      centerTitle: true,
      titleTextStyle: screenTitleStyle(t),
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    dividerColor: t.line,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _ThemedPages(),
        TargetPlatform.linux: _ThemedPages(),
      },
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: m.activeHi,
        selectedForegroundColor: m.activeInk,
        backgroundColor: m.controlHi,
        foregroundColor: m.controlInk,
        side: BorderSide(color: m.edge, width: 1.5),
      ),
    ),
    materialTapTargetSize: MaterialTapTargetSize.padded,
    // Stock buttons, chips and switches in the theme's material on every screen (Jason).
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: m.controlInk,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        backgroundBuilder: (context, states, child) =>
            ControlFace(child: child ?? const SizedBox()),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: m.controlHi,
      selectedColor: m.activeHi,
      checkmarkColor: m.activeInk,
      side: BorderSide(color: m.edge),
      labelStyle: WidgetStateTextStyle.resolveWith(
        (s) => TextStyle(
          fontFamily: t.uiFont,
          color: s.contains(WidgetState.selected) ? m.activeInk : m.controlInk,
        ),
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? m.activeHi : t.muted,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? m.activeInk : m.edge,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? m.activeHi : m.controlHi,
      ),
      trackOutlineColor: WidgetStatePropertyAll(m.edge),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        foregroundColor: m.activeInk,
        backgroundColor: Colors.transparent,
        disabledBackgroundColor: Colors.transparent,
        disabledForegroundColor: m.activeInk,
        backgroundBuilder: (context, states, child) => Opacity(
          opacity: states.contains(WidgetState.disabled) ? 0.45 : 1,
          child: ControlFace(
            radius: t.radius,
            colors: [m.activeHi, m.activeLo],
            child: child ?? const SizedBox(),
          ),
        ),
        minimumSize: Size(t.minTouchTarget * 4, t.minTouchTarget + 8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(t.radius),
        ),
        textStyle: TextStyle(
          fontFamily: t.uiFont,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

/// [child] in the Season colors of [color] when Season is chosen and light; else [child].
Widget seasonal(BuildContext context, Settings s, String color, Widget child) {
  if (s.lightStyle != LightStyle.season ||
      Theme.of(context).brightness != Brightness.light) {
    return child;
  }
  return Theme(
    data: buildTheme(
      MissalTokens.season(color),
      ThemeMaterial.season(color, s.seasonMotif),
    ),
    child: child,
  );
}

/// The tokens and material of the chosen light or dark theme, for MaterialApp.
ThemeData themeFor(Settings s, {required bool dark}) {
  final day = s.seasonColor;
  if (dark) {
    return switch (s.darkStyle) {
      DarkStyle.nightChapel => buildTheme(
        MissalTokens.nightChapel,
        ThemeMaterial.nightChapel,
      ),
      DarkStyle.vespers => buildTheme(MissalTokens.dark, ThemeMaterial.vespers),
    };
  }
  return switch (s.lightStyle) {
    LightStyle.parchment => buildTheme(
      MissalTokens.parchment,
      ThemeMaterial.parchment(day),
    ),
    LightStyle.season => buildTheme(
      MissalTokens.season(day),
      ThemeMaterial.season(day, s.seasonMotif),
    ),
    LightStyle.linen => buildTheme(MissalTokens.light, ThemeMaterial.linen),
  };
}

// The platform's usual page transition, with the theme's background moving with the page.
class _ThemedPages extends PageTransitionsBuilder {
  const _ThemedPages();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => const ZoomPageTransitionsBuilder().buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    ThemedBackground(child: child),
  );
}
