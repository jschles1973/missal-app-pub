// The small drawn pieces of a theme: the Begin Mass and divider marks, the corner
// ornaments and the gold cross (R22.4, R22.7, design §9.1, task 10.5).

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/materials.dart';

/// A theme mark: star or four diamonds in [color], or Season's picture for the day (Jason's SVGs).
class ThemeMarkIcon extends StatelessWidget {
  const ThemeMarkIcon({
    super.key,
    required this.mark,
    required this.color,
    this.size = 14,
    this.mirror = false,
  });

  final ThemeMark mark;
  final Color color;
  final double size;

  /// Season's sprigs face the words; the one after them is flipped.
  final bool mirror;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Transform.flip(
        flipX: mirror,
        child: mark == ThemeMark.sprig
            ? SvgPicture.asset(
                'assets/themes/season-buttons/${context.material.motif.name}.svg',
                width: size * 2.7,
                height: size * 1.62,
              )
            : CustomPaint(
                size: Size.square(size),
                painter: _MarkPainter(mark, color),
              ),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.mark, this.color);
  final ThemeMark mark;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color;
    final w = size.width, h = size.height;
    switch (mark) {
      case ThemeMark.star:
        canvas.drawPath(_star(w / 2, h / 2, w / 2, w / 10), p);
      case ThemeMark.diamonds:
        final r = w / 4.4;
        for (final (dx, dy) in [
          (0.0, -1.0),
          (0.0, 1.0),
          (-1.0, 0.0),
          (1.0, 0.0),
        ]) {
          canvas.drawPath(
            _diamond(w / 2 + dx * r, h / 2 + dy * r, w / 5, w / 9),
            p,
          );
        }
      case ThemeMark.sprig:
        break;
    }
  }

  // A four-pointed star with a narrow waist.
  Path _star(double cx, double cy, double r, double waist) => Path()
    ..moveTo(cx, cy - r)
    ..lineTo(cx + waist, cy - waist)
    ..lineTo(cx + r, cy)
    ..lineTo(cx + waist, cy + waist)
    ..lineTo(cx, cy + r)
    ..lineTo(cx - waist, cy + waist)
    ..lineTo(cx - r, cy)
    ..lineTo(cx - waist, cy - waist)
    ..close();

  Path _diamond(double cx, double cy, double rx, double ry) {
    final vertical = rx > ry;
    final a = vertical ? ry : rx, b = vertical ? rx : ry;
    return Path()
      ..moveTo(cx, cy - b)
      ..lineTo(cx + a, cy)
      ..lineTo(cx, cy + b)
      ..lineTo(cx - a, cy)
      ..close();
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.mark != mark || old.color != color;
}

/// A thin gold line with the theme's mark in the middle.
class MarkedDivider extends StatelessWidget {
  const MarkedDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final m = context.material;
    Widget line(bool left) => Expanded(
      child: Container(
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: left
                ? [m.edge.withValues(alpha: 0), m.edge]
                : [m.edge, m.edge.withValues(alpha: 0)],
          ),
        ),
      ),
    );
    final mark = m.mark == ThemeMark.sprig ? ThemeMark.star : m.mark;
    return ExcludeSemantics(
      child: Row(
        children: [
          line(true),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: ThemeMarkIcon(mark: mark, color: m.ruleMarkColor, size: 11),
          ),
          line(false),
        ],
      ),
    );
  }
}

/// The simple gold cross at the foot of the Missal start screen (R22.7).
class Crucifix extends StatelessWidget {
  const Crucifix({super.key});

  // Jason's crucifix, kept small (2026-11-27).
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Image.asset(
      'assets/themes/marks/crucifix.webp',
      key: const Key('crucifix'),
      height: 58,
      filterQuality: FilterQuality.medium,
    ),
  );
}

/// Season's top screen branches drape over the feast card's top corners and the calendar's (Jason).
const seasonTopInset = 0.0;

/// How far a screen with a lower box (the timeline) moves the top pair down; 0 elsewhere.
final seasonTopLower = ValueNotifier<double>(0);

/// Season's bottom branches rise to the foot picture's lower edge, clear of Android's buttons (Jason).
const seasonBottomInset = 0.0;

/// The theme's corner ornaments over a screen ([card] false) or the feast card (R22.4).
class CornerOrnaments extends StatelessWidget {
  const CornerOrnaments({
    super.key,
    this.card = false,
    this.overCard = false,
    this.below = 0,
    this.bottomToo = false,
  });

  final bool card;

  /// Only Season's top branches, drawn again in front so they drape over the card (Jason).
  final bool overCard;

  /// How far below the screen's top this layer starts (an app bar), so the branches line up.
  final double below;

  /// With [overCard], also the bottom pair, hugging the timeline card's foot (Jason).
  final bool bottomToo;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double>(
    valueListenable: seasonTopLower,
    builder: (context, _, _) => _pieces(context),
  );

  Widget _pieces(BuildContext context) {
    final m = context.material;
    final top =
        MediaQuery.paddingOf(context).top +
        seasonTopInset -
        below +
        seasonTopLower.value;
    final pieces = switch ((m.corners, card)) {
      (ThemeCorners.seasonBranches, false) => [
        for (final c in _Corner.values)
          if (c.top || !overCard || bottomToo)
            _branch(m, c, 78, 70, 4, c.top ? top : seasonBottomInset),
      ],
      _ when overCard => const <Widget>[],
      (ThemeCorners.parchmentCurls, false) => [
        _painted(_Corner.topLeft, 78, 6, _CurlPainter()),
        _painted(_Corner.topRight, 78, 6, _CurlPainter()),
      ],
      (ThemeCorners.vespersStitch, true) => [
        for (final c in _Corner.values)
          _painted(c, 56, 6, _StitchPainter(m.edge)),
      ],
      (ThemeCorners.linenBrackets, true) => [
        for (final c in _Corner.values)
          _painted(c, 18, 8, _BracketPainter(m.edge)),
      ],
      _ => const <Widget>[],
    };
    if (pieces.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: ExcludeSemantics(child: Stack(children: pieces)),
    );
  }

