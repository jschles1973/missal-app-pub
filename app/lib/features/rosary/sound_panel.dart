// Rosary sound settings (Jason 2026-12-16): how the phone reads and the voice's speed; ambient music, rain, water
// and wind chimes, each on/off with its own volume, and which music track.
import 'package:flutter/material.dart';

import '../../data/rosary_sounds.dart';
import '../../state/rosary_sound.dart';
import '../../ui/theme/tokens.dart';
import 'rosary_views.dart';

class SoundPanel extends StatelessWidget {
  const SoundPanel({
    super.key,
    required this.sound,
    required this.sounds,
    required this.preset,
    required this.onPreset,
  });
  final RosarySound sound;
  final RosarySounds sounds;
  final ValueNotifier<String> preset; // which rosary is drawn
  final ValueChanged<String> onPreset;

  static Future<void> show(
    BuildContext context,
    RosarySound sound, {
    required String preset,
    required ValueChanged<String> onPreset,
  }) async {
    final sounds = await RosarySounds.load();
    if (!context.mounted) return;
    final picked = ValueNotifier(preset);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SoundPanel(
        sound: sound,
        sounds: sounds,
        preset: picked,
        onPreset: (id) {
          picked.value = id;
          onPreset(id);
        },
      ),
    );
    picked.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final head = TextStyle(
      fontFamily: t.textFont,
      fontSize: 13,
      letterSpacing: 1.2,
      color: t.rubric,
      fontWeight: FontWeight.w600,
    );
    Widget layer(String k) => Row(
      children: [
        SizedBox(
          width: 118,
          child: Row(
            children: [
              Switch(
                key: Key('sound-$k'),
                value: sound.on[k]!,
                onChanged: (v) => sound.update((s) => s.on[k] = v),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(sounds.title(k), style: TextStyle(color: t.ink)),
              ),
            ],
          ),
        ),
        Expanded(
          child: Slider(
            key: Key('volume-$k'),
            value: sound.volume[k]!,
            onChanged: sound.on[k]!
                ? (v) => sound.update((s) => s.volume[k] = v)
                : null,
          ),
        ),
      ],
    );
    return ListenableBuilder(
      listenable: Listenable.merge([sound, preset]),
      builder: (context, _) => SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('ROSARY', style: head)),
                    // an X to close the panel (Jason 2026-12-16)
                    IconButton(
                      key: const Key('sound-close'),
                      tooltip: 'Close',
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                // which rosary is drawn (moved here from the start screen, Jason 2026-12-16)
                DropdownButton<String>(
                  key: const Key('rosary-preset'),
                  isExpanded: true,
                  value: preset.value,
                  items: [
                    for (final e in rosaryPresets.entries)
                      DropdownMenuItem(
                        value: e.key,
                        child: Text('${e.key}  ${e.value}', softWrap: false),
                      ),
                  ],
                  onChanged: (id) => id == null ? null : onPreset(id),
                ),
                const SizedBox(height: 12),
                Text('READ ALOUD', style: head),
                const SizedBox(height: 8),
                SegmentedButton<ReadMode>(
                  key: const Key('read-mode'),
                  segments: const [
                    ButtonSegment(
                      value: ReadMode.all,
                      label: Text('Reads everything'),
                    ),
                    ButtonSegment(
                      value: ReadMode.lead,
                      label: Text('Leads, you respond'),
                    ),
                  ],
                  selected: {sound.mode},
                  onSelectionChanged: (v) =>
                      sound.update((s) => s.mode = v.first),
                ),
                const SizedBox(height: 8),
                Text('Voice speed', style: TextStyle(color: t.ink)),
                Slider(
                  key: const Key('voice-speed'),
                  min: 0.5,
                  max: 1.2,
                  divisions: 14,
                  value: sound.speed,
                  label: '${(sound.speed * 100).round()}%',
                  onChanged: (v) => sound.update((s) => s.speed = v),
                ),
                Text('SOUNDS', style: head),
                const SizedBox(height: 4),
                for (final k in soundLayers) layer(k),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: DropdownButton<String>(
                    key: const Key('music-track'),
                    isExpanded: true,
                    value: sound.track,
                    items: [
                      for (final (id, title) in sounds.music)
                        DropdownMenuItem(value: id, child: Text(title)),
                    ],
                    onChanged: (v) =>
                        v == null ? null : sound.update((s) => s.track = v),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
