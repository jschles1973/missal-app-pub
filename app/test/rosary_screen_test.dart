// Rosary screen (R23): opens from the Library shelf data, steps forward and back, shows one prayer at a time.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/rosary/rosary_screen.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';

void main() {
  testWidgets('Next walks the flow; Back returns', (t) async {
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
    expect(find.byKey(const Key('rosary-preset')), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await t.tap(find.byTooltip('Next'));
      await t.pump();
    }
    expect(find.text('Apostles’ Creed'), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Sign of the Cross'), findsOneWidget);
  });
}
