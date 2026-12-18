// The build 307 Mass screen fixes: key panel, date row, diagram and Glow
// switches, collapsed silent prayers, part names (tasks 13.3-13.6, 13.12).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/open_today.dart';

Future<Packs> _packs() async => Packs(
  ContentPack.open('assets/packs/core.sqlite'),
  ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
);

Future<Settings> _open(WidgetTester tester, {String form = 'OF'}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  final s = Settings.memory()..form = form;
  await pumpToday(
    tester,
    MissalApp(now: () => DateTime(2027, 1, 19), packs: _packs, settings: s),
  );
  await tester.pump();
  await tapBegin(tester);
  await tester.pumpAndSettle();
  return s;
}

Finder _railText(String name) => find.descendant(
  of: find.byKey(const Key('rail')),
  matching: find.text(name),
);

void main() {
  testWidgets('the key opens from its handle on the bottom edge (R3.20)', (
    tester,
  ) async {
    await _open(tester);
    // The eye button is gone; at rest only the handle shows.
    expect(find.byKey(const Key('legend')), findsNothing);
    final handle = find.byKey(const Key('legend-handle'));
    expect(handle, findsOneWidget);
    expect(find.byKey(const Key('legend-panel')), findsNothing);
    await tester.tap(handle);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('legend-panel')), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    // A finger pushing the handle down takes the panel with it.
    final clip = find.byKey(const Key('legend-clip'));
    final full = tester.getSize(clip).height;
    final g = await tester.startGesture(tester.getCenter(handle));
    var pulled = 0.0;
    while (tester.getSize(clip).height > full / 2 && pulled < 600) {
      await g.moveBy(const Offset(0, 40));
      await tester.pump();
      pulled += 40;
    }
    expect(tester.getSize(clip).height, lessThan(full / 2));
    // Past half: letting go snaps it shut.
    await g.up();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('legend-panel')), findsNothing);
    // A tap opens it and a tap closes it.
    await tester.tap(handle);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('legend-panel')), findsOneWidget);
    await tester.tap(handle);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('legend-panel')), findsNothing);
  });

  testWidgets('the title card shows the date and kind of Mass (R3.2)', (
    tester,
  ) async {
    await _open(tester);
    final row = tester.widget<Text>(find.byKey(const Key('mass-date-row')));
    expect(row.data, 'Tuesday, Jan 19, 2027 · Modern Mass');
    expect(row.maxLines, 1);
    expect(row.style!.fontWeight, isNull);
  });

  testWidgets('Latin Mass: the kind of Mass in the date row', (tester) async {
    await _open(tester, form: 'TLM');
    expect(
      tester.widget<Text>(find.byKey(const Key('mass-date-row'))).data,
      'Tuesday, Jan 19, 2027 · Low Mass',
    );
  });

  testWidgets('the diagram switch hides and shows the diagram (R2.5)', (
    tester,
  ) async {
    final s = await _open(tester);
    expect(find.byKey(const Key('diagram-top')), findsOneWidget);
    s.update((x) => x.diagram = false);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('diagram-top')), findsNothing);
  });

  testWidgets('Glow off leaves the tint and the thickened letters (R2.9)', (
    tester,
  ) async {
    final s = await _open(tester);
    final t = tester.element(find.byKey(const Key('mass-list'))).tokens;
    BoxDecoration current() => tester
        .widgetList<Container>(find.byType(Container))
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .firstWhere((d) => d.color == t.currentBox);
    expect(current().boxShadow, [t.currentHalo]);
    expect(current().border, isNull); // no gold bar (R3.18)
    s.update((x) => x.glow = false);
    await tester.pumpAndSettle();
    expect(current().boxShadow, isNull);
  });

  testWidgets('silent prayers collapse to one line (R3.17)', (tester) async {
    final s = await _open(tester, form: 'TLM');
    await tester.ensureVisible(_railText('Offertory'));
    await tester.pumpAndSettle();
    await tester.tap(_railText('Offertory'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Súscipe, sancte Pater'),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('mass-list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    s.update((x) => x.collapseSilent = true);
    await tester.pumpAndSettle();
    expect(find.textContaining('Súscipe, sancte Pater'), findsNothing);
    expect(find.byKey(const Key('silent-run')), findsWidgets);
    expect(find.textContaining('The priest prays silently.'), findsWidgets);
  });

  testWidgets('the modern Mass says Preparation of the Gifts (R3.21)', (
    tester,
  ) async {
    await _open(tester);
    expect(_railText('Preparation of the Gifts'), findsOneWidget);
    expect(_railText('Offertory'), findsNothing);
  });

  test('an old diagram mode reads as on; new switches are kept', () async {
    SharedPreferences.setMockInitialValues({'diagram': 'float'});
    expect((await Settings.load()).diagram, isTrue);
    SharedPreferences.setMockInitialValues({'diagram': 'off'});
    final s = await Settings.load();
    expect(s.diagram, isFalse);
    expect(s.glow, isTrue);
    expect(s.collapseSilent, isFalse);
    s.update((x) {
      x.glow = false;
      x.collapseSilent = true;
    });
    final again = await Settings.load();
    expect((again.glow, again.collapseSilent), (false, true));
  });
}
