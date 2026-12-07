// Play in English and Play in Latin under a prayer's title (R7.7, R7.10, task 12.2).
// The playing button reads Stop; leaving the prayer stops it.

import 'package:flutter/material.dart';

import '../../data/english_speech_file.dart';
import '../../data/respelling_rules.dart';
import '../../domain/english_speech.dart';
import '../../domain/latin_respelling.dart';
import '../../domain/latin_voices.dart';
import '../../domain/model.dart';
import '../../platform/speech.dart';
import '../../state/prayer_reader.dart';
import '../../state/settings.dart';
import '../../ui/widgets/surface/raised.dart';

/// The two Play buttons; Play in Latin only when the prayer has a Latin text.
class PrayerPlayButtons extends StatefulWidget {
  const PrayerPlayButtons({
    super.key,
    required this.prayer,
    required this.settings,
    this.speech,
  });

  final Prayer prayer;
  final Settings settings;

  /// The phone's speech; tests pass a stand-in.
  final Speech? speech;

  @override
  State<PrayerPlayButtons> createState() => _PrayerPlayButtonsState();
}

class _PrayerPlayButtonsState extends State<PrayerPlayButtons> {
  late final Speech _speech = widget.speech ?? Speech();
  PrayerReader? _reader;

  @override
  void initState() {
    super.initState();
    Future.wait([loadRespellingRules(), loadEnglishSpeech()]).then((r) {
      if (!mounted) return;
      final rules = r[0] as RespellingRules, english = r[1] as EnglishSpeech;
      setState(
        () =>
            _reader = PrayerReader(_speech, rules, english)
              ..addListener(_redraw),
      );
    });
  }

  void _redraw() => setState(() {});

  @override
  void dispose() {
    _reader
      ?..removeListener(_redraw)
      ..stop();
    super.dispose();
  }

  Future<void> _tap(PrayerLanguage language) async {
    final reader = _reader;
    if (reader == null) return;
    final voice = latinVoice(widget.settings.latinPrayerVoice);
    final english = reader.english.voice(widget.settings.englishPrayerVoice);
    if (reader.playing != language) {
      final missing = language == PrayerLanguage.latin
          ? !await _speech.hasLanguage(voice.locale)
          : !await _speech.hasVoice(english.name);
      if (missing) {
        if (mounted) {
          _missing(
            language == PrayerLanguage.latin
                ? '${voice.name} needs the phone’s ${voice.languageName} voice.'
                : 'The English voice needs Google’s US English voice data.',
          );
        }
        return;
      }
    }
    await reader.toggle(widget.prayer, language, voice, englishVoice: english);
  }

  // Never another voice in its place: the user gets the missing one (R20.3, R7.10).
  void _missing(String text) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text),
      action: SnackBarAction(label: 'Get it', onPressed: _speech.openSettings),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final playing = _reader?.playing;
    final hasLatin = widget.prayer.lines.any((l) => l.la.isNotEmpty);
    Widget button(PrayerLanguage l, String label) => OptionChip(
      key: Key('play-${l.name}'),
      label: playing == l ? 'Stop' : label,
      selected: playing == l,
      onTap: () => _tap(l),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          button(PrayerLanguage.english, 'Play in English'),
          if (hasLatin) button(PrayerLanguage.latin, 'Play in Latin'),
        ],
      ),
    );
  }
}
