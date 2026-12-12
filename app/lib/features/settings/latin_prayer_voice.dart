// Settings' Latin prayer voices (R7.8, task M20): the prayer voice and the response voice, each
// opening the same voice list as the prayer screen, with its sample, Speed and Reverb.

import 'package:flutter/material.dart';

import '../../domain/latin_voice.dart';
import '../../state/latin_speech.dart';
import '../../state/settings.dart';
import '../../ui/widgets/surface/raised.dart';
import '../../ui/widgets/voice_list.dart';
import '../library/prayer_read_aloud.dart' show latinSample;

/// Two buttons, "Prayer voice: George" and "Response voice: Dora".
class LatinPrayerVoice extends StatefulWidget {
  const LatinPrayerVoice({super.key, required this.settings, this.latin});

  final Settings settings;

  /// The app's Latin speech; tests pass a stand-in.
  final Future<LatinSpeech> Function()? latin;

  @override
  State<LatinPrayerVoice> createState() => _LatinPrayerVoiceState();
}

class _LatinPrayerVoiceState extends State<LatinPrayerVoice> {
  LatinSpeech? _latin;

  @override
  void initState() {
    super.initState();
    (widget.latin ?? LatinSpeech.load)().then((l) {
      if (mounted) setState(() => _latin = l);
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    _latin?.stop();
    super.dispose();
  }

  Future<void> _open(LatinSpeech latin, bool response) async {
    final s = widget.settings;
    await showVoiceList(
      context,
      title: response ? 'Response voice (Latin)' : 'Prayer voice (Latin)',
      voices: [
        for (final v in latin.voices.voices) VoiceChoice(v.id, v.name, v.kind),
      ],
      selected: response ? s.latinResponseVoice : s.latinPrayerVoice,
      onPick: (id) => s.update(
        (x) => response ? x.latinResponseVoice = id : x.latinPrayerVoice = id,
      ),
      onSample: (id) async {
        await latin.stop();
        await latin.say(latinSample, latin.voices.byId(id), s.tuningOf(id));
      },
      tuning: s.tuningOf,
      onTune: (id, t) => s.update((x) => x.voiceTuning[id] = t),
    );
    await latin.stop();
  }

  @override
  Widget build(BuildContext context) {
    final latin = _latin, s = widget.settings;
    if (latin == null) return const SizedBox(height: 56);
    final v = latin.voices;
    final prayer = v.byId(s.latinPrayerVoice).name;
    final response = v
        .byId(s.latinResponseVoice, fallback: defaultResponseVoice)
        .name;
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Expanded(
            child: OptionChip(
              key: const Key('settings-prayer-voice'),
              label: 'Prayer voice: $prayer',
              selected: false,
              onTap: () => _open(latin, false),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: OptionChip(
              key: const Key('settings-response-voice'),
              label: 'Response voice: $response',
              selected: false,
              onTap: () => _open(latin, true),
            ),
          ),
        ],
      ),
    );
  }
}
