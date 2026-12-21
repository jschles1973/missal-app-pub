// One hand (Jason 2026-12-20, Build 28): moving to a new view crossfades only the rosary under one picture and one
// hand; after the fifth decade the hand goes to the medal of the opening view. R23.6.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/domain/rosary/rosary_steps.dart';
import 'package:missal/features/rosary/rosary_picture.dart';
import 'package:missal/features/rosary/rosary_screen.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('one picture and one hand through every view change', (t) async {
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
    await t.pump();
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 150)),
        );
        await t.pump(const Duration(milliseconds: 300));
      }
    }

    final steps = rosarySteps();
    final crossfades = <(int, int)>[];
    final directScales = <(double, double)>[];
    for (var i = 0; i < steps.length - 1; i++) {
      final change = steps[i + 1].view != steps[i].view;
      if (change) {
        await settle(); // the next view is drawn ahead, as on the phone
      }
      await t.tap(find.byTooltip('Next'));
      await t.pump(const Duration(milliseconds: 100));
      if (!change) continue;
      final prayDirect = steps[i + 1].mode == RosaryMode.pray;
      if (!prayDirect) {
        await t.pump(
          const Duration(milliseconds: 1300),
        ); // Stage announcement: cards out, then the crossfade
      }
      final hands = find.byWidgetPredicate(
        (w) => w is RosaryPicture && w.layer != PictureLayer.light,
      ); // the light layer draws no hand
      expect(hands, findsOneWidget); // one picture, one hand
      final p = t.widget<RosaryPicture>(hands);
      crossfades.add((p.from == null ? -1 : 1, p.node));
      expect(
        p.node,
        steps[i + 1].node,
      ); // the hand heads for the new view's bead
      if (prayDirect) {
        // direct Pray-to-Pray crossfade (1a and 1d): no zoom out, steady cameras at the same Pray scale
        expect(p.from, isNotNull);
        expect(p.fromCamera, isNotNull);
        directScales.add((p.fromCamera!.scale, p.camera.scale));
      }
      await settle();
    }
    expect(crossfades.where((c) => c.$1 == 1), isNotEmpty);
    expect(
      directScales,
      hasLength(2),
    ); // 1a (opening -> d1 Ave 1) and 1d (d5 -> closing medal)
    for (final (a, b) in directScales) {
      expect(a, closeTo(b, 1e-6)); // same Pray zoom, no zoom out
    }
    expect(
      crossfades.last.$2,
      7,
    ); // after the fifth decade: the medal (opening view node 7)
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
