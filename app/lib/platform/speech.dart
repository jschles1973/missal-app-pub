// Read-aloud voices (R23 Speech A): the phone's own text-to-speech (flutter_tts, restored from Build 10's speech.dart);
// on the Beelink, speech-dispatcher (spd-say); in tests a stand-in that waits as long as speaking would take.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Speaks one phrase at a time; [say] completes when it ends or on [stop].
abstract class Speech {
  factory Speech() {
    if (kIsWeb) return StandInSpeech();
    if (Platform.isAndroid || Platform.isIOS) return PhoneSpeech();
    if (Platform.isLinux && !Platform.environment.containsKey('FLUTTER_TEST')) {
      return LinuxSpeech();
    }
    return StandInSpeech();
  }

  /// [speed] 1 = the voice's normal pace; [pitch] 1 = normal.
  Future<void> say(String text, {double speed = 1, double pitch = 1});
  Future<void> stop();
}

/// Android's and iOS's built-in voices through flutter_tts.
class PhoneSpeech implements Speech {
  final _tts = FlutterTts();
  Future<void>? _ready;

  Future<void> _start() => _ready ??= () async {
    await _tts.awaitSpeakCompletion(true);
    if (Platform.isAndroid) {
      await _tts.setQueueMode(
        0,
      ); // flush: a new prayer cuts the old one off (B12)
    }
    await _tts.setLanguage('en-US');
    // mix with music from other apps instead of pausing it (Jason 2026-12-16)
    await _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
      IosTextToSpeechAudioCategoryOptions.mixWithOthers,
      IosTextToSpeechAudioCategoryOptions.duckOthers,
    ]);
  }();

  @override
  Future<void> say(String text, {double speed = 1, double pitch = 1}) async {
    await _start();
    await _tts.setPitch(pitch);
    await _tts.setSpeechRate(speed / 2); // the plugin's 0.5 is the normal pace
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async => _tts.stop();
}

/// The Beelink: speech-dispatcher's command line (espeak-ng voice), one process per phrase.
class LinuxSpeech implements Speech {
  Process? _now;

  @override
  Future<void> say(String text, {double speed = 1, double pitch = 1}) async {
    final rate = ((speed - 1) * 100).round().clamp(-100, 100);
    final p = await Process.start('spd-say', [
      '-w',
      '-l',
      'en',
      '-r',
      '$rate',
      '-p',
      '${((pitch - 1) * 100).round()}',
      text,
    ]);
    _now = p;
    await p.exitCode;
  }

  @override
  Future<void> stop() async {
    _now?.kill();
    await Process.run('spd-say', ['-C']);
  }
}

/// No voices (tests): each phrase takes about as long as speaking it (60 ms a letter).
class StandInSpeech implements Speech {
  StandInSpeech({this.msPerLetter = 60});
  final int msPerLetter;
  final spoken = <String>[];
  Completer<void>? _now;

  @override
  Future<void> say(String text, {double speed = 1, double pitch = 1}) {
    spoken.add(text);
    final c = _now = Completer<void>();
    Timer(
      Duration(milliseconds: (text.length * msPerLetter / speed).round()),
      () {
        if (!c.isCompleted) c.complete();
      },
    );
    return c.future;
  }

  @override
  Future<void> stop() async {
    if (_now case final c? when !c.isCompleted) c.complete();
  }
}