  // [vertical], when given, replaces the inset from the top or bottom edge.
  Widget _place(_Corner c, double inset, Widget child, [double? vertical]) =>
      Positioned(
        top: c.top ? vertical ?? inset : null,
        bottom: c.top ? null : vertical ?? inset,
        left: c.left ? inset : null,
        right: c.left ? null : inset,
        child: child,
      );

  // Jason's drawings face the bottom-left corner; flip them for the others.
  Widget _branch(
    ThemeMaterial m,
    _Corner c,
    double w,
    double h,
    double inset, [
    double? top,
  ]) => _place(
    c,
    inset,
    Transform.flip(
      flipX: !c.left,
      flipY: c.top,
      child: SvgPicture.asset(
        'assets/themes/season/${m.motif.name}.svg',
        width: w,
        height: h,
      ),
    ),
    top,
  );

  // Painters draw the top-left corner; flip them for the others.
  Widget _painted(_Corner c, double size, double inset, CustomPainter p) =>
      _place(
        c,
        inset,
        Transform.flip(
          flipX: !c.left,
          flipY: !c.top,
          child: CustomPaint(size: Size.square(size), painter: p),
        ),
      );
}

enum _Corner {
  topLeft(true, true),
  topRight(true, false),
  bottomLeft(false, true),
  bottomRight(false, false);

  const _Corner(this.top, this.left);
  final bool top, left;
}

// Linen: a small double bracket inside the feast card's corners.
class _BracketPainter extends CustomPainter {
  _BracketPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final w = s.width;
    canvas.drawPath(
      Path()
        ..moveTo(1, w)
        ..lineTo(1, 1)
        ..lineTo(w, 1),
      p,
    );
    canvas.drawPath(
      Path()
        ..moveTo(5, w)
        ..lineTo(5, 5)
        ..lineTo(w, 5),
      p..color = color.withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(_BracketPainter old) => old.color != color;
}

// Parchment: a gold curl with two leaves and red berries, from the approved mock-up.
class _CurlPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    canvas.scale(s.width / 80);
    final line = Paint()
      ..color = const Color(0xFFA47A31)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(6, 78)
        ..lineTo(6, 22)
        ..quadraticBezierTo(6, 6, 22, 6)
        ..lineTo(78, 6),
      line,
    );
    canvas.drawPath(
      Path()
        ..moveTo(6, 22)
        ..cubicTo(14, 21, 17, 34, 9, 35)
        ..cubicTo(4, 34, 4, 30, 6, 30),
      line,
    );
    canvas.drawPath(
      Path()
        ..moveTo(22, 6)
        ..cubicTo(21, 14, 34, 17, 35, 9)
        ..cubicTo(34, 4, 30, 4, 30, 6),
      line,
    );
    final leaf = Paint()..color = const Color(0xFFC9A24D);
    canvas.drawPath(
      Path()
        ..moveTo(12, 14)
        ..quadraticBezierTo(16, 5, 23, 8)
        ..quadraticBezierTo(19, 15, 12, 14),
      leaf,
    );
    canvas.drawPath(
      Path()
        ..moveTo(14, 12)
        ..quadraticBezierTo(5, 16, 8, 23)
        ..quadraticBezierTo(15, 19, 14, 12),
      leaf,
    );
    final berry = Paint()..color = const Color(0xFFA3271F);
    for (final (x, y, r) in [
      (40.0, 11.0, 2.2),
      (11.0, 40.0, 2.2),
      (28.0, 19.5, 1.8),
    ]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: r * 1.7, height: r * 2.2),
        berry,
      );
    }
  }

  @override
  bool shouldRepaint(_CurlPainter old) => false;
}

// Vespers: a gold-thread quatrefoil and cross, with running stitch trailing along the edges.
class _StitchPainter extends CustomPainter {
  _StitchPainter(this.gold);
  final Color gold;

  @override
  void paint(Canvas canvas, Size s) {
    canvas.scale(s.width / 40);
    const c = Offset(9, 9);
    final shade = Paint()
      ..color = const Color(0x66000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final thread = Paint()
      ..color = gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;
    void sew(Path p) {
      canvas.drawPath(p.shift(const Offset(.5, .7)), shade);
      canvas.drawPath(p, thread);
    }

    // Four lobes, each a small circle around the centre.
    final lobes = Path();
    for (final d in const [
      Offset(0, -3.4),
      Offset(3.4, 0),
      Offset(0, 3.4),
      Offset(-3.4, 0),
    ]) {
      lobes.addOval(Rect.fromCircle(center: c + d, radius: 2.7));
    }
    sew(lobes);
    sew(
      Path()
        ..moveTo(c.dx, c.dy - 2.4)
        ..lineTo(c.dx, c.dy + 2.4)
        ..moveTo(c.dx - 2.4, c.dy)
        ..lineTo(c.dx + 2.4, c.dy),
    );
    // Running stitch: short dashes with gaps, as hand-sewn trim.
    final run = Path();
    for (var x = 18.0; x < 40; x += 5) {
      run
        ..moveTo(x, 2.5)
        ..lineTo(x + 2.8, 2.5)
        ..moveTo(2.5, x)
        ..lineTo(2.5, x + 2.8);
    }
    sew(run);
  }

  @override
  bool shouldRepaint(_StitchPainter old) => old.gold != gold;
}
