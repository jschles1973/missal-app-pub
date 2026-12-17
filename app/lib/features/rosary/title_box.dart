// Rosary title box (boards 7-8, Jason 2026-12-15): group name, gold line, mystery name and verse reference beside the
// mystery picture in a square gilt museum frame, the fruit on one full-width line; slim version in Pray mode. R23.
import 'package:flutter/material.dart';

import '../../state/rosary_sound.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/ornaments.dart';
import '../../ui/widgets/surface/raised.dart';
import 'mystery_wash.dart';

/// One mystery (or the opening / closing) as the title box shows it.
class TitleInfo {
  const TitleInfo({
    required this.group,
    required this.name,
    this.verse,
    this.ref,
    this.fruit,
    this.picture,
  });
  final String group, name;
  final String? verse, ref, fruit, picture;
}

class TitleBox extends StatelessWidget {
  const TitleBox({
    super.key,
    required this.info,
    this.slim = false,
    this.reveal = 4,
    this.art = MysteryArt.framed,
  });
  final TitleInfo info;
  final bool slim;
  final MysteryArt
  art; // framed picture, the card's own wash, or none here (full screen)
  final int reveal; // shown so far while read: 1 group, 2 name + picture (B18), 3 verse, 4 fruit (B11, B04a)

  @override
  Widget build(BuildContext context) {
    final t = context.tokens, m = context.material;
    // on the theme's card colour (Season: the day's colour), use the card's own ink (Jason 2026-12-16, option A)
    final dark = m.cardHi.computeLuminance() < 0.35;
    final ink = m.cardInk,
        muted = m.cardMuted,
        accent = dark ? m.edge : t.rubric;
    final group = TextStyle(
      fontFamily: t.textFont,
      fontSize: 15,
      letterSpacing: 1.2,
      color: accent,
      fontWeight: FontWeight.w600,
    );
    final name = TextStyle(
      fontFamily: t.textFont,
      fontSize: slim ? 20 : 24,
      height: 1.1,
      color: ink,
    );
    final verse = TextStyle(
      fontFamily: t.textFont,
      fontSize: 15.5,
      height: 1.3,
      fontStyle: FontStyle.italic,
      color: muted,
    );
    Widget fade(int at, Widget w) => AnimatedOpacity(
      opacity: reveal >= at ? 1 : 0,
      duration: const Duration(milliseconds: 500),
      child: w,
    );
    if (slim) {
      return RaisedSurface(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(info.group.toUpperCase(), style: group),
            const SizedBox(height: 2),
            Text(info.name, style: name),
          ],
        ),
      );
    }
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        fade(1, Text(info.group.toUpperCase(), style: group)),
        const SizedBox(height: 6),
        fade(1, const MarkedDivider()),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  fade(2, Text(info.name, style: name)),
                  if (info.ref != null)
                    fade(
                      3,
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          info.verse == null || info.verse!.isEmpty
                              ? info.ref!
                              : '“${info.verse}” ${info.ref}',
                          style: verse,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (info.picture != null && art == MysteryArt.framed) ...[
              const SizedBox(width: 12),
              fade(2, MysteryFrame(asset: info.picture!)),
            ],
          ],
        ),
        if (info.fruit != null) ...[
          const SizedBox(height: 10),
          fade(
            4,
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'FRUIT OF THE MYSTERY:  ',
                    style: group.copyWith(fontSize: 12.5),
                  ),
                  TextSpan(
                    text: info.fruit,
                    style: TextStyle(
                      fontFamily: t.textFont,
                      fontSize: 17,
                      color: accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
    const pad = EdgeInsets.fromLTRB(16, 12, 14, 14);
    final pic = info.picture;
    if (pic == null || art != MysteryArt.card) {
      return RaisedSurface(padding: pad, child: body);
    }
    // the painting fills the card (Jason 2026-12-17), under the card colour, strongest on the left where the text is
    return RaisedSurface(
      padding: const EdgeInsets.all(
        4,
      ), // inside the card's gold double border, which stays on top
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Stack(
          children: [
            Positioned.fill(
              child: fade(
                2,
                MysteryWash(
                  asset: pic,
                  tint: m.cardHi,
                  tintAlpha: 0,
                  align: const Alignment(0, -0.75),
                ),
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      m.cardHi.withValues(alpha: 0.78),
                      m.cardHi.withValues(alpha: 0.35),
                      m.cardHi.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(padding: pad - const EdgeInsets.all(4), child: body),
          ],
        ),
      ),
    );
  }
}

/// The square gilt museum frame (Jason's pick, board 6): gold rim, paper mat, inner gold line, shadow.
class MysteryFrame extends StatelessWidget {
  const MysteryFrame({super.key, required this.asset});
  final String asset;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens, m = context.material;
    final rim = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        const Color(0xFFF3DC9A),
        m.edge,
        const Color(0xFF8A6A22),
        const Color(0xFFE9CF86),
      ],
    );
    const r = BorderRadius.all(Radius.circular(3));
    return Container(
      width: 104,
      height: 124,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        gradient: rim,
        borderRadius: r,
        boxShadow: const [
          BoxShadow(
            color: Color(0x80000000),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: t.chrome, borderRadius: r),
        child: Container(
          padding: const EdgeInsets.all(1.2),
          decoration: BoxDecoration(gradient: rim, borderRadius: r),
          child: ClipRRect(
            borderRadius: r,
            child: Image.asset(asset, fit: BoxFit.cover),
          ),
        ),
      ),
    );
  }
}
