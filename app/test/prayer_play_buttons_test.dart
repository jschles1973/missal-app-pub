// Play in English and Play in Latin on a prayer, and the Latin prayer voice in Settings
// (R7.7, R7.8, task 12.2).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/model.dart';
import 'package:missal/features/library/prayer_play_buttons.dart';
import 'package:missal/features/settings/latin_prayer_voice.dart';
import 'package:missal/platform/speech.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/theme.dart';

Prayer _prayer({required bool latin}) => Prayer(
  id: 'p',
  group: 'Basic prayers',
  en: 'Glory Be',
  la: latin ? 'Gloria Patri' : null,
  note: null,
  source: 't',
  checked: true,
  lines: [
    Line(
      id: 'l',
      source: 't',
      who: '',
      voice: Voice.aloud,
      la: latin ? 'Glória Patri.' : '',
      en: 'Glory be to the Father.',
    ),
  ],
);

/// A phone without the Romanian voice data.
class _NoRomanian extends StandInSpeech {
  _NoRomanian() : super(msPerLetter: 400);
  @override
  Future<bool> hasLanguage(String locale) async => locale != 'ro-RO';
}

Future<void> _pump(WidgetTester tester, Widget child, Settings s) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: themeFor(s, dark: false),
      home: Scaffold(body: ListView(children: [child])),
    ),
  );
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pump();
}

void main() {
  testWidgets('Play in Latin only when the prayer has a Latin text', (
    tester,
  ) async {
    final s = Settings.memory();
    await _pump(
      tester,
      PrayerPlayButtons(prayer: _prayer(latin: false), settings: s),
      s,
    );
    expect(find.text('Play in English'), findsOneWidget);
    expect(find.text('Play in Latin'), findsNothing);
  });

  testWidgets('the playing button reads Stop, and a second tap stops it', (
    tester,
  ) async {
    final s = Settings.memory();
    final speech = _NoRomanian();
    await _pump(
      tester,
      PrayerPlayButtons(
        prayer: _prayer(latin: true),
        settings: s,
        speech: speech,
      ),
      s,
    );
    await tester.runAsync(() async {
      await tester.tap(find.text('Play in Latin'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    expect(find.text('Stop'), findsOneWidget);
    expect(speech.spoken.single, 'Glòria Patri.');
    await tester.runAsync(() async {
      await tester.tap(find.text('Stop'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    expect(find.text('Stop'), findsNothing);
  });

  testWidgets(
    'Settings lists the six voices, Gregory first chosen, and keeps a new pick',
    (tester) async {
      final s = Settings.memory();
      await _pump(
        tester,
        LatinPrayerVoice(settings: s, speech: _NoRomanian()),
        s,
      );
      for (final n in [
        'Cecilia',
        'Gregory',
        'Agnes',
        'Ambrose',
        'Clare',
        'Jerome',
      ]) {
        expect(find.text(n), findsOneWidget);
      }
      expect(s.latinPrayerVoice, 'gregory');
      await tester.tap(find.text('Agnes'));
      await tester.pump();
      expect(s.latinPrayerVoice, 'agnes');
    },
  );

  testWidgets('a voice whose phone language is missing says so', (
    tester,
  ) async {
    final s = Settings.memory();
    await _pump(
      tester,
      LatinPrayerVoice(settings: s, speech: _NoRomanian()),
      s,
    );
    expect(
      find.textContaining('Needs the phone’s Romanian voice'),
      findsNWidgets(2),
    );
    expect(
      find.textContaining('Needs the phone’s Catalan voice'),
      findsNothing,
    );
  });
}
