// Reads a Library prayer aloud in English or Latin, a sentence at a time (R7.7, R7.10, task 12.1).
// English gets a named voice and the app's own pauses; a second tap or leaving stops it.

import 'package:flutter/foundation.dart';

import '../domain/english_speech.dart';
import '../domain/latin_respelling.dart';
import '../domain/latin_voices.dart';
import '../domain/model.dart';
import '../platform/speech.dart';

/// Which of the two Play buttons is playing.
enum PrayerLanguage { english, latin }

/// Plays one prayer and tells the buttons which language is playing.
class PrayerReader extends ChangeNotifier {
  PrayerReader(
    this.speech,
    this.rules,
    this.english, {
    Future<void> Function(Duration)? wait,
  }) : _wait = wait ?? Future<void>.delayed;

  final Speech speech;
  final RespellingRules rules;
  final EnglishSpeech english;
  final Future<void> Function(Duration) _wait;
  PrayerLanguage? playing;
  int _run = 0;

  /// Plays [prayer] in [language] with [voice] for Latin and [englishVoice], or stops it.
  Future<void> toggle(
    Prayer prayer,
    PrayerLanguage language,
    LatinVoice voice, {
    EnglishVoice? englishVoice,
  }) async {
    final run = ++_run, was = playing;
    final now = playing = was == language ? null : language;
    notifyListeners();
    if (was != null) await speech.stop();
    if (now == PrayerLanguage.latin) await _latin(run, prayer, voice);
    if (now == PrayerLanguage.english) {
      await _english(run, prayer, englishVoice ?? english.voice(null));
    }
  }

  /// Stops at once; the sentence being spoken is cut off.
  Future<void> stop() async {
    _run++;
    if (playing == null) return;
    playing = null;
    notifyListeners();
    await speech.stop();
  }

  Future<void> _latin(int run, Prayer prayer, LatinVoice voice) async {
    final text = prayer.lines.map((l) => l.la).where((t) => t.isNotEmpty);
    for (final s in sentences(text.join(' '))) {
      if (run != _run) return;
      await speech.say(
        rules.respellLine(s, voice.language),
        voice.locale,
        pitch: voice.pitch,
        speed: voice.speed,
      );
    }
    _done(run);
  }

  Future<void> _english(int run, Prayer prayer, EnglishVoice voice) async {
    for (final p in english.pieces(prayer.lines.map((l) => l.en))) {
      if (run != _run) return;
      await speech.say(p.text, english.locale, voice: voice.name);
      if (run != _run) return;
      if (p.pause > Duration.zero) await _wait(p.pause);
    }
    _done(run);
  }

  void _done(int run) {
    if (run != _run) return;
    playing = null;
    notifyListeners();
  }
}

/// Latin [text] cut into sentences at full stops, colons, semicolons, question and exclamation marks.
List<String> sentences(String text) => [
  for (final m in RegExp(r'[^.:;?!]+[.:;?!]*').allMatches(text))
    if (m.group(0)!.trim().isNotEmpty) m.group(0)!.trim(),
];
