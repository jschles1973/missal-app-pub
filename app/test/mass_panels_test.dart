// The Mass screen's panels: a double tap anywhere closes either, and only the Key's pill
// catches touches on the bottom edge (R3.2, R3.20; Jason and the review of PR 27, 2026-12-18).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';

import 'support/open_today.dart';
import 'support/real_fonts.dart';

Future<Packs> _packs() async => Packs(
  ContentPack.open('assets/packs/core.sqlite'),
  ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
);

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await pumpToday(
    tester,
    MissalApp(
      now: () => DateTime(2027, 1, 19),
      packs: _packs,
      settings: Settings.memory()..form = 'OF',
    ),
  );
  await tester.pump();
  await tapBegin(tester);
  await tester.pumpAndSettle();
}

Future<void> _doubleTap(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await tester.pump(const Duration(milliseconds: 60));
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a double tap on the title card closes it', (tester) async {
    await _open(tester);
    expect(find.byKey(const Key('mass-card')), findsOneWidget);
    await _doubleTap(tester, find.byKey(const Key('mass-title')));
    expect(find.byKey(const Key('mass-card')), findsNothing);
    expect(find.byKey(const Key('card-handle')), findsOneWidget);
  });

  testWidgets('a double tap on the open Key closes it', (tester) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('legend-handle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('legend-panel')), findsOneWidget);
    await _doubleTap(tester, find.text('Sung.'));
    expect(find.byKey(const Key('legend-panel')), findsNothing);
  });

  testWidgets(
    'a flick along the bottom edge beside the pill scrolls the text',
    (tester) async {
      await _open(tester);
      final pill = tester.getCenter(find.byKey(const Key('legend-handle')));
      await tester.flingFrom(Offset(30, pill.dy), const Offset(0, -300), 1500);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('legend-panel')), findsNothing);
      // The pill itself still opens it.
      await tester.flingFrom(pill, const Offset(0, -300), 1500);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('legend-panel')), findsOneWidget);
    },
  );

  testWidgets('the whole Key fits in under half the screen, no scrolling', (
    tester,
  ) async {
    // Measured with the app's own fonts: the test font is far taller.
    await loadRealFonts();
    await _open(tester);
    expect(find.byKey(const Key('line-toggle')), findsOneWidget);
    await tester.tap(find.byKey(const Key('legend-handle')));
    await tester.pumpAndSettle();
    final panel = tester.getRect(find.byKey(const Key('legend-panel')));
    expect(panel.height, lessThan(tester.view.physicalSize.height / 2.625 / 2));
    for (final what in [
      'Everyone says or sings this. The words are in color.',
      'Said aloud.',
      'Sign of the Cross.',
      'The reading line: the line on it is where you are. Slide it by the '
          'handle at either end.',
    ]) {
      final r = tester.getRect(find.text(what));
      expect(
        panel.contains(r.topLeft) && panel.contains(r.bottomRight),
        isTrue,
        reason: what,
      );
    }
    // The reading-line button steps aside while the Key is open.
    expect(find.byKey(const Key('line-toggle')), findsNothing);
  });
}
