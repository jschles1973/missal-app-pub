// The mystery art choice shows at once, mid-rosary (Jason 2026-12-17), not from the next prayer.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/rosary/mystery_wash.dart';
import 'package:missal/features/rosary/rosary_screen.dart';
import 'package:missal/features/rosary/title_box.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'a new mystery art choice shows at once, mid-rosary (Jason 2026-12-17)',
    (t) async {
      SharedPreferences.setMockInitialValues({'rosaryArt': 'framed'});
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
      await t.ensureVisible(find.byKey(const Key('begin-rosary')));
      await t.tap(find.byKey(const Key('begin-rosary')));
      await t.pump();
      for (var i = 0; i < 9; i++) {
        await t.tap(find.byTooltip('Next'));
        await t.pump(const Duration(seconds: 2));
      }
      expect(
        find.byType(MysteryFrame),
        findsOneWidget,
      ); // the first mystery's card, framed
      await t.tap(find.byKey(const Key('rosary-sound')));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
      await t.scrollUntilVisible(
        find.byKey(const Key('mystery-art')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await t.tap(find.byKey(const Key('mystery-art')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.tap(find.text('Title card').last, warnIfMissed: false);
      await t.pump(const Duration(seconds: 1));
      await t
          .pageBack(); // Rosary Settings is its own page now (Jason 2026-12-20)
      await t.pump(const Duration(seconds: 1));
      expect(
        find.byType(MysteryFrame),
        findsNothing,
      ); // no frame: the painting fills the card now
      expect(find.byType(MysteryWash), findsOneWidget);
    },
  );
}
