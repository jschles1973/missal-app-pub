// Loads the Latin voices' settings and word lists that `make packs` bundles (R20.2, R20.3, task M20).

import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/latin_voice.dart';

/// voices.json, the Piper sounds of each Latin word, and the symbols each Piper voice knows.
class LatinVoiceData {
  LatinVoiceData(this.voices, this.sounds, this.kokoroWords, this.symbols);

  /// Reads the bundled files from [bundle], or the app's own.
  static Future<LatinVoiceData> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    final voices = LatinVoices.fromJson(
      jsonDecode(await b.loadString('assets/voices/voices.json'))
          as Map<String, dynamic>,
    );
    final sounds = (jsonDecode(await b.loadString('assets/packs/latin_sounds.json'))
            as Map<String, dynamic>)
        .cast<String, String>();
    final words = (await b.loadString('assets/packs/latin_words.txt'))
        .split('\n')
        .where((l) => l.isNotEmpty)
        .map((l) => l.split(' ').first)
        .toSet();
    final symbols = <String, Set<int>>{};
    for (final v in voices.voices) {
      if (v.engine != VoiceEngineKind.piper) continue;
      symbols[v.model] = parseTokens(
        await b.loadString('assets/voices/${v.model}/tokens.txt'),
      );
    }
    return LatinVoiceData(voices, sounds, words, symbols);
  }

  final LatinVoices voices;
  final Map<String, String> sounds;
  final Set<String> kokoroWords;
  final Map<String, Set<int>> symbols;
}

/// The code points a sherpa-onnx tokens.txt lists ("symbol id" per line; the symbol may be a space).
Set<int> parseTokens(String text) => {
  for (final line in text.split('\n'))
    if (line.trim().isNotEmpty && line.lastIndexOf(' ') == 1)
      line.codeUnitAt(0),
};
