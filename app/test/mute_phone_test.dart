// Mute Phone without permission: forced Off, the warning and Allow (R8.17, R8.19, R8.20).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/auto_silence.dart';
import 'package:missal/state/settings.dart';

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
    // Permission back: the forced mark is cleared, the mode stays Off.
    phone.access = true;
    s.update((x) => x.textSize = 20);
    await pumpEventQueue();
    expect(s.muteForcedFrom, isNull);
    expect(s.silenceMode, SilenceMode.off);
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
}
