// The Missal start screen's style buttons and Change date pill (Jason, 2026-11-27).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/widgets/surface/raised.dart';

import 'support/open_today.dart';

// The test font is wider than the app's, so the screen is too; a 412-wide phone fits.
void main() {
  testWidgets('A style button switches the style at once', (tester) async {
    tester.view.physicalSize = const Size(1500, 2580);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = Settings.memory()..theme = ThemeChoice.light;
    await pumpToday(
      tester,
      MissalApp(
        now: () => DateTime(2026, 11, 27),
        packs: () async => Packs(
          ContentPack.open('assets/packs/core.sqlite'),
          ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
        ),
        settings: s,
      ),
    );
    await tester.pump();
    expect(
      find.ancestor(
        of: find.byKey(const Key('change-date')),
        matching: find.byType(ControlFace),
      ),
      findsOneWidget,
    );
    final date = tester.getCenter(find.byKey(const Key('change-date'))).dy;
    for (final name in ['Linen', 'Parchment', 'Season', 'Vespers']) {
      expect(
        tester.getCenter(find.byKey(Key('style-$name'))).dy,
        closeTo(date, 6),
      );
    }
    await tester.tap(find.byKey(const Key('style-Vespers')));
    await tester.pumpAndSettle();
    expect(s.theme, ThemeChoice.dark);
    expect(s.darkStyle, DarkStyle.vespers);
    await tester.tap(find.byKey(const Key('style-Parchment')));
    await tester.pumpAndSettle();
    expect(s.theme, ThemeChoice.light);
    expect(s.lightStyle, LightStyle.parchment);
  });
}
