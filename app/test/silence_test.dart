import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/platform/silence.dart';
import 'package:missal/state/auto_silence.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/features/settings/settings_screen.dart';
import 'package:missal/features/silence/schedule_screen.dart';
import 'package:missal/features/silence/silence_text.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/tokens.dart';

import 'support/open_today.dart';

/// A pretend phone on the "missal/silence" channel (R8).
class FakePhone {
  bool access = true;
  bool exactAlarms = true;
  bool notifications = true;
  bool silenced = false;

  /// Whether a scheduled time is running now.
  bool inWindow = false;
  String mode = 'off';
  final calls = <String>[];
  String? rules;

  void _apply() {
    final want = mode == 'on' || (mode == 'scheduled' && inWindow);
    if (want && !silenced && access) silenced = true;
    if (!want) silenced = false;
  }

  void install() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('missal/silence'), (
          c,
        ) async {
          calls.add(c.method);
          switch (c.method) {
            case 'status':
              return {
                'access': access,
                'exactAlarms': exactAlarms,
                'notifications': notifications,
                'silenced': silenced,
                'mode': mode,
              };
            case 'setMode':
              mode = (c.arguments as Map)['mode'] as String;
              _apply();
              return mode != 'on' || silenced;
            case 'setRules':
              rules = (c.arguments as Map)['rules'] as String;
              _apply();
              return true;
          }
          return true;
        });
  }

  void remove() => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('missal/silence'), null);
}

