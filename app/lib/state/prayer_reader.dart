// Reads a Library prayer aloud a sentence at a time, and answers the six deck buttons (R7.7, R7.9,
// R7.10, task M20). Latin uses the app's own voices; English the phone's. The next sentence is made early.

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../domain/english_speech.dart';
import '../domain/latin_voice.dart';
import '../domain/model.dart';
import '../platform/speech.dart';
import 'latin_speech.dart';

/// Speaks one piece; the reader adds the pauses.
abstract class PieceVoice {
  Future<void> say(SpokenPiece piece);

  /// Starts making [piece] so it is ready when its turn comes.
  void prepare(SpokenPiece piece) {}
  Future<void> stop();
}

/// The app's Latin voices: the prayer voice, and the response voice for ℟ pieces (R7.9).
class LatinPieceVoice implements PieceVoice {
  LatinPieceVoice(this.speech, this.prayer, this.response, this.tuning);
  final LatinSpeech speech;
  final LatinVoice prayer, response;
  final VoiceTuning Function(String voice) tuning;

  LatinVoice _of(SpokenPiece p) => p.response ? response : prayer;

  @override
  Future<void> say(SpokenPiece p) =>
      speech.say(p.text, _of(p), tuning(_of(p).id));

  @override
  void prepare(SpokenPiece p) =>
      unawaited(speech.render(p.text, _of(p), tuning(_of(p).id)));

  @override
  Future<void> stop() => speech.stop();
}

/// The phone's English voices, by name (R7.10).
class EnglishPieceVoice implements PieceVoice {
  EnglishPieceVoice(this.speech, this.locale, this.prayer, this.response);
  final Speech speech;
  final String locale;
  final EnglishVoice prayer, response;

  @override
  Future<void> say(SpokenPiece p) =>
      speech.say(p.text, locale, voice: (p.response ? response : prayer).name);

  @override
  void prepare(SpokenPiece p) {}

  @override
  Future<void> stop() => speech.stop();
}

/// A prayer's lines to speak in Latin or English; ℟ lines marked only with [twoVoices].
List<SpokenLine> prayerLines(
  Prayer p, {
  required bool latin,
  required bool twoVoices,
}) => [
  for (final l in p.lines)
    (text: latin ? l.la : l.en, response: twoVoices && l.who == '℟'),
];

/// Plays the pieces from the current one; Stop keeps the place (R7.7).
class PrayerReader extends ChangeNotifier {
  PrayerReader({Future<void> Function(Duration)? wait})
    : _wait = wait ?? Future<void>.delayed;

  final Future<void> Function(Duration) _wait;
  List<SpokenPiece> _pieces = const [];
  PieceVoice? _voice;
  int _run = 0;

  /// The piece to play next, and whether it is playing.
  int at = 0;
  bool playing = false;

  /// The last failure to make or play a sentence, for the screen to show.
  Object? error;

  List<SpokenPiece> get pieces => _pieces;

  /// A new prayer, language or voice: stops and goes back to the start.
  Future<void> load(List<SpokenPiece> pieces, PieceVoice voice) async {
    await stop();
    _pieces = pieces;
    _voice = voice;
    at = 0;
    notifyListeners();
  }

  Future<void> play() async {
    final voice = _voice;
    if (playing || voice == null || _pieces.isEmpty) return;
    final run = ++_run;
    playing = true;
    error = null;
    if (at >= _pieces.length) at = 0;
    notifyListeners();
    while (run == _run && at < _pieces.length) {
      final p = _pieces[at];
      try {
        final said = voice.say(p);
        if (at + 1 < _pieces.length) voice.prepare(_pieces[at + 1]);
        await said;
      } catch (e) {
        if (run == _run) _finish(e);
        return;
      }
      if (run != _run) return;
      if (p.pause > Duration.zero) await _wait(p.pause);
      if (run != _run) return;
      at++;
      notifyListeners();
    }
    if (run == _run) _finish(null);
  }

  void _finish(Object? e) {
    playing = false;
    error = e;
    at = 0;
    notifyListeners();
  }

  /// Stops at once; the sentence being spoken is cut off and starts over on Play.
  Future<void> stop() async {
    _run++;
    if (!playing) return;
    playing = false;
    notifyListeners();
    await _voice?.stop();
  }

  /// Moves to piece [i], playing on from there if it was playing.
  Future<void> moveTo(int i) async {
    final was = playing;
    await stop();
    at = i.clamp(0, math.max(0, _pieces.length - 1));
    notifyListeners();
    if (was) unawaited(play());
  }

  Future<void> toStart() => moveTo(0);
  Future<void> back() => moveTo(at - 1);
  Future<void> forward() => moveTo(at + 1);
  Future<void> toEnd() => moveTo(_pieces.length - 1);
}
