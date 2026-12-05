// Our build number and, on a phone, Android's version code, for the splash,
// About and Settings (R16.3, task 14.1).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Our build number (the BUILD_NUMBER file) and Android's version code, null off a phone.
typedef AppBuild = ({String number, String? androidCode});

Future<AppBuild>? _build;

/// Which build this is; read once.
Future<AppBuild> appBuild() => _build ??= _read();

/// Tests: pretend to run on Android (true) or a computer (false); null asks the platform.
@visibleForTesting
bool? debugOnAndroid;

/// Forgets the build read, so a test can read another.
@visibleForTesting
void forgetAppBuild() => _build = null;

/// The splash's line: "Build 1, Android version code 312" or "Build 1, Local Linux version".
Future<String> appBuildLine() async {
  final b = await appBuild();
  final code = b.androidCode;
  return code == null
      ? 'Build ${b.number}, Local Linux version'
      : 'Build ${b.number}, Android version code $code';
}

/// About's two lines, in a fixed format (Jason, 2026-12-05).
Future<List<String>> appBuildLines() async {
  final b = await appBuild();
  final code = b.androidCode;
  return [
    'Build number: ${b.number}',
    code == null ? 'Local Linux version' : 'Android version code: $code',
  ];
}

Future<AppBuild> _read() async {
  var number = '?';
  try {
    final j = jsonDecode(
      await rootBundle.loadString('assets/packs/build.json'),
    );
    number = '${j['build']}';
  } catch (_) {}
  String? code;
  if (debugOnAndroid ?? Platform.isAndroid) {
    try {
      code = (await PackageInfo.fromPlatform()).buildNumber;
    } catch (_) {
      code = '?';
    }
  }
  return (number: number, androidCode: code);
}
