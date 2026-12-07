// Plays a finished sentence of sound from memory (R7.7, task M20), through the audioplayers plugin.

import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

/// Plays one WAV at a time; [play] completes when it ends or on [stop].
abstract class SoundPlayer {
  factory SoundPlayer() = _PluginPlayer;
  Future<void> play(Uint8List wav);
  Future<void> stop();
}

class _PluginPlayer implements SoundPlayer {
  final _player = AudioPlayer();
  Completer<void>? _now;

  @override
  Future<void> play(Uint8List wav) async {
    await stop();
    final done = _now = Completer<void>();
    final sub = _player.onPlayerComplete.listen((_) {
      if (!done.isCompleted) done.complete();
    });
    try {
      await _player.play(BytesSource(wav, mimeType: 'audio/wav'));
      await done.future;
    } finally {
      await sub.cancel();
    }
  }

  @override
  Future<void> stop() async {
    final now = _now;
    if (now == null || now.isCompleted) return;
    now.complete();
    await _player.stop();
  }
}
