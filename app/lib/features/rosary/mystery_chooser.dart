// "Choose the Mysteries" (Jason 2026-12-16): before the opening prayers, four cards (Joyful, Luminous, Sorrowful,
// Glorious), each with its first mystery's picture; today's group is picked first; Begin Rosary starts. R23.
import 'package:flutter/material.dart';

import '../../data/rosary_mysteries.dart';
import '../../domain/rosary/rosary_steps.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/surface/ornaments.dart';
import '../../ui/widgets/surface/raised.dart';
import 'title_box.dart';

class MysteryChooser extends StatelessWidget {
  const MysteryChooser({
    super.key,
    required this.mysteries,
    required this.group,
    required this.onPick,
    required this.onBegin,
    required this.onClosing,
    required this.onSelectRosary,
  });
  final RosaryMysteries mysteries;
  final MysteryGroup group;
  final ValueChanged<MysteryGroup> onPick;
  final VoidCallback onBegin, onClosing, onSelectRosary;

  static const order = [
    MysteryGroup.joyful,
    MysteryGroup.luminous,
    MysteryGroup.sorrowful,
    MysteryGroup.glorious,
  ];

  @override
  Widget build(BuildContext context) {
    final t = context.tokens, m = context.material;
    Widget card(MysteryGroup g) {
      final on = g == group;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Container(
            // the picked group: a gold ring over the card and a soft gold glow around it
            foregroundDecoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: on ? m.edge : Colors.transparent,
                width: 3,
              ),
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                if (on)
                  BoxShadow(
                    color: m.edge.withValues(alpha: 0.7),
                    blurRadius: 14,
                  ),
              ],
            ),
            child: RaisedSurface(
              key: Key('mysteries-${g.name}'),
              onTap: () => onPick(g),
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(width: double.infinity),
                  Text(
                    mysteries.title(g).split(' ')[1],
                    style: TextStyle(
                      fontFamily: t.textFont,
                      fontSize: 21,
                      color: on ? t.rubric : t.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  MysteryFrame(asset: mysteries.mystery(g, 1).picture),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: t.paper.withValues(alpha: 0.92),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 18, 14, 18),
          child: Column(
            children: [
              Text(
                'Choose the Mysteries',
                style: TextStyle(
                  fontFamily: t.textFont,
                  fontSize: 26,
                  color: t.ink,
                ),
              ),
              const SizedBox(height: 8),
              const MarkedDivider(),
              const SizedBox(height: 8),
              // the rosary's own options, normal size, in a row (Jason 2026-12-16)
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  OutlinedButton(
                    key: const Key('opening-prayers'),
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Opening prayer choices come later.'),
                      ),
                    ),
                    child: const Text('Opening prayers'),
                  ),
                  OutlinedButton(
                    key: const Key('closing-prayers'),
                    onPressed: onClosing,
                    child: const Text('Closing prayers'),
                  ),
                  OutlinedButton(
                    key: const Key('select-rosary'),
                    onPressed: onSelectRosary,
                    child: const Text('Select rosary'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Row(children: [card(order[0]), card(order[1])]),
                      Row(children: [card(order[2]), card(order[3])]),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ActionButton(
                key: const Key('begin-rosary'),
                label: 'Begin Rosary',
                onTap: onBegin,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The big raised button with the theme's mark on each side, as Begin Mass (R22.7).
class ActionButton extends StatelessWidget {
  const ActionButton({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens, m = context.material;
    return RaisedSurface(
      role: SurfaceRole.action,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ThemeMarkIcon(mark: m.mark, color: m.markColor),
          const SizedBox(width: 16),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: t.textFont,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: m.actionInk,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          ThemeMarkIcon(mark: m.mark, color: m.markColor, mirror: true),
        ],
      ),
    );
  }
}
