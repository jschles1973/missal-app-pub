// The bead's light over the prayer box, the Glory Be's full light and the veil on the rosary under the box
// (Jason 2026-12-20, Build 28). R23.15.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/domain/rosary/plan.dart';
import 'package:missal/domain/rosary/spline.dart';
import 'package:missal/features/rosary/prayer_box.dart';
import 'package:missal/features/rosary/prayer_veil.dart';
import 'package:missal/features/rosary/rosary_picture.dart';
import 'package:missal/features/rosary/rosary_screen.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('the Glory Be chain gets a bead-sized light', () {
    const Pt at = (x: 100, y: 200), crucifix = (x: 0, y: 0);
    final chain = Node(at, 0, 'chain'), bead = Node(at, 20, 'ave');
    expect(
      glowSpot(chain, crucifix).$2,
      greaterThanOrEqualTo(glowSpot(bead, crucifix).$2 - 2),
    );
  });

  testWidgets(
    'the light is drawn over the prayer box; the rosary is veiled under it',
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
      await t.ensureVisible(find.byKey(const Key('begin-rosary')));
      await t.tap(find.byKey(const Key('begin-rosary')));
      for (var i = 0; i < 8; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await t.pump(const Duration(milliseconds: 300));
      }
      for (var i = 0; i < 4 && find.byType(PrayerBox).evaluate().isEmpty; i++) {
        final next = find.byTooltip('Next');
        await t.tap(next.evaluate().isEmpty ? find.byTooltip('Play') : next);
        for (var j = 0; j < 6; j++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 150)),
          );
          await t.pump(const Duration(milliseconds: 300));
        }
      }
      final order = <String>[];
      void walk(Element e) {
        final w = e.widget;
        if (w is PrayerBox) order.add('box');
        if (w is RosaryPicture) order.add(w.layer.name);
        e.visitChildren(walk);
      }

      t.element(find.byType(Scaffold).first).visitChildren(walk);
      expect(order, [
        'under',
        'box',
        'light',
      ]); // later in the Stack = drawn on top
      final veil = t
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((p) => p.foregroundPainter)
          .whereType<PrayerVeil>();
      expect(veil, hasLength(1));
      expect(veil.single.box.height, greaterThan(50));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    },
  );
}
