// Each theme's material: page, texture, gold edges, raised and pressed shading, mark,
// corners and watermark (R22, design §9.1, task 10.2). Values from Jason's approved
// mock-ups and stylesheet, 2026-11-27; colors stay in the theme folder (covenant rule 3).

import 'package:flutter/material.dart';

import '../../domain/season_motif.dart';

/// The small mark on Begin Mass and the dividers (R22.7).
enum ThemeMark { star, diamonds, sprig }

/// The corner ornaments of a theme (R22.4).
enum ThemeCorners {
  none,
  linenBrackets,
  parchmentCurls,
  seasonBranches,
  vespersStitch,
}

/// One watermark picture; [alignment] pins it, a null [widthFactor] stretches it (R22.8).
@immutable
class WatermarkPiece {
  const WatermarkPiece(
    this.asset,
    this.alignment, [
    this.widthFactor,
    this.opacity = 1,
    this.lift = 0,
  ]);
  final String asset;
  final Alignment alignment;
  final double? widthFactor;
  final double opacity;

  /// A foot picture's distance above the screen's bottom edge.
  final double lift;
}

/// The day's liturgical color as (main surface, deep shadow), from Jason's palette (R22.6).
(Color, Color) liturgicalPair(String color) => switch (color) {
  'red' => (const Color(0xFF70242B), const Color(0xFF350B12)),
  'violet' => (const Color(0xFF50335E), const Color(0xFF27172F)),
  'white' || 'gold' => (const Color(0xFF65503A), const Color(0xFF30241B)),
  'rose' => (const Color(0xFF74434E), const Color(0xFF3F222C)),
  'black' => (const Color(0xFF292727), const Color(0xFF101010)),
  _ => (const Color(0xFF24513E), const Color(0xFF10251D)),
};

/// Antique gold, the borders and embroidery of every liturgical color (R22.6).
const antiqueGold = Color(0xFFC79A50);

@immutable
class ThemeMaterial extends ThemeExtension<ThemeMaterial> {
  const ThemeMaterial({
    required this.pageHi,
    required this.pageLo,
    required this.texture,
    required this.edge,
    required this.rimLight,
    required this.rimDark,
    required this.shadow,
    required this.cardHi,
    required this.cardLo,
    required this.cardInk,
    required this.cardMuted,
    required this.chipBg,
    required this.chipInk,
    required this.controlHi,
    required this.controlLo,
    required this.controlInk,
    required this.actionHi,
    required this.actionLo,
    required this.actionInk,
    required this.activeHi,
    required this.activeLo,
    required this.activeInk,
    required this.mark,
    required this.markColor,
    required this.ruleMarkColor,
    this.corners = ThemeCorners.none,
    this.motif = SeasonMotif.olive,
    this.watermark = const [],
    this.ribbon,
    this.stitched = false,
    this.footer,
    this.watermarkDuringMass = false,
  });

  /// The page's gradient, top to bottom.
  final Color pageHi, pageLo;

  /// A repeating picture laid over every surface.
  final String texture;

  /// Gold double border; rim light and dark shade its inner edges.
  final Color edge, rimLight, rimDark, shadow;

  /// The feast card and the text and chips on it.
  final Color cardHi, cardLo, cardInk, cardMuted, chipBg, chipInk;

  /// Switch segments; the Begin Mass button; a selected segment.
  final Color controlHi, controlLo, controlInk;
  final Color actionHi, actionLo, actionInk;
  final Color activeHi, activeLo, activeInk;

  final ThemeMark mark;

  /// The mark's color on Begin Mass, and on the dividers.
  final Color markColor, ruleMarkColor;

  final ThemeCorners corners;

  /// Season only: which branch to draw.
  final SeasonMotif motif;
  final List<WatermarkPiece> watermark;

  /// Parchment: the day's color down the feast card's left edge.
  final Color? ribbon;

  /// Linen: a dashed stitch inside the Begin Mass button.
  final bool stitched;

  /// A picture along the foot of the Missal start and Calendar screens (Jason).
  final WatermarkPiece? footer;

  /// Parchment: its paper stays behind the Mass text too (Jason).
  final bool watermarkDuringMass;

  static const _tex = 'assets/themes/textures';
  static const _wm = 'assets/themes/watermarks';

