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

  /// Sets in-app speech volume (0 = muted, 1 = normal) without touching phone volume (Jason 2026-12-21).
  Future<void> setVolume(double volume);

  /// Called with each word's range in the text being said, where the phone's voice reports it.
  void Function(int start, int end)? onWord;

  /// The phone's English voices (Jason 2026-12-17: chosen in the Rosary sound panel).
  Future<List<VoiceInfo>> voices();

  /// Use voice [name] from now on; null = the phone's default.
  Future<void> useVoice(String? name);
}

/// The phone's English voices, once each (Jason 2026-12-17): installed only, local over network, by language.
List<VoiceInfo> cleanVoices(List<Object?> raw) {
  final byVoice = <String, VoiceInfo>{};
  for (final v in raw) {
    if (v is! Map) continue;
    final name = '${v['name']}', locale = '${v['locale']}';
    final features = '${v['features']}'.toLowerCase();
    if (!locale.toLowerCase().startsWith('en')) continue;
    if (features.contains('notinstalled')) continue; // not on the phone yet
    final network =
        name.endsWith('-network') || '${v['network_required']}' == '1';
    final key = name.replaceAll(RegExp(r'-(local|network)$'), '');
    final had = byVoice[key];
    if (had == null || (had.network && !network)) {
      byVoice[key] = VoiceInfo(name, locale, network: network);
    }
  }
  return byVoice.values.toList()..sort(
    (a, b) => a.locale == b.locale
        ? a.name.compareTo(b.name)
        : a.locale.compareTo(b.locale),
  );
}

/// One of the phone's voices: its id, language, and whether it needs the network.
class VoiceInfo {
  const VoiceInfo(this.name, this.locale, {this.network = false});
  final String name, locale;
  final bool network;
}

/// Where to resume an utterance after a mid-prayer mute/unmute without advancing or restarting (Jason 2026-12-21).
int resumeWordOffset(
  String text,
  int offset,
  int cursor,
  int elapsedMs,
  double speed,
) {
  int i;
  if (cursor > offset) {
    i = cursor;
  } else if (elapsedMs < 250) {
    return offset;
  } else {
    i = (offset + (elapsedMs * speed / 65).round()).clamp(offset, text.length);
    while (i < text.length && !RegExp(r'[\s,;:.!?—–-]').hasMatch(text[i])) {
      i++;
    }
  }
  while (i < text.length && RegExp(r'[\s,;:.!?—–-]').hasMatch(text[i])) {
    i++;
  }
  return i;
}

/// Android's and iOS's built-in voices through flutter_tts.
class PhoneSpeech implements Speech {
  final _tts = FlutterTts();
  Future<void>? _ready;
  List<VoiceInfo>? _voices;
  double _volume = 1.0;
  int _gen = 0;
  bool _restarting = false;
  String? _text;
  double _speed = 1;
  int _offset = 0, _cursor = 0;
  DateTime _chunkStart = DateTime.now();
  @override
  void Function(int start, int end)? onWord;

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
    // Android onRangeStart / iOS willSpeakRange: the word now being said (Jason 2026-12-17, word highlight)
    _tts.setProgressHandler((_, start, end, _) {
      if (_restarting) return; // ignore late callbacks from a flushed chunk
      final a = _offset + start, b = _offset + end;
      _cursor = b;
      onWord?.call(a, b);
    });
  }();

  @override
  Future<List<VoiceInfo>> voices() async {
    await _start();
    return _voices ??= cleanVoices((await _tts.getVoices as List?) ?? const []);
  }

  @override
  Future<void> useVoice(String? name) async {
    await _start();
    final v = (await voices()).where((v) => v.name == name).firstOrNull;
    if (v == null) {
      await _tts.setLanguage(
        'en-US',
      ); // missing or none chosen: the phone's own default
      return;
    }
    await _tts.setVoice({'name': v.name, 'locale': v.locale});
  }

  @override
  Future<void> setVolume(double volume) async {
    final v = volume.clamp(0.0, 1.0);
    if (v == _volume) return;
    _volume = v;
    final text = _text;
    if (text != null) {
      // swap volume seamlessly at the next word without advancing or restarting (Jason 2026-12-21)
      final elapsed = DateTime.now().difference(_chunkStart).inMilliseconds;
      _offset = resumeWordOffset(text, _offset, _cursor, elapsed, _speed);
      _cursor = _offset;
      _restarting = true;
      await _tts.stop();
      return;
    }
    await _start();
    await _tts.setVolume(_volume);
  }

  @override
  Future<void> say(String text, {double speed = 1, double pitch = 1}) async {
    final id = ++_gen;
    await _start();
    if (id != _gen) return;
    _text = text;
    _speed = speed;
    _offset = 0;
    _cursor = 0;
    while (id == _gen) {
      _restarting = false;
      final chunk = _offset >= text.length ? '' : text.substring(_offset);
      if (chunk.isEmpty) break;
      _chunkStart = DateTime.now();
      await _tts.setVolume(_volume);
      await _tts.setPitch(pitch);
      await _tts.setSpeechRate(
        speed / 2,
      ); // the plugin's 0.5 is the normal pace
      await _tts.speak(chunk);
      if (id != _gen || !_restarting) break;
    }
    if (id == _gen) _text = null;
  }

  @override
  Future<void> stop() async {
    _gen++;
    _restarting = false;
    _text = null;
    await _tts.stop();
  }
}

/// The Beelink: speech-dispatcher's command line (espeak-ng voice), one process per phrase.
class LinuxSpeech implements Speech {
  Process? _now;
  double _volume = 1.0;
  @override
  void Function(int start, int end)? onWord;
  @override
  Future<List<VoiceInfo>> voices() async => const [];
  @override
  Future<void> useVoice(String? name) async {}
  @override
  Future<void> setVolume(double volume) async =>
      _volume = volume.clamp(0.0, 1.0);

  @override
  Future<void> say(String text, {double speed = 1, double pitch = 1}) async {
    if (_volume <= 0) {
      await Future<void>.delayed(
        Duration(milliseconds: (text.length * 60 / speed).round()),
      );
      return;
    }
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
  StandInSpeech({this.msPerLetter = 60, this.voiceList = const []});
  final int msPerLetter;
  final List<VoiceInfo> voiceList;
  final spoken = <String>[];
  String? voice;
  double volume = 1.0;
  Completer<void>? _now;
  @override
  void Function(int start, int end)? onWord;
  @override
  Future<List<VoiceInfo>> voices() async => voiceList;
  @override
  Future<void> useVoice(String? name) async => voice = name;
  @override
  Future<void> setVolume(double v) async => volume = v.clamp(0.0, 1.0);

  @override
  Future<void> say(String text, {double speed = 1, double pitch = 1}) {
    spoken.add(text);
    final w = RegExp(r'\S+').firstMatch(text);
    if (w != null) {
      onWord?.call(
        w.start,
        w.end,
      ); // the first word, as a phone voice would report it
    }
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
