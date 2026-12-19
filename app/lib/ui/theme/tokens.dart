// The one file for the app's look and feel (design §9, style guide §3–4).
// Every color, font, size and radius, for the light and the dark theme. Widgets read
// them with `context.tokens` and never hard-code a color or font.

import 'package:flutter/material.dart';

import 'materials.dart';

/// Liturgical colors, used for calendar tints and vestment dots.
@immutable
class LiturgicalColors {
  const LiturgicalColors({
    required this.green,
    required this.violet,
    required this.rose,
    required this.white,
    required this.red,
    required this.black,
    required this.tintGreen,
    required this.tintViolet,
    required this.tintRose,
    required this.tintWhite,
    required this.tintRed,
    required this.tintBlack,
  });

  /// Vestment dot colors.
  final Color green, violet, rose, white, red, black;

  /// Season tints for calendar day cells.
  final Color tintGreen, tintViolet, tintRose, tintWhite, tintRed, tintBlack;

  static LiturgicalColors lerp(
    LiturgicalColors a,
    LiturgicalColors b,
    double t,
  ) {
    Color l(Color x, Color y) => Color.lerp(x, y, t)!;
    return LiturgicalColors(
      green: l(a.green, b.green),
      violet: l(a.violet, b.violet),
      rose: l(a.rose, b.rose),
      white: l(a.white, b.white),
      red: l(a.red, b.red),
      black: l(a.black, b.black),
      tintGreen: l(a.tintGreen, b.tintGreen),
      tintViolet: l(a.tintViolet, b.tintViolet),
      tintRose: l(a.tintRose, b.tintRose),
      tintWhite: l(a.tintWhite, b.tintWhite),
      tintRed: l(a.tintRed, b.tintRed),
      tintBlack: l(a.tintBlack, b.tintBlack),
    );
  }
}

@immutable
class MissalTokens extends ThemeExtension<MissalTokens> {
  const MissalTokens({
    required this.brightness,
    required this.ink,
    required this.paper,
    required this.chrome,
    required this.page,
    required this.rubric,
    required this.silent,
    required this.accent,
    required this.highlight,
    required this.muted,
    required this.line,
    required this.people,
    required this.server,
    required this.deacon,
    required this.liturgical,
    this.textFont = 'EB Garamond',
    this.uiFont = 'Source Sans 3',
    this.textSize = 19,
    this.textSizeMin = 15,
    this.textSizeMax = 31,
    this.textSizeStep = 2,
    this.rubricScale = 0.7,
    this.radius = 12,
    this.gap = 8,
    this.minTouchTarget = 40,
  });

  final Brightness brightness;

  /// Prayer text.
  final Color ink;

  /// Text-area background.
  final Color paper;

  /// Title bar, rail and sheets.
  final Color chrome;

  /// Behind the diagram: a tint of the accent over [chrome], apart from card and page (Jason).
  Color get diagramBg =>
      Color.alphaBlend(accent.withValues(alpha: 0.12), chrome);

  bool get _dark => brightness == Brightness.dark;

  /// The current block's box: dark styles lift it 5% toward white (Jason, R3.18).
  Color get currentBox =>
      _dark ? Color.lerp(highlight, Colors.white, .05)! : highlight;

  /// The halo around the current block, all four sides: dark shadow, or white glow in dark styles (LOCKED, R3.18).
  BoxShadow get currentHalo => _dark
      ? const BoxShadow(color: Color(0xB3FFFFFF), blurRadius: 18)
      : const BoxShadow(
          color: Color(0x55000000),
          blurRadius: 28,
          spreadRadius: 2,
        );

  /// Background behind the word being read: faint on paper, a much stronger red on dark styles (Jason 2026-12-19).
  Color get spokenBox =>
      _dark ? rubric.withValues(alpha: 0.5) : rubric.withValues(alpha: 0.16);

  /// Background behind cards and sheets.
  final Color page;

  /// Rubrics, speaker letters, posture tags, bells, ✠.
  final Color rubric;

  /// Silent prayers.
  final Color silent;

  /// Current position: reading line, rail chip, missal icon.
  final Color accent;

  /// Background of the current line.
  final Color highlight;

  /// Secondary labels and diagram outlines.
  final Color muted;

  /// Mute Phone's warning (red family) and caution (gold) messages (R8.19).
  Color get warning => rubric;
  Color get caution => accent;

  /// Dividers and hairlines.
  final Color line;

  /// The people's responses (℟ lines) and their ALL label.
  final Color people;

  /// Server (S) figures in diagrams.
  final Color server;

  /// Deacon and subdeacon figures in diagrams.
  final Color deacon;

  final LiturgicalColors liturgical;

  /// Font family for prayer text (serif).
  final String textFont;

  /// Font family for interface, rubrics and labels (sans-serif).
  final String uiFont;

  /// Default prayer text size and the A−/A+ range (R3.10), in logical pixels.
  final double textSize, textSizeMin, textSizeMax, textSizeStep;

  /// Rubric size as a fraction of the prayer text size.
  final double rubricScale;

  /// Corner radius for cards, chips and the diagram box.
  final double radius;

