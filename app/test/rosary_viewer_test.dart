// The full-screen rosary viewer (Jason 2026-12-19, Build 27): name at the top, up and down cycle the six views and
// roll over, ‹ › change the rosary, a tapped bead glows, the section label at the bottom left. R23.13.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/features/rosary/rosary_picture.dart';
import 'package:missal/features/rosary/rosary_viewer_screen.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';

void main() {
  testWidgets(
    'up and down cycle the views; ‹ › change the rosary; a tap glows',
    (t) async {
      t.view.physicalSize = const Size(824, 1830);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      String? chosen;
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(MissalTokens.dark, ThemeMaterial.vespers),
          home: RosaryViewerScreen(preset: '18', onPreset: (p) => chosen = p),
        ),
      );
      Future<void> settle() async {
        for (
          var i = 0;
          i < 25 && find.byType(RosaryPicture).evaluate().isEmpty;
          i++
        ) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)),
          );
          await t.pump();
        }
      }

      String section() =>
          t.widget<Text>(find.byKey(const Key('viewer-section'))).data!;
      await settle();
      expect(find.text('Classic Everyday'), findsOneWidget);
      expect(section(), 'Opening');
      expect(
        t.widget<RosaryPicture>(find.byType(RosaryPicture)).hands,
        isFalse,
      );
      await t.tap(find.byKey(const Key('viewer-up')));
      await t.pump();
      expect(section(), 'Decade 5'); // rolls over backwards
      for (var i = 0; i < 2; i++) {
        await t.tap(find.byKey(const Key('viewer-down')));
        await t.pump();
      }
      expect(section(), 'Decade 1'); // and forwards
      await settle();
      // tap the decade's 5th Hail Mary, where the camera puts it
      final pic = t.widget<RosaryPicture>(find.byType(RosaryPicture));
      final n = pic.layers.plan.nodes.firstWhere((n) => n.kind == 'ave');
      final cam = pic.camera, box = t.getRect(find.byType(RosaryPicture));
      await t.tapAt(
        box.topLeft +
            Offset(cam.dx + n.at.x * cam.scale, cam.dy + n.at.y * cam.scale),
      );
      await t.pump();
      expect(
        t.widget<RosaryPicture>(find.byType(RosaryPicture)).node,
        isNot(-1),
      );
      // Build 35 (R23.23): view-cycle (^ v) and zoom (- +) buttons sit inline at the top of the stage, not the AppBar
      final upRect = t.getRect(find.byKey(const Key('viewer-up')));
      final downRect = t.getRect(find.byKey(const Key('viewer-down')));
      final zOutRect = t.getRect(find.byKey(const Key('viewer-zoom-out')));
      final zInRect = t.getRect(find.byKey(const Key('viewer-zoom-in')));
      expect(upRect.top, closeTo(zInRect.top, 2));
      expect(downRect.top, closeTo(zOutRect.top, 2));
      expect(upRect.left, lessThan(zOutRect.left));
      expect(find.byKey(const Key('customize-rosary')), findsOneWidget);
      // 2-level zoom controls (Build 34, R23.22): mag-glass + / - step 1x -> 2x -> 4x and back to 1x
      final baseScale = t
          .widget<RosaryPicture>(find.byType(RosaryPicture))
          .camera
          .scale;
      expect(
        t
            .widget<IconButton>(find.byKey(const Key('viewer-zoom-out')))
            .onPressed,
        isNull,
      );
      expect(
        t.widget<IconButton>(find.byKey(const Key('viewer-zoom-in'))).onPressed,
        isNotNull,
      );
      await t.tap(find.byKey(const Key('viewer-zoom-in')));
      await t.pump();
      expect(
        t.widget<RosaryPicture>(find.byType(RosaryPicture)).camera.scale,
        closeTo(baseScale * 2.0, 0.001),
      );
      await t.tap(find.byKey(const Key('viewer-zoom-in')));
      await t.pump();
      expect(
        t.widget<RosaryPicture>(find.byType(RosaryPicture)).camera.scale,
        closeTo(baseScale * 4.0, 0.001),
      );
      expect(
        t.widget<IconButton>(find.byKey(const Key('viewer-zoom-in'))).onPressed,
        isNull,
      );
      await t.tap(find.byKey(const Key('viewer-zoom-out')));
      await t.pump();
      expect(
        t.widget<RosaryPicture>(find.byType(RosaryPicture)).camera.scale,
        closeTo(baseScale * 2.0, 0.001),
      );
      await t.tap(find.byKey(const Key('viewer-zoom-out')));
      await t.pump();
      expect(
        t.widget<RosaryPicture>(find.byType(RosaryPicture)).camera.scale,
        closeTo(baseScale, 0.001),
      );
      expect(
        t
            .widget<IconButton>(find.byKey(const Key('viewer-zoom-out')))
            .onPressed,
        isNull,
      );
      await t.tap(find.byKey(const Key('viewer-next')));
      await t.pump();
      expect(find.text('Dominican Habit'), findsOneWidget);
      expect(chosen, '01');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    },
  );
}
