// Rosary launch screen (style guide §9, Jason 2026-12-17/18): it fits a phone without scrolling; the expand window.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/rosary/rosary_screen.dart';
import 'package:missal/features/rosary/rosary_thumb.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';

import 'support/real_fonts.dart';

void main() {
  setUpAll(
    loadRealFonts,
  ); // the test font wraps the headings and would misplace the button
  testWidgets(
    'Begin Rosary fits on a 1080 x 2400 phone; the expand window magnifies and swipes',
    (t) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 2.625;
      // the emulator's status bar (52 dp) and gesture bar (24 dp)
      t.view.padding = const FakeViewPadding(top: 136, bottom: 63);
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
      await t.pump();
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 800)),
      );
      await t.pump();
      final begin = t.getRect(find.byKey(const Key('begin-rosary')));
      expect(begin.bottom, lessThanOrEqualTo(2400 / 2.625 - 24));
      // Build 35 (R23.23): launch rosary box exposes popup picker, full-screen viewer, and customize buttons inline
      final expandRect = t.getRect(find.byKey(const Key('rosary-expand')));
      final fullRect = t.getRect(
        find.byKey(const Key('rosary-launch-full-screen')),
      );
      final editRect = t.getRect(
        find.byKey(const Key('rosary-launch-customize')),
      );
      expect(expandRect.top, closeTo(fullRect.top, 1));
      expect(fullRect.top, closeTo(editRect.top, 1));
      expect(expandRect.right, lessThan(fullRect.left));
      expect(fullRect.right, lessThan(editRect.left));
      // expand window (Jason 12-18): hold magnifies, drags move it by the zoom, letting go shows it whole; swipes step
      await t.tap(find.byKey(const Key('rosary-expand')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 400));
      RosaryThumbState thumb() => t.state(find.byType(RosaryThumb));
      final c = t.getCenter(find.byType(RosaryThumb));
      final g = await t.startGesture(c);
      await t.pump();
      expect(thumb().shift, isNull); // a quick touch could still be a swipe
      await t.pump(RosaryThumb.hold + const Duration(milliseconds: 20));
      expect(thumb().shift, isNotNull);
      final y = thumb().shift!.dy;
      await g.moveBy(const Offset(0, 20));
      await t.pump();
      expect(thumb().shift!.dy, closeTo(y + 20 * RosaryThumb.zoom, 0.01));
      await g.up();
      await t.pump();
      expect(thumb().shift, isNull);
      final before = t.widget<Text>(find.byKey(const Key('picker-name'))).data;
      await t.flingFrom(c, const Offset(-120, 0), 800);
      await t.pump();
      expect(
        t.widget<Text>(find.byKey(const Key('picker-name'))).data,
        isNot(before),
      );
    },
  );
}
