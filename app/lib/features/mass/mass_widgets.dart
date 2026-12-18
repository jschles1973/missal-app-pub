// Small widgets of the Mass screen: rail chips, posture tag, reading line,
// the key to the marks and a choice's chips (R3.13).
part of 'mass_screen.dart';

class _PostureTag extends StatelessWidget {
  const _PostureTag({
    required this.posture,
    required this.size,
    required this.t,
  });
  final Posture posture;
  final double size;
  final MissalTokens t;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
      color: t.rubric,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      posture.name.toUpperCase(),
      style: TextStyle(
        fontFamily: t.uiFont,
        fontSize: size * 0.62,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.7,
        color: t.paper,
      ),
    ),
  );
}

class _ReadingLine extends StatelessWidget {
  const _ReadingLine({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: 0.6,
    child: Row(
      children: [
        CustomPaint(size: const Size(8, 10), painter: _Arrow(color)),
        Expanded(child: Container(height: 2, color: color)),
      ],
    ),
  );
}

class _Arrow extends CustomPainter {
  _Arrow(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, size.height / 2)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_Arrow old) => old.color != color;
}

/// The key to the marks, opened from the lower-right button.
class _Legend extends StatelessWidget {
  const _Legend({required this.t});
  final MissalTokens t;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: t.uiFont,
      fontSize: 14,
      height: 1.2,
      color: t.ink,
    );
    Widget item(Widget mark, String what) => Row(
      children: [
        SizedBox(
          width: 50,
          child: FittedBox(fit: BoxFit.scaleDown, child: mark),
        ),
        const SizedBox(width: 6),
        Expanded(child: Text(what, style: style)),
      ],
    );
    Widget line(List<Widget> items) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          for (final (i, w) in items.indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(child: w),
          ],
        ],
      ),
    );
    Widget glyph(String name, Color c) => MissalIcon(name, size: 20, color: c);
    // Two short items to a line, so the whole key fits without scrolling (Jason, 2026-12-18).
    return SafeArea(
      child: Padding(
        key: const Key('legend-sheet'),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Key',
              style: TextStyle(
                fontFamily: t.uiFont,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: t.ink,
              ),
            ),
            const SizedBox(height: 2),
            line([
              item(
                const SpeakerBead('℟', height: 22),
                'Everyone says or sings this. The words are in color.',
              ),
              item(
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SpeakerBead('P', height: 15),
                    SpeakerBead('S', height: 15),
                    SpeakerBead('L', height: 15),
                  ],
                ),
                'Priest, server, reader (also D deacon, C cantor or choir).',
              ),
            ]),
            line([
              item(glyph('aloud', t.muted), 'Said aloud.'),
              item(glyph('silent', t.silent), 'Said silently by the priest.'),
            ]),
            line([
              item(glyph('sung', t.accent), 'Sung.'),
              item(
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    glyph('aloud', t.muted),
                    Text('/', style: TextStyle(color: t.muted)),
                    glyph('sung', t.accent),
                  ],
                ),
                'Said or sung: either is right.',
              ),
            ]),
            line([
              item(glyph('bell', t.rubric), 'A bell rings.'),
              item(
                Text(
                  '✠',
                  style: TextStyle(
                    fontFamily: t.uiFont,
                    fontSize: 20,
                    color: t.rubric,
                  ),
                ),
                'Sign of the Cross.',
              ),
            ]),
            line([
              item(
                Text('Red', style: style.copyWith(color: t.rubric)),
                'What to do: stand, sit, kneel, and what is happening.',
              ),
            ]),
            line([
              item(
                Container(width: 40, height: 2, color: t.accent),
                'The reading line: the line on it is where you are. Slide it '
                'by the handle at either end.',
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

/// A choice's options as chips (R3.13); options without text yet are muted italics.
class _ChoiceChips extends StatefulWidget {
  const _ChoiceChips({
    required this.choice,
    required this.picked,
    required this.size,
    required this.t,
    required this.onPick,
    this.season,
  });

  final Choice choice;
  final String picked;
  final double size;
  final MissalTokens t;
  final ValueChanged<String> onPick;

  /// The day's liturgical color, for an option that fits only some days (R3.29).
  final Color? season;

  @override
  State<_ChoiceChips> createState() => _ChoiceChipsState();
}

class _ChoiceChipsState extends State<_ChoiceChips> {
  final _picked = GlobalKey();
  final _row = GlobalKey();
  final _h = ScrollController();

  /// Scrolls the picked chip into view along the row; the Mass text stays put.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chip = _picked.currentContext?.findRenderObject() as RenderBox?;
      final row = _row.currentContext?.findRenderObject() as RenderBox?;
      if (!mounted || chip == null || row == null || !_h.hasClients) return;
      final x = chip.localToGlobal(Offset.zero, ancestor: row).dx;
      final view = _h.position.viewportDimension;
      _h.jumpTo(
        (x + chip.size.width / 2 - view / 2).clamp(
          0,
          _h.position.maxScrollExtent,
        ),
      );
    });
  }

  @override
  void dispose() {
    _h.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final choice = widget.choice;
    final picked = widget.picked;
    final size = widget.size;
    final t = widget.t;
    final onPick = widget.onPick;
    final n = choice.options.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 0, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${choice.label}: $n choices',
            style: TextStyle(
              fontFamily: t.uiFont,
              fontSize: size * 0.62,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
              color: t.rubric,
            ),
          ),
          const SizedBox(height: 4),
          MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(
                MediaQuery.textScalerOf(context).scale(1) * size / t.textSize,
              ),
            ),
            child: SingleChildScrollView(
              key: Key('choices-${choice.group}'),
              controller: _h,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(right: 14),
              child: Row(
                key: _row,
                children: [
                  for (final o in choice.options)
                    Padding(
                      key: o.key == picked ? _picked : null,
                      padding: const EdgeInsets.fromLTRB(0, 2, 6, 6),
                      child: OptionChip(
                        key: Key('choice-${o.key}'),
                        label: o.label,
                        italic: o.missing,
                        // Four kinds of pill: normal, Hymn, Latin or Greek, and seasonal (R3.29).
                        icon: o.key == 'Hymn' ? 'sung' : null,
                        color: o.key == 'Hymn'
                            ? speakerColor('M', widget.t)
                            : o.when != null && !o.replaces
                            ? widget.season
                            : null,
                        ring: o.key == 'Latin' || o.key == 'Greek',
                        selected: o.key == picked,
                        onTap: () => onPick(o.key),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
