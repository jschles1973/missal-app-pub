// The rosary as "media playing" (Jason 2026-12-16, Build 15): while read-aloud or a sound is on, Android shows the
// usual notification and lock-screen controls and keeps the app running with the screen off (audio_service); a call,
// unplugged headphones or closing the app pauses it (Jason 2026-12-19, Build 26). R23.
import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';

/// What the notification's buttons do; the rosary screen sets these while it is open.
class MediaActions {
  VoidCallback? play, pause, next, previous;
}

class _Handler extends BaseAudioHandler {
  _Handler(this.actions, this.removed);
  final MediaActions actions;
  final VoidCallback removed;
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

  /// Swiped away in Recents: stop, and let the service end so the app is truly closed (Jason 2026-12-19).
  @override
  Future<void> onTaskRemoved() async {
    removed();
    actions.pause?.call();
  }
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
      builder: () => _Handler(actions, _close),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'org.missalapp.missal.rosary',
        androidNotificationChannelName: 'Rosary',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
      ),
    );
    final session = await AudioSession.instance;
    // the phone's audio focus: a call or an alarm takes it, and the rosary pauses (Android and iOS standard)
    await session.configure(
      const AudioSessionConfiguration(
        avAudioSessionCategory: AVAudioSessionCategory.playback,
        avAudioSessionCategoryOptions:
            AVAudioSessionCategoryOptions.mixWithOthers,
        androidAudioAttributes: AndroidAudioAttributes(
          contentType: AndroidAudioContentType.speech,
          usage: AndroidAudioUsage.media,
        ),
        androidAudioFocusGainType:
            AndroidAudioFocusGainType.gainTransientMayDuck,
      ),
    );
    _session = session;
    session.interruptionEventStream.listen((e) {
      if (e.begin && e.type == AudioInterruptionType.pause) {
        actions.pause?.call();
      }
    });
    session.becomingNoisyEventStream.listen((_) => actions.pause?.call());
  }();
  AudioSession? _session;
  bool? _focus;
  bool _closed = false; // swiped away: no notification comes back

  /// The app is on screen again (it outlived a swipe): the notification may come back.
  void reopen() => _closed = false;

  void _close() {
    _closed = true;
    hide();
  }

  /// Show (or update) the notification: [playing] keeps Android from closing the app in the background.
  Future<void> show({
    required bool playing,
    required String title,
    String subtitle = '',
  }) async {
    if (!_supported || _closed) return;
    try {
      await _start();
      if (_closed) return;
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
      if (_focus != playing) {
        _focus = playing;
        await _session?.setActive(
          playing,
        ); // ask for audio focus only while praying aloud
      }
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
    if (_focus ?? false) {
      _focus = false;
      await _session?.setActive(false);
    }
  }
}
