// Up and down step one prayer at a time; only the part at the reading line is bold; the title (Jason, 2026-11-27).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';

import 'support/open_today.dart';

/// Whether [words] look bold: regular weight, thickened by side shadows (R3.18).
bool _thick(WidgetTester tester, String words) {
  final rich = tester.widget<RichText>(
    find
        .byWidgetPredicate(
          (w) => w is RichText && w.text.toPlainText().contains(words),
        )
        .first,
  );
  TextStyle? found;
  rich.text.visitChildren((s) {
    if (s is TextSpan && (s.text ?? '').contains(words)) {
      found = s.style;
      return false;
    }
    return true;
  });
  expect(found?.fontWeight, FontWeight.w400, reason: 'never real bold');
  return found?.shadows?.isNotEmpty ?? false;
}

void main() {
  testWidgets('Next and previous step one prayer; the part is bold', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2580);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpToday(
      tester,
      MissalApp(
        now: () => DateTime(2026, 11, 27),
        packs: () async => Packs(
          ContentPack.open('assets/packs/core.sqlite'),
          ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
        ),
      ),
    );
    await tester.pump();
    final gearOnMissal = tester.getCenter(find.byTooltip('Settings').first);
    await tapBegin(tester);
    await tester.pumpAndSettle();
    // "Mass" sits halfway between beside the back arrow and the middle (Jason).
    final title = find.descendant(
      of: find.byKey(const Key('mass-screen-title')),
      matching: find.text('Mass'),
    );
    // The gear sits exactly where the Missal screen's gear sits (Jason).
    expect(tester.getCenter(find.byTooltip('Settings').first), gearOnMissal);
    final w = tester.getSize(title).width;
    expect(
      tester.getCenter(title).dx,
      closeTo(206 - (206 - 64 - w / 2) / 2, 1),
    );
    // The optional Entrance hymn comes first, then the antiphon.
    expect(_thick(tester, '(Entrance hymn)'), isTrue);
    await tester.tap(find.byKey(const Key('section-down')));
    await tester.pumpAndSettle();
    expect(_thick(tester, 'The Lord speaks of peace'), isTrue);
    // One text block at a time, not a whole part (Jason).
    Finder words(String w) => find
        .byWidgetPredicate(
          (x) => x is RichText && x.text.toPlainText().contains(w),
        )
        .first;
    await tester.tap(find.byKey(const Key('section-down')));
    await tester.pumpAndSettle();
    final line = tester.getTopLeft(words('In the name of the Father')).dy;
    // Only the block you are on is bold; the one before goes back to regular (Jason).
    expect(_thick(tester, 'In the name of the Father'), isTrue);
    expect(_thick(tester, 'The grace of our Lord Jesus'), isFalse);
    await tester.tap(find.byKey(const Key('section-down')));
    await tester.pumpAndSettle();
    // The people's Amen is its own block, now on the reading line.
    expect(tester.getTopLeft(words('Amen.')).dy, closeTo(line, 12));
    await tester.tap(find.byKey(const Key('section-up')));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(words('In the name of the Father')).dy,
      closeTo(line, 1),
    );
    await tester.tap(find.byKey(const Key('section-up')));
    await tester.pumpAndSettle();
    expect(_thick(tester, 'The Lord speaks of peace'), isTrue);
  });

  testWidgets('The consecration is in capitals, bold only when you are on it', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2580);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpToday(
      tester,
      MissalApp(
        now: () => DateTime(2026, 11, 27),
        packs: () async => Packs(
          ContentPack.open('assets/packs/core.sqlite'),
          ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
        ),
      ),
    );
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final chip = find.descendant(
      of: find.byKey(const Key('rail')),
      matching: find.text('Eucharistic Prayer'),
    );
    await tester.ensureVisible(chip);
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    for (var k = 0; k < 40; k++) {
      final found = find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText().contains('TAKE THIS'),
      );
      if (found.evaluate().isNotEmpty) break;
      await tester.tap(find.byKey(const Key('section-down')));
      await tester.pumpAndSettle();
    }
    expect(_thick(tester, 'TAKE THIS'), isFalse);
  });

  testWidgets('Sliding the reading line leaves the text where it is', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1236, 2580);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpToday(
      tester,
      MissalApp(
        now: () => DateTime(2026, 11, 27),
        packs: () async => Packs(
          ContentPack.open('assets/packs/core.sqlite'),
          ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
        ),
      ),
    );
    await tester.pump();
    await tapBegin(tester);
    await tester.pumpAndSettle();
    final words = find.text('Antiphona ad introitum');
    final before = tester.getTopLeft(words.first).dy;
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('line-handle-right'))),
    );
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, 12));
      await tester.pump();
      expect(tester.getTopLeft(words.first).dy, closeTo(before, 1));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(words.first).dy, closeTo(before, 1));
  });
}
