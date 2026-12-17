// The main menu, the Training screen, Back one level at a time, and the status tap.
// Requirements R21.1-R21.11 and R8.14, tasks 9.8 and 9.9.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/about/about_screen.dart';
import 'package:missal/features/library/library_screen.dart';
import 'package:missal/features/menu/main_menu_screen.dart';
import 'package:missal/features/menu/training_screen.dart';
import 'package:missal/features/settings/settings_screen.dart';
import 'package:missal/features/silence/schedule_screen.dart';
import 'package:missal/features/today/today_screen.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/tokens.dart';

import 'support/open_today.dart';

void main() {
  final fixed = DateTime(2026, 12, 8);
  Future<Packs> packs() async => Packs(
    ContentPack.open('assets/packs/core.sqlite'),
    ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
  );

  // A phone-sized screen (390 by 844), so the whole menu shows.
  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
  }

  Future<void> start(WidgetTester tester) async {
    phone(tester);
    await tester.pumpWidget(MissalApp(now: () => fixed, packs: packs));
    await tester.pump();
  }

  Future<void> tapAndBack(WidgetTester tester, String key, Type screen) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    expect(find.byType(screen), findsOneWidget, reason: key);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(MainMenuScreen), findsOneWidget);
    expect(find.byType(screen), findsNothing);
  }

  testWidgets('opens on the menu with the day, five buttons and Exit', (
    tester,
  ) async {
    await start(tester);
    expect(find.byType(MainMenuScreen), findsOneWidget);
    expect(find.text('MISSAL'), findsOneWidget);
    final day = tester.widget<Text>(find.byKey(const Key('menu-day'))).data!;
    expect(day, startsWith('Tuesday, December 8, 2026\n'));
    expect(day, contains('Immaculate'));
    final keys = ['missal', 'training', 'library', 'settings', 'about', 'exit'];
    final ys = [
      for (final k in keys) tester.getTopLeft(find.byKey(Key('menu-$k'))).dy,
    ];
    expect(ys, orderedEquals([...ys]..sort()));
  });

  testWidgets('each button opens its screen and Back returns', (tester) async {
    await start(tester);
    await tapAndBack(tester, 'menu-missal', TodayScreen);
    await tapAndBack(tester, 'menu-training', TrainingScreen);
    await tapAndBack(tester, 'menu-library', LibraryScreen);
    await tapAndBack(tester, 'menu-settings', SettingsScreen);
    await tapAndBack(tester, 'menu-about', AboutScreen);
  });

  testWidgets('the Library opens as before, titled Library', (tester) async {
    await start(tester);
    await tester.tap(find.byKey(const Key('menu-library')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Library'), findsOneWidget);
    expect(find.byKey(const Key('shelf-prayers')), findsOneWidget);
  });

  testWidgets('the settings gear opens Settings from every menu screen', (
    tester,
  ) async {
    await start(tester);
    // The main menu's own gear, top right, must take the tap (R21.11).
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget, reason: 'menu');
    await tester.pageBack();
    await tester.pumpAndSettle();
    for (final key in ['menu-training', 'menu-library']) {
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      final screen = find.byType(AppBar).first;
      expect(
        find.descendant(
          of: screen,
          matching: find.byIcon(Icons.settings_outlined),
        ),
        findsOneWidget,
        reason: key,
      );
      await tester.tap(find.byKey(const Key('open-settings')));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget, reason: key);
      // Back to the screen, then back to the menu for the next one.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('the Calendar has a settings gear (R21.11)', (tester) async {
    await start(tester);
    await tester.tap(find.byKey(const Key('menu-missal')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-calendar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('Exit closes the app', (tester) async {
    var closed = false;
    phone(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(MissalTokens.light, ThemeMaterial.linen),
        home: MainMenuScreen(
          now: () => fixed,
          packs: packs,
          settings: Settings.memory(),
          exit: () async => closed = true,
        ),
      ),
    );
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('menu-exit')));
    await tester.tap(find.byKey(const Key('menu-exit')));
    expect(closed, isTrue);
  });

  testWidgets('Training lists four items, coming soon, that open nothing', (
    tester,
  ) async {
    await start(tester);
    await tester.tap(find.byKey(const Key('menu-training')));
    await tester.pumpAndSettle();
    for (final (_, title, _) in TrainingScreen.items) {
      final tile = find.byKey(Key('training-$title'));
      expect(tile, findsOneWidget);
      expect(tester.widget<ListTile>(tile).enabled, isFalse);
      await tester.tap(tile, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(TrainingScreen), findsOneWidget);
    }
    expect(find.textContaining('coming soon'), findsNWidgets(4));
    // Latin primer shows a person speaking, not a translation glyph (Jason, 2026-11-22).
    final primer = find.byKey(const Key('training-Latin primer'));
    expect(
      find.descendant(
        of: primer,
        matching: find.byIcon(Icons.record_voice_over_outlined),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Back goes Mass, then Today, then the menu', (tester) async {
    await pumpToday(tester, MissalApp(now: () => fixed, packs: packs));
    expect(find.byType(BackButton), findsOneWidget);
    await tapBegin(
      tester,
    ); // the launch screen's headings push it below a test screen
    await tester.pumpAndSettle();
    expect(find.byType(TodayScreen), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(TodayScreen), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(MainMenuScreen), findsOneWidget);
    expect(find.byType(TodayScreen), findsNothing);
  });

  testWidgets('the silence status opens the schedule on Today', (tester) async {
    // Scheduled, so the button beside the line is the schedule's (R8.20).
    final s = Settings.memory()..silenceMode = SilenceMode.scheduled;
    await pumpToday(
      tester,
      MissalApp(now: () => fixed, packs: packs, settings: s),
    );
    await tester.tap(find.byKey(const Key('silence-status-tap')));
    await tester.pumpAndSettle();
    expect(find.byType(ScheduleScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(TodayScreen), findsOneWidget);
  });

  testWidgets('the schedule button on the Missal card opens the schedule', (
    tester,
  ) async {
    // Scheduled, so the button beside the line is the schedule's (R8.20).
    final s = Settings.memory()..silenceMode = SilenceMode.scheduled;
    await pumpToday(
      tester,
      MissalApp(now: () => fixed, packs: packs, settings: s),
    );
    await tester.tap(find.byKey(const Key('silence-schedule')));
    await tester.pumpAndSettle();
    expect(find.byType(ScheduleScreen), findsOneWidget);
  });

  testWidgets('the Mass screen shows no silence status (Jason, 2026-11-28)', (
    tester,
  ) async {
    await pumpToday(tester, MissalApp(now: () => fixed, packs: packs));
    await tapBegin(
      tester,
    ); // the launch screen's headings push it below a test screen
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('silence-status')), findsNothing);
  });

  for (final dark in [false, true]) {
    testWidgets('menu and Training pass the accessibility checks, '
        '${dark ? 'dark' : 'light'}', (tester) async {
      final handle = tester.ensureSemantics();
      tester.platformDispatcher.platformBrightnessTestValue = dark
          ? Brightness.dark
          : Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      await start(tester);
      await tester.pumpAndSettle();
      for (final where in ['menu', 'Training']) {
        if (where == 'Training') {
          await tester.tap(find.byKey(const Key('menu-training')));
          await tester.pumpAndSettle();
        }
        for (final g in [
          androidTapTargetGuideline,
          labeledTapTargetGuideline,
          textContrastGuideline,
        ]) {
          final r = await g.evaluate(tester);
          expect(r.passed, isTrue, reason: '$where:\n${r.reason}');
        }
      }
      handle.dispose();
    });
  }
}
