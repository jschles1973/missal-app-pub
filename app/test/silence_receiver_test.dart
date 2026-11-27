// The auto-silence receiver acts only on our alarm and the manifest's system events (R8.6).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _kotlin = 'android/app/src/main/kotlin/org/missalapp/missal/Silence.kt';
const _manifest = 'android/app/src/main/AndroidManifest.xml';

void main() {
  test('SilenceReceiver checks the action against the manifest list', () {
    final kotlin = File(_kotlin).readAsStringSync();
    final manifest = File(_manifest).readAsStringSync();
    expect(kotlin, contains('if (intent.action !in ACTIONS) return'));
    final set = RegExp(r'val ACTIONS = setOf\(([^)]*)\)').firstMatch(kotlin);
    expect(set, isNotNull, reason: 'SilenceReceiver.ACTIONS is missing');
    final listed = RegExp(r'"([^"]+)"').allMatches(set!.group(1)!);
    final receiver = RegExp(
      r'<receiver android:name="\.SilenceReceiver".*?</receiver>',
      dotAll: true,
    ).firstMatch(manifest)!.group(0)!;
    final filtered = RegExp(r'<action android:name="([^"]+)"/>')
        .allMatches(receiver);
    expect(
      listed.map((m) => m.group(1)).toSet(),
      filtered.map((m) => m.group(1)).toSet(),
    );
    expect(set.group(1), contains('Silence.ACTION_TICK'));
  });
}
