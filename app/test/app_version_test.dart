// A build made on a computer says "local build", not GitHub's 1 (Jason, 2026-11-27).

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/platform/app_version.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'Missal',
      packageName: 'org.missalapp.missal',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  test('pubspec build 1 reads as a local build', () async {
    expect(await appVersion(), 'Version 1.0.0 (local build)');
    expect(await appBuild(), 'local');
  });
}
