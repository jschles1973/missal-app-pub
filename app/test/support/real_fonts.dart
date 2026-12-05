// Loads the app's real fonts in widget tests: the test font hides layout bugs
// such as bold text wrapping taller (R3.18, task 13.1).

import 'dart:io';

import 'package:flutter/services.dart';

/// EB Garamond and Source Sans 3 from assets/fonts, and the Material icons.
Future<void> loadRealFonts() async {
  const files = {
    'EB Garamond': ['EBGaramond.ttf', 'EBGaramond-Italic.ttf'],
    'Source Sans 3': ['SourceSans3.ttf', 'SourceSans3-Italic.ttf'],
  };
  for (final e in files.entries) {
    final loader = FontLoader(e.key);
    for (final f in e.value) {
      loader.addFont(_bytes('assets/fonts/$f'));
    }
    await loader.load();
  }
}

Future<ByteData> _bytes(String path) async =>
    ByteData.sublistView(File(path).readAsBytesSync());
