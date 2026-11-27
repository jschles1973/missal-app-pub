// Fonts and their licenses are bundled, so text renders offline (R11.1).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('font files and OFL notices are bundled', () {
    for (final f in [
      'assets/fonts/EBGaramond.ttf',
      'assets/fonts/EBGaramond-Italic.ttf',
      'assets/fonts/SourceSans3.ttf',
      'assets/fonts/SourceSans3-Italic.ttf',
      'assets/fonts/OFL-EBGaramond.txt',
      'assets/fonts/OFL-SourceSans3.txt',
    ]) {
      expect(File(f).existsSync(), isTrue, reason: f);
    }
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('family: EB Garamond'));
    expect(pubspec, contains('family: Source Sans 3'));
  });
}
