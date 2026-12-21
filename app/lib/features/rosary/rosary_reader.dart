// Rosary read-aloud (Jason 2026-12-16, Speech A): the phone reads each part in one breath, at the chosen pace; in
// "reads everything" it moves on by itself, in "leads, you respond" it reads the ℣ part and waits for you. Ambient
// layers (music, rain, water, chimes) loop underneath and dip while the voice speaks. R23.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/rosary_sounds.dart';
import '../../domain/rosary/spoken_map.dart';
import '../../platform/loop_player.dart';
import '../../platform/speech.dart';
import '../../state/rosary_sound.dart';

/// One piece to say, and what to show as it starts (the title box reveals its lines as they are read, B11).
typedef SpokenPart = (String text, VoidCallback? onStart);

class RosaryReader extends ChangeNotifier {
  RosaryReader(this.sound, {Speech? speech, LoopPlayer Function()? player})
    : speech = speech ?? Speech() {
    for (final k in soundLayers) {
      _loops[k] = (player ?? LoopPlayer.new)();
    }
    sound.addListener(_soundChanged);
    RosarySounds.load()
        .then((s) {
          _sounds = s;
          _soundChanged();
        })
        .catchError((Object _) {});
  }
  final RosarySound sound;
  final Speech speech;
  final _loops = <String, LoopPlayer>{};
  RosarySounds? _sounds;
  bool on = false; // the Read button is pressed
  bool muted = false; // true Rosary mute: deadens all in-app Rosary sound without pausing (Jason 2026-12-21)
  bool suspended =
      false; // ambient sounds suspended while backgrounded or lock-paused
  bool speaking = false;
  int _token = 0;

  /// Speech-only respellings (responses.json "say"), e.g. lead -> leed.
  Map<String, String> respell = const {};

  /// The word being said: which part of the last [read], and its range in that part's shown text (Jason 2026-12-17).
  final word = ValueNotifier<({int part, int start, int end})?>(null);
  String? _voice; // the voice last handed to the phone

  /// The phone moves on by itself only when reading everything.
  bool get autoAdvance => on && sound.mode == ReadMode.all;

  /// True Rosary mute: silences voice and ambient loops without pausing progression (Jason 2026-12-21).
  void setMuted(bool v) {
    if (muted == v) return;
    muted = v;
    speech.setVolume(v ? 0.0 : 1.0).catchError((Object _) {});
    if (v && speaking) speech.stop().catchError((Object _) {});
    _soundChanged();
    notifyListeners();
  }

  /// Suspends or restores ambient loops (for backgrounding or screen lock) without changing user mute.
  void setSuspended(bool v) {
    if (suspended == v) return;
    suspended = v;
    _soundChanged();
    notifyListeners();
  }

  /// Each ambient layer on or off at its volume, dipped to half while the voice speaks.
  void _soundChanged() {
    final s = _sounds;
    if (s == null) return;
    final silent = muted || suspended;
    for (final k in soundLayers) {
      final p = _loops[k]!;
      if (sound.on[k]! && !silent) {
        p
            .play(
              s.file(k, sound.track),
              sound.volume[k]! * (speaking ? 0.5 : 1),
            )
            .catchError((Object _) {});
      } else {
        p.stop();
      }
    }
  }

  /// Stops whatever is being said at once (the user moved on, or paused).
  Future<void> cancel() async {
    _token++;
    word.value = null;
    _speaking(false);
    await speech.stop();
  }

  void _speaking(bool v) {
    if (speaking == v) return;
    speaking = v;
    _soundChanged(); // dip the ambient sound under the voice
    notifyListeners();
  }

  /// Says [parts] in order after [wait] (lets the hand and glow settle, B13); then [next] when reading everything.
  Future<void> read(
    List<SpokenPart> parts,
    VoidCallback next, {
    Duration wait = Duration.zero,
  }) async {
    final t = ++_token;
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    if (t != _token) return;
    _speaking(true);
    await speech.setVolume(muted ? 0.0 : 1.0);
    if (sound.voice != _voice) await speech.useVoice(_voice = sound.voice);
    for (final (i, (text, onStart)) in parts.indexed) {
      if (t != _token) return;
      onStart?.call();
      if (text.trim().isEmpty) continue;
      final m = respellMapped(text, respell);
      speech.onWord = (a, b) {
        if (t != _token || a >= m.back.length) return;
        word.value = (
          part: i,
          start: m.back[a],
          end: m.back[b.clamp(a, m.back.length - 1)],
        );
      };
      await speech.say(m.text, speed: sound.speed, pitch: 0.95);
      if (t == _token) word.value = null;
      if (parts.length > 1) {
        await Future<void>.delayed(
          const Duration(milliseconds: 700),
        ); // a pause between parts
      }
    }
    if (t != _token) return;
    _speaking(false);
    if (!on || sound.mode != ReadMode.all) return;
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (t == _token && on) next();
  }

  @override
  void dispose() {
    _token++;
    speech.stop();
    for (final p in _loops.values) {
      p.dispose();
    }
    sound.removeListener(_soundChanged);
    word.dispose();
    super.dispose();
  }
}
