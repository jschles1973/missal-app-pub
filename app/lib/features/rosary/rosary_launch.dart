// The Rosary's launch screen (Jason 2026-12-17, style guide §9): Choose the Mysteries (four cards in a row),
// Choose Prayers (opening, closing), Choose the Rosary (ornamented card: drop-down, picture, ‹ ›), Begin Rosary. R23.
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/rosary_mysteries.dart';
import '../../domain/rosary/rosary_steps.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/launch.dart';
import '../../ui/widgets/surface/background.dart';
import '../../ui/widgets/surface/footer.dart';
import '../../ui/widgets/surface/ornaments.dart';
import '../../ui/widgets/surface/raised.dart';
import 'action_button.dart';
import 'rosary_views.dart';
import 'title_box.dart';

class RosaryLaunch extends StatelessWidget {
  const RosaryLaunch({
    super.key,
    required this.mysteries,
    required this.group,
    required this.onPick,
    required this.preset,
    required this.onPreset,
    required this.dark,
    required this.onOpening,
    required this.onClosing,
    required this.onBegin,
  });
  final RosaryMysteries mysteries;
  final MysteryGroup group;
  final ValueChanged<MysteryGroup> onPick;
  final String preset;
  final ValueChanged<String> onPreset;
  final bool dark;
  final VoidCallback onOpening, onClosing, onBegin;

  static const order = [
    MysteryGroup.joyful,
    MysteryGroup.luminous,
    MysteryGroup.sorrowful,
    MysteryGroup.glorious,
  ];

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ThemedBackground(child: SizedBox.expand()),
      const FooterWatermark(),
      SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const LaunchHeading('Choose the Mysteries'),
            Row(
              children: [
                for (final g in order) Expanded(child: _mystery(context, g)),
              ],
            ),
            const LaunchDivider(),
            const LaunchHeading('Choose Prayers'),
            Row(
              children: [
                Expanded(
                  child: _prayers(
                    context,
                    'opening',
                    'Opening prayers',
                    onOpening,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _prayers(
                    context,
                    'closing',
                    'Closing prayers',
                    onClosing,
                  ),
                ),
              ],
            ),
            const LaunchDivider(),
            const LaunchHeading('Choose the Rosary'),
            _rosaryCard(context),
            const LaunchDivider(),
            ActionButton(
              key: const Key('begin-rosary'),
              label: 'Begin Rosary',
              onTap: onBegin,
            ),
            // the foot picture keeps the bottom of the page, as on the Mass launch screen
            SizedBox(height: MediaQuery.sizeOf(context).height * .2),
          ],
        ),
      ),
    ],
  );

  /// A mystery group: its name over its first mystery's picture; the chosen one ringed, its name red, underlined.
  Widget _mystery(BuildContext context, MysteryGroup g) {
    final t = context.tokens, m = context.material, on = g == group;
    final dark = m.cardHi.computeLuminance() < 0.35;
    return Padding(
      padding: const EdgeInsets.all(3),
      child: Container(
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: on ? m.edge : Colors.transparent,
            width: 2.5,
          ),
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            if (on)
              BoxShadow(color: m.edge.withValues(alpha: 0.6), blurRadius: 10),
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

  /// Opening or Closing prayers: praying hands with the sun or the moon, in the theme's ink.
  Widget _prayers(
    BuildContext context,
    String which,
    String label,
    VoidCallback onTap,
  ) {
    final t = context.tokens, m = context.material;
    return RaisedSurface(
      key: Key('$which-prayers'),
      role: SurfaceRole.control,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            'assets/rosary/icons/icon-prayers-$which.png',
            width: 30,
            height: 30,
            color: m.controlInk,
            colorBlendMode: BlendMode.srcIn,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: t.textFont,
                fontSize: 17,
                color: m.controlInk,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The chosen rosary: a drop-down with every name, its picture, and ‹ › to step through them.
  Widget _rosaryCard(BuildContext context) {
    final t = context.tokens, m = context.material;
    final ids = rosaryPresets.keys.toList(), i = ids.indexOf(preset);
    void step(int d) => onPreset(ids[(i + d + ids.length) % ids.length]);
    return Stack(
      children: [
        RaisedSurface(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 14),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: m.edge),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    key: const Key('rosary-preset'),
                    isExpanded: true,
                    value: preset,
                    style: TextStyle(
                      fontFamily: t.textFont,
                      fontSize: 18,
                      color: m.cardInk,
                    ),
                    items: [
                      for (final e in rosaryPresets.entries)
                        DropdownMenuItem(
                          value: e.key,
                          child: Text('${e.value} (${e.key})', softWrap: false),
                        ),
                    ],
                    onChanged: (id) => id == null ? null : onPreset(id),
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  IconButton(
                    key: const Key('rosary-prev'),
                    tooltip: 'Previous rosary',
                    icon: const Icon(Icons.chevron_left, size: 34),
                    color: m.cardInk,
                    onPressed: () => step(-1),
                  ),
                  Expanded(
                    // the rosary at full size, its hand cut off below with a fade, so Begin Rosary fits (Jason)
                    child: SizedBox(
                      height: 190,
                      child: ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: (r) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.9, 1],
                          colors: [Colors.white, Colors.transparent],
                        ).createShader(r),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Image.asset(
                            'assets/rosary/$preset/thumb_${dark ? 'dark' : 'light'}.webp',
                            width: 150,
                            fit: BoxFit.fitWidth,
                            alignment: Alignment.topCenter,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => SvgPicture.asset(
                              'assets/rosary/icons/icon-rosary.svg',
                              colorFilter: ColorFilter.mode(
                                m.cardMuted,
                                BlendMode.srcIn,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('rosary-next'),
                    tooltip: 'Next rosary',
                    icon: const Icon(Icons.chevron_right, size: 34),
                    color: m.cardInk,
                    onPressed: () => step(1),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Positioned.fill(child: CornerOrnaments(card: true)),
      ],
    );
  }
}
