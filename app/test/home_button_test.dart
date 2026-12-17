// Home button (style guide §10, Jason 2026-12-17): none one level below the main menu; from two levels down it
// returns straight to the main menu.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';

void main() {
  Future<Packs> packs() async => Packs(
    ContentPack.open('assets/packs/core.sqlite'),
    ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
  );

  testWidgets(
    'Library has no Home; a prayer under it does, and Home returns to the main menu',
    (t) async {
      await t.pumpWidget(
        MissalApp(now: () => DateTime(2026, 12, 16), packs: packs),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('menu-library')));
      await t.pumpAndSettle();
      expect(
        find.byKey(const Key('home')),
        findsNothing,
      ); // one level down: back is enough
      await t.tap(find.byKey(const Key('shelf-prayers')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('home')), findsOneWidget);
      await t.tap(find.byKey(const Key('home')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('menu-library')), findsOneWidget);
    },
  );
}
