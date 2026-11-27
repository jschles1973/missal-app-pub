// A two- or three-position slider: a pill track whose thumb slides to the chosen label. Every
// view toggle uses it; the textured ThemedSwitch is for choosing the Mass (R6.8, Jason 2026-11-27).

import 'package:flutter/material.dart';

import '../../theme/materials.dart';

/// Tap a label, or drag the thumb, to move it there.
class SlideSwitch<T> extends StatelessWidget {
  const SlideSwitch({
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
    final n = choices.length;
    final at = choices.indexWhere((c) => c.$1 == selected);
    // The track is 40 tall; the labels' tap areas cover the full 48 (TalkBack).
    return SizedBox(
      height: 48,
      child: LayoutBuilder(
        builder: (context, box) => GestureDetector(
          onHorizontalDragEnd: (d) => _dragTo(d.localPosition.dx, box.maxWidth),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: m.edge, width: 1.5),
                  color: m.controlHi,
                ),
                child: AnimatedAlign(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  alignment: Alignment(n == 1 ? 0 : -1 + 2 * at / (n - 1), 0),
                  child: FractionallySizedBox(
                    widthFactor: 1 / n,
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: m.activeHi,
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
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: on ? m.activeInk : m.controlInk),
          ),
        ),
      ),
    );
  }
}
