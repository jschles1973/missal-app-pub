// Mouse on the Mass screen (Linux): drag to scroll, open and closed hand cursors.
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';

import 'support/open_today.dart';

Future<Packs> packs() async => Packs(
  ContentPack.open('assets/packs/core.sqlite'),
  ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
);

Future<void> openMass(WidgetTester tester, DateTime day) async {
  await pumpToday(tester, MissalApp(now: () => day, packs: packs));
  await tester.pump();
  await tapBegin(tester);
  await tester.pumpAndSettle();
}

MouseCursor cursor() =>
    RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1)!;

double offsetOf(WidgetTester tester, Finder scroller) => tester
    .state<ScrollableState>(
      find.descendant(of: scroller, matching: find.byType(Scrollable)).first,
    )
    .position
    .pixels;

void main() {
  testWidgets('a mouse drag scrolls the Mass and the parts row', (
    tester,
  ) async {
    await openMass(tester, DateTime(2026, 11, 29));
    final entrance = find.text('Entrance').last;
    final before = tester.getTopLeft(entrance).dy;
    final list = find.byKey(const Key('mass-list'));
    await tester.drag(
      list,
      const Offset(0, -120),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(entrance).dy, lessThan(before - 50));
    final rail = find.byKey(const Key('rail'));
    await tester.drag(
      rail,
      const Offset(-200, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(offsetOf(tester, rail), greaterThan(50));
  });

  testWidgets('All Souls: a mouse drag slides the reading choices', (
    tester,
  ) async {
    await openMass(tester, DateTime(2026, 11, 2));
    final row = find.byKey(const Key('choices-of.sanct.11-02.first_reading'));
    if (row.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        row,
        300,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('mass-list')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
    }
    await tester.drag(
      row,
      const Offset(-250, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(offsetOf(tester, row), greaterThan(50));
  });

  testWidgets('open hand over the Mass, closed while held, arrow elsewhere', (
    tester,
  ) async {
    await openMass(tester, DateTime(2026, 11, 29));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    final list = tester.getRect(find.byKey(const Key('mass-list')));
    await mouse.addPointer(location: list.center);
    await tester.pump();
    expect(cursor(), SystemMouseCursors.grab);
    await mouse.down(list.center);
    await tester.pump();
    expect(cursor(), SystemMouseCursors.grabbing);
    await mouse.up();
    await tester.pump();
    expect(cursor(), SystemMouseCursors.grab);
    // The scroll bar strip at the right edge.
    await mouse.moveTo(Offset(list.right - 4, list.center.dy));
    await tester.pump();
    expect(cursor(), SystemMouseCursors.basic);
    // The parts row.
    await mouse.moveTo(tester.getCenter(find.byKey(const Key('rail'))));
    await tester.pump();
    expect(cursor(), SystemMouseCursors.grab);
    // The title card.
    await mouse.moveTo(const Offset(20, 20));
    await tester.pump();
    expect(cursor(), SystemMouseCursors.basic);
    // A reading line handle.
    final handle = find.byKey(const Key('line-handle-left'));
    if (handle.evaluate().isNotEmpty) {
      await mouse.moveTo(tester.getCenter(handle));
      await tester.pump();
      expect(cursor(), SystemMouseCursors.basic);
    }
  });
}
