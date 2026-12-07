// The layout marks in the Mass text (R3.24, R3.27): small headings, OPTIONAL, and the
// hymn boxes that hold what happens while the music plays. Rules in app/lib/data/README.md.
part of 'mass_screen.dart';

/// A hymn box: its first and last rows, and whether it is one stop (all quiet inside).
class _Box {
  _Box(this.first);
  final int first;
  int last = -1;
  bool whole = true;
}

extension _MassMarks on _MassScreenState {
  /// Gives each row its hymn box and OPTIONAL from the marks before it.
  void _markRows() {
    _Box? box;
    var optional = false;
    for (var k = 0; k < _rows.length; k++) {
      final r = _rows[k];
      if (r is! _ItemRow) continue;
      final i = r.item;
      if (i is Mark) {
        switch (i.kind) {
          case 'music':
            box = _Box(k + 1);
          case 'end':
            box?.last = k - 1;
            box = null;
          case 'optional':
            optional = true;
        }
        continue;
      }
      if (box != null) {
        r.box = box;
        if (i is Line && i.who != 'M' && i.voice != Voice.silent) {
          box.whole = false;
        }
      }
      if (optional && i is Line) {
        r.optional = true;
        optional = false;
      }
    }
  }

  /// The day's liturgical color, from the Mass's rank line ("Sunday · violet").
  Color _seasonColor(MissalTokens t) {
    final l = t.liturgical;
    return switch (widget.mass.rankLine.split(' · ').last) {
      'violet' => l.violet,
      'rose' => l.rose,
      'white' || 'gold' => l.white,
      'red' => l.red,
      'black' => l.black,
      _ => l.green,
    };
  }

  TextStyle _optionalStyle(MissalTokens t, double size) => TextStyle(
    fontFamily: t.uiFont,
    fontSize: size * 0.8,
    fontWeight: FontWeight.w800,
    fontStyle: FontStyle.italic,
    letterSpacing: 0.6,
    color: t.ink,
  );

  /// A small heading in ink; the other marks take no space.
  Widget _mark(MissalTokens t, double size, Mark m) => m.kind != 'head'
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 14, 2),
          child: Text(
            m.text,
            style: TextStyle(
              fontFamily: t.uiFont,
              fontSize: size * 0.62,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
              color: t.ink,
            ),
          ),
        );

  /// One row of a hymn box, edged and tinted in Music's color; a quiet box lights up whole.
  Widget _boxed(MissalTokens t, double size, _ItemRow r, _Box box, int i) {
    final music = speakerColor('M', t);
    final here = box.whole
        ? _current >= box.first && _current <= box.last
        : i == _current;
    final first = i == box.first, last = i == box.last;
    return Container(
      margin: EdgeInsets.fromLTRB(10, 0, 14, last ? 8 : 0),
      child: CustomPaint(
        painter: _Segment(
          first: first,
          last: last,
          edge: music.withValues(alpha: 0.7),
          fill: here
              ? t.currentBox
              : Color.alphaBlend(music.withValues(alpha: 0.06), t.paper),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            first ? 4 : 14,
            first ? 4 : 0,
            6,
            last ? 8 : 4,
          ),
          child: _item(t, size, r.item, i),
        ),
      ),
    );
  }
}

/// One row's slice of a rounded box, so the box can span many list rows.
class _Segment extends CustomPainter {
  const _Segment({
    required this.first,
    required this.last,
    required this.edge,
    required this.fill,
  });
  final bool first, last;
  final Color edge, fill;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final box = RRect.fromLTRBR(
      0.7,
      first ? 0.7 : -20,
      size.width - 0.7,
      last ? size.height - 0.7 : size.height + 20,
      const Radius.circular(8),
    );
    canvas.drawRRect(box, Paint()..color = fill);
    canvas.drawRRect(
      box,
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Segment old) =>
      old.first != first ||
      old.last != last ||
      old.edge != edge ||
      old.fill != fill;
}
