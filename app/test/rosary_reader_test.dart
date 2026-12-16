// Rosary read-aloud (R23, Jason 2026-12-16): ℣/℟ split, phrase rests, the two reading modes.
import 'package:flutter_test/flutter_test.dart';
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

  test('phrases rest longer at a full stop than at a comma', () {
    final p = phrases('Hail Mary, full of grace.');
    expect(p.map((e) => e.$1), ['Hail Mary,', 'full of grace.']);
    expect(p.last.$2, greaterThan(p.first.$2));
  });

  for (final mode in ReadMode.values) {
    test('reading mode ${mode.name}', () async {
      final speech = StandInSpeech(msPerLetter: 0);
      final sound = RosarySound()
        ..mode = mode
        ..speed = 4;
      final r = RosaryReader(sound, speech: speech)..on = true;
      var moved = false;
      await r.read([hail], () => moved = true);
      await Future<void>.delayed(const Duration(milliseconds: 400));
      final said = speech.spoken.join(' ');
      expect(said.contains('Holy Mary'), mode == ReadMode.all);
      expect(moved, mode == ReadMode.all); // lead mode waits for you
      r.dispose();
    });
  }
}
