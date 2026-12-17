// Rosary launch screen (style guide §9, Jason 2026-12-17): Begin Rosary shows on a phone without scrolling.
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
    'Begin Rosary fits on a 1080 x 2400 phone; a pinch zooms the rosary',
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
      // a pinch zooms the picture in, to look closer
      final c = t.getCenter(find.byType(RosaryThumb));
      final a = await t.startGesture(c - const Offset(20, 0), pointer: 1);
      final b = await t.startGesture(c + const Offset(20, 0), pointer: 2);
      for (var i = 1; i <= 5; i++) {
        await a.moveTo(c - Offset(20.0 + 12 * i, 0));
        await b.moveTo(c + Offset(20.0 + 12 * i, 0));
        await t.pump();
      }
      await a.up();
      await b.up();
      await t.pump(const Duration(milliseconds: 500));
      final viewer = t.widget<InteractiveViewer>(
        find.descendant(
          of: find.byType(RosaryThumb),
          matching: find.byType(InteractiveViewer),
        ),
      );
      expect(
        viewer.transformationController!.value.getMaxScaleOnAxis(),
        greaterThan(1.5),
      );
      expect(viewer.panEnabled, isTrue); // zoomed: one finger moves the picture
      // a double tap goes back to the whole rosary, and another zooms in again
      double scale() =>
          viewer.transformationController!.value.getMaxScaleOnAxis();
      Future<void> doubleTap() async {
        await t.tapAt(c);
        await t.pump(const Duration(milliseconds: 50));
        await t.tapAt(c);
        await t.pump(const Duration(milliseconds: 400));
      }

      await doubleTap();
      expect(scale(), closeTo(1, 0.01));
      await doubleTap();
      expect(scale(), closeTo(2.5, 0.01));
      await doubleTap(); // back to the whole rosary
      // press and hold magnifies, moving follows the finger, letting go shows the whole rosary again
      final g = await t.startGesture(c);
      await t.pump(const Duration(milliseconds: 600));
      expect(scale(), closeTo(2.5, 0.01));
      final before = viewer.transformationController!.value.getTranslation().y;
      await g.moveBy(const Offset(0, 60));
      await t.pump();
      expect(
        viewer.transformationController!.value.getTranslation().y,
        lessThan(before),
      ); // shows lower down
      await g.up();
      await t.pump();
      expect(scale(), closeTo(1, 0.01));
    },
  );
}
