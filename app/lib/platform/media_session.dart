// The rosary as "media playing" (Jason 2026-12-16, Build 15): while read-aloud or a sound is on, Android shows the
// usual notification and lock-screen controls and keeps the app running with the screen off (audio_service). R23.
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';

/// What the notification's buttons do; the rosary screen sets these while it is open.
class MediaActions {
  VoidCallback? play, pause, next, previous;
}

class _Handler extends BaseAudioHandler {
  _Handler(this.actions);
  final MediaActions actions;
  @override
  Future<void> play() async => actions.play?.call();
  @override
  Future<void> pause() async => actions.pause?.call();
  @override
  Future<void> skipToNext() async => actions.next?.call();
  @override
  Future<void> skipToPrevious() async => actions.previous?.call();
  @override
  Future<void> stop() async => actions.pause?.call();
}

/// One media session for the app; on Linux and in tests it does nothing.
class MediaSession {
  MediaSession._();
  static final instance = MediaSession._();
  final actions = MediaActions();
  _Handler? _handler;
  Future<void>? _starting;

  bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> _start() => _starting ??= () async {
    _handler = await AudioService.init(
      builder: () => _Handler(actions),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'org.missalapp.missal.rosary',
        androidNotificationChannelName: 'Rosary',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
      ),
    );
  }();

  /// Show (or update) the notification: [playing] keeps Android from closing the app in the background.
  Future<void> show({
    required bool playing,
    required String title,
    String subtitle = '',
  }) async {
    if (!_supported) return;
    try {
      await _start();
      final h = _handler!;
      h.mediaItem.add(
        MediaItem(
          id: 'rosary',
          title: title,
          album: 'Rosary',
          artist: subtitle,
        ),
      );
      h.playbackState.add(
        PlaybackState(
          controls: [
            MediaControl.skipToPrevious,
            playing ? MediaControl.pause : MediaControl.play,
            MediaControl.skipToNext,
          ],
          androidCompactActionIndices: const [0, 1, 2],
          processingState: AudioProcessingState.ready,
          playing: playing,
        ),
      );
    } on Object catch (e) {
      debugPrint(
        'media session: $e',
      ); // the rosary works without it, only not with the screen off
    }
  }

  /// Leave the rosary: the notification goes.
  Future<void> hide() async {
    final h = _handler;
    if (h == null) return;
    h.playbackState.add(
      PlaybackState(processingState: AudioProcessingState.idle, playing: false),
    );
  }
}
