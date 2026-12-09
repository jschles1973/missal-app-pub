// A two- or three-position slider: a pill track whose thumb slides to the chosen label. Every
// view toggle uses it; the textured ThemedSwitch is for choosing the Mass (R6.8, Jason 2026-11-27).

import 'package:flutter/material.dart';

import '../../theme/materials.dart';
import '../../theme/tokens.dart';
import 'raised.dart';

/// Tap a label, or drag the thumb, to move it there.
class SlideSwitch<T> extends StatelessWidget {
  const SlideSwitch({
    super.key,
    required this.choices,
    required this.selected,
    required this.onChanged,
    this.trackHeight = 40,
  });

  /// 40 for the view toggles; 36 beside the option chips of a prayer's reading controls (R7.7).
  final double trackHeight;

  final List<(T, String)> choices;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final m = context.material;
    final n = choices.length;
    final at = choices.indexWhere((c) => c.$1 == selected);
    // The labels' tap areas cover the full 48 whatever the track's height (TalkBack).
    return SizedBox(
      height: 48,
      child: LayoutBuilder(
        builder: (context, box) => GestureDetector(
          onHorizontalDragEnd: (d) => _dragTo(d.localPosition.dx, box.maxWidth),
          child: Stack(
            alignment: Alignment.center,
            children: [
              // The standard control face for the track and the active face for the thumb (Jason).
              SizedBox(
                height: trackHeight,
                child: ControlFace(
                  radius: 999,
                  child: AnimatedAlign(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    alignment: Alignment(n == 1 ? 0 : -1 + 2 * at / (n - 1), 0),
                    child: FractionallySizedBox(
                      widthFactor: 1 / n,
                      heightFactor: 1,
                      child: ControlFace(
                        radius: 999,
                        colors: [m.activeHi, m.activeLo],
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (i, (value, label)) in choices.indexed)
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: _label(context, value, label, i == at),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _dragTo(double x, double width) {
    final i = (x / width * choices.length).floor().clamp(0, choices.length - 1);
    onChanged(choices[i].$1);
  }

  Widget _label(BuildContext context, T value, String label, bool on) {
    final m = context.material;
    return Semantics(
      button: true,
      selected: on,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => onChanged(value),
        child: Center(
          child: Text(
            label,
            maxLines: 1,
            style: TextStyle(
              fontFamily: context.tokens.textFont,
              fontSize: 16,
              color: on ? m.activeInk : m.controlInk,
            ),
          ),
        ),
      ),
    );
  }
}
