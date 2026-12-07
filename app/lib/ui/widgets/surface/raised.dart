// Raised cards and buttons, chips and two- or three-way switches drawn in the theme's
// material: gold double border, texture, light and dark rims (R22.2, R22.3, R22.6,
// design §9.1, task 10.5). Flutter has no inner shadow, so gradients stand in for one.

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/materials.dart';
import '../../theme/tokens.dart';
import '../icons.dart';

part 'faces.dart';

/// Which colors a raised surface takes from the material.
enum SurfaceRole { card, control, action }

/// A raised card or button with a gold double border; [onTap] makes it a button.
class RaisedSurface extends StatelessWidget {
  const RaisedSurface({
    super.key,
    required this.child,
    this.role = SurfaceRole.card,
    this.onTap,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 16),
    this.radius = 13,
  });

  final Widget child;
  final SurfaceRole role;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final m = context.material;
    final card = role == SurfaceRole.card;
    final (hi, lo) = switch (role) {
      SurfaceRole.card => (m.cardHi, m.cardLo),
      SurfaceRole.control => (m.controlHi, m.controlLo),
      SurfaceRole.action => (m.actionHi, m.actionLo),
    };
    final r = BorderRadius.circular(radius);
    final ribbon = card ? m.ribbon : null;
    Widget body = Stack(
      children: [
        Positioned.fill(child: _Texture(m.texture, r)),
        Positioned.fill(child: _Rims(m, r)),
        if (ribbon != null)
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: 9,
            child: DecoratedBox(
              key: const Key('feast-ribbon'),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.horizontal(left: r.topLeft),
                gradient: LinearGradient(
                  colors: [Color.lerp(ribbon, Colors.black, 0.4)!, ribbon],
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: IgnorePointer(
            child: Container(
              margin: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius - 3),
                border: Border.all(color: m.edge.withValues(alpha: 0.85)),
              ),
            ),
          ),
        ),
        if (role == SurfaceRole.action && m.stitched)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _StitchPainter(m.edge, radius - 6)),
            ),
          ),
        Padding(
          padding: ribbon != null
              ? padding.copyWith(left: padding.left + 8)
              : padding,
          child: child,
        ),
      ],
    );
    if (onTap != null) {
      body = Material(
        type: MaterialType.transparency,
        child: InkWell(borderRadius: r, onTap: onTap, child: body),
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: r,
        border: Border.all(color: m.edge, width: 1.4),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [hi, lo],
        ),
        boxShadow: [
          BoxShadow(color: m.shadow, blurRadius: 9, offset: const Offset(0, 4)),
        ],
      ),
      child: ClipRRect(borderRadius: r, child: body),
    );
  }
}

class _Texture extends StatelessWidget {
  const _Texture(this.asset, this.radius);
  final String asset;
  final BorderRadius radius;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        image: DecorationImage(
          image: AssetImage(asset),
          repeat: ImageRepeat.repeat,
          alignment: Alignment.topLeft,
          opacity: 0.8,
        ),
      ),
    ),
  );
}

// A light top edge and a dark bottom edge: the padded look.
class _Rims extends StatelessWidget {
  const _Rims(this.m, this.radius);
  final ThemeMaterial m;
  final BorderRadius radius;

  @override
  // The light and shade stay within about 20 px of the edges on tall panels (Jason).
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (context, box) {
        final h = box.maxHeight.isFinite && box.maxHeight > 0
            ? box.maxHeight
            : 40;
        if (h > 80) return _panelRims(18 / h, 28 / h, 9 / h);
        return _rims(math.min(0.12, 18 / h), math.max(0.75, 1 - 24 / h));
      },
    ),
  );

  Widget _rims(double top, double bottom) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: radius,
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0, top, bottom, 1],
        colors: [
          m.rimLight.withValues(alpha: 0.45),
          m.rimLight.withValues(alpha: 0),
          Colors.black.withValues(alpha: 0),
          Colors.black.withValues(alpha: 0.18),
        ],
      ),
    ),
  );

  // Tall panels: glow at the top; at the foot a faint lift, then a drop into shadow (Jason).
  Widget _panelRims(double top, double foot, double lip) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: radius,
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0, top, 1 - foot, 1 - lip, 1],
        colors: [
          m.rimLight.withValues(alpha: 0.45),
          m.rimLight.withValues(alpha: 0),
          m.rimLight.withValues(alpha: 0),
          m.rimLight.withValues(alpha: 0.14),
          Colors.black.withValues(alpha: 0.34),
        ],
      ),
    ),
  );
}

// Linen: a dashed stitch just inside the button's border.
class _StitchPainter extends CustomPainter {
  _StitchPainter(this.color, this.radius);
  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(7, 7, s.width - 14, s.height - 14),
          Radius.circular(radius),
        ),
      );
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 7) {
        canvas.drawPath(metric.extractPath(d, d + 4), p);
      }
    }
  }

  @override
  bool shouldRepaint(_StitchPainter old) => old.color != color;
}

/// A small pill on the feast card; [dot] adds the day's color before the words.
class ThemedChip extends StatelessWidget {
  const ThemedChip(this.label, {super.key, this.dot});

  final String label;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    final m = context.material;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: m.chipBg,
        border: Border.all(color: m.edge),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot != null) ...[
            Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: dot,
                shape: BoxShape.circle,
                border: Border.all(
                  color: m.chipInk.withValues(alpha: 0.5),
                  width: 0.6,
                ),
              ),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontFamily: context.tokens.textFont,
              fontSize: 13,
              color: m.chipInk,
            ),
          ),
        ],
      ),
    );
  }
}

/// A pill of two or three choices; the chosen one looks pressed in, in the active color.
class ThemedSwitch<T> extends StatelessWidget {
  const ThemedSwitch({
    super.key,
    required this.choices,
    required this.selected,
    required this.onChanged,
  });

  final List<(T, String)> choices;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final m = context.material;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: m.edge, width: 2),
        boxShadow: [
          BoxShadow(color: m.shadow, blurRadius: 6, offset: const Offset(0, 3)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(999),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, (value, label)) in choices.indexed) ...[
                if (i > 0)
                  VerticalDivider(width: 1, thickness: 1, color: m.edge),
                Expanded(
                  child: _segment(m, context.tokens.textFont, value, label),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _segment(ThemeMaterial m, String font, T value, String label) {
    final on = value == selected;
    return Semantics(
      button: true,
      selected: on,
      inMutuallyExclusiveGroup: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => onChanged(value),
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: on
                    ? [m.activeHi, m.activeLo]
                    : [m.controlHi, m.controlLo],
              ),
              image: DecorationImage(
                image: AssetImage(m.texture),
                repeat: ImageRepeat.repeat,
                alignment: Alignment.topLeft,
                opacity: 0.7,
              ),
            ),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              decoration: on
                  ? const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x40000000),
                          Color(0x00000000),
                          Color(0x30000000),
                        ],
                      ),
                    )
                  : null,
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: font,
                  fontSize: 16,
                  color: on ? m.activeInk : m.controlInk,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
