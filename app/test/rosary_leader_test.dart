// AI Voice Mode Leader (Jason 2026-12-20): the first screen shows only Play; pressing it reads and brings Back and Next.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/rosary/rosary_screen.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Off is the default, and the other rosary tests begin silent; one widget test per file (the mysteries load once)
  for (final mode in ['Leader']) {
    testWidgets(
      'AI Voice Mode $mode: one Play button first, then Back and Next',
      (t) async {
        SharedPreferences.setMockInitialValues({});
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
        await t.tap(find.text(mode));
        await t.pump();
        await t.ensureVisible(find.byKey(const Key('begin-rosary')));
        await t.tap(find.byKey(const Key('begin-rosary')));
        await t.pump();
        expect(find.byTooltip('Read aloud'), findsOneWidget);
        expect(find.byTooltip('Next'), findsNothing);
        expect(find.byTooltip('Back'), findsNothing);
        await t.tap(find.byKey(const Key('read-aloud')));
        await t.pump();
        expect(find.byTooltip('Pause reading'), findsOneWidget);
        expect(find.byTooltip('Next'), findsOneWidget);
        expect(find.byTooltip('Back'), findsOneWidget);
        await t.pumpWidget(
          const SizedBox(),
        ); // the reader stops with the screen
        await t.pump(const Duration(seconds: 5));
      },
    );
  }
}
