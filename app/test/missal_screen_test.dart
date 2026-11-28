// The Missal screen after Jason's 2026-11-28 phone review: day strip, one Mass slider,
// card buttons, silence line, a foot picture capped at a quarter of the screen (R21, R22).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/widgets/surface/raised.dart';
import 'package:missal/ui/widgets/surface/slide_switch.dart';

import 'support/open_today.dart';

void main() {
  Future<Packs> packs() async => Packs(
    ContentPack.open('assets/packs/core.sqlite'),
    ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
  );

  Future<Settings> open(WidgetTester tester, [Settings? settings]) async {
    tester.view.physicalSize = const Size(412 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final s = settings ?? Settings.memory();
    await pumpToday(
      tester,
      MissalApp(now: () => DateTime(2026, 11, 27), packs: packs, settings: s),
    );
    await tester.pumpAndSettle();
    return s;
  }

  Finder stripFaces() => find.descendant(
    of: find.byKey(const Key('day-strip')),
    matching: find.byType(ControlFace),
  );

  testWidgets('the day strip picks a day; today keeps a faded face', (
    tester,
  ) async {
    await open(tester);
    expect(stripFaces(), findsOneWidget);
    expect(find.textContaining('Today · Friday, November 27'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('day-strip')),
        matching: find.text('28'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Saturday, November 28, 2026'), findsOneWidget);
    // The picked day's face, and today's at 40%.
    expect(stripFaces(), findsNWidgets(2));
    final faded = tester.widgetList<Opacity>(
      find.ancestor(of: stripFaces(), matching: find.byType(Opacity)),
    );
    expect(faded.map((o) => o.opacity), containsAll([1.0, .4]));
  });

  testWidgets('back to today, then the calendar, at the card\'s top right', (
    tester,
  ) async {
    await open(tester);
    final back = find.byKey(const Key('back-to-today'));
    final cal = find.byKey(const Key('open-calendar'));
    expect(tester.getCenter(back).dx, lessThan(tester.getCenter(cal).dx));
    // Both tap areas stay 48 square (R10.1).
    expect(tester.getSize(back), const Size(48, 48));
    final face = find.descendant(of: back, matching: find.byType(ControlFace));
    expect(tester.getSize(face), const Size(30, 30));
    // On today the back button does nothing.
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.textContaining('Today · '), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('day-strip')),
        matching: find.text('29'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Today · '), findsNothing);
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.textContaining('Today · Friday, November 27'), findsOneWidget);
  });

  testWidgets('one slider: English, Low, High, Solemn, in the control face', (
    tester,
  ) async {
    final s = await open(tester);
    final picker = find.byKey(const Key('mass-picker'));
    expect(find.byType(SlideSwitch<String>), findsWidgets);
    for (final l in ['English', 'Low', 'High', 'Solemn']) {
      expect(find.descendant(of: picker, matching: find.text(l)), findsOne);
    }
    // Track and thumb are the style's own control faces (Jason).
    expect(
      find.descendant(of: picker, matching: find.byType(ControlFace)),
      findsNWidgets(2),
    );
    await tester.tap(find.text('Solemn'));
    await tester.pumpAndSettle();
    expect((s.form, s.kind), ('TLM', 'solemn'));
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(s.form, 'OF');
  });

  testWidgets('the foot picture keeps to the bottom quarter', (tester) async {
    await open(
      tester,
      Settings.memory()
        ..theme = ThemeChoice.light
        ..lightStyle = LightStyle.parchment,
    );
    final foot = find.byWidgetPredicate(
      (w) =>
          w is Image &&
          w.image is AssetImage &&
          (w.image as AssetImage).assetName.endsWith('parchment-bible.webp'),
    );
    expect(foot, findsOneWidget);
    expect(tester.getSize(foot).height, lessThanOrEqualTo(900 * .25));
    expect(tester.getRect(foot).bottom, greaterThan(880));
  });
}
