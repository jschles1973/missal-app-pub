// Starts the app and opens the Today screen from the main menu, for tests written before the menu.
// Requirement R21.3, task 9.8.6.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pumps [app], waits for the packs, then taps Missal on the main menu.
Future<void> pumpToday(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  await tester.pump();
  // A second pump of the same app may already show the Today screen.
  final missal = find.byKey(const Key('menu-missal'));
  if (missal.evaluate().isEmpty) return;
  await tester.tap(missal);
  await tester.pumpAndSettle();
}

/// Taps Begin Mass, scrolling to it first: the Latin Mass's extra row can push it below a test screen.
Future<void> tapBegin(WidgetTester tester) async {
  // The list builds lazily, so scroll until the button exists (Season pushes it lower).
  await tester.scrollUntilVisible(
    find.text('Begin Mass'),
    150,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Begin Mass'));
}

/// Goes back to the main menu and opens the Library: Missal has no Library button (Jason, 2026-11-28).
Future<void> openLibrary(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('menu-library')));
  await tester.pumpAndSettle();
}
