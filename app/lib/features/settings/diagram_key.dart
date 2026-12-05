// The Diagram key: two labeled sample diagrams, modern and Latin, with spokes
// from each part to its name (R2.8, task 13.11).

import 'package:flutter/material.dart';

import '../../domain/model.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/sanctuary.dart';

/// One spoke: the part's place as fractions of the diagram, the label's place in the canvas, the word.
typedef Spoke = (double, double, double, double, String);

/// The key's contents, shown in the standard info pop-up.
class DiagramKey extends StatelessWidget {
  const DiagramKey({super.key, this.blackLines = false});

  /// Season: black spokes with a light edge, whatever the day's color (Jason, 2026-12-05).
  final bool blackLines;

  static const _w = 270.0, _h = 126.0, _top = 40.0, _canvas = 362.0;

  // Places measured on the drawn diagrams; labels placed so no spokes cross (Jason).
  static const latin = <Spoke>[
    (0.17, 0.30, 4, 6, 'Posture'),
    (0.50, 0.17, 96, 6, 'Lamp'),
    (0.67, 0.13, 166, 6, 'Altar'),
    (0.75, 0.18, 226, 6, 'Missal'),
    (0.705, 0.28, 282, 40, 'Priest'),
    (0.705, 0.485, 282, 74, 'Deacon'),
    (0.95, 0.65, 282, 108, 'Server'),
    (0.70, 0.70, 282, 146, 'Subdeacon'),
    (0.395, 0.66, 0, 186, 'Server'),
    (0.49, 0.80, 66, 186, 'Rail'),
    (0.56, 0.47, 122, 186, 'Steps'),
    (0.88, 0.51, 180, 186, 'Credence'),
  ];
  static const modern = <Spoke>[
    (0.15, 0.30, 4, 6, 'Posture'),
    (0.50, 0.17, 80, 6, 'Lamp'),
    (0.667, 0.12, 150, 6, 'Tabernacle'),
    (0.89, 0.27, 282, 46, 'Chair'),
    (0.93, 0.43, 282, 78, 'Priest'),
    (0.917, 0.70, 282, 142, 'Credence'),
    (0.40, 0.42, 0, 186, 'Reader'),
    (0.43, 0.60, 66, 186, 'Ambo'),
    (0.60, 0.45, 130, 186, 'Altar'),
    (0.72, 0.66, 216, 186, 'Servers'),
    (0.817, 0.66, 216, 186, 'Servers'),
    (0.93, 0.78, 300, 186, 'Rail'),
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final ink = context.material.cardInk;
    TextStyle style(double size, {bool bold = false, bool line = false}) =>
        TextStyle(
          fontFamily: t.uiFont,
          fontSize: size,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          decoration: line ? TextDecoration.underline : null,
          // A clear underline in the title's own color, in every style (Jason).
          decorationColor: ink,
          decorationThickness: line ? 2 : null,
          color: ink,
        );
    Widget one(
      String form,
      String pos,
      Posture up,
      List<Spoke> spokes,
      String title,
    ) {
      final labels = <Spoke>[];
      for (final s in spokes) {
        if (!labels.any((l) => l.$3 == s.$3 && l.$4 == s.$4)) labels.add(s);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: style(15, bold: true, line: true)),
          // Shrinks to the pop-up's width, so the right-hand labels never cut off (Jason).
          FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: _canvas,
              height: 206,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    top: _top,
                    width: _w,
                    height: _h,
                    child: FittedBox(
                      child: SanctuaryBox(
                        form: form,
                        pos: pos,
                        up: up,
                        gospelSide: false,
                        solemn: form == 'TLM',
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: blackLines
                          ? _Spokes(
                              Colors.black,
                              spokes,
                              edge: Colors.white.withValues(alpha: .6),
                            )
                          : _Spokes(ink, spokes),
                    ),
                  ),
                  for (final (_, _, x, y, word) in labels)
                    Positioned(
                      left: x,
                      top: y,
                      child: Text(word, style: style(13, bold: true)),
                    ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      key: const Key('diagram-key-sheet'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        one(
          'OF',
          'ambo',
          Posture.sit,
          modern,
          'Modern Mass, at the first reading',
        ),
        // A blank line between the two diagrams (Jason).
        const SizedBox(height: 32),
        one(
          'TLM',
          'center',
          Posture.stand,
          latin,
          'Latin Mass, Solemn High Mass',
        ),
        const SizedBox(height: 10),
        Text(
          'White arrows show which way each person faces. Letters: P priest, '
          'D deacon, Sd subdeacon, S server, L reader.',
          style: style(13),
        ),
      ],
    );
  }
}

class _Spokes extends CustomPainter {
  _Spokes(this.color, this.spokes, {this.edge});
  final Color color;

  /// The edge under each spoke; null picks one that contrasts with [color].
  final Color? edge;
  final List<Spoke> spokes;

  @override
  void paint(Canvas canvas, Size size) {
    // A contrasting edge under each spoke, so it reads on the pale panel and the card (Jason).
    final light = color.computeLuminance() > .5;
    final edge =
        this.edge ??
        (light ? Colors.black : Colors.white).withValues(alpha: .6);
    final under = Paint()
      ..color = edge
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final line = Paint()
      ..color = color
      ..strokeWidth = 1.2;
    final dot = Paint()..color = color;
    final ring = Paint()..color = edge;
    for (final (fx, fy, x, y, word) in spokes) {
      final from = Offset(
        fx * DiagramKey._w,
        DiagramKey._top + fy * DiagramKey._h,
      );
      // Right-column labels take the spoke at their left edge; the rest at their middle.
      final to = Offset(
        x + (x >= 280 && y < 150 ? -2 : word.length * 3.5),
        y < 20 ? y + 17 : (y > 150 ? y - 1 : y + 9),
      );
      canvas.drawLine(from, to, under);
      canvas.drawLine(from, to, line);
      canvas.drawCircle(from, 3, ring);
      canvas.drawCircle(from, 2, dot);
    }
  }

  @override
  bool shouldRepaint(_Spokes old) => old.color != color;
}
