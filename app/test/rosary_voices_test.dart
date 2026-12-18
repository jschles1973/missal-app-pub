// The voice picker lists each phone voice once, and only voices on the phone (Jason 2026-12-17).
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/platform/speech.dart';

void main() {
  test(
    'one entry per voice, local over network, no voices still to download',
    () {
      final v = cleanVoices([
        {
          'name': 'en-us-x-iob-network',
          'locale': 'en-US',
          'features': 'networkTimeoutMs',
        },
        {'name': 'en-us-x-iob-local', 'locale': 'en-US', 'features': ''},
        {
          'name': 'en-gb-x-gba-local',
          'locale': 'en-GB',
          'features': 'notInstalled',
        },
        {'name': 'en-gb-x-rjs-network', 'locale': 'en-GB', 'features': ''},
        {'name': 'fr-fr-x-frb-local', 'locale': 'fr-FR', 'features': ''},
      ]);
      expect(
        [for (final x in v) x.name],
        ['en-gb-x-rjs-network', 'en-us-x-iob-local'],
      );
    },
  );
}
