// The English prayer voice: Settings lists Google's man and woman, and a phone without the
// named voice gets a prompt, never another voice (R7.10, R20.3).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/model.dart';
import 'package:missal/features/library/prayer_read_aloud.dart';
import 'package:missal/features/settings/english_prayer_voice.dart';
import 'package:missal/platform/speech.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/theme.dart';

final _prayer = Prayer(
  id: 'p',
  group: 'Basic prayers',
  en: 'Glory Be',
  la: null,
  note: null,
  source: 't',
  checked: true,
  lines: [
    Line(
      id: 'l',
      source: 't',
      who: '',
      voice: Voice.aloud,
      la: '',
      en: 'Glory be to the Father.',
    ),
  ],
);

/// A phone with Google's woman voice but not the man.
class _NoMan extends StandInSpeech {
  _NoMan() : super(msPerLetter: 1);
  @override
  Future<bool> hasVoice(String voice) async => voice != 'en-us-x-iom-local';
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
  testWidgets(
    'Settings lists Man and Woman, Man first chosen, and keeps a pick',
    (tester) async {
      final s = Settings.memory();
      await _pump(tester, EnglishPrayerVoice(settings: s, speech: _NoMan()), s);
      expect(find.text('Man'), findsOneWidget);
      expect(find.text('Woman'), findsOneWidget);
      expect(s.englishPrayerVoice, 'man');
      expect(find.textContaining('Needs Google’s US English'), findsOneWidget);
      await tester.tap(find.text('Woman'));
      await tester.pump();
      expect(s.englishPrayerVoice, 'woman');
    },
  );

  testWidgets('a missing English voice prompts and speaks nothing', (
    tester,
  ) async {
    final s = Settings.memory();
    final speech = _NoMan();
    await _pump(
      tester,
      SizedBox(
        height: 400,
        child: PrayerReadAloud(
          prayer: _prayer,
          settings: s,
          speech: speech,
          latin: () => Future.error('not in this test'),
          builder: (context, controls) => controls,
        ),
      ),
      s,
    );
    await tester.runAsync(() async {
      await tester.tap(find.byKey(const Key('deck-play')));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    expect(find.textContaining('needs Google’s US English'), findsOneWidget);
    expect(speech.spoken, isEmpty);
  });
}