  /// Base spacing unit.
  final double gap;

  /// Smallest touch target (R10.3).
  final double minTouchTarget;

  @override
  MissalTokens copyWith({
    Color? ink,
    Color? paper,
    Color? chrome,
    Color? page,
    Color? rubric,
    Color? silent,
    Color? accent,
    Color? highlight,
    Color? muted,
    Color? line,
    Color? people,
    Color? server,
    Color? deacon,
    LiturgicalColors? liturgical,
    String? textFont,
    String? uiFont,
    double? textSize,
    double? radius,
    double? gap,
  }) {
    return MissalTokens(
      brightness: brightness,
      ink: ink ?? this.ink,
      paper: paper ?? this.paper,
      chrome: chrome ?? this.chrome,
      page: page ?? this.page,
      rubric: rubric ?? this.rubric,
      silent: silent ?? this.silent,
      accent: accent ?? this.accent,
      highlight: highlight ?? this.highlight,
      muted: muted ?? this.muted,
      line: line ?? this.line,
      people: people ?? this.people,
      server: server ?? this.server,
      deacon: deacon ?? this.deacon,
      liturgical: liturgical ?? this.liturgical,
      textFont: textFont ?? this.textFont,
      uiFont: uiFont ?? this.uiFont,
      textSize: textSize ?? this.textSize,
      textSizeMin: textSizeMin,
      textSizeMax: textSizeMax,
      textSizeStep: textSizeStep,
      rubricScale: rubricScale,
      radius: radius ?? this.radius,
      gap: gap ?? this.gap,
      minTouchTarget: minTouchTarget,
    );
  }

  @override
  MissalTokens lerp(MissalTokens? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return MissalTokens(
      brightness: t < 0.5 ? brightness : other.brightness,
      ink: l(ink, other.ink),
      paper: l(paper, other.paper),
      chrome: l(chrome, other.chrome),
      page: l(page, other.page),
      rubric: l(rubric, other.rubric),
      silent: l(silent, other.silent),
      accent: l(accent, other.accent),
      highlight: l(highlight, other.highlight),
      muted: l(muted, other.muted),
      line: l(line, other.line),
      people: l(people, other.people),
      server: l(server, other.server),
      deacon: l(deacon, other.deacon),
      liturgical: LiturgicalColors.lerp(liturgical, other.liturgical, t),
      textFont: t < 0.5 ? textFont : other.textFont,
      uiFont: t < 0.5 ? uiFont : other.uiFont,
      textSize: textSize,
      textSizeMin: textSizeMin,
      textSizeMax: textSizeMax,
      textSizeStep: textSizeStep,
      rubricScale: rubricScale,
      radius: radius,
      gap: gap,
      minTouchTarget: minTouchTarget,
    );
  }

  // The themes. Light: Linen (default), Parchment, Season. Dark: Vespers (default), Night Chapel.

  /// Linen: the default light theme.
  static const light = MissalTokens(
    brightness: Brightness.light,
    ink: Color(0xFF482719),
    paper: Color(0xFFF3EEE4),
    chrome: Color(0xFFF9F5EC),
    page: Color(0xFFE8DFCF),
    rubric: Color(0xFFA3221B),
    silent: Color(0xFF6A6185),
    accent: Color(0xFF7A5C1E),
    highlight: Color(0xFFEFE6CF),
    muted: Color(0xFF77543A),
    line: Color(0xFFDDD7CD),
    people: Color(0xFF0F4A5C),
    server: Color(0xFF2F5A8A),
    deacon: Color(0xFF6A4A8C),
    liturgical: LiturgicalColors(
      green: Color(0xFF3F7D4E),
      violet: Color(0xFF6A4A8C),
      rose: Color(0xFFC66F8C),
      white: Color(0xFFC9A646),
      red: Color(0xFFB3322A),
      black: Color(0xFF2B2B2B),
      tintGreen: Color(0xFFE3EFE5),
      tintViolet: Color(0xFFECE4F4),
      tintRose: Color(0xFFF7E3EA),
      tintWhite: Color(0xFFF8F1DC),
      tintRed: Color(0xFFF6E0DD),
      tintBlack: Color(0xFFE4E2E0),
    ),
  );

  /// Vespers: the default dark theme.
  static const dark = MissalTokens(
    brightness: Brightness.dark,
    ink: Color(0xFFF2E3C8),
    paper: Color(0xFF0E2233),
    chrome: Color(0xFF081420),
    page: Color(0xFF040F1A),
    rubric: Color(0xFFEA7D74),
    silent: Color(0xFFA9A1C4),
    accent: Color(0xFFD7B25F),
    highlight: Color(0xFF1A3044),
    muted: Color(0xFFC4B49B),
    line: Color(0xFF2A3E52),
    people: Color(0xFF8FD3E3),
    server: Color(0xFF8DB6E3),
    deacon: Color(0xFFB39AD6),
    liturgical: LiturgicalColors(
      green: Color(0xFF3F7D4E),
      violet: Color(0xFF6A4A8C),
      rose: Color(0xFFC66F8C),
      white: Color(0xFFC9A646),
      red: Color(0xFFB3322A),
      black: Color(0xFF2B2B2B),
      tintGreen: Color(0xFF22312A),
      tintViolet: Color(0xFF2D2638),
      tintRose: Color(0xFF3A2730),
      tintWhite: Color(0xFF35301F),
      tintRed: Color(0xFF3A2422),
      tintBlack: Color(0xFF2A2A2A),
    ),
  );

