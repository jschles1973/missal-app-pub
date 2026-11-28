import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/domain/model.dart' show Posture;
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/features/settings/settings_screen.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:missal/ui/widgets/sanctuary.dart';

import 'support/open_today.dart';

void main() {
  final fixed = DateTime(2026, 12, 8);
  Future<Packs> packs() async => Packs(
    ContentPack.open('assets/packs/core.sqlite'),
    ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
  );

  testWidgets('Today screen shows the date and Begin Mass', (tester) async {
    await pumpToday(tester, MissalApp(now: () => fixed, packs: packs));
    expect(find.text('Today · Tuesday, December 8, 2026'), findsOneWidget);
    expect(find.text('Begin Mass'), findsOneWidget);
    await tester.pump(); // the packs open
    expect(find.textContaining('Immaculate'), findsWidgets);
  });

  testWidgets('Begin Mass opens the Mass', (tester) async {
    await pumpToday(
      tester,
      MissalApp(now: () => DateTime(2026, 11, 29), packs: packs),
    );
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mass-list')), findsOneWidget);
    expect(find.text('Entrance'), findsWidgets);
    // The rail: tapping a part moves to it.
    final chip = find.descendant(
      of: find.byKey(const Key('rail')),
      matching: find.text('Gospel'),
    );
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.textContaining('according to Mark'), findsWidgets);
    // The day's Gospel follows a little further down.
    await tester.drag(
      find.byKey(const Key('mass-list')),
      const Offset(0, -150),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Mk 13:33-37'), findsWidgets);
  });

  testWidgets('theme follows the phone setting (R10.2)', (tester) async {
    for (final (brightness, expected) in [
      (Brightness.light, MissalTokens.light.paper),
      (Brightness.dark, MissalTokens.dark.paper),
    ]) {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      await pumpToday(tester, MissalApp(now: () => fixed, packs: packs));
      await tester.pumpAndSettle();
      final ctx = tester.element(find.byKey(const Key('today-date')));
      expect(ctx.tokens.paper, expected);
    }
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
  });

  testWidgets('one token change reaches every widget', (tester) async {
    // Swap the accent token and check a stock widget picks it up.
    await pumpToday(tester, MissalApp(now: () => fixed, packs: packs));
    final ctx = tester.element(find.byKey(const Key('today-date')));
    expect(Theme.of(ctx).colorScheme.primary, ctx.tokens.accent);
  });

  testWidgets('Settings: the theme switch overrides the phone', (tester) async {
    final settings = Settings.memory();
    await pumpToday(
      tester,
      MissalApp(now: () => fixed, packs: packs, settings: settings),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vespers'));
    await tester.pumpAndSettle();
    expect(settings.theme, ThemeChoice.dark);
    final ctx = tester.element(find.text('Settings').first);
    expect(ctx.tokens.paper, MissalTokens.dark.paper);
    await tester.scrollUntilVisible(
      find.text('Side by side'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Side by side'));
    await tester.pumpAndSettle();
    expect(settings.latinMode, LatinMode.side);
  });

  testWidgets('five themes: two dark, three light, Season by the day', (
    tester,
  ) async {
    final settings = Settings.memory();
    await pumpToday(
      tester,
      MissalApp(
        now: () => DateTime(2026, 11, 2),
        packs: packs,
        settings: settings,
      ),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    MissalTokens tokens() => tester.element(find.text('Settings').first).tokens;
    await tester.tap(find.text('Parchment'));
    await tester.pumpAndSettle();
    expect(settings.lightStyle, LightStyle.parchment);
    expect(tokens().paper, MissalTokens.parchment.paper);
    await tester.tap(find.text('Night Chapel'));
    await tester.pumpAndSettle();
    expect(settings.theme, ThemeChoice.dark);
    expect(settings.darkStyle, DarkStyle.nightChapel);
    expect(tokens().paper, MissalTokens.nightChapel.paper);
    // Season: All Souls' violet, in Settings at once (Jason).
    await tester.tap(find.text('Season'));
    await tester.pumpAndSettle();
    expect(settings.theme, ThemeChoice.light);
    expect(tokens().chrome, MissalTokens.season('violet').chrome);
    await tester.pageBack();
    await tester.pumpAndSettle();
    // A Calendar day takes its color at once (All Saints, white); back, violet again.
    await tester.tap(find.byTooltip('Calendar').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('day-1')));
    await tester.pumpAndSettle();
    expect(
      tester.element(find.byKey(const Key('day-1'))).tokens.chrome,
      MissalTokens.season('white').chrome,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(settings.seasonColor, 'violet');
    await tester.pumpAndSettle();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final mass = tester.element(find.byKey(const Key('mass-header')));
    expect(mass.tokens.chrome, MissalTokens.season('violet').chrome);
  });

  testWidgets('the Latin Mass kind is picked and remembered (task 4.1)', (
    tester,
  ) async {
    final settings = Settings.memory();
    await pumpToday(
      tester,
      MissalApp(
        now: () => DateTime(2026, 11, 29),
        packs: packs,
        settings: settings,
      ),
    );
    await tester.pump();
    // One slider: English, then the Latin Mass's Low, High and Solemn (Jason, 2026-11-28).
    await tester.tap(find.text('Solemn'));
    await tester.pump();
    expect((settings.form, settings.kind), ('TLM', 'solemn'));
    await tester.tap(find.text('High'));
    await tester.pump();
    expect((settings.form, settings.kind), ('TLM', 'high'));
    await tester.tap(find.text('English'));
    await tester.pump();
    expect(settings.form, 'OF');
    await tester.tap(find.text('High'));
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    // An Advent Sunday: the Asperges comes first.
    expect(
      find.descendant(
        of: find.byKey(const Key('rail')),
        matching: find.text('Asperges'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Today shows the cycle and the holy day line (task 4.4)', (
    tester,
  ) async {
    await pumpToday(
      tester,
      MissalApp(now: () => DateTime(2026, 12, 8), packs: packs),
    );
    await tester.pump();
    expect(find.text('Year B'), findsOneWidget);
    expect(find.text('Holy Day of Obligation'), findsOneWidget);
  });

  testWidgets('the Calendar key shows only the month\'s colors (6.1)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpToday(
      tester,
      MissalApp(now: () => DateTime(2026, 12, 8), packs: packs),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('open-calendar')));
    await tester.pumpAndSettle();
    // December 2026: Advent and Christmas only; no green, violet or black dots.
    expect(find.text('December 2026'), findsOneWidget);
    // The key is hidden until asked for (Jason, 2026-11-28).
    expect(find.textContaining('White or gold'), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('color-key')));
    await tester.tap(find.byKey(const Key('color-key')));
    await tester.pumpAndSettle();
    expect(find.text('Advent'), findsWidgets);
    expect(find.text('Christmas Time'), findsWidgets);
    expect(find.text('Ordinary Time'), findsNothing);
    expect(find.textContaining('White or gold'), findsOneWidget);
    expect(find.textContaining('Red: martyrs'), findsOneWidget);
    expect(find.textContaining('Violet:'), findsNothing);
    expect(find.textContaining('Black:'), findsNothing);
    expect(find.text('Green'), findsNothing);
  });

  testWidgets('the Latin Mass opens with Latin and English', (tester) async {
    final settings = Settings.memory();
    await pumpToday(
      tester,
      MissalApp(
        now: () => DateTime(2026, 11, 29),
        packs: packs,
        settings: settings,
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Low'));
    await tester.pump();
    expect(find.textContaining('Adventus'), findsWidgets);
    await tapBegin(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mass-list')), findsOneWidget);
    // The day's Introit is in place of Dec 8's, in Latin and English.
    final chip = find.descendant(
      of: find.byKey(const Key('rail')),
      matching: find.text('Introit'),
    );
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Ad te levávi', findRichText: true),
      findsWidgets,
    );
    expect(
      find.textContaining('To You I lift up my soul', findRichText: true),
      findsWidgets,
    );
    expect(
      find.textContaining('Gaudens gaudébo', findRichText: true),
      findsNothing,
    );
  });

  testWidgets('Calendar: pick a day and open its Mass', (tester) async {
    tester.view.physicalSize = const Size(412 * 3, 900 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpToday(tester, MissalApp(now: () => fixed, packs: packs));
    await tester.pump();
    await tester.tap(find.byKey(const Key('open-calendar')));
    await tester.pumpAndSettle();
    expect(find.text('December 2026'), findsOneWidget);
    await tester.tap(find.byKey(const Key('day-25')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nativity'), findsWidgets);
    await tester.ensureVisible(find.byKey(const Key('open-day')));
    await tester.tap(find.byKey(const Key('open-day')));
    await tester.pumpAndSettle();
    expect(find.text('Friday, December 25, 2026'), findsOneWidget);
    expect(find.byKey(const Key('back-to-today')), findsOneWidget);
    // The card's calendar button opens the same Calendar; the timeline lists Sundays and feasts.
    await tester.tap(find.byKey(const Key('open-calendar')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Timeline'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('timeline')), findsOneWidget);
  });

  testWidgets('Library: a prayer and a part of the Mass', (tester) async {
    await pumpToday(tester, MissalApp(now: () => fixed, packs: packs));
    await tester.pump();
    await openLibrary(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shelf-prayers')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('library-search')), 'Pater');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Our Father'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Pater noster, qui es'), findsWidgets);
    expect(find.textContaining('Our Father, who art'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('shelf-parts')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kyrie'));
    await tester.pumpAndSettle();
    expect(find.text('WHAT YOU DO'), findsOneWidget);
  });

  testWidgets('the diagram follows the Mass and can be minimized', (
    tester,
  ) async {
    await pumpToday(tester, MissalApp(now: () => fixed, packs: packs));
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('diagram')), findsOneWidget);
    await tester.tap(find.byKey(const Key('diagram-min')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('diagram')), findsNothing);
    await tester.tap(find.byKey(const Key('diagram-show')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('diagram')), findsOneWidget);
  });

  testWidgets('diagrams in the text: no box, no corner icon (R5.6)', (
    tester,
  ) async {
    final settings = Settings.memory()..diagram = DiagramMode.inText;
    await pumpToday(
      tester,
      MissalApp(now: () => fixed, packs: packs, settings: settings),
    );
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('diagram')), findsNothing);
    expect(find.byKey(const Key('diagram-hide')), findsNothing);
    expect(find.byKey(const Key('diagram-show')), findsNothing);
    expect(find.byType(SanctuaryInline), findsWidgets);
    // Back to the floating box: the diagrams leave the text.
    settings.update((s) => s.diagram = DiagramMode.float);
    await tester.pumpAndSettle();
    expect(find.byType(SanctuaryInline), findsNothing);
    expect(find.byKey(const Key('diagram')), findsOneWidget);
  });

  testWidgets('diagram at the top: under the buttons, no box (R5.6)', (
    tester,
  ) async {
    final settings = Settings.memory()..diagram = DiagramMode.top;
    await pumpToday(
      tester,
      MissalApp(now: () => fixed, packs: packs, settings: settings),
    );
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('diagram-top')), findsOneWidget);
    expect(find.byKey(const Key('diagram')), findsNothing);
    expect(find.byKey(const Key('diagram-hide')), findsNothing);
    expect(find.byKey(const Key('diagram-show')), findsNothing);
    expect(find.byType(SanctuaryInline), findsNothing);
    // It sits below the row of buttons.
    expect(
      tester.getTopLeft(find.byKey(const Key('diagram-top'))).dy,
      greaterThanOrEqualTo(
        tester.getBottomLeft(find.byKey(const Key('sound-button'))).dy,
      ),
    );
  });

  testWidgets('drag the diagram into the title card and back out (R5.9)', (
    tester,
  ) async {
    final settings = Settings.memory()..diagram = DiagramMode.see;
    await pumpToday(
      tester,
      MissalApp(now: () => fixed, packs: packs, settings: settings),
    );
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final header = find.byKey(const Key('mass-header'));
    double cardEdge() => tester.getBottomLeft(header).dy;
    // Up over the title card: it docks there at once, with no prompt.
    final start = tester.getCenter(find.byKey(const Key('diagram')));
    final g = await tester.startGesture(start);
    var y = start.dy;
    while (y > cardEdge() - 10) {
      await g.moveBy(const Offset(0, -20));
      y -= 20;
      await tester.pump();
    }
    expect(find.byKey(const Key('diagram-top')), findsOneWidget);
    expect(find.byKey(const Key('diagram')), findsNothing);
    expect(find.byKey(const Key('dock-hint')), findsNothing);
    // Back below the card's edge: it floats again, still under the finger.
    while (y < cardEdge() + 40) {
      await g.moveBy(const Offset(0, 20));
      y += 20;
      await tester.pump();
    }
    expect(find.byKey(const Key('diagram')), findsOneWidget);
    expect(find.byKey(const Key('diagram-top')), findsNothing);
    // And up again; letting go keeps it there, and the setting follows.
    while (y > cardEdge() - 10) {
      await g.moveBy(const Offset(0, -20));
      y -= 20;
      await tester.pump();
    }
    expect(settings.diagram, DiagramMode.see); // not until the finger lifts
    await g.up();
    await tester.pumpAndSettle();
    expect(settings.diagram, DiagramMode.top);
    expect(find.byKey(const Key('diagram')), findsNothing);
    expect(find.byKey(const Key('diagram-top')), findsOneWidget);
    // Down into the Mass: it floats again, see-through as before.
    final from = tester.getCenter(find.byKey(const Key('diagram-top')));
    final g2 = await tester.startGesture(from);
    for (var i = 0; i < 10; i++) {
      await g2.moveBy(const Offset(0, 30));
      await tester.pump();
    }
    await g2.up();
    await tester.pumpAndSettle();
    expect(settings.diagram, DiagramMode.see);
    expect(find.byKey(const Key('diagram')), findsOneWidget);
    expect(find.byKey(const Key('diagram-top')), findsNothing);
    // It comes back where it was left, next time too.
    final left = tester.getTopLeft(find.byKey(const Key('diagram')));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final again = tester.getTopLeft(find.byKey(const Key('diagram')));
    expect((again - left).distance, lessThan(1));
  });

  testWidgets(
    'the title card stays put and its handle hides all but the title',
    (tester) async {
      final settings = Settings.memory();
      await pumpToday(
        tester,
        MissalApp(now: () => fixed, packs: packs, settings: settings),
      );
      await tester.pump();
      await tapBegin(tester);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mass-title')), findsOneWidget);
      // The card holds only the title (and the docked diagram): no day details (Jason, 2026-11-28).
      expect(find.byKey(const Key('mass-day-line')), findsNothing);
      expect(find.byKey(const Key('silence-status')), findsNothing);
      await tester.fling(
        find.byKey(const Key('card-handle')),
        const Offset(0, -120),
        800,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mass-title')), findsOneWidget);
      expect(find.byKey(const Key('sound-button')), findsOneWidget);
      await tester.fling(
        find.byKey(const Key('card-handle')),
        const Offset(0, 120),
        800,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mass-title')), findsOneWidget);
      await tester.tap(find.byKey(const Key('card-handle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mass-title')), findsOneWidget);
    },
  );

  testWidgets('a screen reader hears who speaks and how (R10.4)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(2400, 2700);
    addTearDown(tester.view.reset);
    final handle = tester.ensureSemantics();
    final settings = Settings.memory()..form = 'TLM';
    await pumpToday(
      tester,
      MissalApp(now: () => fixed, packs: packs, settings: settings),
    );
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Aufer a nobis', findRichText: true),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'Priest, said silently\.')),
      findsWidgets,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'Server, said aloud\.')),
      findsWidgets,
    );
    handle.dispose();
  });

  testWidgets('the header shows the whole title and nothing else', (
    tester,
  ) async {
    await pumpToday(
      tester,
      MissalApp(now: () => DateTime(2026, 11, 2), packs: packs),
    );
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final header = find.byKey(const Key('mass-header'));
    final title = find.descendant(
      of: header,
      matching: find.textContaining('All the Faithful Departed'),
    );
    expect(title, findsOneWidget);
    expect(tester.widget<Text>(title).overflow, isNot(TextOverflow.ellipsis));
    expect(
      find.descendant(of: header, matching: find.text('Modern Mass')),
      findsNothing,
    );
    expect(find.byKey(const Key('mass-rank-line')), findsNothing);
  });

  testWidgets('the diagram follows the finger exactly when dragged', (
    tester,
  ) async {
    await pumpToday(tester, MissalApp(now: () => fixed, packs: packs));
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final diagram = find.byKey(const Key('diagram'));
    final start = tester.getTopLeft(diagram);
    // Many small moves, several between frames, as a real finger sends them.
    final g = await tester.startGesture(tester.getCenter(diagram));
    for (var k = 0; k < 30; k++) {
      await g.moveBy(const Offset(-5, -4));
      if (k.isOdd) await tester.pump();
    }
    await g.up();
    await tester.pump();
    final end = tester.getTopLeft(diagram);
    expect(end.dx - start.dx, closeTo(-150, 0.5));
    expect(end.dy - start.dy, closeTo(-120, 0.5));
  });

  testWidgets('the reading line slides by its handles, hides, and has a key', (
    tester,
  ) async {
    final settings = Settings.memory();
    await pumpToday(
      tester,
      MissalApp(now: () => fixed, packs: packs, settings: settings),
    );
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final handle = find.byKey(const Key('line-handle-right'));
    final before = tester.getCenter(handle).dy;
    await tester.drag(handle, const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(tester.getCenter(handle).dy, closeTo(before + 120, 1));
    expect(settings.lineAt, greaterThan(0.28));
    // Hide and show it again.
    await tester.tap(find.byKey(const Key('line-toggle')));
    await tester.pumpAndSettle();
    expect(settings.readingLine, isFalse);
    expect(handle, findsNothing);
    await tester.tap(find.byKey(const Key('line-toggle')));
    await tester.pumpAndSettle();
    expect(handle, findsOneWidget);
    // The key to the marks.
    await tester.tap(find.byKey(const Key('legend')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('legend-sheet')), findsOneWidget);
    expect(find.text('Said or sung: either is right.'), findsOneWidget);
    // The diagram button hides and shows the diagram.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('diagram-hide')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('diagram')), findsNothing);
    await tester.tap(find.byKey(const Key('diagram-show')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('diagram')), findsOneWidget);
  });

  testWidgets('Settings open from the Mass and apply at once', (tester) async {
    final settings = Settings.memory();
    await pumpToday(
      tester,
      MissalApp(
        now: () => DateTime(2026, 11, 29),
        packs: packs,
        settings: settings,
      ),
    );
    await tester.pump();
    await tester.tap(find.text('High'));
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final gospel = find.descendant(
      of: find.byKey(const Key('rail')),
      matching: find.text('Gospel'),
    );
    await tester.ensureVisible(gospel);
    await tester.pumpAndSettle();
    await tester.tap(gospel);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Munda cor meum', findRichText: true),
      findsWidgets,
    );
    await tester.tap(find.byKey(const Key('mass-settings')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Latin only'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(SettingsScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Latin only'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mass-list')), findsOneWidget);
    expect(settings.latinMode, LatinMode.latin);
    // Back at the same place: the Gospel is still under the reading line.
    expect(
      find.textContaining('Munda cor meum', findRichText: true),
      findsWidgets,
    );
    expect(
      find.textContaining('I will go in to the altar', findRichText: true),
      findsNothing,
    );
  });

  testWidgets('All Souls: a reading choice swaps the text in place', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(2400, 2700);
    addTearDown(tester.view.reset);
    final ord = ContentPack.open('assets/packs/of-ordinary-en.sqlite');
    final core = ContentPack.open('assets/packs/core.sqlite');
    final day = core.day(DateTime(2026, 11, 2), form: 'OF')!;
    if (!(ord.readings(day)?.slots.containsKey('gospel~1') ?? false)) return;
    await pumpToday(
      tester,
      MissalApp(now: () => DateTime(2026, 11, 2), packs: packs),
    );
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final rail = find.descendant(
      of: find.byKey(const Key('rail')),
      matching: find.text('Gospel'),
    );
    await tester.ensureVisible(rail);
    await tester.pumpAndSettle();
    await tester.tap(rail);
    await tester.pumpAndSettle();
    expect(find.textContaining('Gospel: '), findsOneWidget);
    expect(find.textContaining('according to John'), findsWidgets);
    final luke = find.byKey(const Key('choice-gospel~6'));
    await tester.ensureVisible(luke);
    await tester.pumpAndSettle();
    final chips = find.byKey(const Key('choices-of.sanct.11-02.gospel'));
    final before = tester.getTopLeft(chips).dy;
    await tester.tap(luke);
    await tester.pumpAndSettle();
    // The chips stay put, so the next choice needs no scrolling.
    expect(tester.getTopLeft(chips).dy, closeTo(before, 1));
    expect(find.textContaining('according to Luke'), findsWidgets);
    expect(find.textContaining('according to John'), findsNothing);
  });

  testWidgets('one Eucharistic Prayer pick covers the parts that follow', (
    tester,
  ) async {
    await pumpToday(tester, MissalApp(now: () => fixed, packs: packs));
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final rail = find.descendant(
      of: find.byKey(const Key('rail')),
      matching: find.text('Eucharistic Prayer'),
    );
    await tester.ensureVisible(rail);
    await tester.pumpAndSettle();
    await tester.tap(rail);
    await tester.pumpAndSettle();
    // One chip row for the three parts; II before any pick.
    expect(
      find.byKey(const Key('choices-order.eucharistic-prayer')),
      findsOneWidget,
    );
    expect(find.textContaining('the fount of all holiness'), findsOneWidget);
    await tester.tap(find.byKey(const Key('choice-III')));
    await tester.pumpAndSettle();
    expect(find.textContaining('the fount of all holiness'), findsNothing);
    expect(find.textContaining('and all you have created'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('For on the night he was betrayed'),
      300,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('mass-list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.textContaining('At the time he was betrayed'), findsNothing);
    expect(
      find.byKey(const Key('choices-order.eucharistic-prayer')),
      findsNothing,
      reason: 'the Consecration follows the pick without its own chips',
    );
  });

  testWidgets('Send feedback copies the Mass and place when no email app', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    // An Android phone without an email app, build 94.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('missal/platform'),
      (call) async => call.method == 'build' ? '94' : false,
    );
    await pumpToday(tester, MissalApp(now: () => fixed, packs: packs));
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    final send = find.byKey(const Key('send-feedback'));
    await tester.scrollUntilVisible(
      send,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('feedback-copied')), findsOneWidget);
    expect(copied, contains('Missal build 94'));
    expect(copied, contains('Immaculate Conception'));
    expect(copied, contains('At: Entrance'));
  });

  testWidgets('responses carry ALL; said-or-sung parts a double icon', (
    tester,
  ) async {
    await pumpToday(tester, MissalApp(now: () => fixed, packs: packs));
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final rail = find.descendant(
      of: find.byKey(const Key('rail')),
      matching: find.text('Gloria'),
    );
    await tester.ensureVisible(rail);
    await tester.pumpAndSettle();
    await tester.tap(rail);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('all-label')), findsWidgets);
    // The ALL label shares the people's color with their words (Jason).
    final label = tester.widget<Container>(
      find.byKey(const Key('all-label')).first,
    );
    final tokens = Theme.of(
      tester.element(find.byKey(const Key('all-label')).first),
    ).extension<MissalTokens>()!;
    expect((label.decoration! as BoxDecoration).color, tokens.people);
    // One double icon at the start of the Gloria, not on every line.
    final gloria = find.byKey(const Key('said-or-sung'));
    expect(gloria, findsWidgets);
    expect(tester.widgetList(gloria).length, lessThan(4));
  });

  testWidgets('the diagram never jumps back to the start of Mass', (
    tester,
  ) async {
    // When headings fill the space above the line, the current line is the last passed.
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) old!(d);
    };
    addTearDown(() => FlutterError.onError = old);
    tester.view.physicalSize = const Size(1080, 2000);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await pumpToday(
      tester,
      MissalApp(now: () => DateTime(2026, 11, 2), packs: packs),
    );
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final rail = find.descendant(
      of: find.byKey(const Key('rail')),
      matching: find.text('Responsorial Psalm'),
    );
    await tester.ensureVisible(rail);
    await tester.pumpAndSettle();
    await tester.tap(rail);
    await tester.pumpAndSettle();
    for (var k = 0; k < 70; k++) {
      await tester.drag(
        find.byKey(const Key('mass-list')),
        const Offset(0, -60),
      );
      await tester.pumpAndSettle();
      final box = tester.widget<SanctuaryBox>(find.byType(SanctuaryBox));
      expect(box.pos, isNot('proc'), reason: 'step $k');
    }
  });

  testWidgets('the diagram changes as a part\'s heading reaches the line', (
    tester,
  ) async {
    // Jason: diagram cues follow the parts, not only the spoken lines.
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.toString().contains('overflowed')) old!(d);
    };
    addTearDown(() => FlutterError.onError = old);
    tester.view.physicalSize = const Size(1080, 2000);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    await pumpToday(
      tester,
      MissalApp(now: () => DateTime(2026, 11, 2), packs: packs),
    );
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final rail = find.descendant(
      of: find.byKey(const Key('rail')),
      matching: find.text('Collect'),
    );
    await tester.ensureVisible(rail);
    await tester.pumpAndSettle();
    await tester.tap(rail);
    await tester.pumpAndSettle();
    final list = find.byKey(const Key('mass-list'));
    final r = tester.getRect(list);
    final line = r.top + r.height * 0.28;
    final heading = find.descendant(
      of: list,
      matching: find.text('First Reading'),
    );
    var seen = false;
    for (var k = 0; k < 40 && !seen; k++) {
      await tester.drag(list, const Offset(0, -60));
      await tester.pumpAndSettle();
      final box = tester.widget<SanctuaryBox>(find.byType(SanctuaryBox));
      if (heading.evaluate().isEmpty) continue;
      final top = tester.getTopLeft(heading.first).dy;
      if (top < line - 10) {
        seen = true;
        expect(box.up, Posture.sit, reason: 'step $k');
      } else if (top > line + 10) {
        expect(box.up, Posture.stand, reason: 'step $k');
      }
    }
    expect(seen, isTrue);
  });

  testWidgets('the Mass buttons sit above the navigation bar (Jason)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    // Android's three-button bar: 48 dp.
    tester.view.viewPadding = const FakeViewPadding(bottom: 48 * 2.625);
    tester.view.padding = const FakeViewPadding(bottom: 48 * 2.625);
    addTearDown(tester.view.reset);
    await pumpToday(
      tester,
      MissalApp(now: () => DateTime(2026, 11, 29), packs: packs),
    );
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final screen = tester.view.physicalSize.height / 2.625;
    for (final k in ['line-toggle', 'legend']) {
      final r = tester.getRect(find.byKey(Key(k)));
      expect(r.bottom, lessThanOrEqualTo(screen - 48), reason: k);
    }
    // The whole app stops above the bar, not only those buttons.
    expect(
      tester.getRect(find.byType(Scaffold).last).bottom,
      lessThanOrEqualTo(screen - 48),
    );
  });

  testWidgets('sideways, the app stays clear of a bar at the side', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(2400, 1080);
    tester.view.devicePixelRatio = 2.625;
    tester.view.viewPadding = const FakeViewPadding(right: 48 * 2.625);
    tester.view.padding = const FakeViewPadding(right: 48 * 2.625);
    addTearDown(tester.view.reset);
    await pumpToday(
      tester,
      MissalApp(now: () => DateTime(2026, 11, 29), packs: packs),
    );
    await tester.pump();
    final width = tester.view.physicalSize.width / 2.625;
    expect(
      tester.getRect(find.byType(Scaffold).first).right,
      lessThanOrEqualTo(width - 48),
    );
  });
}
