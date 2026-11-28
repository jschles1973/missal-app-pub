import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';

import 'support/open_today.dart';

/// Task 9.2: Flutter's tap-target, label and contrast checks on every screen (R10.1–R10.3).
void main() {
  Future<Packs> packs() async => Packs(
    ContentPack.open('assets/packs/core.sqlite'),
    ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
  );

  Future<void> check(WidgetTester tester, String where) async {
    for (final (name, g) in [
      ('tap target', androidTapTargetGuideline),
      ('label', labeledTapTargetGuideline),
      ('contrast', textContrastGuideline),
    ]) {
      final r = await g.evaluate(tester);
      expect(r.passed, isTrue, reason: '$where, $name:\n${r.reason}');
    }
  }

  for (final dark in [false, true]) {
    for (final form in ['Modern Mass', 'Latin Mass (1962)']) {
      testWidgets('${dark ? 'dark' : 'light'}, $form', (tester) async {
        final handle = tester.ensureSemantics();
        tester.platformDispatcher.platformBrightnessTestValue = dark
            ? Brightness.dark
            : Brightness.light;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        // Diagram in the title card: a floating box would hide text from the contrast check.
        final s = Settings.memory()..diagram = DiagramMode.top;
        await pumpToday(
          tester,
          MissalApp(
            now: () => DateTime(2026, 12, 8),
            packs: packs,
            settings: s,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(form == 'Modern Mass' ? 'English' : 'High'));
        await tester.pumpAndSettle();
        await check(tester, 'Today');
        await tapBegin(tester);
        await tester.pumpAndSettle();
        await check(tester, 'Mass');
        await tester.tap(find.byKey(const Key('mass-settings')));
        await tester.pumpAndSettle();
        await check(tester, 'Settings');
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
        // Back at the top of the Today screen, where its buttons are.
        await tester.drag(
          find.byType(CustomScrollView).first,
          const Offset(0, 800),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Calendar').first);
        await tester.pumpAndSettle();
        await check(tester, 'Calendar');
        await tester.pageBack();
        await tester.pumpAndSettle();
        // The Library opens from the main menu now (R21).
        await openLibrary(tester);
        await check(tester, 'Library');
        handle.dispose();
      });
    }
  }

  testWidgets('TalkBack says what the size buttons do (Jason)', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpToday(
      tester,
      MissalApp(now: () => DateTime(2026, 12, 8), packs: packs),
    );
    await tester.pumpAndSettle();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Decrease font size'), findsOneWidget);
    expect(find.bySemanticsLabel('Increase font size'), findsOneWidget);
    expect(find.bySemanticsLabel('A−'), findsNothing);
    handle.dispose();
  });
}
