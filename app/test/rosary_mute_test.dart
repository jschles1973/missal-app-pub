// True Rosary mute, Pause on lock, and Settings pause (R23.14, R23.18, Jason 2026-12-21, Build 30).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/rosary/rosary_screen.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // one widget test per file (the mysteries load once)
  testWidgets(
    'Mute keeps progression; Settings and screen lock pause reading',
    (t) async {
      var screenOn = false;
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('missal/platform'),
        (c) async => c.method == 'screenOn' ? screenOn : null,
      );
      SharedPreferences.setMockInitialValues(
        {},
      ); // When the screen locks: Pause (the default)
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

      // True Mute: deadens sound without pausing, advancing, or restarting; speaker icon reflects state (R23.19)
      IconData? muteIcon() =>
          (t.widget<IconButton>(find.byKey(const Key('rosary-mute'))).icon
                  as Icon)
              .icon;
      expect(find.byTooltip('Mute Rosary'), findsOneWidget);
      expect(muteIcon(), Icons.volume_up);
      await t.tap(find.byKey(const Key('rosary-mute')));
      await t.pump();
      expect(find.byTooltip('Unmute Rosary'), findsOneWidget);
      expect(muteIcon(), Icons.volume_off);
      expect(find.byTooltip('Pause reading'), findsOneWidget);
      await t.tap(find.byKey(const Key('rosary-mute')));
      await t.pump();
      expect(find.byTooltip('Mute Rosary'), findsOneWidget);
      expect(muteIcon(), Icons.volume_up);
      expect(find.byTooltip('Pause reading'), findsOneWidget);

      // Opening Rosary Settings pauses the active reader (R23.18)
      await t.tap(find.byKey(const Key('rosary-sound')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.pageBack();
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byTooltip('Read aloud'), findsOneWidget);

      // Resume reading, then open App Settings: also pauses the active reader (R23.18)
      await t.tap(find.byKey(const Key('read-aloud')));
      await t.pump();
      expect(find.byTooltip('Pause reading'), findsOneWidget);
      await t.tap(find.byKey(const Key('open-settings')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.pageBack();
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      expect(find.byTooltip('Read aloud'), findsOneWidget);

      // Screen lock (Pause on lock): pauses reading and stays paused on unlock
      await t.tap(find.byKey(const Key('read-aloud')));
      await t.pump();
      expect(find.byTooltip('Pause reading'), findsOneWidget);

      void lock() {
        for (final s in [
          AppLifecycleState.inactive,
          AppLifecycleState.hidden,
        ]) {
          t.binding.handleAppLifecycleStateChanged(s);
        }
      }

      void unlock() {
        for (final s in [
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.inactive,
          AppLifecycleState.resumed,
        ]) {
          t.binding.handleAppLifecycleStateChanged(s);
        }
      }

      lock();
      await t.pump();
      await t.pump();
      expect(find.byTooltip('Read aloud'), findsOneWidget);
      unlock();
      await t.pump(const Duration(seconds: 2));
      expect(find.byTooltip('Read aloud'), findsOneWidget);
      expect(find.byTooltip('Mute Rosary'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    },
  );
}
