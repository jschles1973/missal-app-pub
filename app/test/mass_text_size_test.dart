// The labels around the Mass text follow A−/A+; chips keep their height (Jason, 2026-11-27).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';

import 'support/open_today.dart';

Future<Size> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1236, 2580);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final s = Settings.memory()..diagram = DiagramMode.float;
  await pumpToday(
    tester,
    MissalApp(
      now: () => DateTime(2026, 11, 2),
      packs: () async => Packs(
        ContentPack.open('assets/packs/core.sqlite'),
        ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
      ),
      settings: s,
    ),
  );
  await tester.pump();
  await tapBegin(tester);
  await tester.pumpAndSettle();
  return tester.getSize(find.byKey(const Key('diagram')));
}

double _scale(WidgetTester tester, Finder f) =>
    MediaQuery.textScalerOf(tester.element(f)).scale(1);

void main() {
  testWidgets('A+ scales the rail, title card, choices and diagram', (
    tester,
  ) async {
    final small = await _open(tester);
    final railChip = find
        .descendant(
          of: find.byKey(const Key('rail')),
          matching: find.byType(Text),
        )
        .first;
    final chipH = tester.getSize(railChip).height;
    // Larger from the start: 1.3 times the old box at the usual text size (Jason).
    expect(small.width, closeTo(260, 1));
    expect(_scale(tester, railChip), 1);
    for (var i = 0; i < 6; i++) {
      await tester.tap(find.byTooltip('Increase font size'));
      await tester.pumpAndSettle();
    }
    final big = tester.getSize(find.byKey(const Key('diagram')));
    expect(_scale(tester, railChip), closeTo(31 / 19, .01));
    expect(
      _scale(tester, find.byKey(const Key('mass-day-line'))),
      greaterThan(1.5),
    );
    expect(
      _scale(tester, find.byKey(const Key('silence-status'))),
      greaterThan(1.5),
    );
    // The rail keeps its height; the chips only widen.
    expect(tester.getSize(find.byKey(const Key('rail'))).height, lessThan(48));
    expect(tester.getSize(railChip).height, greaterThan(chipH));
    expect(big.width, greaterThan(small.width * 1.3));
    // Never past 85% of the screen's width (412 here).
    expect(big.width, lessThanOrEqualTo(412 * .85 + .5));
  });
}
