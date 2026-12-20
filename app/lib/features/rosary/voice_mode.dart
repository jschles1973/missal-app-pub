// AI Voice Mode (Jason 2026-12-18/20): Off | Leader | Full, the same control on the launch screen and in Rosary
// Settings, where a small red italic line under it says what the choice does. R23.14.
import 'package:flutter/material.dart';

import '../../state/rosary_sound.dart';
import '../../ui/theme/tokens.dart';

/// What each mode does, in Jason's words (2026-12-20).
const voiceModeNotes = {
  'off': 'No AI voice reading, user advances prayers.',
  'lead': 'AI reader leads, user responds and advances prayers.',
  'all': 'AI reads all and auto advances prayers.',
};

/// The chosen mode: off, lead or all.
String voiceModeOf(RosarySound s) =>
    !s.voiceOn ? 'off' : (s.mode == ReadMode.lead ? 'lead' : 'all');

class VoiceModeSwitch extends StatelessWidget {
  const VoiceModeSwitch({super.key, required this.sound, this.note = false});
  final RosarySound sound;
  final bool note; // Rosary Settings explains the choice below the switch

  @override
  Widget build(BuildContext context) {
    final t = context.tokens, mode = voiceModeOf(sound);
    final control = SegmentedButton<String>(
      key: const Key('voice-mode'),
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: 'off', label: Text('Off')),
        ButtonSegment(value: 'lead', label: Text('Leader')),
        ButtonSegment(value: 'all', label: Text('Full')),
      ],
      selected: {mode},
      onSelectionChanged: (v) => sound.update((s) {
        s.voiceOn = v.first != 'off';
        if (v.first == 'lead') s.mode = ReadMode.lead;
        if (v.first == 'all') s.mode = ReadMode.all;
      }),
    );
    if (!note) return control;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        control,
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            voiceModeNotes[mode]!,
            key: const Key('voice-mode-note'),
            style: TextStyle(
              fontFamily: t.textFont,
              fontSize: 13,
              fontStyle: FontStyle.italic,
              color: t.rubric,
            ),
          ),
        ),
      ],
    );
  }
}