  /// Linen: woven cloth, brown ink, garnet selections.
  static const linen = ThemeMaterial(
    pageHi: Color(0xFFF3EEE4),
    pageLo: Color(0xFFE8DFCF),
    texture: '$_tex/linen.png',
    edge: Color(0xFFAC8544),
    rimLight: Color(0xFFF9E6B5),
    rimDark: Color(0xFF80602C),
    shadow: Color(0x44644825),
    cardHi: Color(0xFFF9F3E5),
    cardLo: Color(0xFFE9DECA),
    cardInk: Color(0xFF482719),
    cardMuted: Color(0xFF77543A),
    chipBg: Color(0xFFF9F3E5),
    chipInk: Color(0xFF482719),
    controlHi: Color(0xFFF9F3E5),
    controlLo: Color(0xFFE5D7BD),
    controlInk: Color(0xFF482719),
    actionHi: Color(0xFFFFF8E7),
    actionLo: Color(0xFFE8D8B9),
    actionInk: Color(0xFF482719),
    activeHi: Color(0xFF7B2638),
    activeLo: Color(0xFF4D1925),
    activeInk: Color(0xFFFFF0DB),
    mark: ThemeMark.diamonds,
    markColor: Color(0xFF8A6A34),
    ruleMarkColor: Color(0xFFAC8544),
    corners: ThemeCorners.linenBrackets,
    stitched: true,
    // Wider than the screen, so the IHS emblem sits large in the middle (Jason).
    footer: WatermarkPiece(
      '$_wm/linen-cloth.webp',
      Alignment(0.64, 1),
      1.6,
      .75,
    ),
  );

  /// Parchment: crisp paper, the old sheet behind, red stars and ribbon.
  static ThemeMaterial parchment(String day) => ThemeMaterial(
    pageHi: const Color(0xFFF8EACB),
    pageLo: const Color(0xFFF0DCB2),
    texture: '$_tex/paper.png',
    edge: const Color(0xFFA47A31),
    rimLight: const Color(0xFFFFF0C6),
    rimDark: const Color(0xFF78501F),
    shadow: const Color(0x44744719),
    cardHi: const Color(0xFFFAECCC),
    cardLo: const Color(0xFFF0D9AA),
    cardInk: const Color(0xFF49280F),
    cardMuted: const Color(0xFF76502B),
    chipBg: const Color(0xFFF7E8C7),
    chipInk: const Color(0xFF49280F),
    controlHi: const Color(0xFFFAEED2),
    controlLo: const Color(0xFFEFDAB0),
    controlInk: const Color(0xFF49280F),
    actionHi: const Color(0xFFFBECC6),
    actionLo: const Color(0xFFE8C98F),
    actionInk: const Color(0xFF49280F),
    activeHi: const Color(0xFF8B3027),
    activeLo: const Color(0xFF541C18),
    activeInk: const Color(0xFFFFF0DB),
    mark: ThemeMark.star,
    markColor: const Color(0xFFA3271F),
    ruleMarkColor: const Color(0xFFA3271F),
    corners: ThemeCorners.parchmentCurls,
    // The whole screen, 60% see-through (Jason).
    watermark: const [
      WatermarkPiece('$_wm/parchment-paper.webp', .center, null, .4),
    ],
    watermarkDuringMass: true,
    // Jason's open Missal on its stand, in pencil and watercolor (2026-11-28).
    footer: const WatermarkPiece(
      '$_wm/parchment-bible.webp',
      .bottomCenter,
      0.92,
      1,
    ),
    ribbon: liturgicalPair(day).$1,
  );

  /// Season: soft paper tinted with the day's color, the season's branch.
  static ThemeMaterial season(String day, SeasonMotif motif) {
    final (main, deep) = liturgicalPair(day);
    final ink = Color.lerp(main, Colors.black, 0.35)!;
    return ThemeMaterial(
      pageHi: Color.lerp(const Color(0xFFF4F3EB), main, 0.07)!,
      pageLo: Color.lerp(const Color(0xFFE9EADF), main, 0.15)!,
      texture: '$_tex/paper.png',
      edge: const Color(0xFF9A8948),
      rimLight: const Color(0xFFF3E5AC),
      rimDark: const Color(0xFF716634),
      shadow: const Color(0x44344C36),
      cardHi: main,
      cardLo: deep,
      cardInk: const Color(0xFFF2E3C8),
      cardMuted: const Color(0xFFDFC49A),
      chipBg: const Color(0xFF11141A),
      chipInk: const Color(0xFFF2E3C8),
      controlHi: const Color(0xFFF4F1E4),
      controlLo: const Color(0xFFE3E0CB),
      controlInk: ink,
      actionHi: const Color(0xFFFAF5E3),
      actionLo: const Color(0xFFDED8B7),
      actionInk: ink,
      activeHi: main,
      activeLo: deep,
      activeInk: const Color(0xFFF6EFDF),
      mark: ThemeMark.sprig,
      markColor: const Color(0xFF5F8A55),
      ruleMarkColor: const Color(0xFF9A8948),
      corners: ThemeCorners.seasonBranches,
      motif: motif,
      footer: WatermarkPiece(
        'assets/themes/season-watermarks/${motif.name}.webp',
        .bottomCenter,
        0.7,
        .55,
        30,
      ),
    );
  }

