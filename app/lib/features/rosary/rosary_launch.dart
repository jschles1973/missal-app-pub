// The Rosary's launch screen (Jason 2026-12-17/18, style guide §9), on one phone screen without scrolling: Choose
// Mysteries and Prayers (four cards, Mystery art, Prayers: Opening / Closing), Choose the Rosary (its opening laid
// on its side, ‹ ›, expand), Reading Options (AI Voice Mode: Off | Leader | Full), More Settings, Begin Rosary. R23.
import 'package:flutter/material.dart';

import '../../data/rosary_mysteries.dart';
import '../../domain/rosary/rosary_steps.dart';
import '../../state/rosary_sound.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/launch.dart';
import '../../ui/widgets/surface/background.dart';
import '../../ui/widgets/surface/footer.dart';
import '../../ui/widgets/surface/ornaments.dart';
import '../../ui/widgets/surface/raised.dart';
import 'action_button.dart';
import 'rosary_picker_window.dart';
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
    required this.sound,
    required this.onSettings,
  });
  final RosarySound sound;
  final VoidCallback onSettings;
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
      ListenableBuilder(
        listenable: sound,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LaunchHeading('Choose Mysteries and Prayers'),
              Row(
                children: [
                  for (final g in order) Expanded(child: _mystery(context, g)),
                ],
              ),
              _labelled(context, 'Mystery art', _art(context)),
              _labelled(
                context,
                'Prayers',
                Row(
                  children: [
                    Expanded(
                      child: _prayers(context, 'opening', 'Opening', onOpening),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _prayers(context, 'closing', 'Closing', onClosing),
                    ),
                  ],
                ),
              ),
              const LaunchDivider(),
              const LaunchHeading('Choose the Rosary'),
              _rosaryCard(context),
              const LaunchDivider(),
              const LaunchHeading('Reading Options'),
              _labelled(context, 'AI Voice Mode', _voice(), labelWidth: 122),
              const LaunchDivider(),
              ActionButton(
                key: const Key('rosary-more-settings'),
                label: 'More Settings',
                onTap: onSettings,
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
    ],
  );

  /// A label at the left and its control beside it (Jason's inline labels).
  Widget _labelled(
    BuildContext context,
    String label,
    Widget child, {
    double labelWidth = 104,
  }) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          SizedBox(
            width: labelWidth,
            child: Text(
              label,
              style: TextStyle(
                fontFamily: t.textFont,
                fontSize: 17,
                color: t.ink,
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }

  /// Where the mystery's painting shows: the same saved setting as in the rosary settings.
  Widget _art(BuildContext context) {
    final t = context.tokens, m = context.material;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: m.edge),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<MysteryArt>(
          key: const Key('launch-mystery-art'),
          isExpanded: true,
          value: sound.art,
          style: TextStyle(fontFamily: t.textFont, fontSize: 17, color: t.ink),
          items: const [
            DropdownMenuItem(value: MysteryArt.framed, child: Text('Framed')),
            DropdownMenuItem(value: MysteryArt.card, child: Text('Title card')),
            DropdownMenuItem(
              value: MysteryArt.page,
              child: Text('Full screen'),
            ),
          ],
          onChanged: (v) => v == null ? null : sound.update((s) => s.art = v),
        ),
      ),
    );
  }

  /// AI Voice Mode (Jason 2026-12-18): Off = silent, the forward button moves on; Leader; Full.
  Widget _voice() => SegmentedButton<String>(
    key: const Key('voice-mode'),
    showSelectedIcon: false,
    segments: const [
      ButtonSegment(value: 'off', label: Text('Off')),
      ButtonSegment(value: 'lead', label: Text('Leader')),
      ButtonSegment(value: 'all', label: Text('Full')),
    ],
    selected: {
      !sound.voiceOn ? 'off' : (sound.mode == ReadMode.lead ? 'lead' : 'all'),
    },
    onSelectionChanged: (v) => sound.update((s) {
      s.voiceOn = v.first != 'off';
      if (v.first == 'lead') s.mode = ReadMode.lead;
      if (v.first == 'all') s.mode = ReadMode.all;
    }),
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

  /// The chosen rosary's opening on its side (Jason 2026-12-18): crucifix, five beads, medal; ‹ › and expand.
  Widget _rosaryCard(BuildContext context) {
    final m = context.material;
    final ids = rosaryPresets.keys.toList(), i = ids.indexOf(preset);
    void step(int d) => onPreset(ids[(i + d + ids.length) % ids.length]);
    Widget arrow(String key, String tip, IconData icon, int d) => IconButton(
      key: Key(key),
      tooltip: tip,
      icon: Icon(icon, size: 34),
      color: m.cardInk,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 32, minHeight: 48),
      onPressed: () => step(d),
    );
    return Stack(
      children: [
        RaisedSurface(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
          child: SizedBox(
            height: 80,
            child: Row(
              children: [
                arrow('rosary-prev', 'Previous rosary', Icons.chevron_left, -1),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 22),
                    child: Image.asset(
                      'assets/rosary/$preset/strip.webp',
                      key: Key('rosary-strip-$preset'),
                      fit: BoxFit.contain,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
                arrow('rosary-next', 'Next rosary', Icons.chevron_right, 1),
              ],
            ),
          ),
        ),
        const Positioned.fill(
          child: IgnorePointer(child: CornerOrnaments(card: true)),
        ),
        Positioned(
          top: 6,
          right: 6,
          child: Material(
            color: m.cardHi.withValues(alpha: 0.9),
            shape: RoundedRectangleBorder(
              side: BorderSide(color: m.edge),
              borderRadius: BorderRadius.circular(6),
            ),
            child: InkWell(
              key: const Key('rosary-expand'),
              onTap: () => RosaryPickerWindow.show(
                context,
                preset: preset,
                onPreset: onPreset,
                dark: dark,
              ),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Icon(Icons.open_in_full, size: 18, color: m.cardInk),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
