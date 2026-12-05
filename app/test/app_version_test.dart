// Our build number on every build, with Android's version code only on a phone (R16.3, task 14.1).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/platform/app_version.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final n = File('../BUILD_NUMBER').readAsStringSync().trim();

  setUp(() {
    forgetAppBuild();
    PackageInfo.setMockInitialValues(
      appName: 'Missal',
      packageName: 'org.missalapp.missal',
      version: '1.0.0',
      buildNumber: '312',
      buildSignature: '',
    );
  });
  tearDown(() => debugOnAndroid = null);

  test('on the phone: our number and the version code', () async {
    debugOnAndroid = true;
    expect(await appBuildLine(), 'Build $n, Android version code 312');
    expect(await appBuildLines(), [
      'Build number: $n',
      'Android version code: 312',
    ]);
  });

  test('on the Beelink: our number, local Linux version', () async {
    debugOnAndroid = false;
    expect(await appBuildLine(), 'Build $n, Local Linux version');
    expect(await appBuildLines(), ['Build number: $n', 'Local Linux version']);
  });

  test('BUILD_NUMBER is a whole number from 1 up', () {
    expect(int.parse(n), greaterThanOrEqualTo(1));
  });
}
