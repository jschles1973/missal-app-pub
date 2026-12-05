// Reads a Library prayer aloud in English or Latin, a sentence at a time (R7.7, task 12.1).
// A second tap or leaving the prayer stops it; only one prayer plays at once.

import 'package:flutter/foundation.dart';

import '../domain/latin_respelling.dart';
import '../domain/latin_voices.dart';
import '../domain/model.dart';
import '../platform/speech.dart';

/// Which of the two Play buttons is playing.
enum PrayerLanguage { english, latin }

/// Plays one prayer and tells the buttons which language is playing.
class PrayerReader extends ChangeNotifier {
  PrayerReader(this.speech, this.rules);

  final Speech speech;
  final RespellingRules rules;
  PrayerLanguage? playing;
  int _run = 0;

  /// Plays [prayer] in [language] with [voice] for Latin, or stops it if that is playing.
  Future<void> toggle(
    Prayer prayer,
    PrayerLanguage language,
    LatinVoice voice,
  ) async {
    final run = ++_run, was = playing;
    playing = was == language ? null : language;
    notifyListeners();
    if (was != null) await speech.stop();
    if (playing != null) await _play(run, prayer, language, voice);
  }

  /// Stops at once; the sentence being spoken is cut off.
  Future<void> stop() async {
    _run++;
    if (playing == null) return;
    playing = null;
    notifyListeners();
    await speech.stop();
  }

  Future<void> _play(
    int run,
    Prayer prayer,
    PrayerLanguage language,
    LatinVoice voice,
  ) async {
    final latin = language == PrayerLanguage.latin;
    final text = prayer.lines
        .map((l) => latin ? l.la : l.en)
        .where((t) => t.isNotEmpty);
    for (final s in sentences(text.join(' '))) {
      if (run != _run) return;
      if (latin) {
        await speech.say(
          rules.respellLine(s, voice.language),
          voice.locale,
          pitch: voice.pitch,
          speed: voice.speed,
        );
      } else {
        await speech.say(s, 'en-US');
      }
    }
    if (run == _run) {
      playing = null;
      notifyListeners();
    }
  }
}

/// [text] cut into sentences at full stops, colons, semicolons, question and exclamation marks.
List<String> sentences(String text) => [
  for (final m in RegExp(r'[^.:;?!]+[.:;?!]*').allMatches(text))
    if (m.group(0)!.trim().isNotEmpty) m.group(0)!.trim(),
];
