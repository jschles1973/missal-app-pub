// The domain layer must stay pure Dart (design §2).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib/domain does not import Flutter', () {
    final dir = Directory('lib/domain');
    final offenders = dir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .where(
          (f) => f.readAsStringSync().contains(
            RegExp(r'''import\s+['"]package:flutter'''),
          ),
        )
        .map((f) => f.path)
        .toList();
    expect(offenders, isEmpty);
  });
}
