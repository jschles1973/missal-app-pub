// Rosary sound settings (Jason 2026-12-16): how the phone reads and the voice's speed; ambient music, rain, water
// and wind chimes, each on/off with its own volume, and which music track.
import 'package:flutter/material.dart';

import '../../data/rosary_sounds.dart';
import '../../state/rosary_sound.dart';
import '../../ui/theme/tokens.dart';

class SoundPanel extends StatelessWidget {
  const SoundPanel({super.key, required this.sound, required this.sounds});
  final RosarySound sound;
  final RosarySounds sounds;

  static Future<void> show(BuildContext context, RosarySound sound) async {
    final sounds = await RosarySounds.load();
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => SoundPanel(sound: sound, sounds: sounds),
    );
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
      listenable: sound,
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
                    Expanded(child: Text('READ ALOUD', style: head)),
                    // an X to close the panel (Jason 2026-12-16)
                    IconButton(
                      key: const Key('sound-close'),
                      tooltip: 'Close',
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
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
