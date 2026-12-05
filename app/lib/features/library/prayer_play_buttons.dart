// Play in English and Play in Latin under a prayer's title (R7.7, task 12.2).
// The playing button reads Stop; leaving the prayer stops it.

import 'package:flutter/material.dart';

import '../../data/respelling_rules.dart';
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
    loadRespellingRules().then((rules) {
      if (!mounted) return;
      setState(
        () => _reader = PrayerReader(_speech, rules)..addListener(_redraw),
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
    if (language == PrayerLanguage.latin &&
        reader.playing != language &&
        !await _speech.hasLanguage(voice.locale)) {
      if (mounted) _missing(voice);
      return;
    }
    await reader.toggle(widget.prayer, language, voice);
  }

  void _missing(LatinVoice voice) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        '${voice.name} needs the phone’s ${voice.languageName} voice.',
      ),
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
