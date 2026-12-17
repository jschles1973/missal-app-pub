// Rosary launch screen (style guide §9, Jason 2026-12-17): Begin Rosary shows on a phone without scrolling.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/rosary/rosary_screen.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';

import 'support/real_fonts.dart';

void main() {
  setUpAll(
    loadRealFonts,
  ); // the test font wraps the headings and would misplace the button
  testWidgets('Begin Rosary fits on a 1080 x 2400 phone', (t) async {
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
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await t.pump();
    final begin = t.getRect(find.byKey(const Key('begin-rosary')));
    expect(begin.bottom, lessThanOrEqualTo(2400 / 2.625 - 24));
  });
}
