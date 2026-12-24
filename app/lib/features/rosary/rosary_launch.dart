// The Rosary's launch screen (Jason 2026-12-17/18/21, style guide §9), on one phone screen without scrolling: Choose
// Mysteries and Prayers (four cards, Mystery art, Prayers: Opening / Closing), Choose Rosary and Reading Options
// (rosary strip ‹ › expand + AI Voice Mode: Off | Leader | Full), More Settings, Begin / Continue Rosary. R23.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../data/rosary_mysteries.dart';
import '../../domain/rosary/rosary_steps.dart';
import '../../state/rosary_custom_store.dart';
import '../../state/rosary_sound.dart';
import '../../ui/theme/materials.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/launch.dart';
import '../../ui/widgets/surface/background.dart';
import '../../ui/widgets/surface/footer.dart';
import '../../ui/widgets/surface/ornaments.dart';
import '../../ui/widgets/surface/raised.dart';
import 'action_button.dart';
import 'custom_renders.dart';
import 'mystery_cards.dart';
import 'rosary_custom_screen.dart';
import 'rosary_picker_window.dart';
import 'rosary_viewer_screen.dart';
import 'rosary_views.dart';
import 'voice_mode.dart';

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
    this.onContinue,
    required this.sound,
    required this.onSettings,
  });
  final RosarySound sound;
  final VoidCallback onSettings;
  final VoidCallback? onContinue; // an unfinished rosary is saved (R23.16)
  final RosaryMysteries mysteries;
  final MysteryGroup group;
  final ValueChanged<MysteryGroup> onPick;
  final String preset;
  final ValueChanged<String> onPreset;
  final bool dark;
  final VoidCallback onOpening, onClosing, onBegin;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ThemedBackground(child: SizedBox.expand()),
      const FooterWatermark(),
      ListenableBuilder(
        listenable: sound,
        builder: (context, _) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const LaunchHeading('Choose Mysteries and Prayers', bottom: 8),
              MysteryCards(mysteries: mysteries, group: group, onPick: onPick),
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
              const LaunchDivider(space: 10),
              const LaunchHeading(
                'Choose Rosary and Reading Options',
                singleLine: true,
                bottom: 8,
              ),
              _rosaryCard(context),
              _labelled(
                context,
                'AI Voice Mode',
                VoiceModeSwitch(sound: sound),
                labelWidth: 122,
              ),
              const LaunchDivider(space: 8),
              ActionButton(
                key: const Key('rosary-more-settings'),
                label: 'More Settings',
                onTap: onSettings,
              ),
              const SizedBox(height: 8),
              _beginButtons(),
            ],
          ),
        ),
      ),
    ],
  );

  /// Begin Rosary, and beside it Continue Previous Rosary when one was left unfinished (Jason 2026-12-20).
  Widget _beginButtons() {
    final begin = ActionButton(
      key: const Key('begin-rosary'),
      label: 'Begin Rosary',
      onTap: onBegin,
      twoLines: onContinue != null,
    );
    final go = onContinue;
    if (go == null) return begin;
    return Row(
      children: [
        Expanded(child: begin),
        const SizedBox(width: 10),
        Expanded(
          child: ActionButton(
            key: const Key('continue-rosary'),
            label: 'Continue Previous Rosary',
            onTap: go,
            twoLines: true,
          ),
        ),
      ],
    );
  }

  /// A label at the left and its control beside it (Jason's inline labels).
  Widget _labelled(
    BuildContext context,
    String label,
    Widget child, {
    double labelWidth = 104,
  }) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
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
      height: 44,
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
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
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
    Widget miniBtn(String key, String tip, IconData icon, VoidCallback onTap) =>
        Material(
          color: m.cardHi.withValues(alpha: 0.9),
          shape: RoundedRectangleBorder(
            side: BorderSide(color: m.edge),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Tooltip(
            message: tip,
            child: InkWell(
              key: Key(key),
              borderRadius: BorderRadius.circular(6),
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Icon(icon, size: 17, color: m.cardInk),
              ),
            ),
          ),
        );
    return Stack(
      children: [
        RaisedSurface(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
          child: SizedBox(
            height: 76,
            child: Row(
              children: [
                arrow('rosary-prev', 'Previous rosary', Icons.chevron_left, -1),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 10, right: 6),
                    child: _LaunchStrip(preset: preset),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: arrow(
                    'rosary-next',
                    'Next rosary',
                    Icons.chevron_right,
                    1,
                  ),
                ),
              ],
            ),
          ),
        ),
        const Positioned.fill(
          child: IgnorePointer(child: CornerOrnaments(card: true)),
        ),
        // Popup picker, full-screen viewer, and customize buttons inline at top-right (Jason 2026-12-24, Build 35).
        Positioned(
          top: 6,
          right: 6,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              miniBtn(
                'rosary-expand',
                'Choose rosary window',
                Icons.open_in_full,
                () => RosaryPickerWindow.show(
                  context,
                  preset: preset,
                  onPreset: onPreset,
                  dark: dark,
                ),
              ),
              const SizedBox(width: 4),
              miniBtn(
                'rosary-launch-full-screen',
                'Full screen',
                Icons.fullscreen,
                () => RosaryViewerScreen.open(
                  context,
                  preset,
                  onPreset: onPreset,
                ),
              ),
              const SizedBox(width: 4),
              miniBtn(
                'rosary-launch-customize',
                'Customize rosary',
                Icons.edit_square,
                () => RosaryCustomScreen.open(context, preset),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Launch strip: static strip.webp by default, or live rendered custom strip whenever customized (R23.21).
class _LaunchStrip extends StatefulWidget {
  const _LaunchStrip({required this.preset});
  final String preset;

  @override
  State<_LaunchStrip> createState() => _LaunchStripState();
}

class _LaunchStripState extends State<_LaunchStrip> {
  ui.Image? _live;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    RosaryCustomStore.instance.addListener(_sync);
    _sync();
  }

  @override
  void didUpdateWidget(_LaunchStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preset != widget.preset) _sync();
  }

  void _sync() {
    final c = RosaryCustomStore.instance.forRosary(widget.preset);
    final g = ++_gen;
    if (c.isEmpty) {
      if (_live != null && mounted) setState(() => _live = null);
      return;
    }
    final hit = CustomRosaryRenders.cachedStrip(widget.preset, c);
    if (hit != null) {
      if (mounted) setState(() => _live = hit);
      return;
    }
    CustomRosaryRenders.strip(widget.preset, c)
        .then((img) {
          if (mounted && g == _gen) setState(() => _live = img);
        })
        .catchError((Object _) {});
  }

  @override
  void dispose() {
    RosaryCustomStore.instance.removeListener(_sync);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final img = _live;
    if (img != null) {
      return RawImage(
        key: Key('rosary-strip-${widget.preset}'),
        image: img,
        fit: BoxFit.contain,
      );
    }
    return Image.asset(
      'assets/rosary/${widget.preset}/strip.webp',
      key: Key('rosary-strip-${widget.preset}'),
      fit: BoxFit.contain,
      gaplessPlayback: true,
    );
  }
}
