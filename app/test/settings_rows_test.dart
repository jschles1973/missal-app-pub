// The During Mass rows: words wrap at the middle, the (i) button sits on the
// switch's line, the Diagram key pops up centered in every style (task 13.11).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/features/settings/diagram_key.dart';
import 'package:missal/features/settings/settings_screen.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/widgets/surface/raised.dart';

import 'support/real_fonts.dart';

final _styles = <String, Settings Function()>{
  'Linen': () => Settings.memory()..lightStyle = LightStyle.linen,
  'Parchment': () => Settings.memory()..lightStyle = LightStyle.parchment,
  'Season': () => Settings.memory()..lightStyle = LightStyle.season,
  'Vespers': () => Settings.memory()..darkStyle = DarkStyle.vespers,
  'Night Chapel': () => Settings.memory()..darkStyle = DarkStyle.nightChapel,
};

Future<Settings> _open(WidgetTester tester, String style) async {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
        const MethodChannel('missal/silence'),
        (c) async => c.method == 'status' ? <String, Object>{} : true,
      );
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  final s = _styles[style]!();
  final dark = style == 'Vespers' || style == 'Night Chapel';
  await tester.pumpWidget(
    MaterialApp(
      theme: themeFor(s, dark: dark),
      home: SettingsScreen(settings: s),
    ),
  );
  await tester.pump();
  await tester.scrollUntilVisible(
    find.byKey(const Key('collapse-silent')),
    100,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(find.byKey(const Key('diagram-key')));
  await tester.pumpAndSettle();
  return s;
}

void main() {
  // Real fonts: label widths decide whether the right-hand words fit.
  setUpAll(loadRealFonts);

  // Jason, 2026-12-13 (task M21): the prayer voices were removed.
  testWidgets('Settings has no prayer voice sections', (tester) async {
    await _open(tester, 'Linen');
    for (final head in ['English prayer voice', 'Latin prayer voices']) {
      expect(find.text(head, skipOffstage: false), findsNothing);
    }
  });

  for (final style in _styles.keys) {
    testWidgets('$style: rows, (i) button and the Diagram key', (tester) async {
      final s = await _open(tester, style);
      final row = find.byKey(const Key('diagram-switch'));
      final words = tester.getRect(
        find.descendant(
          of: row,
          matching: find.text('Diagram of the sanctuary'),
        ),
      );
      expect(words.right, lessThanOrEqualTo(tester.getRect(row).center.dx));
      final info = tester.getCenter(find.byKey(const Key('diagram-key')));
      final toggle = tester.getCenter(
        find.descendant(of: row, matching: find.byType(Switch)),
      );
      expect(info.dy, closeTo(toggle.dy, 0.5));
      expect(info.dx, lessThan(toggle.dx));
      await tester.tap(find.byKey(const Key('diagram-key')));
      await tester.pumpAndSettle();
      expect(find.byType(DiagramKey), findsOneWidget);
      expect(find.text('Modern Mass, at the first reading'), findsOneWidget);
      expect(find.text('Latin Mass, Solemn High Mass'), findsOneWidget);
      // Every label inside the pop-up, at a phone's width (Jason, 2026-12-05).
      final card = tester.getRect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.byType(RaisedSurface),
        ),
      );
      for (final w in ['Subdeacon', 'Credence', 'Chair', 'Deacon']) {
        for (final e in find.text(w).evaluate()) {
          final r = tester.getRect(find.byWidget(e.widget));
          expect(r.right, lessThanOrEqualTo(card.right), reason: w);
        }
      }
      // A clear gap between the two diagrams, and underlined titles in the ink color.
      final second = tester
          .getTopLeft(find.text('Latin Mass, Solemn High Mass'))
          .dy;
      final reader = tester.getBottomLeft(find.text('Reader')).dy;
      expect(second - reader, greaterThanOrEqualTo(30));
      final title = tester.widget<Text>(
        find.text('Modern Mass, at the first reading'),
      );
      expect(title.style!.decoration, TextDecoration.underline);
      expect(title.style!.decorationColor, title.style!.color);
      expect(
        tester.getCenter(find.byType(Dialog)).dx,
        closeTo(tester.view.physicalSize.width / 2.625 / 2, 1),
      );
      // Season's black lines follow any day's color (Jason, 2026-12-05).
      expect(
        tester.widget<DiagramKey>(find.byType(DiagramKey)).blackLines,
        style == 'Season',
      );
      await tester.tap(find.byKey(const Key('info-close')));
      await tester.pumpAndSettle();
      expect(find.byType(DiagramKey), findsNothing);
      // The switches change their settings.
      for (final (key, read) in [
        ('glow-switch', () => s.glow),
        ('collapse-silent', () => s.collapseSilent),
        ('diagram-switch', () => s.diagram),
      ]) {
        final before = read();
        await tester.ensureVisible(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: find.byKey(Key(key)),
            matching: find.byType(Switch),
          ),
        );
        await tester.pumpAndSettle();
        expect(read(), !before, reason: key);
      }
    });
  }
}
