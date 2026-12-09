// What the app does to a voice's sound after the engine (R7.8, R20.2, R20.4, task M20): George's
// two shelf filters (the Beelink's fuller.py, RBJ cookbook biquads) and a reverb with no randomness.

import 'dart:math' as math;
import 'dart:typed_data';

import 'latin_voice.dart';

/// [samples] at [rate] with [voice]'s shelves and [reverb] (0 none, 1 a large church).
Float32List voiceEffects(
  Float32List samples,
  int rate,
  LatinVoice voice, {
  double reverb = 0,
}) {
  var out = samples;
  if (voice.lowShelf != 0 || voice.highShelf != 0) {
    if (voice.lowShelf != 0) {
      out = shelf(out, rate, 300, voice.lowShelf, low: true);
    }
    if (voice.highShelf != 0) {
      out = shelf(out, rate, 4000, voice.highShelf, low: false);
    }
    out = peakTo(out, 0.95);
  }
  if (reverb > 0) out = churchReverb(out, rate, reverb);
  return out;
}

/// An RBJ shelf filter of [gainDb] at [f0] Hz, as fuller.py on the Beelink.
Float32List shelf(
  Float32List x,
  int fs,
  double f0,
  double gainDb, {
  required bool low,
}) {
  final a = math.pow(10, gainDb / 40).toDouble();
  final w = 2 * math.pi * f0 / fs, c = math.cos(w), s = math.sin(w);
  final sq = 2 * math.sqrt(a) * (s / 2 * math.sqrt(2));
  final sign = low ? 1 : -1;
  final b0 = a * ((a + 1) - sign * (a - 1) * c + sq);
  final b1 = sign * 2 * a * ((a - 1) - sign * (a + 1) * c);
  final b2 = a * ((a + 1) - sign * (a - 1) * c - sq);
  final a0 = (a + 1) + sign * (a - 1) * c + sq;
  final a1 = -sign * 2 * ((a - 1) + sign * (a + 1) * c);
  final a2 = (a + 1) + sign * (a - 1) * c - sq;
  final nb0 = b0 / a0, nb1 = b1 / a0, nb2 = b2 / a0, na1 = a1 / a0;
  final na2 = a2 / a0;
  final y = Float32List(x.length);
  var x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0;
  for (var n = 0; n < x.length; n++) {
    final v = x[n];
    final o = nb0 * v + nb1 * x1 + nb2 * x2 - na1 * y1 - na2 * y2;
    x2 = x1;
    x1 = v;
    y2 = y1;
    y1 = o;
    y[n] = o;
  }
  return y;
}

/// [x] scaled so its loudest sample is [peak].
Float32List peakTo(Float32List x, double peak) {
  var m = 1e-9;
  for (final v in x) {
    m = math.max(m, v.abs());
  }
  final g = peak / m;
  return Float32List.fromList([for (final v in x) v * g]);
}

// Freeverb's delay lengths at 44.1 kHz (Jezar, public domain), scaled to the voice's rate.
const _combs = [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617];
const _allpasses = [556, 441, 341, 225];

/// A fixed Freeverb-style hall; [amount] 0–1 sets the room size, the mix and the tail.
Float32List churchReverb(Float32List x, int rate, double amount) {
  final k = rate / 44100, feedback = 0.7 + 0.28 * amount, damp = 0.4;
  final wet = 0.45 * amount, tail = (rate * 2.5 * amount).round();
  final n = x.length + tail;
  final sum = Float64List(n);
  for (final len in _combs) {
    final buf = Float64List((len * k).round());
    var i = 0, store = 0.0;
    for (var t = 0; t < n; t++) {
      final input = t < x.length ? x[t] * 0.015 : 0.0, out = buf[i];
      store = out * (1 - damp) + store * damp;
      buf[i] = input + store * feedback;
      sum[t] += out;
      i = (i + 1) % buf.length;
    }
  }
  for (final len in _allpasses) {
    final buf = Float64List((len * k).round());
    var i = 0;
    for (var t = 0; t < n; t++) {
      final b = buf[i], v = sum[t];
      sum[t] = b - v;
      buf[i] = v + b * 0.5;
      i = (i + 1) % buf.length;
    }
  }
  final y = Float32List(n);
  var peak = 0.0;
  for (var t = 0; t < n; t++) {
    y[t] = (t < x.length ? x[t] : 0) + sum[t] * wet * 3;
    peak = math.max(peak, y[t].abs());
  }
  return peak > 0.99 ? peakTo(y, 0.99) : y;
}

/// 16-bit mono WAV bytes of [x] at [rate], for the player.
Uint8List wavBytes(Float32List x, int rate) {
  final data = ByteData(44 + x.length * 2);
  void text(int at, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  text(0, 'RIFF');
  data.setUint32(4, 36 + x.length * 2, Endian.little);
  text(8, 'WAVEfmt ');
  data.setUint32(16, 16, Endian.little);
  data.setUint16(20, 1, Endian.little);
  data.setUint16(22, 1, Endian.little);
  data.setUint32(24, rate, Endian.little);
  data.setUint32(28, rate * 2, Endian.little);
  data.setUint16(32, 2, Endian.little);
  data.setUint16(34, 16, Endian.little);
  text(36, 'data');
  data.setUint32(40, x.length * 2, Endian.little);
  for (var i = 0; i < x.length; i++) {
    final v = (x[i].clamp(-1.0, 1.0) * 32767).round();
    data.setInt16(44 + i * 2, v, Endian.little);
  }
  return data.buffer.asUint8List();
}
