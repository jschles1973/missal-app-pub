// The phone's own text-to-speech, for the prayers' Play buttons (R7.7, R20.1, R20.2).
// Linux and tests have no phone voices: a stand-in waits as long as speaking would take.

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Speaks one sentence at a time and says which languages the phone can speak.
abstract class Speech {
  /// The phone's voices on Android, the stand-in elsewhere.
  factory Speech() =>
      !kIsWeb && Platform.isAndroid ? PhoneSpeech() : StandInSpeech();

  /// Speaks [text] in [locale]; completes when the sentence ends or [stop] is called.
  Future<void> say(
    String text,
    String locale, {
    double pitch = 1,
    double speed = 1,
  });
  Future<void> stop();

  /// True when the phone has voice data for [locale] (R20.3).
  Future<bool> hasLanguage(String locale);

  /// Opens the phone's text-to-speech settings to download a language (R20.3).
  Future<void> openSettings();
}

/// Android's built-in speech through the flutter_tts plugin.
class PhoneSpeech implements Speech {
  final _tts = FlutterTts();
  static const _platform = MethodChannel('missal/platform');
  bool _ready = false;

  @override
  Future<void> say(
    String text,
    String locale, {
    double pitch = 1,
    double speed = 1,
  }) async {
    if (!_ready) {
      await _tts.awaitSpeakCompletion(true);
      _ready = true;
    }
    await _tts.setLanguage(locale);
    await _tts.setPitch(pitch);
    await _tts.setSpeechRate(speed / 2); // the plugin doubles it on Android
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async => _tts.stop();

  @override
  Future<bool> hasLanguage(String locale) async =>
      await _tts.isLanguageInstalled(locale) == true;

  @override
  Future<void> openSettings() async {
    try {
      await _platform.invokeMethod<bool>('openSpeechSettings');
    } on PlatformException catch (_) {}
  }
}

/// No voices: each sentence takes about as long as speaking it (60 ms a letter).
class StandInSpeech implements Speech {
  StandInSpeech({this.msPerLetter = 60});
  final int msPerLetter;
  final spoken = <String>[];
  Completer<void>? _now;

  @override
  Future<void> say(
    String text,
    String locale, {
    double pitch = 1,
    double speed = 1,
  }) {
    spoken.add(text);
    final c = _now = Completer<void>();
    Timer(Duration(milliseconds: text.length * msPerLetter), () {
      if (!c.isCompleted) c.complete();
    });
    return c.future;
  }

  @override
  Future<void> stop() async {
    if (_now case final c? when !c.isCompleted) c.complete();
  }

  @override
  Future<bool> hasLanguage(String locale) async => true;

  @override
  Future<void> openSettings() async {}
}
