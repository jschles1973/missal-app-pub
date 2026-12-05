// Mute Phone without permission: forced Off, the warning and Allow (R8.17, R8.19, R8.20).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/silence/silence_settings.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/auto_silence.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/theme.dart';

import 'silence_test.dart' show FakePhone;
import 'support/open_today.dart';

void main() {
  late FakePhone phone;
  setUp(() => (phone = FakePhone())..install());
  tearDown(() => phone.remove());

  Future<Packs> packs() async => Packs(
    ContentPack.open('assets/packs/core.sqlite'),
    ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
  );

  String statusText(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('silence-status'))).data!;

  test('no permission forces On to Off and keeps the times (R8.17)', () async {
    phone.access = false;
    final s = Settings.memory()..silenceMode = SilenceMode.on;
    AutoSilence(s).start();
    await pumpEventQueue();
    expect(s.silenceMode, SilenceMode.off);
    expect(s.muteForcedFrom, SilenceMode.on);
    expect(s.forcedNotice, isTrue);
    expect(s.silenceRules, hasLength(1));
    // Permission back: the chosen mode returns (Jason, 2026-12-05).
    phone.access = true;
    s.update((x) => x.textSize = 20);
    await pumpEventQueue();
    expect(s.muteForcedFrom, isNull);
    expect(s.silenceMode, SilenceMode.on);
  });

  testWidgets('On without permission in Settings: pop-up with Allow (R8.17)', (
    tester,
  ) async {
    phone.access = false;
    final s = Settings.memory();
    await tester.pumpWidget(
      MaterialApp(
        theme: themeFor(s, dark: false),
        home: Scaffold(
          body: ListenableBuilder(
            listenable: s,
            builder: (_, _) => SilenceSettings(settings: s),
          ),
        ),
      ),
    );
    final auto = AutoSilence(s);
    await auto.start();
    await tester.tap(find.byKey(const Key('silence-on')));
    await tester.pumpAndSettle();
    expect(s.silenceMode, SilenceMode.off);
    expect(find.text('Mute forced off'), findsOneWidget);
    await tester.tap(find.byKey(const Key('schedule-news-allow')));
    await tester.pumpAndSettle();
    expect(phone.calls, contains('openAccess'));
  });

  testWidgets('forced off during a time: warning, Allow, pop-up (R8.19)', (
    tester,
  ) async {
    phone.access = false;
    final s = Settings.memory()
      ..muteForcedFrom = SilenceMode.scheduled
      ..forcedNotice = true;
    await pumpToday(
      tester,
      MissalApp(now: () => DateTime(2026, 11, 1, 9), packs: packs, settings: s),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mute forced off'), findsOneWidget);
    await tester.tap(find.byKey(const Key('schedule-news-ok')));
    await tester.pumpAndSettle();
    expect(statusText(tester), '\u26a0 Scheduled mute failed');
    expect(find.byKey(const Key('mute-allow')), findsOneWidget);
    await tester.tap(find.byKey(const Key('mute-allow')));
    await tester.pumpAndSettle();
    expect(phone.calls, contains('openAccess'));
  });

  testWidgets('no Android (Linux build): a plain note, no access button', (
    tester,
  ) async {
    // The desktop build has no Kotlin side, so the phone answers nothing.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('missal/silence'),
          (_) async => null,
        );
    final s = Settings.memory()..silenceMode = SilenceMode.on;
    await tester.pumpWidget(
      MaterialApp(
        theme: themeFor(s, dark: false),
        home: Scaffold(body: SilenceSettings(settings: s)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('silence-desktop')), findsOneWidget);
    expect(find.byKey(const Key('silence-access')), findsNothing);
  });
}
