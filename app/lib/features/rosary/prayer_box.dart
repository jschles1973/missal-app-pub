// Rosary prayer box (Jason 2026-12-15/16): one prayer at a time on a feathered 80% paper ground; Latin, a drawn gold
// line, then English; group prayers split ℣ lead / ℟ response on their own lines; Next under the text. R23.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../domain/model.dart';
import '../../domain/rosary/lead_response.dart';
import '../../domain/rosary/spoken_map.dart';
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
    this.seeThrough = false,
    this.said,
    this.leadOnly = false,
  });
  final ({int start, int end})?
  said; // the word being read, in the spoken English (Jason 2026-12-17)
  final bool
  leadOnly; // the voice reads only the ℣ parts, so the ℟ parts aren't counted
  final bool seeThrough; // full-screen mystery art: a lighter ground so the painting shows (Jason 2026-12-17)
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
    final box = Paint()..color = t.spokenBox;
    Widget part(String sign, String text, TextStyle s, [(int, int)? hit]) {
      final skip = sign.isEmpty
          ? 0
          : sign.length + 1; // the ℣ / ℟ and its space come first
      final line = Text.rich(
        TextSpan(
          children: [
            if (sign.isNotEmpty) TextSpan(text: '$sign ', style: s.merge(mark)),
            if (hit == null)
              TextSpan(text: text, style: s)
            else ...[
              TextSpan(text: text.substring(0, hit.$1), style: s),
              TextSpan(
                text: text.substring(hit.$1, hit.$2),
                style: s.copyWith(background: box),
              ),
              TextSpan(text: text.substring(hit.$2), style: s),
            ],
          ],
        ),
      );
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: hit == null
            ? line
            : FollowWord(start: skip + hit.$1, end: skip + hit.$2, child: line),
      );
    }

    // the spoken English pieces in order, to find the one holding the word being read
    final spoken = [
      for (final l in lines)
        ...() {
          final r = lineSplit(l.who, l.la, l.en, marks);
          return [r.leadEn, if (!leadOnly || !r.split) r.respEn];
        }().where((p) => p.isNotEmpty),
    ];
    final w = said;
    final at = w == null ? null : pieceOf(spoken, w.start, w.end);
    var piece = 0;
    (int, int)? hitFor(String text, bool isSpoken) {
      if (!isSpoken || text.isEmpty) return null;
      final i = piece++;
      return at != null && at.piece == i ? (at.start, at.end) : null;
    }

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
              final lit = en || l.la.isEmpty;
              final hl = lit ? hitFor(lead, true) : null;
              final hr = lit ? hitFor(resp, !leadOnly || !r.split) : null;
              return [
                if (lead.isNotEmpty)
                  part(r.split || group ? '℣' : l.who, lead, s, hl),
                if (resp.isNotEmpty) part('℟', resp, s, hr),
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
      painter: _SoftPanel(t.paper, seeThrough ? 0.4 : 0.8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          // top-aligned so switching prayers never shifts text or Next vertically (Jason 2026-12-21)
          layoutBuilder: (cur, prev) =>
              Stack(alignment: Alignment.topLeft, children: [...prev, ?cur]),
          child: SingleChildScrollView(
            // key by prayer lines (not counter label) so repeated Hail Marys keep text and Next steady (R23.3a)
            key: ValueKey(lines.map((l) => l.id).join()),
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

/// Scrolls the prayer so the word being read stays in sight, with a line to spare below (Jason 2026-12-19).
class FollowWord extends StatefulWidget {
  const FollowWord({
    super.key,
    required this.start,
    required this.end,
    required this.child,
  });
  final int start, end; // the word, in the paragraph's text
  final Widget child;

  @override
  State<FollowWord> createState() => _FollowWordState();
}

class _FollowWordState extends State<FollowWord> {
  @override
  void initState() {
    super.initState();
    _follow();
  }

  @override
  void didUpdateWidget(FollowWord old) {
    super.didUpdateWidget(old);
    if (old.start != widget.start) _follow();
  }

  void _follow() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final p = context.findRenderObject();
    if (p is! RenderParagraph || !p.hasSize) return;
    final boxes = p.getBoxesForSelection(
      TextSelection(baseOffset: widget.start, extentOffset: widget.end),
    );
    if (boxes.isEmpty) return;
    final word = boxes.first.toRect();
    p.showOnScreen(
      rect: Rect.fromLTRB(0, word.top, p.size.width, word.bottom + word.height),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  });

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Prayer box ground (Jason 11:07): 80% paper, fading out over a wide border; the left edge runs off screen.
class _SoftPanel extends CustomPainter {
  _SoftPanel(this.color, this.alpha);
  final Color color;
  final double alpha;
  static const fade = 28.0;
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(
      Rect.fromLTRB(-80, -fade / 2, s.width + fade / 2, s.height + fade / 2),
      Paint()
        ..color = color.withValues(alpha: alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, fade / 2),
    );
  }

  @override
  bool shouldRepaint(_SoftPanel o) => o.color != color || o.alpha != alpha;
}
