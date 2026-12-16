// Rosary prayer box (Jason 2026-12-15/16): one prayer at a time on a feathered 80% paper ground; Latin, a drawn gold
// line, then English; group prayers split ℣ lead / ℟ response on their own lines; Next under the text. R23.
import 'package:flutter/material.dart';

import '../../domain/model.dart';
import '../../domain/rosary/lead_response.dart';
import '../../state/settings.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/ornaments.dart';

class PrayerBox extends StatelessWidget {
  const PrayerBox({
    super.key,
    required this.label,
    required this.lines,
    required this.settings,
    this.marks,
    this.onNext,
  });
  final String label;
  final List<Line> lines;
  final Settings settings;
  final Map<String, dynamic>?
  marks; // where the response begins (responses.json)
  final VoidCallback? onNext; // null while the phone reads on by itself

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final hasLatin = lines.any((l) => l.la.isNotEmpty);
    final mode = hasLatin ? settings.latinMode : LatinMode.english;
    final size = (settings.textSize ?? t.textSize) * 0.9;
    final both = mode == LatinMode.stack || mode == LatinMode.side;
    TextStyle style({bool en = false}) => TextStyle(
      fontFamily: t.textFont,
      height: 1.38,
      color: t.ink,
      fontSize: en && both ? size * 0.92 : size,
      fontStyle: en && both ? FontStyle.italic : FontStyle.normal,
    );
    final mark = TextStyle(color: t.rubric, fontWeight: FontWeight.w700);
    Widget part(String sign, String text, TextStyle s) => Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text.rich(
        TextSpan(
          children: [
            if (sign.isNotEmpty) TextSpan(text: '$sign ', style: s.merge(mark)),
            TextSpan(text: text, style: s),
          ],
        ),
      ),
    );
    Widget block({required bool en}) {
      final s = style(en: en);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final l in lines)
            ...() {
              final r = lineSplit(l.who, l.la, l.en, marks);
              final lead = en || l.la.isEmpty ? r.leadEn : r.leadLa;
              final resp = en || l.la.isEmpty ? r.respEn : r.respLa;
              final group = lines.any(
                (x) => x.who == '℟',
              ); // the pack's own ℟ line follows: this is the ℣
              return [
                if (lead.isNotEmpty)
                  part(r.split || group ? '℣' : l.who, lead, s),
                if (resp.isNotEmpty) part('℟', resp, s),
              ];
            }(),
        ],
      );
    }

    final body = switch (mode) {
      LatinMode.latin => block(en: false),
      LatinMode.english => block(en: true),
      LatinMode.side => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: block(en: false)),
          const SizedBox(width: 8),
          Expanded(child: block(en: true)),
        ],
      ),
      LatinMode.stack => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          block(en: false),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: MarkedDivider(),
          ),
          block(en: true),
        ],
      ),
    };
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
                body,
                if (onNext != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      key: const Key('prayer-next'),
                      onPressed: onNext,
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.chevron_right),
                      label: const Text('Next'),
                    ),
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
