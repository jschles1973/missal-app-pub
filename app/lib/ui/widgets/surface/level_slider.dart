// A level from 0 to 1 on the style's own faces: track, active fill and knob, the label above (R7.8).
// Its track sits on its centre line, so it lines up with a list row's dot and speaker (Jason, mock-up v3).

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/materials.dart';
import '../../theme/tokens.dart';
import 'raised.dart';

/// Tap or drag to set [value]; [onChangeEnd] when the finger lifts.
class LevelSlider extends StatelessWidget {
  const LevelSlider({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  static const _knob = 22.0;

  @override
  Widget build(BuildContext context) {
    final m = context.material;
    final active = [m.activeHi, m.activeLo];
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth, travel = math.max(1.0, w - _knob);
        double at(double x) => ((x - _knob / 2) / travel).clamp(0.0, 1.0);
        return Semantics(
          slider: true,
          label: label,
          value: '${(value * 100).round()}%',
          increasedValue: '${(math.min(1, value + .1) * 100).round()}%',
          decreasedValue: '${(math.max(0, value - .1) * 100).round()}%',
          onIncrease: () => _set(math.min(1, value + .1)),
          onDecrease: () => _set(math.max(0, value - .1)),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _set(at(d.localPosition.dx)),
            onHorizontalDragUpdate: (d) => onChanged(at(d.localPosition.dx)),
            onHorizontalDragEnd: (_) => onChangeEnd?.call(value),
            child: SizedBox(
              height: 48,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
                children: [
                  Positioned(
                    left: 2,
                    bottom: 24 + _knob / 2,
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.tokens.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 10,
                    width: w,
                    child: const ControlFace(
                      radius: 999,
                      child: SizedBox.expand(),
                    ),
                  ),
                  SizedBox(
                    height: 10,
                    width: _knob / 2 + travel * value,
                    child: ControlFace(
                      radius: 999,
                      colors: active,
                      child: const SizedBox.expand(),
                    ),
                  ),
                  Positioned(
                    left: travel * value,
                    child: SizedBox.square(
                      dimension: _knob,
                      child: ControlFace(
                        radius: 999,
                        colors: active,
                        child: const SizedBox(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _set(double v) {
    onChanged(v);
    onChangeEnd?.call(v);
  }
}
