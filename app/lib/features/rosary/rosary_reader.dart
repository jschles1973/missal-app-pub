// Rosary read-aloud (Jason 2026-12-16, Speech A): the phone reads phrase by phrase at a slow pace with rests; in
// "reads everything" it moves on by itself, in "leads, you respond" it reads the ℣ part and waits for you. Ambient
// layers (music, rain, water, chimes) loop underneath and dip while the voice speaks. R23.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/rosary_sounds.dart';
import '../../domain/rosary/lead_response.dart';
import '../../platform/loop_player.dart';
import '../../platform/speech.dart';
import '../../state/rosary_sound.dart';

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
  bool speaking = false;
  int _token = 0;

  /// The phone moves on by itself only when reading everything.
  bool get autoAdvance => on && sound.mode == ReadMode.all;

  /// Each ambient layer on or off at its volume, dipped to half while the voice speaks.
  void _soundChanged() {
    final s = _sounds;
    if (s == null) return;
    for (final k in soundLayers) {
      final p = _loops[k]!;
      if (sound.on[k]!) {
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

  /// Stops whatever is being said (the user moved on, or paused).
  Future<void> cancel() async {
    _token++;
    await speech.stop();
    _speaking(false);
  }

  void _speaking(bool v) {
    if (speaking == v) return;
    speaking = v;
    _soundChanged(); // dip the ambient sound under the voice
    notifyListeners();
  }

  /// Reads one step's English [lines] (or announcement text); then [next] when reading everything.
  Future<void> read(List<LeadResponse> lines, VoidCallback next) async {
    final t = ++_token;
    final all = sound.mode == ReadMode.all;
    final text = [
      for (final l in lines) ...[l.leadEn, if (all || !l.split) l.respEn],
    ].where((s) => s.isNotEmpty).join(' ');
    _speaking(true);
    for (final (p, rest) in phrases(text, slow: 1 / sound.speed)) {
      if (t != _token) return;
      await speech.say(p, speed: sound.speed, pitch: 0.92);
      if (t != _token) return;
      await Future<void>.delayed(Duration(milliseconds: rest));
    }
    if (t != _token) return;
    _speaking(false);
    if (!on || !all) return;
    // a breath between prayers
    await Future<void>.delayed(
      Duration(milliseconds: (900 / sound.speed).round()),
    );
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
    super.dispose();
  }
}
