// Brief red text (Settings, Red text: Brief): short forms from the packs, hidden notes.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/domain/model.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';

import 'support/open_today.dart';

Future<Packs> packs() async => Packs(
  ContentPack.open('assets/packs/core.sqlite'),
  ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
);

Future<void> openAt(WidgetTester tester, Settings s, String part) async {
  await pumpToday(
    tester,
    MissalApp(now: () => DateTime(2026, 11, 8), packs: packs, settings: s),
  );
  await tester.pump();
  await tapBegin(tester);
  await tester.pumpAndSettle();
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
  test('a rubric shows its full text, its brief form, or nothing', () {
    const full = Rubric(id: 'a', source: 's', en: 'Kneel down now.');
    const short = Rubric(id: 'b', source: 's', en: 'Long.', brief: 'Short.');
    const hidden = Rubric(id: 'c', source: 's', en: 'Background.', brief: '');
    expect(full.shown(true), 'Kneel down now.');
    expect(short.shown(false), 'Long.');
    expect(short.shown(true), 'Short.');
    expect(hidden.shown(true), isNull);
    expect(hidden.shown(false), 'Background.');
  });

  test('the packs carry brief forms for the Mass and the Propers', () {
    final core = ContentPack.open('assets/packs/core.sqlite');
    final low = core.mass('tlm.sanct.12-08.low')!;
    final rubrics = [
      for (final s in low.sections) ...s.items.whereType<Rubric>(),
    ];
    final gloria = rubrics.firstWhere((r) => r.id == 'tlm.ord.gloria.001');
    expect(gloria.brief, 'Gloria (not in Advent or Lent).');
    final ord = ContentPack.open('assets/packs/of-ordinary-en.sqlite');
    final bible = [
      for (final v in ord.propers('of.sanct.01-25'))
        for (final items in v.slots.values)
          ...items.whereType<Rubric>().where(
            (r) => r.en.startsWith('Bible text'),
          ),
    ];
    expect(bible, isNotEmpty);
    expect(bible.every((r) => r.brief == ''), isTrue);
  });

  testWidgets('brief mode: the Latin Gloria rubric is one short phrase', (
    tester,
  ) async {
    final s = Settings.memory()..form = 'TLM';
    await openAt(tester, s, 'Gloria');
    expect(find.textContaining('standing at the middle'), findsOneWidget);
    s.update((x) => x.rubrics = RubricMode.brief);
    await tester.pumpAndSettle();
    expect(find.textContaining('standing at the middle'), findsNothing);
    expect(find.text('Gloria (not in Advent or Lent).'), findsOneWidget);
  });

  testWidgets('brief mode leaves out background notes', (tester) async {
    final s = Settings.memory()
      ..form = 'TLM'
      ..rubrics = RubricMode.brief;
    await openAt(tester, s, 'Collect');
    expect(find.textContaining('The Collects mean'), findsNothing);
    s.update((x) => x.rubrics = RubricMode.verbose);
    await tester.pumpAndSettle();
    expect(find.textContaining('The Collects mean'), findsOneWidget);
  });
}
