// What the app does to a voice after the engine: George's shelves as fuller.py, a reverb with no
// randomness, and the WAV the player gets (R20.2, R20.4, task M20).

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/latin_voice.dart';
import 'package:missal/domain/voice_effects.dart';

Float32List _tone(double hz, int rate, {int n = 8000}) => Float32List.fromList([
  for (var i = 0; i < n; i++) .5 * math.sin(2 * math.pi * hz * i / rate),
]);

double _peakAfter(Float32List x, int from) =>
    x.sublist(from).fold(0.0, (m, v) => math.max(m, v.abs()));

const _george = LatinVoice(
  id: 'george',
  name: 'George',
  kind: 'Man',
  engine: VoiceEngineKind.kokoro, //
  model: 'kokoro',
  sid: 0,
  sampleRate: 24000,
  lowShelf: -3,
  highShelf: 2,
);

void main() {
  test('the low shelf takes 3 dB off the low notes, the high shelf adds 2 dB up top', () {
    const fs = 22320;
    final low = shelf(_tone(50, fs), fs, 300, -3, low: true);
    expect(_peakAfter(low, 4000) / .5, closeTo(math.pow(10, -3 / 20), .02));
    final high = shelf(_tone(10000, fs), fs, 4000, 2, low: false);
    expect(_peakAfter(high, 4000) / .5, closeTo(math.pow(10, 2 / 20), .05));
  });

  test('George ends peak-normalised to 0.95; a voice as made is untouched', () {
    final g = voiceEffects(_tone(200, 22320), 22320, _george);
    expect(_peakAfter(g, 0), closeTo(.95, 1e-6));
    const dora = LatinVoice(
      id: 'dora',
      name: 'Dora',
      kind: 'Woman',
      engine: VoiceEngineKind.kokoro, //
      model: 'kokoro',
      sid: 1,
      sampleRate: 24000,
    );
    final x = _tone(200, 24000);
    expect(voiceEffects(x, 24000, dora), same(x));
  });

  test('reverb is the same every time, adds a tail, and none adds nothing', () {
    final x = _tone(220, 24000, n: 2400);
    final a = churchReverb(x, 24000, .5), b = churchReverb(x, 24000, .5);
    expect(a, b);
    expect(a.length, 2400 + 30000);
    expect(_peakAfter(a, 2400), greaterThan(0));
    expect(_peakAfter(a, 0), lessThanOrEqualTo(.99 + 1e-6));
  });

  test('the WAV is 16-bit mono at the given rate', () {
    final w = wavBytes(Float32List.fromList([0, 1, -1]), 22320);
    final d = ByteData.sublistView(w);
    expect(String.fromCharCodes(w.sublist(0, 4)), 'RIFF');
    expect(d.getUint32(24, Endian.little), 22320);
    expect(d.getInt16(46, Endian.little), 32767);
    expect(d.getInt16(48, Endian.little), -32767);
  });
}
