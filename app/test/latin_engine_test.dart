// The real engine on the real voice files, as on the phone (R20.1, R20.4, task M20): every voice
// speaks, and a fresh start says a sentence exactly as before (Kokoro's random ops are seeded).

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/latin_voice_data.dart';
import 'package:missal/domain/latin_voice.dart';
import 'package:missal/platform/sound_player.dart';
import 'package:missal/platform/voice_engine.dart';
import 'package:missal/platform/voice_files.dart';
import 'package:missal/state/latin_speech.dart';

class _Disk extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());
}

class _Silent implements SoundPlayer {
  @override
  Future<void> play(Uint8List wav) async {}
  @override
  Future<void> stop() async {}
}

// The Linux library of the same sherpa-onnx version the phone uses.
String _libDir() {
  final config = jsonDecode(
    File('.dart_tool/package_config.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final pkg = (config['packages'] as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((p) => p['name'] == 'sherpa_onnx_linux');
  return '${Uri.parse(pkg['rootUri'] as String).toFilePath()}/linux/x64';
}

const _text = 'Pater noster, qui es in cælis, sanctificétur nomen tuum.';

void main() {
  late LatinVoiceData data;
  LatinSpeech fresh() => LatinSpeech(
    data: data,
    files: FolderVoiceFiles('.'),
    engine: () => VoiceEngine.start(libDir: _libDir()),
    player: _Silent(),
  );

  setUpAll(() async => data = await LatinVoiceData.load(_Disk()));

  test('every voice speaks the sentence, at its own rate', () async {
    final speech = fresh();
    for (final v in data.voices.voices) {
      final wav = await speech.render(_text, v, plainTuning);
      final rate = ByteData.sublistView(wav).getUint32(24, Endian.little);
      expect(rate, (v.sampleRate * v.pitch).floor(), reason: v.name);
      final seconds = (wav.length - 44) / 2 / rate;
      expect(seconds, inInclusiveRange(2.5, 8), reason: v.name);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));

  test('a fresh start says it exactly as before (R20.4)', () async {
    for (final id in ['george', 'riccardo']) {
      final v = data.voices.byId(id);
      final a = await fresh().render(_text, v, plainTuning);
      final b = await fresh().render(_text, v, plainTuning);
      expect(a, b, reason: id);
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