  /// Parchment: warm paper, gold and deep red, the serif type throughout.
  static final parchment = light.copyWith(
    ink: const Color(0xFF49280F),
    paper: const Color(0xFFF6E6C4),
    chrome: const Color(0xFFF8EACB),
    page: const Color(0xFFF0DCB2),
    accent: const Color(0xFF6B4F14),
    highlight: const Color(0xFFE9D9AE),
    rubric: const Color(0xFF9B1C1C),
    silent: const Color(0xFF564D72),
    muted: const Color(0xFF76502B),
    line: const Color(0xFFD4C29C),
    uiFont: 'EB Garamond',
  );

  /// Night Chapel: near-black and gold, the serif type throughout.
  static final nightChapel = dark.copyWith(
    ink: const Color(0xFFF0DFC5),
    paper: const Color(0xFF161615),
    chrome: const Color(0xFF0B0B0B),
    page: const Color(0xFF000000),
    accent: const Color(0xFFE2B75A),
    muted: const Color(0xFFC4AD91),
    highlight: const Color(0xFF2B2413),
    line: const Color(0xFF2E2A22),
    uiFont: 'EB Garamond',
  );

  /// Season: Linen, with header, rail and current line in the day's liturgical [color].
  static MissalTokens season(String color) {
    final (chrome, highlight, line, accent) = switch (color) {
      'violet' => (0xFFECE4F4, 0xFFEDE6F5, 0xFFD6CCE4, 0xFF5E3F82),
      'red' => (0xFFF7E4E1, 0xFFF7E6E3, 0xFFE6C8C4, 0xFF8F271F),
      'rose' => (0xFFF7E3EA, 0xFFF8E8EE, 0xFFE8CBD6, 0xFF8E3A59),
      'white' || 'gold' => (0xFFF8F1DC, 0xFFEFE6CF, 0xFFE3D6B0, 0xFF7A5C1E),
      'black' => (0xFFEAE8E6, 0xFFE9E7E4, 0xFFCFCBC6, 0xFF3A3A3A),
      _ => (0xFFE3EFE5, 0xFFE6F0E8, 0xFFC9DDCD, 0xFF2F6A3E),
    };
    return light.copyWith(
      paper: Color.lerp(
        const Color(0xFFF4F3EB),
        liturgicalPair(color).$1,
        0.07,
      ),
      chrome: Color(chrome),
      highlight: Color(highlight),
      line: Color(line),
      accent: Color(accent),
    );
  }
}

extension MissalTokensContext on BuildContext {
  /// The current theme's tokens.
  MissalTokens get tokens => Theme.of(this).extension<MissalTokens>()!;
}

/// The splash screen's fixed colors (card A); they do not follow the theme.
abstract final class SplashColors {
  static const navyLight = Color(0xFF2C5283);
  static const navy = Color(0xFF1F3A5F);
  static const navyDeep = Color(0xFF0F1E33);
  static const beam = Color(0xFFF0D68A);
  static const glow = Color(0xFFFFF6D8);
  static const word = Color(0xFFF3E7C4);
}

/// The standard top bar's height, the same on every screen (Jason).
const topBarHeight = 60.0;

/// A screen's name in its top row: the text font at 26 (Jason).
TextStyle screenTitleStyle(MissalTokens t) =>
    TextStyle(fontFamily: t.textFont, fontSize: 26, color: t.ink);

/// Each speaker's color, the same in every style and season (Jason, 2026-12-06; priest, people 12-07).
abstract final class RoleColors {
  static const _light = {
    'P': Color(0xFF9E2A3A),
    'D': Color(0xFF7A5C1E),
    'Sd': Color(0xFFAA7300),
    'S': Color(0xFF1D0BA8),
    'L': Color(0xFF586E00),
    'Ch': Color(0xFF7B397B),
    'M': Color(0xFFA739A7),
    '℟': Color(0xFF155E75),
  };

  // Lifted a little so the darker beads still show on dark paper; white letters stay readable.
  static const _dark = {
    'P': Color(0xFF9E2A3A),
    'D': Color(0xFF8F6C24),
    'Sd': Color(0xFFAA7300),
    'S': Color(0xFF3A28D6),
    'L': Color(0xFF6A8400),
    'Ch': Color(0xFF8E428E),
    'M': Color(0xFFB544B5),
    '℟': Color(0xFF155E75),
  };

  /// [who]'s color (P, D, Sd, S, L, Ch, M, ℟); the priest's for anyone else.
  static Color of(String who, Brightness b) =>
      (b == Brightness.dark ? _dark : _light)[who] ??
      (b == Brightness.dark ? _dark : _light)['P']!;
}
