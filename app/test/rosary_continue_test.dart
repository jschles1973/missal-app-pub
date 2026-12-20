// Continue Previous Rosary (Jason 2026-12-20, Build 28): the place is saved at each step and Continue returns to
// it; Begin Rosary starts fresh. R23.16.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/rosary/prayer_box.dart';
import 'package:missal/features/rosary/rosary_screen.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> open(WidgetTester t) async {
    t.view.physicalSize = const Size(824, 1830);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    final prayers = ContentPack.open('assets/packs/core.sqlite').prayers;
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(MissalTokens.dark, ThemeMaterial.vespers),
        home: RosaryScreen(
          prayers: prayers,
          settings: Settings.memory(),
          day: DateTime(2026, 12, 15),
        ),
      ),
    );
    for (
      var i = 0;
      i < 30 && find.byKey(const Key('begin-rosary')).evaluate().isEmpty;
      i++
    ) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await t.pump();
    }
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 200)),
    );
    await t.pump();
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 6; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 150)),
      );
      await t.pump(const Duration(milliseconds: 300));
    }
  }

  String said(WidgetTester t) {
    final b = t.widget<PrayerBox>(find.byType(PrayerBox));
    return '${b.label} ${b.lines.map((l) => l.id).join()}';
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  }

  testWidgets('Continue returns to the saved place; Begin starts fresh', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await open(t);
    expect(find.byKey(const Key('continue-rosary')), findsNothing);
    await t.ensureVisible(find.byKey(const Key('begin-rosary')));
    final oneH = t.getSize(find.byKey(const Key('begin-rosary'))).height;
    await t.tap(find.byKey(const Key('begin-rosary')));
    await settle(t);
    for (var i = 0; i < 3; i++) {
      await t.tap(find.byTooltip('Next'));
      await settle(t);
    }
    final label = said(t);
    await close(t); // the app is closed mid-rosary
    final prefs = (await t.runAsync(SharedPreferences.getInstance))!;
    await t.runAsync(
      () => prefs.setStringList('rosaryOpening', ['contrition']),
    ); // the settings change before Continue
    await open(t);
    final go = find.byKey(const Key('continue-rosary'));
    expect(go, findsOneWidget);
    await t.ensureVisible(go);
    expect(
      t.getSize(go).height,
      oneH,
    ); // the words wrap; the button does not grow
    expect(t.getSize(find.byKey(const Key('begin-rosary'))).height, oneH);
    await t.tap(go);
    await settle(t);
    expect(find.byKey(const Key('begin-rosary')), findsNothing);
    expect(said(t), label);
    await t.tap(find.byTooltip('Next'));
    await settle(t);
    expect(prefs.getStringList('rosaryProgress'), [
      'sorrowful',
      '4',
      '',
      '',
    ]); // still the list it began with, not today's settings
    await close(t);
    await open(t); // Begin Rosary instead: fresh, and the saved place is gone
    await t.ensureVisible(find.byKey(const Key('begin-rosary')));
    await t.tap(find.byKey(const Key('begin-rosary')));
    await settle(t);
    final p = await t.runAsync(SharedPreferences.getInstance);
    expect(p!.getStringList('rosaryProgress'), isNull);
    await close(t);
    await open(t);
    expect(find.byKey(const Key('continue-rosary')), findsNothing);
    await close(t);
  });
}
