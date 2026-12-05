// The month view swipes and has a year grid (R6.9, task 13.7); the day strip
// shows the month and year of its middle day (R1.5, task 13.8).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';

import 'support/open_today.dart';

Future<void> _openMissal(WidgetTester tester) async {
  tester.view.physicalSize = const Size(412, 860);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await pumpToday(
    tester,
    MissalApp(
      now: () => DateTime(2026, 12, 28),
      packs: () async => Packs(
        ContentPack.open('assets/packs/core.sqlite'),
        ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
      ),
      settings: Settings.memory(),
    ),
  );
  await tester.pump();
}

String _title(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('month-title'))).data!;

void main() {
  testWidgets('swipe, arrows and the year grid (R6.9)', (tester) async {
    await _openMissal(tester);
    await tester.tap(find.byTooltip('Calendar'));
    await tester.pumpAndSettle();
    expect(_title(tester), 'December 2026');
    final pages = find.byKey(const Key('month-pages'));
    await tester.fling(pages, const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(_title(tester), 'January 2027');
    expect(find.byKey(const Key('day-31')), findsOneWidget);
    await tester.fling(pages, const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(_title(tester), 'December 2026');
    await tester.tap(find.byKey(const Key('month-prev')));
    await tester.pumpAndSettle();
    expect(_title(tester), 'November 2026');
    await tester.tap(find.byKey(const Key('month-next')));
    await tester.pumpAndSettle();
    expect(_title(tester), 'December 2026');
    // The title opens the year grid; a year keeps the month.
    await tester.tap(find.byKey(const Key('month-title')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('year-grid')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('2030'),
      100,
      scrollable: find.descendant(
        of: find.byKey(const Key('year-grid')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('2030'));
    await tester.pumpAndSettle();
    expect(_title(tester), 'December 2030');
    expect(find.byKey(const Key('year-grid')), findsNothing);
  });

  testWidgets('the day strip names the month of its middle day (R1.5)', (
    tester,
  ) async {
    await _openMissal(tester);
    String label() =>
        tester.widget<Text>(find.byKey(const Key('day-strip-month'))).data!;
    expect(label(), 'December 2026');
    await tester.drag(
      find.byKey(const Key('day-strip')),
      const Offset(-300, 0),
    );
    await tester.pumpAndSettle();
    expect(label(), 'January 2027');
  });
}
