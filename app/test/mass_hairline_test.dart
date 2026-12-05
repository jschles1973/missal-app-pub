// Lines between the Latin and the English (Jason): drawn in both layouts, seasonal color in Season.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:missal/ui/widgets/hairline.dart';

import 'support/open_today.dart';

Future<Packs> packs() async => Packs(
  ContentPack.open('assets/packs/core.sqlite'),
  ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
);

Future<Hairline> firstLine(WidgetTester tester, Settings s) async {
  // A phone's height: the title card's diagram fills a short test screen.
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await pumpToday(
    tester,
    MissalApp(now: () => DateTime(2026, 11, 8), packs: packs, settings: s),
  );
  await tester.pump();
  await tapBegin(tester);
  await tester.pumpAndSettle();
  return tester.widget<Hairline>(find.byType(Hairline).first);
}

void main() {
  testWidgets('over and under: a grey line across', (tester) async {
    final s = Settings.memory()
      ..theme = ThemeChoice.light
      ..form = 'TLM'
      ..latinMode = LatinMode.stack;
    final line = await firstLine(tester, s);
    expect(line.vertical, isFalse);
    final t = tester.element(find.byType(Hairline).first).tokens;
    expect(line.color, t.muted.withValues(alpha: 0.55));
  });

  testWidgets('side by side in Season: a line down, in the day\'s color', (
    tester,
  ) async {
    final s = Settings.memory()
      ..theme = ThemeChoice.light
      ..lightStyle = LightStyle.season
      ..form = 'TLM'
      ..latinMode = LatinMode.side;
    final line = await firstLine(tester, s);
    expect(line.vertical, isTrue);
    final t = tester.element(find.byType(Hairline).first).tokens;
    expect(line.color, t.accent.withValues(alpha: 0.7));
  });
}
