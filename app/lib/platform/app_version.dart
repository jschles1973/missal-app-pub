// The app's version and build number, as shown on the splash, in About and in Settings.
import 'package:package_info_plus/package_info_plus.dart';

Future<String?>? _version;
Future<String>? _build;

/// GitHub's build run number, or "local" on a computer's own build, which has none (Jason).
Future<String> appBuild() => _build ??= _readBuild();

/// "Version 1.0.0 (build 97)", "Version 1.0.0 (local build)", or null where the platform cannot say.
Future<String?> appVersion() => _version ??= _read();

// GitHub stamps its run number (over 100); a local build keeps pubspec's 1, or none.
bool _local(String b) => b.isEmpty || b == '0' || b == '1';

Future<String> _readBuild() async {
  try {
    final b = (await PackageInfo.fromPlatform()).buildNumber;
    return _local(b) ? 'local' : b;
  } catch (_) {
    return 'local';
  }
}

Future<String?> _read() async {
  try {
    final p = await PackageInfo.fromPlatform();
    final build = _local(p.buildNumber)
        ? ' (local build)'
        : ' (build ${p.buildNumber})';
    return 'Version ${p.version}$build';
  } catch (_) {
    return null;
  }
}
