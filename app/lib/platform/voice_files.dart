// Where the engine finds the Latin voices' files (R20.5, task M20). For Build 10 they are copied out of
// the APK on first use (Jason, 2026-12-07, option A); reading them straight from the APK comes later.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/latin_voice.dart';

/// The file paths the engine opens for [voice], ready on disk.
abstract class VoiceFiles {
  Future<Map<String, String>> forVoice(LatinVoice voice);
}

/// The asset paths a voice's model needs, by role.
Map<String, String> voiceAssets(LatinVoice voice) =>
    voice.engine == VoiceEngineKind.kokoro
    ? {
        'model': 'assets/voices/kokoro/model.onnx',
        'voices': 'assets/voices/kokoro/voices.bin',
        'tokens': 'assets/voices/kokoro/tokens.txt',
        'lexicon': 'assets/packs/latin_words.txt',
      }
    : {
        'model': 'assets/voices/${voice.model}/model.onnx',
        'tokens': 'assets/voices/${voice.model}/tokens.txt',
      };

/// Copies each model's files to the app's own folder once per build, then reuses them.
class CopiedVoiceFiles implements VoiceFiles {
  final _ready = <String, Future<Map<String, String>>>{};

  @override
  Future<Map<String, String>> forVoice(LatinVoice voice) =>
      _ready[voice.model] ??= _copy(voice);

  Future<Map<String, String>> _copy(LatinVoice voice) async {
    final base = await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/voices/${voice.model}');
    await dir.create(recursive: true);
    final stamp = File('${dir.path}/.build');
    final build = await rootBundle.loadString('assets/packs/build.json');
    final fresh = await stamp.exists() && await stamp.readAsString() == build;
    final out = <String, String>{};
    for (final MapEntry(key: role, value: asset) in voiceAssets(
      voice,
    ).entries) {
      final file = File('${dir.path}/${asset.split('/').last}');
      if (!fresh || !await file.exists()) {
        final data = await rootBundle.load(asset);
        await file.writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          flush: true,
        );
      }
      out[role] = file.path;
    }
    if (!fresh) await stamp.writeAsString(build, flush: true);
    return out;
  }
}

/// The files where they already are on disk: Linux runs and tests from the app folder.
class FolderVoiceFiles implements VoiceFiles {
  FolderVoiceFiles(this.root);
  final String root;

  @override
  Future<Map<String, String>> forVoice(LatinVoice voice) async => {
    for (final e in voiceAssets(voice).entries) e.key: '$root/${e.value}',
  };
}
