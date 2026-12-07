// Settings' "English prayer voice": Google's offline man and woman, each with a sample (R7.10).
// A voice missing from the phone says so and opens the phone's speech settings (R20.3).

import 'package:flutter/material.dart';

import '../../data/english_speech_file.dart';
import '../../domain/english_speech.dart';
import '../../platform/speech.dart';
import '../../state/settings.dart';

const _sample =
    'Glory be to the Father, and to the Son, and to the Holy Spirit.';

/// The English voices as a radio list; the speaker button plays the sample.
class EnglishPrayerVoice extends StatefulWidget {
  const EnglishPrayerVoice({super.key, required this.settings, this.speech});

  final Settings settings;

  /// The phone's speech; tests pass a stand-in.
  final Speech? speech;

  @override
  State<EnglishPrayerVoice> createState() => _EnglishPrayerVoiceState();
}

class _EnglishPrayerVoiceState extends State<EnglishPrayerVoice> {
  late final Speech _speech = widget.speech ?? Speech();
  EnglishSpeech? _english;
  final _missing = <String>{};

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final english = await loadEnglishSpeech();
    for (final v in english.voices) {
      if (!await _speech.hasVoice(v.name)) _missing.add(v.name);
    }
    if (mounted) setState(() => _english = english);
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  Future<void> _play(EnglishSpeech english, EnglishVoice v) async {
    await _speech.stop();
    await _speech.say(english.respell(_sample), english.locale, voice: v.name);
  }

  @override
  Widget build(BuildContext context) {
    final english = _english, s = widget.settings;
    if (english == null) return const SizedBox(height: 56);
    return RadioGroup<String>(
      groupValue: english.voice(s.englishPrayerVoice).id,
      onChanged: (id) => s.update((x) => x.englishPrayerVoice = id!),
      child: Column(
        children: [
          for (final v in english.voices)
            RadioListTile<String>(
              key: Key('english-voice-${v.id}'),
              value: v.id,
              title: Text(v.label),
              subtitle: Text(
                _missing.contains(v.name)
                    ? 'Needs Google’s US English voice data: tap the speaker to get it'
                    : 'Google’s US English voice, on the phone',
              ),
              secondary: IconButton(
                key: Key('english-voice-play-${v.id}'),
                tooltip: 'Hear ${v.label}',
                icon: const Icon(Icons.volume_up_outlined),
                onPressed: () => _missing.contains(v.name)
                    ? _speech.openSettings()
                    : _play(english, v),
              ),
            ),
        ],
      ),
    );
  }
}
