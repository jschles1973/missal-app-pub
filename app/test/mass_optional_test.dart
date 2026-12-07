// The modern Mass's new layout: OPTIONAL parts with small headings, and the four
// kinds of pill: normal, Hymn, Latin or Greek, and seasonal (R3.24, R3.29).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:missal/ui/widgets/surface/raised.dart';

import 'support/open_today.dart';

Future<Packs> _packs() async => Packs(
  ContentPack.open('assets/packs/core.sqlite'),
  ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
);

Future<void> _open(WidgetTester tester, DateTime day) async {
  tester.view.physicalSize = const Size(1236, 2580);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final s = Settings.memory()..form = 'OF';
  await pumpToday(
    tester,
    MissalApp(now: () => day, packs: _packs, settings: s),
  );
  await tester.pump();
  await tapBegin(tester);
  await tester.pumpAndSettle();
}

Future<void> _goTo(WidgetTester tester, String part) async {
  final chip = find.descendant(
    of: find.byKey(const Key('rail')),
    matching: find.text(part),
  );
  await tester.ensureVisible(chip.first);
  await tester.pumpAndSettle();
  await tester.tap(chip.first);
  await tester.pumpAndSettle();
}

OptionChip _chip(WidgetTester tester, String label) => tester.widget(
  find.ancestor(of: find.text(label), matching: find.byType(OptionChip)).first,
);

void main() {
  testWidgets(
    'optional parts: a small heading, then OPTIONAL; on its own line',
    (tester) async {
      await _open(tester, DateTime(2026, 12, 13));
      expect(find.text('Entrance Antiphon'), findsOneWidget);
      // Sung or Said leads the Mass; a Sunday starts on Sung (R3.30).
      expect(_chip(tester, 'Sung').selected, isTrue);
      expect(_chip(tester, 'Said').selected, isFalse);
      final optional = find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().startsWith('OPTIONAL;\n'),
      );
      expect(optional, findsWidgets);
    },
  );

  testWidgets(
    'the Hymn pill is in the music color; Latin and Greek have a ring',
    (tester) async {
      await _open(tester, DateTime(2026, 12, 13));
      await _goTo(tester, 'Kyrie');
      final ring = find.byKey(const Key('option-ring'));
      expect(
        find.ancestor(of: ring, matching: find.byType(OptionChip)),
        findsWidgets,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('choice-Greek')),
          matching: ring,
        ),
        findsOneWidget,
      );
      await _goTo(tester, 'Preparation of the Gifts');
      final hymn = _chip(tester, 'Hymn');
      expect(hymn.icon, 'sung');
      expect(hymn.color, RoleColors.of('M', Brightness.light));
      expect(_chip(tester, 'Said aloud').color, isNull);
    },
  );

  testWidgets('the Advent Solemn Blessing pill takes the season color', (
    tester,
  ) async {
    await _open(tester, DateTime(2026, 12, 13));
    await _goTo(tester, 'Blessing');
    final advent = find.textContaining('Solemn Blessing');
    final chip = tester.widget<OptionChip>(
      find.ancestor(of: advent, matching: find.byType(OptionChip)).first,
    );
    expect(chip.color, isNotNull);
    expect(chip.color, isNot(RoleColors.of('M', Brightness.light)));
    expect(_chip(tester, 'Simple blessing').color, isNull);
  });
}
