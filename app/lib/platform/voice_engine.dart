// The sherpa-onnx 2.0.3 engine making the Latin voices' sound, on its own isolate so the screen
// never stalls (R20.1, R20.4, task M20). Kokoro reads plain text through our word list; Piper sound codes.

import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as so;

import '../domain/latin_voice.dart';

/// What one sentence needs: the voice's files, its settings and the text or sound codes.
class SpeakRequest {
  const SpeakRequest({
    required this.voice,
    required this.files,
    required this.speed,
    this.text = '',
    this.codes,
  });
  final LatinVoice voice;

  /// model, tokens, and for Kokoro voices and lexicon: file paths the engine opens.
  final Map<String, String> files;
  final double speed;
  final String text;
  final List<List<int>>? codes;
}

/// Finished sound of one sentence, before the app's effects.
class SpokenSound {
  const SpokenSound(this.samples, this.sampleRate);
  final Float32List samples;
  final int sampleRate;
}

/// Makes sound on a background isolate that keeps the models loaded between sentences.
class VoiceEngine {
  VoiceEngine._(this._send, this._isolate);

  /// Starts the isolate; [libDir] is the native library's folder (tests only).
  static Future<VoiceEngine> start({String? libDir}) async {
    final ready = ReceivePort();
    final iso = await Isolate.spawn(_main, (ready.sendPort, libDir));
    final send = await ready.first as SendPort;
    return VoiceEngine._(send, iso);
  }

  final SendPort _send;
  final Isolate _isolate;

  /// The sound of [r]; throws if the engine failed.
  Future<SpokenSound> speak(SpeakRequest r) async {
    final reply = ReceivePort();
    _send.send((reply.sendPort, r));
    final out = await reply.first;
    reply.close();
    if (out is String) throw StateError(out);
    return out as SpokenSound;
  }

  void dispose() => _isolate.kill(priority: Isolate.immediate);
}

void _main((SendPort, String?) args) {
  final (ready, libDir) = args;
  so.initBindings(libDir);
  final port = ReceivePort();
  ready.send(port.sendPort);
  final engines = <String, so.OfflineTts>{};
  port.listen((msg) {
    final (SendPort reply, SpeakRequest r) = msg as (SendPort, SpeakRequest);
    try {
      reply.send(_speak(engines, r));
    } catch (e) {
      reply.send('$e');
    }
  });
}

SpokenSound _speak(Map<String, so.OfflineTts> engines, SpeakRequest r) {
  final key = r.voice.model;
  if (!engines.containsKey(key)) {
    // Kokoro and one Piper voice at a time keep memory low on a phone.
    for (final k in engines.keys.where((k) => k != 'kokoro').toList()) {
      engines.remove(k)!.free();
    }
    engines[key] = so.OfflineTts(_config(r));
  }
  final a = engines[key]!.generateWithConfig(
    text: r.codes == null ? r.text : '',
    config: so.OfflineTtsGenerationConfig(
      sid: r.voice.sid,
      speed: r.voice.engineSpeed(r.speed),
      phonemeCodepoints: r.codes,
    ),
  );
  return SpokenSound(a.samples, a.sampleRate);
}

so.OfflineTtsConfig _config(SpeakRequest r) {
  final f = r.files;
  final model = r.voice.engine == VoiceEngineKind.kokoro
      ? so.OfflineTtsModelConfig(
          kokoro: so.OfflineTtsKokoroModelConfig(
            model: f['model']!,
            voices: f['voices']!,
            tokens: f['tokens']!,
            lexicon: f['lexicon']!,
          ),
          numThreads: 4,
        )
      : so.OfflineTtsModelConfig(
          // Randomness off (R20.4); sherpa's C API reads an exact 0 as "use the default", so a tiny value.
          vits: so.OfflineTtsVitsModelConfig(
            model: f['model']!,
            tokens: f['tokens']!,
            noiseScale: 1e-9,
            noiseScaleW: 1e-9,
            lengthScale: r.voice.lengthScale,
          ),
          numThreads: 4,
        );
  return so.OfflineTtsConfig(model: model);
}
