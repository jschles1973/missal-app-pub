// Rosary sound settings (Jason 2026-12-16): how the phone reads, the voice's speed, the chant on/off and its volume.
import 'package:flutter/material.dart';

import '../../state/rosary_sound.dart';
import '../../ui/theme/tokens.dart';

class SoundPanel extends StatelessWidget {
  const SoundPanel({super.key, required this.sound});
  final RosarySound sound;

  static Future<void> show(BuildContext context, RosarySound sound) =>
      showModalBottomSheet<void>(
        context: context,
        builder: (_) => SoundPanel(sound: sound),
      );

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
    return ListenableBuilder(
      listenable: sound,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
              onSelectionChanged: (v) => sound.update((s) => s.mode = v.first),
            ),
            const SizedBox(height: 12),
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
            const SizedBox(height: 8),
            Text('CHANT', style: head),
            SwitchListTile(
              key: const Key('chant-on'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Soft Gregorian chant'),
              value: sound.chant,
              onChanged: (v) => sound.update((s) => s.chant = v),
            ),
            Text('Volume', style: TextStyle(color: t.ink)),
            Slider(
              key: const Key('chant-volume'),
              value: sound.volume,
              onChanged: sound.chant
                  ? (v) => sound.update((s) => s.volume = v)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
