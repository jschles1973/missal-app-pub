// Rosary engine: which part and colour nudge each bead gets, from its place in the rosary. Same integer maths
// as pilot_B/tools/beadpattern.py, so every bead keeps its look in every view and in both languages. Task 1 (engine).
import 'dart:convert';

const _m32 = 0xFFFFFFFF;

/// Small integer hash, murmur3-style mixing (beadpattern.h32).
int h32(List<int> vals) {
  var h = 0x9E3779B9;
  for (final v0 in vals) {
    final v = v0 & _m32;
    h ^= v;
    h = (h * 0x85EBCA6B) & _m32;
    h ^= h >> 13;
    h = (h * 0xC2B2AE35) & _m32;
    h ^= h >> 16;
  }
  return h;
}

/// Stable number for a rosary's name (FNV-1a over UTF-8).
int nameId(String s) {
  var h = 0x811C9DC5;
  for (final c in utf8.encode(s)) {
    h = ((h ^ c) * 0x01000193) & _m32;
  }
  return h;
}

/// A bead's place: 'P' intro Ave n (1 by the crucifix), 'O' Our Father of decade d (0 first), 'A' decade d Ave n.
typedef BeadKey = ({String g, int d, int n});
BeadKey introAve(int n) => (g: 'P', d: 0, n: n);
BeadKey paterOf(int d) => (g: 'O', d: d, n: 0);
BeadKey ave(int d, int n) => (g: 'A', d: d, n: n);

List<BeadKey> _positions(int groups, int per) => [
  for (var n = 1; n <= 3; n++) introAve(n),
  for (var d = 1; d <= groups; d++)
    for (var n = 1; n <= per; n++) ave(d, n),
];

int _index(BeadKey k) => k.g == 'P'
    ? k.n - 1
    : (k.g == 'A' && k.d <= 9 && k.n <= 12 ? 3 + (k.d - 1) * 12 + k.n - 1 : 0);

/// Colour nudge (brightness, warmth in 0-255 units, saturation) and orientation of one bead.
typedef Variation = ({double bright, double warm, double sat});
typedef Orientation = ({bool flipX, bool flipY, double turnDeg});

class BeadPattern {
  BeadPattern(Map<String, dynamic> cfg)
    : _cfg = cfg,
      _seed = h32([
        nameId((cfg['name'] as String?) ?? ''),
        (cfg['pattern_seed'] as int?) ?? 0,
      ]);
  final Map<String, dynamic> _cfg;
  final int _seed;
  final _seq = <int, Map<BeadKey, int>>{};

  String get mainAve => (_cfg['parts'] as Map)['AB'] as String;
  String get mainPater => (_cfg['parts'] as Map)['PB'] as String;
  List<String> _list(String k) => [
    for (final v in (_cfg[k] as List?) ?? const []) v as String,
  ];

  /// The Ave part for [key] (mono, multi, by_decade or fixed).
  /// fixed (Jason 2026-12-19): the ten decade Aves and the three intro Aves are hand-picked, in prayer order
  /// (decade_sequence: Ave 1..10, the same in every decade; intro_sequence_aves: crucifix to medal). Any pattern may
  /// also hand-pick the intro Aves with intro_sequence_aves. Variation and orientation still apply.
  String avePart(BeadKey key, {int groups = 5, int per = 10}) {
    final pat = (_cfg['ave_pattern'] as String?) ?? 'mono';
    final intro = _list('intro_sequence_aves');
    if (key.g == 'P' && key.n >= 1 && key.n <= intro.length) {
      return intro[key.n - 1];
    }
    if (pat == 'fixed') {
      final dec = _list('decade_sequence');
      if (key.g == 'A' && dec.isNotEmpty) return dec[(key.n - 1) % dec.length];
      return mainAve;
    }
    final pal = _list('ave_palette').isEmpty ? [mainAve] : _list('ave_palette');
    if (pat == 'mono' || pal.length == 1) return pal.first;
    if (pat == 'by_decade') {
      return key.g == 'P' ? pal.first : pal[(key.d - 1) % pal.length];
    }
    final seq = _seq.putIfAbsent(groups * 100 + per, () {
      final out = <BeadKey, int>{};
      final n = pal.length;
      int? c;
      final pos = _positions(groups, per);
      for (var i = 0; i < pos.length; i++) {
        final h = h32([_seed, i]);
        c = c == null ? h % n : (c + 1 + h % (n - 1)) % n;
        out[pos[i]] = c;
      }
      return out;
    });
    return pal[seq[key] ?? 0];
  }

  static const _amp = {'none': 0.0, 'subtle': 1.0, 'strong': 2.0};

  Variation? variation(BeadKey key) {
    final a = _amp[_cfg['ave_variation'] ?? 'none'] ?? 0.0;
    if (a == 0) return null;
    final i = _index(key);
    double r(int j) => (h32([_seed, 1000 + i, j]) & 0xFFFF) / 32767.5 - 1.0;
    return (
      bright: 0.05 * a * r(0),
      warm: 4.0 * a * r(1),
      sat: 0.05 * a * r(2),
    );
  }

  Orientation? orientation(BeadKey key) {
    final o = (_cfg['ave_orient'] as String?) ?? 'none';
    if (o == 'none') return null;
    final r = h32([_seed, 2000 + _index(key)]);
    if (o == 'flip4') {
      return (flipX: r & 1 != 0, flipY: r & 2 != 0, turnDeg: 0.0);
    }
    if (o == 'clock12') {
      return (flipX: false, flipY: false, turnDeg: 30.0 * (r % 12));
    }
    return (flipX: false, flipY: false, turnDeg: (r % 3600) / 10.0);
  }

  static bool isKnot(String name) => name.contains('knot');

  /// Our Father part for decade [d] (0 = the first, by the crucifix).
  /// fixed (Jason 2026-12-19): pater_palette lists every Our Father in order, d = 0 (by the crucifix) .. 5.
  String paterPart(int d) {
    final pat = (_cfg['pater_pattern'] as String?) ?? 'mono';
    final pal = _list('pater_palette').isEmpty
        ? [mainPater]
        : _list('pater_palette');
    if (pat == 'fixed') return pal[d.clamp(0, pal.length - 1)];
    if (pat != 'series' && pat != 'multi') return mainPater;
    if (pal.length == 1) return pal.first;
    if (pat == 'series') return pal[(d - 1 < 0 ? 0 : d - 1) % pal.length];
    final n = pal.length;
    var c = h32([_seed, 3000]) % n;
    for (var i = 1; i <= d; i++) {
      c = (c + 1 + h32([_seed, 3000 + i]) % (n - 1)) % n;
    }
    return pal[c];
  }
}
