// One look across screens: 60-px top bars with the style's line, letter swatches, icon A−/A+, small part buttons,
// one slider kind for view toggles, Vespers always red (Jason, 2026-11-27).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/settings/settings_screen.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:missal/ui/widgets/style_swatch.dart';
import 'package:missal/ui/widgets/surface/raised.dart';
import 'package:missal/ui/widgets/surface/slide_switch.dart';
import 'package:missal/ui/widgets/top_bar.dart';

import 'support/open_today.dart';

Future<Settings> _open(WidgetTester tester) async {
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
  return s;
}

void main() {
  testWidgets("Missal and Mass top bars are 60 tall with the style's line", (
    tester,
  ) async {
    await _open(tester);
    final bar = find.byType(TopBar);
    expect(tester.getSize(bar).height, topBarHeight);
    final line = tester.widget<Container>(
      find.descendant(of: bar, matching: find.byType(Container)).first,
    );
    expect(
      (line.decoration! as BoxDecoration).border!.bottom,
      topBarLine(ThemeMaterial.linen),
    );
    await tapBegin(tester);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byKey(const Key('mass-top-bar'))).height, 60);
    // The part buttons' faces are small; their tap areas stay 48.
    final up = find.byKey(const Key('section-up'));
    expect(tester.getSize(up), const Size(48, 48));
    final face = find.descendant(of: up, matching: find.byType(ControlFace));
    expect(tester.getSize(face), const Size(28, 28));
    // The pair hugs the right edge, 4 px apart (Jason).
    final width = tester.view.physicalSize.width / tester.view.devicePixelRatio;
    final down = find.descendant(
      of: find.byKey(const Key('section-down')),
      matching: find.byType(ControlFace),
    );
    expect(tester.getRect(down).right, width - 4);
    expect(tester.getRect(face).right, tester.getRect(down).left - 4);
  });

  testWidgets('Swatches carry each style\'s letter', (tester) async {
    await _open(tester);
    // The style swatches live only in Settings now (Jason, 2026-11-28).
    expect(find.byType(StyleSwatch), findsNothing);
    await tester.tap(find.byTooltip('Settings').first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('theme-picker')), 200);
    expect(find.byType(StyleSwatch), findsNWidgets(5));
    for (final l in ['L', 'P', 'S', 'V', 'N']) {
      expect(
        find.descendant(of: find.byType(StyleSwatch), matching: find.text(l)),
        findsOneWidget,
      );
    }
  });

  testWidgets('Settings: 60-px bar, icon A−/A+, letter swatches', (
    tester,
  ) async {
    await _open(tester);
    await tester.tap(find.byTooltip('Settings').first);
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(tester.getSize(find.byType(AppBar)).height, topBarHeight);
    expect(find.byIcon(Icons.text_decrease), findsOneWidget);
    expect(find.byIcon(Icons.text_increase), findsOneWidget);
    await tester.scrollUntilVisible(find.byType(StyleSwatch).last, 200);
    expect(find.byType(StyleSwatch), findsWidgets);
  });

  testWidgets('Calendar: Month | Timeline is the same slider', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('open-calendar')));
    await tester.pumpAndSettle();
    expect(
      tester.widget(find.byKey(const Key('calendar-view'))),
      isA<SlideSwitch<Object?>>(),
    );
  });

  testWidgets('Library: prayers sit on the textured panel', (tester) async {
    await _open(tester);
    await openLibrary(tester);
    await tester.tap(find.text('Prayers').first);
    await tester.pumpAndSettle();
    expect(
      find.ancestor(
        of: find.byType(ListTile).first,
        matching: find.byType(ThemedPanel),
      ),
      findsOneWidget,
    );
  });

  testWidgets('A tall panel: glow on top, lift then shadow at the foot', (
    tester,
  ) async {
    await _open(tester);
    await openLibrary(tester);
    await tester.tap(find.text('Prayers').first);
    await tester.pumpAndSettle();
    final panel = find.byType(ThemedPanel).first;
    final h = tester.getSize(panel).height;
    final rims = tester
        .widgetList<DecoratedBox>(
          find.descendant(of: panel, matching: find.byType(DecoratedBox)),
        )
        .map((d) => d.decoration)
        .whereType<BoxDecoration>()
        .map((d) => d.gradient)
        .whereType<LinearGradient>()
        .firstWhere((g) => g.stops?.length == 5);
    expect(rims.stops![1] * h, closeTo(18, .5));
    // At the foot: a faint lift 9 px up, then the drop into shadow.
    expect((1 - rims.stops![2]) * h, closeTo(28, .5));
    expect((1 - rims.stops![3]) * h, closeTo(9, .5));
    expect(rims.colors.last.a, greaterThan(rims.colors[3].a));
  });
}
