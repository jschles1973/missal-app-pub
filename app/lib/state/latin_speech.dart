// Turns a Latin sentence into finished sound in a chosen voice and plays it (R7.8, R20, task M20):
// engine, then George's filters and the user's reverb, then the player. Recent sentences are kept.

import 'dart:typed_data';

import '../data/latin_voice_data.dart';
import '../domain/latin_voice.dart';
import '../domain/voice_effects.dart';
import '../platform/sound_player.dart';
import '../platform/voice_engine.dart';
import '../platform/voice_files.dart';

/// The user's speed and reverb for one voice (R7.8).
typedef VoiceTuning = ({double speed, double reverb});

const plainTuning = (speed: 1.0, reverb: 0.0);

/// Makes and plays Latin sentences; one per app, shared by the prayers and Settings.
class LatinSpeech {
  LatinSpeech({
    required this.data,
    required this.files,
    required Future<VoiceEngine> Function() engine,
    required this.player,
  }) : _start = engine;

  /// The phone's: files copied out of the APK, the engine on its isolate, the plugin player.
  static Future<LatinSpeech> load() async => _shared ??= LatinSpeech(
    data: await LatinVoiceData.load(),
    files: CopiedVoiceFiles(),
    engine: VoiceEngine.start,
    player: SoundPlayer(),
  );
  static LatinSpeech? _shared;

  final LatinVoiceData data;
  final VoiceFiles files;
  final SoundPlayer player;
  final Future<VoiceEngine> Function() _start;
  Future<VoiceEngine>? _engine;
  final _made = <String, Future<Uint8List>>{};

  LatinVoices get voices => data.voices;

  /// The WAV of [text] in [voice] with [tuning]; the last few are kept for replays.
  Future<Uint8List> render(String text, LatinVoice voice, VoiceTuning tuning) {
    final key = '${voice.id}|${tuning.speed}|${tuning.reverb}|$text';
    final made = _made.remove(key) ?? _make(text, voice, tuning);
    _made[key] = made;
    if (_made.length > 12) _made.remove(_made.keys.first);
    return made;
  }

  Future<Uint8List> _make(String text, LatinVoice v, VoiceTuning t) async {
    final engine = await (_engine ??= _start());
    final piper = v.engine == VoiceEngineKind.piper;
    final sound = await engine.speak(
      SpeakRequest(
        voice: v,
        files: await files.forVoice(v),
        speed: t.speed,
        text: piper ? '' : kokoroText(text),
        codes: piper ? piperCodes(text, data.sounds, data.symbols[v.model]!) : null,
      ),
    );
    final rate = (sound.sampleRate * v.pitch).floor();
    return wavBytes(voiceEffects(sound.samples, rate, v, reverb: t.reverb), rate);
  }

  /// Plays [text]; completes when it ends or on [stop].
  Future<void> say(String text, LatinVoice voice, VoiceTuning tuning) async =>
      player.play(await render(text, voice, tuning));

  Future<void> stop() => player.stop();
}
