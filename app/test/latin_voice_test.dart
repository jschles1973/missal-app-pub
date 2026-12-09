// The Latin voices' data and how a sentence reaches each engine (R20.2, R20.3, task M20).

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/latin_voice_data.dart';
import 'package:missal/domain/latin_voice.dart';

// Made by `make packs` (content/missal_content/voice_files.py and latin_words.py).
final _voices = LatinVoices.fromJson(
  jsonDecode(File('assets/voices/voices.json').readAsStringSync())
      as Map<String, dynamic>,
);
final _sounds = (jsonDecode(
  File('assets/packs/latin_sounds.json').readAsStringSync(),
) as Map<String, dynamic>).cast<String, String>();
final _words = {
  for (final l in File('assets/packs/latin_words.txt').readAsLinesSync())
    if (l.isNotEmpty) l.split(' ').first,
};

void main() {
  test('the eight voices Jason chose, in the mock-up order (R20.2)', () {
    expect(_voices.voices.map((v) => '${v.name} ${v.kind}'), [
      'Dora Woman', 'Ona Woman', 'Serena Woman', 'George Man', //
      'Alex Man', 'Santa Man', 'Nicola Man', 'Riccardo Man',
    ]);
    expect(_voices.byId(null).name, 'George');
    expect(_voices.byId('gregory').name, 'George');
    expect(_voices.byId(null, fallback: defaultResponseVoice).name, 'Dora');
  });

  test('George speaks at 1.08 / 0.93 and is played at 0.93 of the rate', () {
    final g = _voices.byId('george');
    expect(g.engineSpeed(1), closeTo(1.08 / .93, 1e-9));
    expect((24000 * g.pitch).floor(), 22320);
    expect((g.lowShelf, g.highShelf), (-3.0, 2.0));
  });

  test('every Latin word has its Kokoro spelling in the word list', () {
    final missing = [
      for (final w in _sounds.keys)
        if (!_words.contains(plainLatin(w))) w,
    ];
    expect(missing, isEmpty);
  });

  test('Kokoro gets the text as on the Beelink: capitals kept, no accents', () {
    expect(
      kokoroText('Pater noster, qui es in cælis, sanctificétur. Sǽcula Ǽ'),
      'Pater noster, qui es in caelis, sanctificetur. Saecula Ae',
    );
  });

  test('Piper gets sound codes, cut after each full stop and comma', () {
    final known = {
      for (final c in 'abcdefghijklmnopqrstuvwxyzˈˌɛɔʃː ,.'.runes) c,
    };
    final codes = piperCodes('Pater noster, qui es in cælis.', _sounds, known);
    expect(codes, hasLength(2));
    expect(String.fromCharCodes(codes.first), startsWith('pˈate'));
    expect(missingWords('Pater noster', _words, _sounds), isEmpty);
    expect(missingWords('Pater xyzzy', _words, _sounds), ['xyzzy']);
  });

  test('a tokens file gives its one-letter symbols, the space too', () {
    expect(parseTokens('_ 0\n  3\nab 4\nɾ 5\n'), {
      '_'.codeUnitAt(0),
      32,
      'ɾ'.codeUnitAt(0),
    });
  });
}
