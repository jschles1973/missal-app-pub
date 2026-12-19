// Word highlight (Jason 2026-12-17): spoken word ranges map back to the shown text, respellings and all.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/domain/rosary/spoken_map.dart';
import 'package:missal/features/rosary/prayer_box.dart';
import 'package:missal/features/rosary/rosary_reader.dart';
import 'package:missal/platform/speech.dart';
import 'package:missal/state/rosary_sound.dart';
import 'package:missal/state/settings.dart';
import 'package:missal/ui/theme/materials.dart';
import 'package:missal/ui/theme/theme.dart';
import 'package:missal/ui/theme/tokens.dart';

void main() {
  test('a respelling keeps the words after it pointing at the shown text', () {
    const shown = 'pray for us sinners, now and at the hour';
    final m = respellMapped(shown, {
      'pray for us sinners': 'pray for us, sinners',
    });
    expect(m.text, 'pray for us, sinners, now and at the hour');
    final now = m.text.indexOf('now');
    expect(shown.substring(m.back[now], m.back[now + 3]), 'now');
    final sin = m.text.indexOf('sinners');
    expect(shown.substring(m.back[sin], m.back[sin + 7]), 'sinners');
  });

  test('a longer respelling (lead -> leed) maps every spoken letter inside the shown word', () {
    const shown = 'and lead us not';
    final m = respellMapped(shown, {'lead us not': 'leed us not'});
    final us = m.text.indexOf('us');
    expect(shown.substring(m.back[us], m.back[us + 2]), 'us');
  });

  test('a range of the joined text finds its piece', () {
    const pieces = ['Hail Mary, full of grace.', 'Holy Mary, Mother of God.'];
    final joined = pieces.join(' ');
    final i = joined.indexOf('Mother');
    expect(pieceOf(pieces, i, i + 6), (piece: 1, start: 11, end: 17));
    expect(pieceOf(pieces, 0, 4), (piece: 0, start: 0, end: 4));
  });

  test('the reader reports the word being said in the shown text', () async {
    final speech = StandInSpeech(msPerLetter: 0);
    final r = RosaryReader(RosarySound()..speed = 4, speech: speech)
      ..on = true
      ..respell = {'pray for': 'prey for'};
    final seen = <({int part, int start, int end})?>[];
    r.word.addListener(() => seen.add(r.word.value));
    await r.read([('Ave.', null), ('pray for us', null)], () {});
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    expect(seen.whereType<({int part, int start, int end})>(), [
      (part: 0, start: 0, end: 4),
      (part: 1, start: 0, end: 4),
    ]);
  });

  test(
    '". Amen" -> ", Amen" keeps every spoken letter pointing at the shown text',
    () {
      const shown = 'world without end. Amen.';
      final m = respellMapped(shown, {'. Amen': ', Amen'});
      expect(m.text, 'world without end, Amen.');
      final a = m.text.indexOf('Amen');
      expect(shown.substring(m.back[a], m.back[a + 4]), 'Amen');
    },
  );

  Future<Paint?> boxedWord(WidgetTester t, MissalTokens tokens) async {
    final ave = ContentPack.open('assets/packs/core.sqlite').prayers
        .firstWhere((p) => p.id == 'ave');
    const marks = {'la': 'Sancta María', 'en': 'Holy Mary'};
    final en = ave.lines.map((l) => l.en).join(' ');
    final i = en.indexOf('Holy');
    await t.pumpWidget(
      MaterialApp(
        theme: buildTheme(tokens, ThemeMaterial.vespers),
        home: Scaffold(
          body: PrayerBox(
            label: 'Hail Mary',
            lines: ave.lines,
            settings: Settings.memory(),
            marks: marks,
            said: (start: i, end: i + 4),
          ),
        ),
      ),
    );
    await t.pump(
      const Duration(milliseconds: 300),
    ); // let any switcher transition settle, then read the painted span
    Paint? found;
    for (final rt in t.widgetList<RichText>(find.byType(RichText))) {
      rt.text.visitChildren((s) {
        if (s is TextSpan && s.style?.background != null) {
          found = s.style!.background;
        }
        return true;
      });
    }
    return found;
  }

  testWidgets(
    'the box behind the word is a much stronger red on a dark theme (Jason 2026-12-19)',
    (t) async {
      final light = await boxedWord(t, MissalTokens.light);
      final dark = await boxedWord(t, MissalTokens.dark);
      expect(light, isNotNull);
      expect(dark, isNotNull);
      expect(
        dark!.color.a,
        greaterThan(light!.color.a),
      ); // the faint wash all but vanishes on dark paper
      expect(
        light.color.a,
        closeTo(0.16, 0.01),
      ); // the light themes keep their faint wash
    },
  );

  testWidgets(
    'the prayer box puts a box behind the word being read, in the English',
    (t) async {
      final ave = ContentPack.open('assets/packs/core.sqlite').prayers
          .firstWhere((p) => p.id == 'ave');
      const marks = {'la': 'Sancta María', 'en': 'Holy Mary'};
      final en = ave.lines.map((l) => l.en).join(' ');
      final i = en.indexOf('Holy');
      await t.pumpWidget(
        MaterialApp(
          theme: buildTheme(MissalTokens.light, ThemeMaterial.vespers),
          home: Scaffold(
            body: PrayerBox(
              label: 'Hail Mary',
              lines: ave.lines,
              settings: Settings.memory(),
              marks: marks,
              said: (start: i, end: i + 4),
            ),
          ),
        ),
      );
      final boxed = <String>[];
      for (final rt in t.widgetList<RichText>(find.byType(RichText))) {
        rt.text.visitChildren((s) {
          if (s is TextSpan && s.style?.background != null) boxed.add(s.text!);
          return true;
        });
      }
      expect(boxed, ['Holy']);
    },
  );
}
