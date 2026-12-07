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
    final style = TextStyle(fontFamily: t.uiFont, fontSize: 15, color: t.ink);
    Widget row(Widget mark, String what) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(width: 72, child: Center(child: mark)),
          const SizedBox(width: 12),
          Expanded(child: Text(what, style: style)),
        ],
      ),
    );
    Widget glyph(String name, Color c) => MissalIcon(name, size: 22, color: c);
    return SafeArea(
      child: ListView(
        key: const Key('legend-sheet'),
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(
            'Key',
            style: TextStyle(
              fontFamily: t.uiFont,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: t.ink,
            ),
          ),
          const SizedBox(height: 6),
          row(
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: t.people,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                'ALL',
                style: TextStyle(
                  fontFamily: t.uiFont,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: t.paper,
                ),
              ),
            ),
            'Everyone says or sings this. The words are in color.',
          ),
          row(
            Text(
              'P  S  L',
              style: TextStyle(
                fontFamily: t.uiFont,
                fontWeight: FontWeight.w700,
                color: t.rubric,
              ),
            ),
            'Priest, server, reader (also D deacon, Ch cantor or choir).',
          ),
          row(glyph('aloud', t.muted), 'Said aloud.'),
          row(glyph('silent', t.silent), 'Said silently by the priest.'),
          row(glyph('sung', t.accent), 'Sung.'),
          row(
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
          row(glyph('bell', t.rubric), 'A bell rings.'),
          row(
            Text('Red', style: style.copyWith(color: t.rubric)),
            'What to do: stand, sit, kneel, and what is happening.',
          ),
          row(
            Container(width: 56, height: 2, color: t.accent),
            'The reading line: the line on it is where you are. Slide it by '
            'the handle at either end.',
          ),
        ],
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