  /// Vespers: embroidered navy cloth; its palette is fixed navy and red (Jason).
  static const vespers = ThemeMaterial(
    pageHi: Color(0xFF1D3547),
    pageLo: Color(0xFF081420),
    texture: '$_tex/weave.png',
    edge: antiqueGold,
    rimLight: Color(0xFFEFD096),
    rimDark: Color(0xFF715022),
    shadow: Color(0x88000000),
    cardHi: Color(0xFF70242B),
    cardLo: Color(0xFF350B12),
    cardInk: Color(0xFFF2E3C8),
    cardMuted: Color(0xFFDFC49A),
    chipBg: Color(0xFF11141A),
    chipInk: Color(0xFFF2E3C8),
    controlHi: Color(0xFF203B50),
    controlLo: Color(0xFF0B1A28),
    controlInk: Color(0xFFF2E3C8),
    actionHi: Color(0xFFF1DDBA),
    actionLo: Color(0xFFC4A16E),
    actionInk: Color(0xFF301B10),
    activeHi: Color(0xFF70242B),
    activeLo: Color(0xFF350B12),
    activeInk: Color(0xFFFFF0D5),
    mark: ThemeMark.star,
    markColor: Color(0xFF301B10),
    ruleMarkColor: antiqueGold,
    corners: ThemeCorners.vespersStitch,
    // Gold running stitch around Begin Mass, as on Linen (Jason, 2026-11-28).
    stitched: true,
    footer: WatermarkPiece(
      '$_wm/vespers-chalice.webp',
      .bottomCenter,
      0.96,
      .5,
    ),
  );

  /// Night Chapel: dark grain, a lit window and two candles behind.
  static const nightChapel = ThemeMaterial(
    pageHi: Color(0xFF20201E),
    pageLo: Color(0xFF0B0B0B),
    texture: '$_tex/grain.png',
    edge: Color(0xFFB88A50),
    rimLight: Color(0xFFE7C18A),
    rimDark: Color(0xFF71502C),
    shadow: Color(0x99000000),
    cardHi: Color(0xFF40201E),
    cardLo: Color(0xFF211211),
    cardInk: Color(0xFFF2E3C8),
    cardMuted: Color(0xFFDFC49A),
    chipBg: Color(0xFF11141A),
    chipInk: Color(0xFFF2E3C8),
    controlHi: Color(0xFF222120),
    controlLo: Color(0xFF111110),
    controlInk: Color(0xFFF0DFC5),
    actionHi: Color(0xFFD5B587),
    actionLo: Color(0xFFAB845A),
    actionInk: Color(0xFF301B10),
    activeHi: Color(0xFF552A25),
    activeLo: Color(0xFF2E1615),
    activeInk: Color(0xFFFFF0DB),
    mark: ThemeMark.star,
    markColor: Color(0xFF301B10),
    ruleMarkColor: Color(0xFFB88A50),
    // Votive candles glowing out of the dark at the foot (Jason, 2026-11-28).
    footer: WatermarkPiece(
      '$_wm/night-votives.webp',
      .bottomCenter,
      0.58,
      .9,
      -17,
    ),
    watermark: [
      WatermarkPiece('$_wm/night-window.webp', Alignment(0, .75), 0.4, .6),
      WatermarkPiece(
        '$_wm/night-candle-left.webp',
        Alignment(-.85, .96),
        0.192,
        .85,
      ),
      WatermarkPiece(
        '$_wm/night-candle-right.webp',
        Alignment(.85, .96),
        0.192,
        .85,
      ),
    ],
  );

  @override
  ThemeMaterial copyWith() => this;

  @override
  ThemeMaterial lerp(ThemeMaterial? other, double t) =>
      other == null || t < 0.5 ? this : other;
}

extension ThemeMaterialContext on BuildContext {
  /// The current theme's material.
  ThemeMaterial get material => Theme.of(this).extension<ThemeMaterial>()!;
}

/// The line under every top bar: the style's line color, the same weight everywhere (Jason).
BorderSide topBarLine(ThemeMaterial m) => BorderSide(color: m.edge);
