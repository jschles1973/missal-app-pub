// The four mystery groups as cards (Jason 2026-12-18): on the launch screen and, since Build 28, above Begin Again?
// at the end of the rosary (Jason 2026-12-20). R23.2, R23.15.
import 'package:flutter/material.dart';

import '../../data/rosary_mysteries.dart';
import '../../domain/rosary/rosary_steps.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/raised.dart';
import 'customize_icon.dart';
import 'title_box.dart';

class MysteryCards extends StatelessWidget {
  const MysteryCards({
    super.key,
    required this.mysteries,
    required this.group,
    required this.onPick,
  });
  final RosaryMysteries mysteries;
  final MysteryGroup group;
  final ValueChanged<MysteryGroup> onPick;

  /// Joyful, Luminous, Sorrowful, Glorious, as the launch screen has always shown them.
  static const order = [
    MysteryGroup.joyful,
    MysteryGroup.luminous,
    MysteryGroup.sorrowful,
    MysteryGroup.glorious,
  ];

  @override
  Widget build(BuildContext context) => Row(
    children: [for (final g in order) Expanded(child: _card(context, g))],
  );

  /// A mystery group: its name over its first mystery's picture; the chosen one ringed, its name red, underlined.
  Widget _card(BuildContext context, MysteryGroup g) {
    final t = context.tokens, m = context.material, on = g == group;
    final dark = m.cardHi.computeLuminance() < 0.35;
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Container(
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: on ? rosarySelectionColor : Colors.transparent,
            width: 3,
          ),
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            if (on)
              BoxShadow(
                color: rosarySelectionColor.withValues(alpha: 0.65),
                blurRadius: 10,
              ),
          ],
        ),
        child: RaisedSurface(
          key: Key('mysteries-${g.name}'),
          onTap: () => onPick(g),
          radius: 11,
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
          child: Column(
            children: [
              const SizedBox(width: double.infinity),
              Text(
                mysteries.title(g).split(' ')[1],
                maxLines: 1,
                overflow: TextOverflow.visible,
                softWrap: false,
                style: TextStyle(
                  fontFamily: t.textFont,
                  fontSize: 15,
                  color: on ? (dark ? m.edge : t.rubric) : m.cardInk,
                  decoration: on ? TextDecoration.underline : null,
                  decorationColor: on ? (dark ? m.edge : t.rubric) : null,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: 58,
                child: FittedBox(
                  child: MysteryFrame(asset: mysteries.mystery(g, 1).picture),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
