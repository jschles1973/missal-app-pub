import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/platform/pack_files.dart';

import 'support/open_today.dart';

void main() {
  Future<Packs> packs() async => Packs(
    ContentPack.open('assets/packs/core.sqlite'),
    ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
  );

  testWidgets('About lists the build, packs and every source (9.1)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpToday(
      tester,
      MissalApp(now: () => DateTime(2026, 12, 8), packs: packs),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('about')), 200);
    await tester.tap(find.byKey(const Key('about')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('about-build')), findsOneWidget);
    // Two lines under Beta and above Content (Jason, 2026-12-05).
    final beta = tester.getRect(find.byKey(const Key('about-beta')));
    final build = tester.getRect(find.byKey(const Key('about-build')));
    expect(build.top, greaterThanOrEqualTo(beta.bottom));
    expect(build.bottom, lessThan(tester.getTopLeft(find.text('CONTENT')).dy));
    expect(find.textContaining('Build number: '), findsOneWidget);
    expect(find.byKey(const Key('pack-core')), findsOneWidget);
    expect(find.byKey(const Key('pack-of-ordinary-en')), findsOneWidget);
    final p = await packs();
    final ids = {
      for (final x in [...p.core.sources, ...p.ordinary.sources]) x.id,
    };
    for (final id in ids) {
      expect(find.byKey(Key('source-$id')), findsOneWidget);
    }
  });
}
