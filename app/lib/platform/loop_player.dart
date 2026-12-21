// One looping sound under the rosary (Jason 2026-12-16: music, rain, water, chimes, each on/off with its volume),
// dipped while the voice speaks. Phones: just_audio; the Beelink: ffplay (no live volume, so a change restarts it); tests: silent.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

abstract class LoopPlayer {
  factory LoopPlayer() {
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) return _PhoneLoop();
    if (!kIsWeb &&
        Platform.isLinux &&
        !Platform.environment.containsKey('FLUTTER_TEST')) {
      return _LinuxLoop();
    }
    return _SilentLoop();
  }

  /// Plays [asset] in a loop at [volume] (0-1); calling again with new values updates it.
  Future<void> play(String asset, double volume);
  Future<void> stop();
  Future<void> dispose();
}

class _PhoneLoop implements LoopPlayer {
  final _p = AudioPlayer(handleInterruptions: false);
  String? _asset;

  @override
  Future<void> play(String asset, double volume) async {
    // re-initialize if Android tore down the player while backgrounded (Jason 2026-12-21)
    if (_asset != asset ||
        _p.processingState == ProcessingState.idle ||
        _p.processingState == ProcessingState.completed) {
      _asset = asset;
      await _p.setAsset(asset);
      await _p.setLoopMode(LoopMode.one);
    }
    await _p.setVolume(volume);
    if (!_p.playing) await _p.play();
  }

  @override
  Future<void> stop() => _p.pause();
  @override
  Future<void> dispose() => _p.dispose();
}

class _LinuxLoop implements LoopPlayer {
  Process? _p;
  String? _file;
  int? _vol;

  @override
  Future<void> play(String asset, double volume) async {
    final v = (volume * 100).round();
    if (_p != null && v == _vol) return;
    await stop();
    _vol = v;
    if (_file == null) {
      final data = await rootBundle.load(asset);
      final f = File(
        '${Directory.systemTemp.path}/missal_loop_${asset.hashCode}${asset.substring(asset.lastIndexOf('.'))}',
      );
      await f.writeAsBytes(data.buffer.asUint8List());
      _file = f.path;
    }
    _p = await Process.start('ffplay', [
      '-nodisp',
      '-loglevel',
      'quiet',
      '-loop',
      '0',
      '-volume',
      '$v',
      _file!,
    ]);
  }

  @override
  Future<void> stop() async {
    _p?.kill();
    _p = null;
  }

  @override
  Future<void> dispose() => stop();
}

class _SilentLoop implements LoopPlayer {
  @override
  Future<void> play(String asset, double volume) async {}
  @override
  Future<void> stop() async {}
  @override
  Future<void> dispose() async {}
}
