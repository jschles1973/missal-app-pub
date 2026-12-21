// Rosary screen (R23, Jason 2026-12-16): optional closing prayers are prayed; then Begin Again and Exit.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/features/rosary/rosary_screen.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';

void main() {
  testWidgets(
    'after the closing prayers: Begin Again goes back to Choose the Mysteries',
    (t) async {
      t.view.physicalSize = const Size(824, 1830);
      t.view.devicePixelRatio = 2;
      addTearDown(t.view.reset);
      final prayers = ContentPack.open('assets/packs/core.sqlite').prayers;
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(MissalTokens.dark, ThemeMaterial.vespers),
          home: RosaryScreen(
            prayers: prayers,
            settings: Settings.memory(),
            day: DateTime(2026, 12, 15),
          ),
        ),
      );
      for (
        var i = 0;
        i < 50 && find.byKey(const Key('begin-rosary')).evaluate().isEmpty;
        i++
      ) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await t.pump();
      }
      // switch St Michael on under Closing prayers (Jason: it was skipped in Build 14)
      await t.ensureVisible(find.byKey(const Key('closing-prayers')));
      await t.tap(find.byKey(const Key('closing-prayers')));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.tap(
        find.descendant(
          of: find.byKey(const Key('closing-michael')),
          matching: find.byType(Switch),
        ),
      );
      await t.pump();
      await t.pageBack();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.ensureVisible(find.byKey(const Key('begin-rosary')));
      await t.tap(find.byKey(const Key('begin-rosary')));
      await t.pump();
      var michael = false;
      while (find.byKey(const Key('begin-again')).evaluate().isEmpty) {
        michael |= find.text('Prayer to St Michael').evaluate().isNotEmpty;
        await t.tap(find.byTooltip('Next'), warnIfMissed: false);
        await t.pump(const Duration(seconds: 3));
      }
      expect(find.byKey(const Key('rosary-exit')), findsOneWidget);
      expect(michael, isTrue);
      // the end shows the four mystery cards (Jason 2026-12-20): pick Glorious, Begin Again? goes straight in
      await t.tap(find.byKey(const Key('mysteries-glorious')));
      await t.pump();
      await t.tap(find.byKey(const Key('begin-again')));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Choose Mysteries and Prayers'), findsNothing);
      expect(find.byKey(const Key('begin-again')), findsNothing);
      for (var i = 0; i < 3; i++) {
        await t.tap(find.byTooltip('Next'), warnIfMissed: false);
        await t.pump(const Duration(seconds: 3));
      }
      expect(find.text('THE GLORIOUS MYSTERIES'), findsOneWidget);
    },
  );
}
