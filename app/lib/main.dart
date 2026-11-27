import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'state/auto_silence.dart';
import 'state/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(_fontLicenses);
  final settings = await Settings.load();
  AutoSilence(settings).start();
  runApp(MissalApp(settings: settings, splash: true));
}

/// Shows the bundled fonts' licenses on the app's licenses page (R11.1).
Stream<LicenseEntry> _fontLicenses() async* {
  for (final (font, file) in const [
    ('EB Garamond', 'assets/fonts/OFL-EBGaramond.txt'),
    ('Source Sans 3', 'assets/fonts/OFL-SourceSans3.txt'),
  ]) {
    yield LicenseEntryWithLineBreaks([font], await rootBundle.loadString(file));
  }
}
