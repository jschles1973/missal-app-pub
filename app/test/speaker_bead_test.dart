// Speaker beads in the Mass text match the diagram's in every style, and the
// ALL label, figure and posture name sit centered in the diagram (R3.6, R5.2, R5.11, task 15).

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/model.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:missal/ui/widgets/all_label.dart';
import 'package:missal/ui/widgets/sanctuary.dart';
import 'package:missal/ui/widgets/sanctuary/drawing.dart' show speakerBeadSvg;

import 'support/real_fonts.dart';

/// The five styles, as the app builds them.
final _styles = [
  for (final l in LightStyle.values)
    (l.name, themeFor(Settings.memory()..lightStyle = l, dark: false)),
  for (final d in DarkStyle.values)
    (d.name, themeFor(Settings.memory()..darkStyle = d, dark: true)),
];

/// The colors in an SVG's gradients, in order.
List<String> _stops(String svg) =>
    RegExp(r'stop-color="(#[0-9a-f]{6})"')
        .allMatches(svg)
        .map((m) => m[1]!)
        .toList();

Future<void> _pump(WidgetTester tester, ThemeData theme, Widget child) =>
    tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(body: Center(child: child)),
      ),
    );

void main() {
  // Centering is judged on the real font's baseline.
  setUpAll(loadRealFonts);
  for (final (name, theme) in _styles) {
    final t = theme.extension<MissalTokens>()!;
    test('$name: each text bead is the diagram bead for that person', () {
      // Solemn Mass at the foot of the altar: priest, deacon, subdeacon, servers.
      final diagram = _stops(sanctuarySvg(t, 'TLM', 'foot', solemn: true));
      final reader = _stops(sanctuarySvg(t, 'OF', 'ambo'));
      for (final who in ['P', 'D', 'Sd', 'S', 'L']) {
        final bead = _stops(speakerBeadSvg(who, t));
        expect(bead, hasLength(3), reason: who);
        // A bead's three stops: highlight, its color, shadow.
        final drawn = who == 'L' ? reader : diagram;
        var found = false;
        for (var i = 0; i + 2 < drawn.length; i += 3) {
          if (drawn.sublist(i, i + 3).join() == bead.join()) found = true;
        }
        expect(found, isTrue, reason: '$name $who');
      }
    });

    testWidgets('$name: ALL, figure and posture name are centered', (
      tester,
    ) async {
      for (final up in Posture.values) {
        await _pump(
          tester,
          theme,
          SanctuaryBox(form: 'OF', pos: 'ambo', up: up, gospelSide: false),
        );
        final box = tester.getRect(find.byType(SanctuaryBox));
        final all = tester.getRect(find.byKey(const Key('diagram-all')));
        // The word has no descenders, so its ink ends at the baseline.
        final word = find.text(postureName(up));
        final text = tester.renderObject<RenderParagraph>(word);
        final painter = TextPainter(
          text: text.text,
          textDirection: TextDirection.ltr,
          textScaler: text.textScaler,
        )..layout();
        // A long word ("Communion") is scaled down to fit the column.
        final rect = tester.getRect(word);
        final baseline =
            rect.top +
            painter.computeDistanceToActualBaseline(TextBaseline.alphabetic) *
                rect.height /
                painter.height;
        painter.dispose();
        expect(
          (all.top - box.top) - (box.bottom - baseline),
          closeTo(0, 0.5),
          reason: '$name $up',
        );
        expect(find.byType(AllLabel), findsOneWidget);
      }
    });
  }
}
