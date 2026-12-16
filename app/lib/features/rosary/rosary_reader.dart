// Rosary read-aloud (Jason 2026-12-16, Speech A): the phone reads phrase by phrase at a slow pace with rests; in
// "reads everything" it moves on by itself, in "leads, you respond" it reads the ℣ part and waits for you. R23.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/rosary/lead_response.dart';
import '../../platform/chant_player.dart';
import '../../platform/speech.dart';
import '../../state/rosary_sound.dart';

const chantAsset = 'assets/rosary/chant/chant.mp3';

class RosaryReader extends ChangeNotifier {
  RosaryReader(this.sound, {Speech? speech, ChantPlayer? chant})
    : speech = speech ?? Speech(),
      chant = chant ?? ChantPlayer() {
    sound.addListener(_soundChanged);
    _soundChanged();
  }
  final RosarySound sound;
  final Speech speech;
  final ChantPlayer chant;
  bool on = false; // the Read button is pressed
  bool speaking = false;
  int _token = 0;

  /// The phone moves on by itself only when reading everything.
  bool get autoAdvance => on && sound.mode == ReadMode.all;

  void _soundChanged() {
    if (sound.chant) {
      chant
          .play(chantAsset, sound.volume * (speaking ? 0.5 : 1))
          .catchError((Object _) {});
    } else {
      chant.stop();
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
    if (sound.chant) _soundChanged(); // dip the chant under the voice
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
    await Future<void>.delayed(
      Duration(milliseconds: (900 / sound.speed).round()),
    ); // a breath between prayers
    if (t == _token && on) next();
  }

  @override
  void dispose() {
    _token++;
    speech.stop();
    chant.dispose();
    sound.removeListener(_soundChanged);
    super.dispose();
  }
}
