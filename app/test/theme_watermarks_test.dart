// Parchment's paper fills the screen under a plain top bar and stays during Mass; foot pictures show at once (R22.8, R22.11).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:missal/ui/widgets/surface/background.dart';
import 'package:missal/ui/widgets/surface/footer.dart';

Widget _themed(ThemeMaterial m, Widget child) => MaterialApp(
  theme: ThemeData(extensions: [m]),
  home: child,
);

void main() {
  testWidgets(
    'Parchment paper fills the screen under a plain top bar, 60% see-through, also on Mass',
    (tester) async {
      final m = ThemeMaterial.parchment('green');
      await tester.pumpWidget(
        _themed(m, const ThemedBackground(ornaments: false, child: SizedBox())),
      );
      expect(find.byKey(const Key('theme-watermark')), findsOneWidget);
      final paper = find.descendant(
        of: find.byKey(const Key('theme-watermark')),
        matching: find.byType(Image),
      );
      expect(
        tester.getSize(paper),
        tester.view.physicalSize / tester.view.devicePixelRatio,
      );
      // The standard top bar covers the paper's top in the plain page (Jason).
      expect(
        tester.getSize(find.byKey(const Key('theme-top-bar'))).height,
        topBarHeight,
      );
      final o = tester.widget<Opacity>(
        find.ancestor(of: paper, matching: find.byType(Opacity)).first,
      );
      expect(o.opacity, closeTo(.4, .001));
    },
  );

  testWidgets('Other themes keep the Mass screen clear of watermarks', (
    tester,
  ) async {
    await tester.pumpWidget(
      _themed(
        ThemeMaterial.vespers,
        const ThemedBackground(ornaments: false, child: SizedBox()),
      ),
    );
    expect(find.byKey(const Key('theme-watermark')), findsNothing);
  });

  testWidgets('A foot picture is there on the first frame, with no fade', (
    tester,
  ) async {
    await tester.pumpWidget(
      _themed(
        ThemeMaterial.vespers,
        const Scaffold(body: Stack(children: [FooterWatermark()])),
      ),
    );
    final o = tester.widget<Opacity>(
      find.ancestor(
        of: find.byKey(const Key('theme-footer')),
        matching: find.byType(Opacity),
      ),
    );
    expect(o.opacity, ThemeMaterial.vespers.footer!.opacity);
  });
}