void main() {
  late FakePhone phone;
  setUp(() => (phone = FakePhone())..install());
  tearDown(() => phone.remove());

  Future<Packs> packs() async => Packs(
    ContentPack.open('assets/packs/core.sqlite'),
    ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
  );

  test('rules round-trip and read well', () {
    const r = SilenceRule(days: {0, 6}, start: '17:30', end: '07:00');
    final back = SilenceRule.fromJson(r.toJson());
    expect(back.days, {0, 6});
    expect((back.start, back.end), ('17:30', '07:00'));
    expect(clockText('00:05'), '12:05 AM');
    expect(clockText('13:00'), '1:00 PM');
    expect(scheduleSummary([SilenceRule.sunday]), 'Sundays 6:00 AM to 1:00 PM');
    expect(
      scheduleSummary([SilenceRule.sunday, r]),
      'Sundays 6:00 AM to 1:00 PM\nSundays, Saturdays 5:30 PM to 7:00 AM',
    );
  });

  test('the scheduled time that covers now, as the phone works it out', () {
    const late = SilenceRule(days: {6}, start: '22:00', end: '02:00');
    final rules = [SilenceRule.sunday, late];
    // Saturday 11 PM and Sunday 1 AM are inside Saturday's late time.
    expect(scheduledNow(rules, DateTime(2026, 10, 31, 23)), (
      DateTime(2026, 10, 31, 22),
      DateTime(2026, 11, 1, 2),
    ));
    expect(
      scheduledNow(rules, DateTime(2026, 11, 1, 1))?.$2,
      DateTime(2026, 11, 1, 2),
    );
    expect(scheduledNow(rules, DateTime(2026, 11, 1, 3)), isNull);
    expect(
      scheduledNow(rules, DateTime(2026, 11, 1, 6))?.$1,
      DateTime(2026, 11, 1, 6),
    );
    expect(scheduledNow(rules, DateTime(2026, 11, 1, 13)), isNull); // ends at 1
  });

  test('overlaps, across midnight and the end of the week (R8.2)', () {
    const sun = SilenceRule(days: {0}, start: '06:00', end: '13:00');
    const sunLate = SilenceRule(days: {0}, start: '12:59', end: '14:00');
    const sunAfter = SilenceRule(days: {0}, start: '13:00', end: '14:00');
    const satNight = SilenceRule(days: {6}, start: '22:00', end: '06:30');
    const monEarly = SilenceRule(days: {1}, start: '05:00', end: '07:00');
    const sunNight = SilenceRule(days: {0}, start: '23:00', end: '05:30');
    expect(overlapping([sun], sunLate), 0);
    expect(overlapping([sun], sunAfter), isNull); // ends as the other starts
    expect(overlapping([sun], satNight), 0); // Saturday night into Sunday
    expect(overlapping([sunNight], monEarly), 0); // Sunday night into Monday
    expect(overlapping([sun, sunLate], sunLate, skip: 1), 0);
    expect(
      overlapping([
        sun,
      ], const SilenceRule(days: {}, start: '06:00', end: '13:00')),
      isNull,
    );
  });

  testWidgets('the schedule refuses a bad time and asks about the next day', (
    tester,
  ) async {
    final s = Settings.memory()
      ..silenceRules = [
        const SilenceRule(days: {0}, start: '06:00', end: '13:00'),
        const SilenceRule(days: {6}, start: '18:00', end: '20:00'),
      ];
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(MissalTokens.light, ThemeMaterial.linen),
        home: ScheduleScreen(settings: s),
      ),
    );
    expect(find.text('Time 1'), findsOneWidget);
    expect(find.text('Time 2'), findsOneWidget);
    // Sunday on Time 2 (6 to 8 PM) doesn't overlap Time 1: allowed.
    await tester.tap(find.byKey(const Key('rule-1-day-0')));
    await tester.pumpAndSettle();
    expect(s.silenceRules[1].days, {0, 6});
    // The checks are the same for any change, so set start and end directly.
    Future<void> setTimes(String start, String end) async {
      final state = tester.element(find.byType(ScheduleScreen));
      await (tester.widget<ScheduleScreen>(find.byType(ScheduleScreen)))
          .changeForTest(state, 1, start: start, end: end);
    }

    // The same minute: refused.
    unawaited(setTimes('18:00', '18:00'));
    await tester.pumpAndSettle();
    expect(find.text('The end can\u2019t be the start'), findsOneWidget);
    await tester.tap(find.byKey(const Key('schedule-error-ok')));
    await tester.pumpAndSettle();
    expect(s.silenceRules[1].end, '20:00');
    // An end before the start: asks; No leaves it as it was.
    unawaited(setTimes('18:00', '02:00'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('next-day-ask')), findsOneWidget);
    expect(find.textContaining('8 hours later'), findsOneWidget);
    await tester.tap(find.byKey(const Key('next-day-no')));
    await tester.pumpAndSettle();
    expect(s.silenceRules[1].end, '20:00');
    // Yes: Saturday 6 PM to Sunday 2 AM is fine, and Sunday to Monday too.
    unawaited(setTimes('18:00', '02:00'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('next-day-yes')));
    await tester.pumpAndSettle();
    expect(s.silenceRules[1].end, '02:00');
    // Overlapping Time 1: refused, and the message names it.
    unawaited(setTimes('12:00', '14:00'));
    await tester.pumpAndSettle();
    expect(find.textContaining('overlap Time 1'), findsOneWidget);
    await tester.tap(find.byKey(const Key('schedule-error-ok')));
    await tester.pumpAndSettle();
    expect(s.silenceRules[1].start, '18:00');
    expect(s.silenceRules[1].end, '02:00');
  });

  test('the mode and the times go to the phone, which keeps them', () async {
    final s = Settings.memory();
    AutoSilence(s).start();
    await pumpEventQueue();
    expect(phone.mode, 'off');
    expect(phone.rules, contains('"start":"06:00"'));
    s.update((x) => x.silenceMode = SilenceMode.scheduled);
    await pumpEventQueue();
    expect(phone.mode, 'scheduled');
    // Changing the mode never clears the times (R8.10).
    s.update((x) => x.silenceMode = SilenceMode.off);
    await pumpEventQueue();
    expect(phone.mode, 'off');
    expect(s.silenceRules, hasLength(1));
    expect(phone.rules, contains('"start":"06:00"'));
  });

  testWidgets('Settings: modes, times and the warnings (R8.12)', (
    tester,
  ) async {
    phone.access = false;
    final s = Settings.memory();
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(MissalTokens.light, ThemeMaterial.linen),
        home: SettingsScreen(settings: s),
      ),
    );
    await tester.pumpAndSettle();
    final list = find
        .descendant(
          of: find.byType(SettingsScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byKey(const Key('silence-scheduled')),
      200,
      scrollable: list,
    );
    await tester.ensureVisible(find.byKey(const Key('silence-scheduled')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('silence-access')), findsNothing);
    await tester.tap(find.byKey(const Key('silence-scheduled')));
    await tester.pumpAndSettle();
    expect(s.silenceMode, SilenceMode.scheduled);
    expect(find.byKey(const Key('silence-access')), findsOneWidget);
    // Access granted in the phone's settings; back in the app it's gone.
    phone.access = true;
    phone.exactAlarms = false;
    phone.notifications = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('silence-access')), findsNothing);
    expect(find.byKey(const Key('silence-alarms')), findsOneWidget);
    expect(find.byKey(const Key('silence-notifications')), findsOneWidget);
    // The scheduler: add a time, pick Saturday, drop Sunday.
    await tester.scrollUntilVisible(
      find.byKey(const Key('edit-schedule')),
      100,
      scrollable: list,
    );
    await tester.tap(find.byKey(const Key('edit-schedule')));
    await tester.pumpAndSettle();
    expect(find.text('Silence from 6:00 AM'), findsOneWidget);
    await tester.tap(find.byKey(const Key('add-rule')));
    await tester.pumpAndSettle();
    expect(s.silenceRules, hasLength(2));
    // A new time starts with no days, so it overlaps nothing yet.
    expect(s.silenceRules[1].days, isEmpty);
    await tester.tap(find.byKey(const Key('rule-1-day-6')));
    await tester.pumpAndSettle();
    expect(s.silenceRules[1].days, {6});
    await tester.tap(find.byKey(const Key('rule-0-remove')));
    await tester.pumpAndSettle();
    expect(s.silenceRules.single.days, {6});
    await tester.tap(find.byKey(const Key('rule-0-day-6')));
    await tester.pumpAndSettle();
    expect(find.text('Pick at least one day.'), findsOneWidget);
    // Remove all times asks first (R8.10).
    await tester.tap(find.byKey(const Key('remove-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(s.silenceRules, hasLength(1));
    await tester.tap(find.byKey(const Key('remove-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('remove-all-yes')));
    await tester.pumpAndSettle();
    expect(s.silenceRules, isEmpty);
    expect(find.text('No times yet.'), findsOneWidget);
    // At most ten times (Jason).
    Future<void> toAdd() async {
      await tester.scrollUntilVisible(
        find.byKey(const Key('add-rule')),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
    }

    for (var i = 0; i < maxSilenceRules; i++) {
      await toAdd();
      await tester.tap(find.byKey(const Key('add-rule')));
      await tester.pumpAndSettle();
    }
    expect(s.silenceRules, hasLength(maxSilenceRules));
    await toAdd();
    await tester.tap(find.byKey(const Key('add-rule')));
    await tester.pumpAndSettle();
    expect(s.silenceRules, hasLength(maxSilenceRules));
    expect(find.text('Up to 10 times.'), findsOneWidget);
  });

  Future<void> openMass(WidgetTester tester, Settings s) async {
    await pumpToday(
      tester,
      MissalApp(now: () => DateTime(2026, 11, 29), packs: packs, settings: s),
    );
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
  }

  // The status line is on the Missal card under the Mass (Jason, 2026-11-28).
  String statusText(WidgetTester tester) => tester
      .widget<Text>(
        find.byKey(const Key('silence-status'), skipOffstage: false),
      )
      .data!;

  IconData soundIcon(WidgetTester tester) => tester
      .widget<Icon>(
        find
            .descendant(
              of: find.byKey(const Key('sound-button')),
              matching: find.byType(Icon),
            )
            .first,
      )
      .icon!;

  testWidgets('the sound button: silence at once, ask before sound (R8.8)', (
    tester,
  ) async {
    final s = Settings.memory();
    await openMass(tester, s);
    expect(soundIcon(tester), Icons.volume_up_outlined);
    // Off: one tap silences, no question (the panic button).
    await tester.tap(find.byKey(const Key('sound-button')));
    await tester.pumpAndSettle();
    expect(phone.silenced, isTrue);
    expect(s.silenceMode, SilenceMode.on);
    expect(soundIcon(tester), Icons.volume_off_outlined);
    expect(statusText(tester), 'Mute is On');
    // On: asks first; Cancel leaves it silent.
    await tester.tap(find.byKey(const Key('sound-button')));
    await tester.pumpAndSettle();
    expect(find.text('Turn on the sound?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sound-cancel')));
    await tester.pumpAndSettle();
    expect(phone.silenced, isTrue);
    await tester.tap(find.byKey(const Key('sound-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sound-on')));
    await tester.pumpAndSettle();
    expect(phone.silenced, isFalse);
    expect(s.silenceMode, SilenceMode.off);
    expect(statusText(tester), 'Mute schedule ignored');
    // Leaving the Mass doesn't change the sound (R8.6).
    await tester.tap(find.byKey(const Key('sound-button')));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(phone.silenced, isTrue);
  });

  testWidgets('the button overrides the schedule, both ways (R8.8, R8.9)', (
    tester,
  ) async {
    final s = Settings.memory()..silenceMode = SilenceMode.scheduled;
    phone
      ..mode = 'scheduled'
      ..inWindow = true
      ..silenced = true;
    await openMass(tester, s);
    expect(soundIcon(tester), Icons.volume_off_outlined);
    expect(find.byKey(const Key('sound-schedule-badge')), findsOneWidget);
    expect(statusText(tester), startsWith('Mute is scheduled'));
    await tester.tap(find.byKey(const Key('sound-button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sound-on')));
    await tester.pumpAndSettle();
    expect(s.silenceMode, SilenceMode.off);
    expect(phone.silenced, isFalse);
    expect(s.silenceRules, hasLength(1)); // the times are kept
    // Scheduled, outside a scheduled time: one tap silences (mode On).
    phone.inWindow = false;
    s.update((x) => x.silenceMode = SilenceMode.scheduled);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sound-button')));
    await tester.pumpAndSettle();
    expect(s.silenceMode, SilenceMode.on);
    expect(phone.silenced, isTrue);
    expect(find.byKey(const Key('sound-schedule-badge')), findsNothing);
  });

  testWidgets('the status line on the home screen (R8.7)', (tester) async {
    final s = Settings.memory()..silenceMode = SilenceMode.scheduled;
    phone
      ..mode = 'scheduled'
      ..inWindow = true
      ..silenced = true;
    var now = DateTime(2026, 11, 1, 9); // Sunday 9:00 AM, in the Sunday time
    await pumpToday(
      tester,
      MissalApp(now: () => now, packs: packs, settings: s),
    );
    await tester.pumpAndSettle();
    // The sound button belongs to the Mass screen only.
    expect(find.byKey(const Key('sound-button')), findsNothing);
    expect(statusText(tester), 'Mute is scheduled\nPhone is muted now');
    // After the time: the next one.
    now = DateTime(2026, 11, 1, 14);
    phone
      ..inWindow = false
      ..silenced = false;
    s.update((x) => x.silenceRules = [...x.silenceRules]);
    await tester.pumpAndSettle();
    expect(
      statusText(tester),
      'Mute is scheduled\nNext: Sunday 6:00\u00a0AM\u2060\u2013\u20601:00\u00a0PM',
    );
    s.update((x) => x.silenceMode = SilenceMode.off);
    await tester.pumpAndSettle();
    expect(statusText(tester), 'Mute schedule ignored');
    // Turn on sets Scheduled at once (R8.20).
    await tester.tap(find.byKey(const Key('schedule-news-ok')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('mute-turn-on')));
    await tester.tap(find.byKey(const Key('mute-turn-on')));
    await tester.pumpAndSettle();
    expect(s.silenceMode, SilenceMode.scheduled);
    s.update(
      (x) => x
        ..silenceMode = SilenceMode.off
        ..silenceRules = [],
    );
    await tester.pumpAndSettle();
    expect(statusText(tester), 'Mute is Off');
  });

  testWidgets('a pop-up when a scheduled time starts and ends in the app', (
    tester,
  ) async {
    final s = Settings.memory()..silenceMode = SilenceMode.scheduled;
    phone.mode = 'scheduled';
    await openMass(tester, s);
    expect(find.byKey(const Key('schedule-news')), findsNothing);
    // The phone's alarm silences it while the Mass is open.
    phone
      ..inWindow = true
      ..silenced = true;
    await tester.pump(const Duration(seconds: 21));
    await tester.pumpAndSettle();
    expect(find.text('Scheduled silence started'), findsOneWidget);
    // Not closed, and the time ends: the new pop-up replaces it.
    phone
      ..inWindow = false
      ..silenced = false;
    await tester.pump(const Duration(seconds: 21));
    await tester.pumpAndSettle();
    expect(find.text('Scheduled silence ended'), findsOneWidget);
    expect(find.text('Scheduled silence started'), findsNothing);
    expect(find.byKey(const Key('schedule-news')), findsOneWidget);
    await tester.tap(find.byKey(const Key('schedule-news-ok')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('schedule-news')), findsNothing);
    // While the app is not in front: no pop-up, then or on coming back.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    phone
      ..inWindow = true
      ..silenced = true;
    await tester.pump(const Duration(seconds: 21));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('schedule-news')), findsNothing);
  });

  testWidgets('no access: the Mass says so and offers the setting', (
    tester,
  ) async {
    phone.access = false;
    final s = Settings.memory();
    await openMass(tester, s);
    await tester.tap(find.byKey(const Key('sound-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('silence-denied')), findsOneWidget);
    expect(s.silenceMode, SilenceMode.off);
    expect(phone.mode, 'off');
  });
}
