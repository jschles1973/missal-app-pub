// A prayer's reading controls, deck and voice list (R7.7, R7.8, R7.9, task M20; mock-up v3).

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/latin_voice_data.dart';
import 'package:missal/domain/latin_voice.dart';
import 'package:missal/domain/model.dart';
import 'package:missal/features/library/prayer_read_aloud.dart';
import 'package:missal/platform/sound_player.dart';
import 'package:missal/platform/speech.dart';
import 'package:missal/platform/voice_engine.dart';
import 'package:missal/platform/voice_files.dart';
import 'package:missal/state/latin_speech.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:missal/ui/widgets/surface/raised.dart';

class _Silent implements SoundPlayer {
  @override
  Future<void> play(Uint8List wav) async {}
  @override
  Future<void> stop() async {}
}

// The real voices.json and word lists; no engine is started in these tests.
LatinSpeech _latin() => LatinSpeech(
  data: LatinVoiceData(
    LatinVoices.fromJson(
      jsonDecode(File('assets/voices/voices.json').readAsStringSync())
          as Map<String, dynamic>,
    ),
    const {},
    const {},
    const {},
  ),
  files: FolderVoiceFiles('.'),
  engine: () => Future<VoiceEngine>.error('no engine in tests'),
  player: _Silent(),
);

Line _l(String la, String en, [String who = '']) =>
    Line(id: en, source: 't', who: who, voice: Voice.aloud, la: la, en: en);

Prayer _prayer({bool latin = true}) => Prayer(
  id: 'ave',
  group: 'Basic prayers',
  en: 'Hail Mary',
  la: latin ? 'Ave Maria' : null,
  note: null,
  source: 't',
  checked: true,
  lines: [
    _l(latin ? 'Ave María, grátia plena.' : '', 'Hail Mary, full of grace.'),
    _l(
      latin ? 'Sancta María, ora pro nobis.' : '',
      'Holy Mary, pray for us.',
      '℟',
    ),
  ],
);

Future<void> _pump(
  WidgetTester tester,
  Settings s,
  Prayer p, {
  bool dark = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: themeFor(s, dark: dark),
      home: Scaffold(
        body: PrayerReadAloud(
          prayer: p,
          settings: s,
          speech: StandInSpeech(msPerLetter: 1),
          latin: () async => _latin(),
          builder: (context, controls) => ListView(children: [controls]),
        ),
      ),
    ),
  );
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pump();
}

void main() {
  testWidgets('Read in, Voices and the voice button, all one height', (
    tester,
  ) async {
    final s = Settings.memory();
    await _pump(tester, s, _prayer());
    expect(find.text('Voice: George'), findsOneWidget);
    double track(String key) => tester
        .getSize(
          find
              .descendant(
                of: find.byKey(Key(key)),
                matching: find.byType(ControlFace),
              )
              .first,
        )
        .height;
    expect(track('read-in'), 36);
    expect(track('voices'), 36);
    expect(tester.getSize(find.byKey(const Key('prayer-voice'))).height, 36);
    await tester.tap(find.text('Two voices'));
    await tester.pump();
    expect(s.twoVoices, isTrue);
    expect(find.text('Prayer voice: George'), findsOneWidget);
    expect(find.text('Response voice: Dora'), findsOneWidget);
  });

  testWidgets('no Read in slider when the prayer has no Latin', (tester) async {
    await _pump(tester, Settings.memory(), _prayer(latin: false));
    expect(find.byKey(const Key('read-in')), findsNothing);
    expect(find.byKey(const Key('voices')), findsOneWidget);
  });

  testWidgets('six deck buttons; Stop greyed until playing', (tester) async {
    await _pump(tester, Settings.memory(), _prayer());
    for (final k in ['start', 'back', 'play', 'stop', 'forward', 'end']) {
      expect(find.byKey(Key('deck-$k')), findsOneWidget);
    }
    expect(
      tester.widget<IconButton>(find.byKey(const Key('deck-stop'))).onPressed,
      isNull,
    );
    expect(
      tester.widget<IconButton>(find.byKey(const Key('deck-play'))).onPressed,
      isNotNull,
    );
  });

  for (final dark in [false, true]) {
    testWidgets(
      'voice list: eight voices in theme colors, sliders level with the row (dark: $dark)',
      (tester) async {
        final s = Settings.memory();
        await _pump(tester, s, _prayer(), dark: dark);
        await tester.tap(find.byKey(const Key('prayer-voice')));
        await tester.pumpAndSettle();
        expect(find.text('Voice (Latin)'), findsOneWidget);
        for (final n in [
          'Dora',
          'Ona',
          'Serena',
          'George',
          'Alex',
          'Santa',
          'Nicola',
          'Riccardo',
        ]) {
          expect(find.text(n), findsOneWidget);
        }
        final t = tester.element(find.text('Dora')).tokens;
        expect(tester.widget<Text>(find.text('Dora')).style!.color, t.ink);
        expect(
          tester.widget<Text>(find.text('Woman').first).style!.color,
          t.muted,
        );
        final dot = tester.getCenter(
          find.descendant(
            of: find.byKey(const Key('voice-george')),
            matching: find.byType(Radio<String>),
          ),
        );
        final speed = tester.getCenter(find.byKey(const Key('voice-speed')));
        expect((speed.dy - dot.dy).abs(), lessThan(1.5));
        await tester.tap(find.text('Ona'));
        await tester.pumpAndSettle();
        expect(s.latinPrayerVoice, 'ona');
        await tester.tap(
          find.byKey(const Key('voice-reverb')),
          warnIfMissed: false,
        );
        await tester.pumpAndSettle();
        expect(s.tuningOf('ona').reverb, closeTo(.5, .05));
      },
    );
  }
}
