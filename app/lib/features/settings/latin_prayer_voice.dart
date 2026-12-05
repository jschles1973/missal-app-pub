// Settings' "Latin prayer voice": the six voices by name, each with a sample (R7.8, task 12.2).
// A voice whose phone language is missing says so and opens the phone's speech settings (R20.3).

import 'package:flutter/material.dart';

import '../../data/respelling_rules.dart';
import '../../domain/latin_voices.dart';
import '../../platform/speech.dart';
import '../../state/settings.dart';

const _sample = 'Dóminus vobíscum. Et cum spíritu tuo.';

/// The six voices as a radio list; the speaker button plays the sample.
class LatinPrayerVoice extends StatefulWidget {
  const LatinPrayerVoice({super.key, required this.settings, this.speech});

  final Settings settings;

  /// The phone's speech; tests pass a stand-in.
  final Speech? speech;

  @override
  State<LatinPrayerVoice> createState() => _LatinPrayerVoiceState();
}

class _LatinPrayerVoiceState extends State<LatinPrayerVoice> {
  late final Speech _speech = widget.speech ?? Speech();
  final _missing = <String>{};

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    for (final v in latinVoices) {
      if (!await _speech.hasLanguage(v.locale)) _missing.add(v.locale);
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  Future<void> _play(LatinVoice v) async {
    final rules = await loadRespellingRules();
    await _speech.stop();
    await _speech.say(
      rules.respellLine(_sample, v.language),
      v.locale,
      pitch: v.pitch,
      speed: v.speed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settings;
    return RadioGroup<String>(
      groupValue: latinVoice(s.latinPrayerVoice).id,
      onChanged: (id) => s.update((x) => x.latinPrayerVoice = id!),
      child: Column(
        children: [
          for (final v in latinVoices)
            RadioListTile<String>(
              key: Key('latin-voice-${v.id}'),
              value: v.id,
              title: Text(v.name),
              subtitle: Text(
                _missing.contains(v.locale)
                    ? 'Needs the phone’s ${v.languageName} voice: tap the speaker to get it'
                    : '${v.male ? 'Man' : 'Woman'}, from the phone’s ${v.languageName} voice',
              ),
              secondary: IconButton(
                key: Key('latin-voice-play-${v.id}'),
                tooltip: 'Hear ${v.name}',
                icon: const Icon(Icons.volume_up_outlined),
                onPressed: () => _missing.contains(v.locale)
                    ? _speech.openSettings()
                    : _play(v),
              ),
            ),
        ],
      ),
    );
  }
}
