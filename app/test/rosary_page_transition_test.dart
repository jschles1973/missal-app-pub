// Full-screen mystery art transitions (R23.18, Build 30): RosaryPicture keeps its state across decade transitions,
// and PageWash fades out during zoom-out (phase 1) before fading in the next mystery painting alongside the new card.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/rosary/mystery_wash.dart';
import 'package:missal/features/rosary/rosary_picture.dart';
import 'package:missal/features/rosary/rosary_screen.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Full screen art preserves RosaryPicture state and fades PageWash cleanly',
    (t) async {
      SharedPreferences.setMockInitialValues({'rosaryArt': 'page'});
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
        i < 40 && find.byKey(const Key('begin-rosary')).evaluate().isEmpty;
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
      // Wait for opening view to finish rendering so RosaryPicture is mounted
      for (
        var i = 0;
        i < 40 && find.byType(RosaryPicture).evaluate().isEmpty;
        i++
      ) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await t.pump();
      }
      expect(find.byType(RosaryPicture), findsWidgets);
      final picState = t.state(find.byType(RosaryPicture).first);

      // Step to First Mystery Announcement (9 taps: stage->open->sign->creed->pater->3 aves->glory->1st mystery)
      for (var i = 0; i < 9; i++) {
        await t.tap(find.byTooltip('Next'));
        await t.pump();
      }
      await t.pump(const Duration(milliseconds: 800));
      expect(find.byType(PageWash), findsOneWidget);
      final firstAsset = t.widget<PageWash>(find.byType(PageWash)).asset;
      expect(
        identical(t.state(find.byType(RosaryPicture).first), picState),
        isTrue,
      );

      // Step through First Decade to Fatima Prayer (Our Father + 10 Aves + Glory Be + Fatima = 13 taps)
      for (var i = 0; i < 13; i++) {
        await t.tap(find.byTooltip('Next'));
        await t.pump();
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await t.pump();
      }
      await t.pump(const Duration(milliseconds: 800));
      expect(find.text('Fatima Prayer'), findsOneWidget);
      expect(t.widget<PageWash>(find.byType(PageWash)).asset, firstAsset);

      // Advance from 1st Decade Fatima -> 2nd Mystery Announcement: enters phase 1 (zoom-out)
      await t.tap(find.byTooltip('Next'));
      await t.pump();
      // RosaryPicture must keep the exact same State instance (never unmounted)
      expect(
        identical(t.state(find.byType(RosaryPicture).first), picState),
        isTrue,
      );
      final washSwitcher = t.widget<AnimatedSwitcher>(
        find.descendant(
          of: find.byKey(const Key('rosary-page-wash')),
          matching: find.byType(AnimatedSwitcher),
        ),
      );
      expect(washSwitcher.child?.key, const ValueKey('no-wash'));

      // After phase 1 (1100 ms), phase 2 starts: new mystery painting fades in with the new card
      await t.pump(const Duration(milliseconds: 1200));
      expect(
        identical(t.state(find.byType(RosaryPicture).first), picState),
        isTrue,
      );
      final washAfter = t.widget<AnimatedSwitcher>(
        find.descendant(
          of: find.byKey(const Key('rosary-page-wash')),
          matching: find.byType(AnimatedSwitcher),
        ),
      );
      expect(washAfter.child, isA<PageWash>());
      expect((washAfter.child! as PageWash).asset, isNot(firstAsset));

      // Settle phase 2 -> phase 0
      await t.pump(const Duration(milliseconds: 1500));
      expect(
        identical(t.state(find.byType(RosaryPicture).first), picState),
        isTrue,
      );
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    },
  );
}
