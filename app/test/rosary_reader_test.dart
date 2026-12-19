// Rosary read-aloud (R23, Jason 2026-12-16): ℣/℟ split, phrase rests, the two reading modes.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/data/content_pack.dart';
import 'package:missal/domain/rosary/lead_response.dart';
import 'package:missal/features/rosary/rosary_reader.dart';
import 'package:missal/platform/speech.dart';
import 'package:missal/state/rosary_sound.dart';

const _ave = {'la': 'Sancta María', 'en': 'Holy Mary'};

void main() {
  final hail = leadResponse(
    'Ave María, grátia plena. Sancta María, Mater Dei, ora pro nobis.',
    'Hail Mary, full of grace. Holy Mary, Mother of God, pray for us.',
    _ave,
  );

  test('Hail Mary splits into the leader part and the response', () {
    expect(hail.leadEn, 'Hail Mary, full of grace.');
    expect(hail.respEn, startsWith('Holy Mary'));
    expect(hail.respLa, startsWith('Sancta María'));
    expect(leadResponse('Credo', 'I believe', null).split, isFalse);
  });

  test(
    'Glory Be: the pack\'s own ℟ line is not read when you respond (B01)',
    () {
      final lines = [
        lineSplit('', 'Glória Patri.', 'Glory be to the Father.', null),
        lineSplit('℟', 'Sicut erat.', 'As it was in the beginning.', null),
      ];
      expect(spokenText(lines, leadOnly: true), 'Glory be to the Father.');
      expect(spokenText(lines, leadOnly: false), contains('As it was'));
    },
  );

  test('the pack\'s Hail Mary: only the ℣ part is read when you respond (Jason 21:31)', () {
    final ave = ContentPack.open('assets/packs/core.sqlite').prayers
        .firstWhere((p) => p.id == 'ave');
    final lines = [
      for (final l in ave.lines) lineSplit(l.who, l.la, l.en, _ave),
    ];
    final said = spokenText(lines, leadOnly: true);
    expect(said, startsWith('Hail Mary'));
    expect(said, isNot(contains('Holy Mary')));
  });

  for (final mode in ReadMode.values) {
    test('reading mode ${mode.name}', () async {
      final speech = StandInSpeech(msPerLetter: 0);
      final sound = RosarySound()
        ..mode = mode
        ..speed = 4;
      final r = RosaryReader(sound, speech: speech)..on = true;
      var moved = false;
      await r.read([
        (spokenText([hail], leadOnly: mode == ReadMode.lead), null),
      ], () => moved = true);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      final said = speech.spoken.join(' ');
      expect(said.contains('Holy Mary'), mode == ReadMode.all);
      expect(moved, mode == ReadMode.all); // lead mode waits for you
      r.dispose();
    });
  }

  Map<String, String> say() =>
      (jsonDecode(
                File('assets/rosary/responses.json').readAsStringSync(),
              )['say']
              as Map)
          .cast<String, String>();

  test('"us" is swallowed by the engine, so the voice says "uh"; the screen keeps "us" (Jason 2026-12-19)', () async {
    final speech = StandInSpeech(msPerLetter: 0);
    final r = RosaryReader(RosarySound()..speed = 4, speech: speech)
      ..on = true
      ..respell = say();
    const shown =
        'Holy Mary, Mother of God, pray for us sinners, now and at the hour of our death.';
    await r.read([(shown, null)], () {});
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(speech.spoken.join(' '), contains('pray for uh sinners, now'));
    expect(
      shown,
      contains('pray for us sinners'),
    ); // the shown text is untouched
  });

  test('every prayer reads ". Amen" as ", Amen", speech only (Jason 2026-12-19)', () async {
    final speech = StandInSpeech(msPerLetter: 0);
    final r = RosaryReader(RosarySound()..speed = 4, speech: speech)
      ..on = true
      ..respell = say();
    const shown =
        'As it was in the beginning, is now, and ever shall be, world without end. Amen.';
    await r.read([(shown, null)], () {});
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(speech.spoken.join(' '), contains('world without end, Amen.'));
    expect(shown, contains('. Amen.')); // the shown text is untouched
  });
}
