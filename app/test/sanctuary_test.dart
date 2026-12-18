import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/domain/model.dart';
import 'package:missal/ui/theme/tokens.dart';
import 'package:missal/ui/widgets/sanctuary.dart';
import 'package:missal/ui/widgets/sanctuary/drawing.dart' show speakerBeadSvg;

const _tlm = [
  'foot',
  'footKneel',
  'center',
  'centerFacing',
  'epistle',
  'gospel',
  'lavabo',
  'consecration',
  'rail',
  'gospelSung',
];
const _of = [
  'proc',
  'chair',
  'ambo',
  'ambo-psalm',
  'ambo-gospel',
  'gifts',
  'altar',
  'altarElev',
  'lavabo',
  'communion',
];

void main() {
  const t = MissalTokens.light;

  test('the cantor, not a reader, leads the psalm (Jason)', () {
    final psalm = sanctuarySvg(t, 'OF', 'ambo-psalm');
    expect(psalm, contains('>C<'));
    expect(psalm, isNot(contains('>L<')));
    expect(sanctuarySvg(t, 'OF', 'ambo'), contains('>L<'));
  });

  test("the cantor's text bead shows one letter C (Jason)", () {
    final bead = speakerBeadSvg('Ch', t);
    expect(bead, contains('>C<'));
    expect(bead, isNot(contains('>Ch<')));
    // The reader keeps its own letter.
    expect(speakerBeadSvg('L', t), contains('>L<'));
  });

  test('every view uses one frame and one pip size (Jason)', () {
    final views = [
      for (final p in _tlm) sanctuarySvg(t, 'TLM', p),
      for (final p in _tlm) sanctuarySvg(t, 'TLM', p, gospelSide: true),
      for (final p in _of) sanctuarySvg(t, 'OF', p),
    ];
    final frames = {
      for (final v in views) RegExp(r'viewBox="([^"]+)"').firstMatch(v)![1],
    };
    expect(frames, {'0 0 200 128'});
    final radii = {
      for (final v in views)
        for (final m in RegExp(
          r'<circle [^>]*r="([\d.]+)" fill="url\(#bead[^)]*\)" stroke',
        ).allMatches(v))
          m[1],
    };
    expect(radii, {'15'});
    // Satin beads: each pip has its own shading and a soft shadow (Jason).
    expect(views.first, contains('<radialGradient id="bead'));
    expect(views.first, contains('fill-opacity="0.3"'));
  });

  test('one fixed plan: the same anchors in every view (Jason)', () {
    String anchors(String svg) =>
        svg.substring(0, svg.indexOf('M4 108H88M112 108H196'));
    final latin = sanctuarySvg(t, 'TLM', 'center');
    expect(anchors(sanctuarySvg(t, 'OF', 'altar')), anchors(latin));
    expect(
      anchors(sanctuarySvg(t, 'TLM', 'rail', solemn: true)),
      anchors(latin),
    );
    // Steps only in the Latin Mass; the forward altar only in the modern Mass.
    expect(latin, contains('y="53" width="121"'));
    expect(
      sanctuarySvg(t, 'OF', 'altar'),
      isNot(contains('y="53" width="121"')),
    );
    expect(sanctuarySvg(t, 'OF', 'altar'), contains('<rect x="64" y="50"'));
    expect(latin, isNot(contains('<rect x="64" y="50"')));
  });

  test('each person faces somewhere, with the letter centred (Jason)', () {
    final svg = sanctuarySvg(t, 'TLM', 'gospelSung', solemn: true);
    final circles = RegExp(r'<circle cx="([\d.]+)" cy="([\d.]+)" r="15"')
        .allMatches(svg)
        .toList();
    final letters = RegExp(r'<text x="([\d.]+)"').allMatches(svg).toList();
    expect(circles, hasLength(5));
    expect(RegExp('fill="#ffffff"/>').allMatches(svg), hasLength(5));
    for (var i = 0; i < circles.length; i++) {
      expect(letters[i][1], circles[i][1]);
    }
  });

  test('the priest receives the gifts in front of the altar (Jason)', () {
    final svg = sanctuarySvg(t, 'OF', 'gifts');
    expect(svg, contains('<circle cx="100" cy="84"'));
    expect(sanctuaryCaption('OF', 'gifts'), contains('gifts'));
  });

  test('pips stay inside the frame and do not overlap', () {
    for (final (form, list, solemn) in [
      ('TLM', _tlm, false),
      ('TLM', _tlm, true),
      ('OF', _of, false),
    ]) {
      for (final p in list) {
        final svg = sanctuarySvg(t, form, p, solemn: solemn);
        final c = [
          for (final m in RegExp(
            r'<circle cx="([\d.]+)" cy="([\d.]+)" r="15"',
          ).allMatches(svg))
            (double.parse(m[1]!), double.parse(m[2]!)),
        ];
        for (final (x, y) in c) {
          expect(x - 15 >= 0 && x + 15 <= 200, isTrue, reason: '$form $p');
          expect(y - 15 >= 0 && y + 15 <= 128, isTrue, reason: '$form $p');
        }
        for (var i = 0; i < c.length; i++) {
          for (var j = i + 1; j < c.length; j++) {
            final dx = c[i].$1 - c[j].$1, dy = c[i].$2 - c[j].$2;
            expect(dx * dx + dy * dy >= 30 * 30, isTrue, reason: '$form $p');
          }
        }
      }
    }
  });

  testWidgets('the box fits every posture and theme without overflow', (
    tester,
  ) async {
    final themes = [
      MissalTokens.light,
      MissalTokens.parchment,
      MissalTokens.season('violet'),
      MissalTokens.dark,
      MissalTokens.nightChapel,
    ];
    for (final tokens in themes) {
      for (final up in Posture.values) {
        for (final (form, pos) in [('TLM', 'gospel'), ('OF', 'ambo')]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(
                extensions: [tokens, ThemeMaterial.parchment('green')],
              ),
              home: Scaffold(
                body: Center(
                  child: SanctuaryBox(
                    form: form,
                    pos: pos,
                    up: up,
                    gospelSide: false,
                  ),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull, reason: '$up $form');
          expect(
            tester.getSize(find.byType(SanctuaryBox)),
            const Size(sanctuaryBoxWidth, sanctuaryBoxHeight),
          );
          expect(find.byKey(const Key('diagram-rule')), findsOneWidget);
        }
      }
    }
  });

  test('Solemn High Mass draws the deacon and subdeacon (R3.12)', () {
    for (final p in _tlm) {
      final svg = sanctuarySvg(t, 'TLM', p, solemn: true);
      expect(svg, contains('>D</text>'), reason: p);
      expect(svg, contains('>Sd</text>'), reason: p);
      expect(sanctuarySvg(t, 'TLM', p), isNot(contains('>D</text>')));
      expect(sanctuaryCaption('TLM', p, solemn: true), contains('deacon'));
    }
  });

  test('modern Mass Communion: priest in front of the altar (Jason)', () {
    final svg = sanctuarySvg(t, 'OF', 'communion');
    final ys = [
      for (final m in RegExp(
        r'<circle cx="[\d.]+" cy="([\d.]+)" r="15"',
      ).allMatches(svg))
        double.parse(m[1]!),
    ];
    // Forward altar from y 50 to 65; everyone below it, above the rail at 108.
    expect(ys, hasLength(3));
    expect(ys.every((y) => y > 65 && y < 108), isTrue, reason: '$ys');
    expect(
      sanctuaryCaption('OF', 'communion'),
      contains('in front of the altar'),
    );
  });
}
