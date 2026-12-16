// Rosary prayer box (Jason 2026-12-15 11:01-11:14): one prayer at a time on a feathered 80% paper ground, its name and
// counter above, Latin/English per the setting; a new prayer fades in; a long one scrolls inside the box. R23.
import 'package:flutter/material.dart';

import '../../domain/model.dart';
import '../../state/settings.dart';
import '../../ui/theme/tokens.dart';

class PrayerBox extends StatelessWidget {
  const PrayerBox({
    super.key,
    required this.label,
    required this.lines,
    required this.settings,
  });
  final String label;
  final List<Line> lines;
  final Settings settings;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final hasLatin = lines.any((l) => l.la.isNotEmpty);
    final mode = hasLatin ? settings.latinMode : LatinMode.english;
    final size = (settings.textSize ?? t.textSize) * 0.9;
    TextStyle style({bool en = false}) => TextStyle(
      fontFamily: t.textFont,
      height: 1.38,
      color: t.ink,
      fontSize: en && mode != LatinMode.english ? size * 0.92 : size,
      fontStyle: en && mode != LatinMode.english
          ? FontStyle.italic
          : FontStyle.normal,
    );
    Widget line(Line l) {
      final who = l.who.isEmpty ? '' : '${l.who} ';
      final la = Text('$who${l.la}', style: style()),
          en = Text('$who${l.en}', style: style(en: true));
      return switch (mode) {
        _ when l.la.isEmpty => Text('$who${l.en}', style: style()),
        LatinMode.latin => la,
        LatinMode.english => Text('$who${l.en}', style: style()),
        LatinMode.side => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: la),
            const SizedBox(width: 8),
            Expanded(child: en),
          ],
        ),
        LatinMode.stack => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [la, const SizedBox(height: 2), en],
        ),
      };
    }

    return CustomPaint(
      painter: _SoftPanel(t.paper),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: SingleChildScrollView(
            key: ValueKey('$label${lines.map((l) => l.id).join()}'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: t.textFont,
                    fontSize: 13,
                    letterSpacing: 1.2,
                    color: t.rubric,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                for (final l in lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: line(l),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Prayer box ground (Jason 11:07): 80% paper, fading out over a wide border; the left edge runs off screen.
class _SoftPanel extends CustomPainter {
  _SoftPanel(this.color);
  final Color color;
  static const fade = 28.0;
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(
      Rect.fromLTRB(-80, -fade / 2, s.width + fade / 2, s.height + fade / 2),
      Paint()
        ..color = color.withValues(alpha: 0.8)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, fade / 2),
    );
  }

  @override
  bool shouldRepaint(_SoftPanel o) => o.color != color;
}
