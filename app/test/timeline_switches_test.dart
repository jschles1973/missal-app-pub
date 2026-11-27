// The Calendar timeline's switches: key days or every day; English, both or Latin titles (R6.8).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';

import 'support/open_today.dart';

void main() {
  testWidgets(
    'Every day adds weekdays; Both and Latin show Latin titles; all are kept',
    (tester) async {
      tester.view.physicalSize = const Size(412, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final s = Settings.memory()..form = 'TLM';
      await pumpToday(
        tester,
        MissalApp(
          now: () => DateTime(2026, 11, 27),
          packs: () async => Packs(
            ContentPack.open('assets/packs/core.sqlite'),
            ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
          ),
          settings: s,
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Calendar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Timeline'));
      await tester.pumpAndSettle();
      // Key days: an ordinary weekday such as today, Friday, November 27, is not listed.
      expect(find.text('Fri\nNov 27'), findsNothing);
      await tester.tap(find.text('Every day'));
      await tester.pumpAndSettle();
      expect(find.text('Fri\nNov 27'), findsOneWidget);
      expect(s.timelineAll, isTrue);
      await tester.tap(find.text('Both'));
      await tester.pumpAndSettle();
      expect(s.timelineTitles, TimelineTitles.both);
      expect(find.byKey(const Key('timeline-latin-title')), findsWidgets);
      expect(find.textContaining('Advent'), findsWidgets);
      await tester.tap(find.text('Latin'));
      await tester.pumpAndSettle();
      expect(s.timelineTitles, TimelineTitles.latin);
      expect(find.byKey(const Key('timeline-latin-title')), findsNothing);
      expect(find.textContaining('Dominica'), findsWidgets);
      // A row still opens its Mass card.
      final row = find.textContaining('Dominica').hitTestable().first;
      final title = tester.widget<Text>(row).data!;
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.text('Open this Mass'), findsOneWidget);
      expect(find.text(title), findsWidgets);
    },
  );

  testWidgets('Month view: English | Latin switches the picked day title', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = Settings.memory()..form = 'TLM';
    await pumpToday(
      tester,
      MissalApp(
        now: () => DateTime(2026, 11, 29),
        packs: () async => Packs(
          ContentPack.open('assets/packs/core.sqlite'),
          ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
        ),
        settings: s,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Calendar'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('month-language')), findsOneWidget);
    expect(find.text('Dominica I Adventus'), findsNothing);
    await tester.tap(find.text('Latin'));
    await tester.pumpAndSettle();
    expect(s.monthLatin, isTrue);
    expect(find.text('Dominica I Adventus'), findsOneWidget);
  });
}
