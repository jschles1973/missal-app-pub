// Marks shown only where they change (Jason, 2026-11-06): ALL label, posture tag, the Kyrie.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/domain/assembler.dart';
import 'package:missal/domain/model.dart';
import 'package:missal/domain/voice_marks.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';

import 'support/open_today.dart';

Future<Packs> packs() async => Packs(
  ContentPack.open('assets/packs/core.sqlite'),
  ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
);

/// The Penitential Act's choice and its "Lord, have mercy" option.
(Choice, String) invocations(Mass m) {
  final c = m.sections
      .firstWhere((s) => s.name == 'Penitential Act')
      .items
      .whereType<Choice>()
      .first;
  return (c, c.options.firstWhere((o) => o.label == 'Lord, have mercy').key);
}

Future<void> goTo(WidgetTester tester, String part) async {
  final chip = find.descendant(
    of: find.byKey(const Key('rail')),
    matching: find.text(part),
  );
  await tester.ensureVisible(chip.first);
  await tester.pumpAndSettle();
  await tester.tap(chip.first);
  await tester.pumpAndSettle();
}

void main() {
  test('ALL shows on the first of the people\'s lines, again after others', () {
    expect(
      allLabels({
        1: 'P',
        2: '℟',
        3: '℟',
        4: '℟',
        5: 'P',
        6: '℟',
        7: null,
        8: '℟',
      }),
      {2, 6, 8},
    );
  });

  test('the Kyrie is left out after the "Lord, have mercy" form', () {
    final ord = ContentPack.open('assets/packs/of-ordinary-en.sqlite');
    final m = ord.mass(ord.massIds.first)!;
    final (c, key) = invocations(m);
    final kyrie = m.sections.indexWhere((s) => s.name == 'Kyrie');
    expect(skippedParts(m, (_) => null), isEmpty);
    expect(skippedParts(m, (g) => g == c.group ? key : null), {kyrie});
    final heads = flatten(
      m,
      (g) => g == c.group ? key : null,
    ).whereType<HeadRow>().map((h) => h.s.name);
    expect(heads, isNot(contains('Kyrie')));
  });

  testWidgets(
    'the Kyrie leaves the rail; posture shows only where it changes',
    (tester) async {
      final ord = ContentPack.open('assets/packs/of-ordinary-en.sqlite');
      final (c, key) = invocations(ord.mass(ord.massIds.first)!);
      final s = Settings.memory()..picks[c.group] = key;
      await pumpToday(
        tester,
        MissalApp(now: () => DateTime(2026, 11, 6), packs: packs, settings: s),
      );
      await tester.pump();
      await tapBegin(tester);
      await tester.pumpAndSettle();
      final rail = find.byKey(const Key('rail'));
      expect(
        find.descendant(of: rail, matching: find.text('Kyrie')),
        findsNothing,
      );
      // The Collect follows a standing part: no STAND tag under its heading.
      await goTo(tester, 'Collect');
      final head = tester.getTopLeft(find.text('Collecta')).dy;
      final tags = find.text('STAND').evaluate().where((e) {
        final y = tester.getTopLeft(find.byWidget(e.widget)).dy;
        return y > head && y < head + 80;
      });
      expect(tags, isEmpty);
    },
  );
}
