// Leaving the app pauses the rosary: the voice stops and it stays on its bead (Jason 2026-12-19, Build 26).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/rosary/rosary_screen.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:missal/ui/widgets/round_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // one widget test per file (the mysteries load once): the screen-locked case is checked first, then leaving
  testWidgets('a locked screen keeps reading; switching away pauses it', (
    t,
  ) async {
    var screenOn = false;
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('missal/platform'),
      (c) async => c.method == 'screenOn' ? screenOn : null,
    );
    SharedPreferences.setMockInitialValues({
      'rosaryKeepOnLock': true,
    }); // Keep praying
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
    await t.tap(find.text('Full'));
    await t.pump();
    await t.ensureVisible(find.byKey(const Key('begin-rosary')));
    await t.tap(find.byKey(const Key('begin-rosary')));
    await t.pump();
    await t.tap(
      find.byKey(const Key('read-aloud')),
    ); // the first screen's one button
    await t.pump();
    expect(find.byTooltip('Pause reading'), findsOneWidget);
    // Back works only past the first prayer: it shows whether the rosary moved on
    bool movedOn() {
      final b = find.byWidgetPredicate(
        (w) => w is RoundButton && w.tip == 'Back',
      );
      // Back is hidden on the first screen while paused (Jason 2026-12-20)
      return b.evaluate().isNotEmpty && t.widget<RoundButton>(b).onTap != null;
    }

    void leave() {
      for (final s in [AppLifecycleState.inactive, AppLifecycleState.hidden]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
    }

    void back() {
      for (final s in [
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        t.binding.handleAppLifecycleStateChanged(s);
      }
    }

    leave(); // the power button: the screen is off
    await t.pump();
    await t.pump();
    expect(find.byTooltip('Pause reading'), findsOneWidget);
    back();
    await t.pump();
    screenOn = true; // Home, another app, or a call's screen
    leave();
    await t.pump();
    await t.pump();
    expect(find.byTooltip('Read aloud'), findsOneWidget);
    for (final s in [
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(s);
    }
    await t.pump(
      const Duration(seconds: 20),
    ); // reading everything would have moved on by now
    expect(find.byTooltip('Read aloud'), findsOneWidget);
    expect(movedOn(), isFalse);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
