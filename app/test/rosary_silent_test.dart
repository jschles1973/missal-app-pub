// AI Voice Mode Off (Jason 2026-12-20): the first screen shows only Next, and Play stays greyed out and unresponsive.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/rosary/prayer_box.dart';
import 'package:missal/features/rosary/rosary_screen.dart';
import 'package:missal/features/rosary/title_box.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:missal/ui/widgets/round_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // Off is the default, and the other rosary tests begin silent; one widget test per file (the mysteries load once)
  for (final mode in ['Off']) {
    testWidgets('AI Voice Mode $mode: one Next button first; Play disabled', (
      t,
    ) async {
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
      expect(find.byTooltip('Next'), findsOneWidget);
      expect(find.byTooltip('Read aloud'), findsNothing);
      await t.tap(find.byTooltip('Next'));
      await t.pump(const Duration(seconds: 2));
      final play = t.widget<RoundButton>(find.byKey(const Key('read-aloud')));
      expect(play.onTap, isNull);
      expect(find.byTooltip('Back'), findsOneWidget);
      // the title card fades in gently in every voice mode, including Off (R23.18)
      final card = t.widget<AnimatedSwitcher>(
        find
            .ancestor(
              of: find.byType(TitleBox),
              matching: find.byType(AnimatedSwitcher),
            )
            .first,
      );
      expect(
        card.duration,
        greaterThanOrEqualTo(const Duration(milliseconds: 500)),
      );
      // advancing to Sign of the Cross shows Next immediately alongside the prayer, top-aligned (R23.18)
      await t.tap(find.byTooltip('Next'));
      await t.pump();
      expect(find.byType(PrayerBox), findsOneWidget);
      expect(find.byKey(const Key('prayer-next')), findsOneWidget);
      final box = t.widget<AnimatedSwitcher>(
        find.descendant(
          of: find.byType(PrayerBox),
          matching: find.byType(AnimatedSwitcher),
        ),
      );
      final stack = box.layoutBuilder(const SizedBox(), const []) as Stack;
      expect(stack.alignment, Alignment.topLeft);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
