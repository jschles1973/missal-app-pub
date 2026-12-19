// The prayer box scrolls to the word being read when it is below the visible part (Jason 2026-12-19, Build 26).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/rosary/prayer_box.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';

void main() {
  final ave = ContentPack.open('assets/packs/core.sqlite').prayers
      .firstWhere((p) => p.id == 'ave');
  final en = ave.lines.map((l) => l.en).join(' ');

  Future<void> show(WidgetTester t, String word) async {
    final i = en.lastIndexOf(word);
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(MissalTokens.light, ThemeMaterial.vespers),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 240,
              height: 110, // a short panel: the end of the Hail Mary is out of sight
              child: PrayerBox(
                label: 'Hail Mary',
                lines: ave.lines,
                settings: Settings.memory()..latinMode = LatinMode.english,
                said: (start: i, end: i + word.length),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  double offset(WidgetTester t) =>
      t.state<ScrollableState>(find.byType(Scrollable)).position.pixels;

  testWidgets('a word below the panel scrolls into sight', (t) async {
    await show(t, 'Amen');
    expect(offset(t), greaterThan(0));
    final panel = t.getRect(find.byType(Scrollable));
    final line = t.getRect(find.byType(FollowWord));
    expect(line.bottom, greaterThan(panel.top));
    expect(line.top, lessThan(panel.bottom));
  });

  // English only, so the first words are at the top
  testWidgets('a word already in sight leaves the panel where it is', (
    t,
  ) async {
    await show(t, 'Hail');
    expect(offset(t), 0);
  });
}
