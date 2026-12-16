// Rosary screen (R23, Jason 2026-12-16): after the closing prayers, Begin Again and Exit.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/rosary/rosary_screen.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';

void main() {
  testWidgets(
    'after the closing prayers: Begin Again goes back to Choose the Mysteries',
    (t) async {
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
        i < 50 && find.byKey(const Key('begin-rosary')).evaluate().isEmpty;
        i++
      ) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await t.pump();
      }
      await t.tap(find.byKey(const Key('begin-rosary')));
      await t.pump();
      while (find.byKey(const Key('begin-again')).evaluate().isEmpty) {
        await t.tap(find.byTooltip('Next'), warnIfMissed: false);
        await t.pump(const Duration(seconds: 3));
      }
      expect(find.byKey(const Key('rosary-exit')), findsOneWidget);
      await t.tap(find.byKey(const Key('begin-again')));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Choose the Mysteries'), findsOneWidget);
    },
  );
}
