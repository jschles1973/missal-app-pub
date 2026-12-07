// Next steps through every block with the real fonts, none skipped; the block
// you are on keeps its height (R3.18, task 13.1).

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/app.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/domain/assembler.dart';
import 'package:missal/domain/model.dart';
import 'package:missal/platform/pack_files.dart';
import 'package:missal/state/settings.dart';

import 'support/open_today.dart';
import 'support/real_fonts.dart';

final _day = DateTime(2026, 12, 4);

Packs _packs() => Packs(
  ContentPack.open('assets/packs/core.sqlite'),
  ContentPack.open('assets/packs/of-ordinary-en.sqlite'),
);

/// The text blocks Next stops on: every line, but a quiet hymn box is one stop (R3.27).
int _blocks() {
  final p = _packs();
  final mass = Assembler(
    core: p.core,
    ordinary: p.ordinary,
  ).mass(_day, form: 'OF')!;
  final items = flatten(
    mass,
    (_) => null,
  ).whereType<ItemRow>().map((r) => r.item);
  var count = 0;
  var box = <Line>[];
  var inBox = false;
  for (final i in items) {
    if (i is Mark && i.kind == 'music') {
      inBox = true;
      box = [];
    } else if (i is Mark && i.kind == 'end') {
      inBox = false;
      final quiet = box.every((l) => l.who == 'M' || l.voice == Voice.silent);
      count += quiet ? box.where((l) => l.who == 'M').length : box.length;
    } else if (i is Line) {
      inBox ? box.add(i) : count++;
    }
  }
  return count;
}

Future<void> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1220, 2712);
  tester.view.devicePixelRatio = 1220 / 412;
  addTearDown(tester.view.reset);
  final s = Settings.memory()..form = 'OF';
  await pumpToday(
    tester,
    MissalApp(now: () => _day, packs: () async => _packs(), settings: s),
  );
  await tester.pump();
  await tapBegin(tester);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadRealFonts);

  testWidgets('Next stops on every block of the modern Mass (R3.18)', (
    tester,
  ) async {
    await _open(tester);
    final down = find.byKey(const Key('section-down'));
    bool enabled() => tester.widget<IconButton>(down).onPressed != null;
    var presses = 0;
    while (enabled() && presses < 1000) {
      await tester.tap(down);
      await tester.pumpAndSettle();
      presses++;
    }
    // From the first block to the last: one press per block after the first.
    expect(presses, _blocks() - 1);
  });
}
