// Pure-Dart rosary customization overrides and option catalog (R23.20, Jason 2026-12-21): overrides parts, Ave mode,
// variability, Pater mode/sequence, and chain on any sheet.json while respecting locked liturgical patterns.
import 'bead_pattern.dart';

/// User customization overrides for one rosary; null fields keep the rosary's default from sheet.json.
class RosaryCustom {
  const RosaryCustom({
    this.crucifix,
    this.centerpiece,
    this.aveMode,
    this.ave,
    this.aveFinish,
    this.variation,
    this.paterMode,
    this.pater,
    this.chain,
    this.seed,
  });

  final String? crucifix;
  final String? centerpiece;
  final String? aveMode; // 'mono' | 'multi' | 'by_decade'
  final String? ave;
  final String? aveFinish; // 'pearl' | 'gem' (World Mission #26)
  final String? variation; // 'none' | 'subtle' | 'strong'
  final String? paterMode; // 'mono' | 'series'
  final String? pater;
  final String? chain;
  final int? seed;

  bool get isEmpty =>
      crucifix == null &&
      centerpiece == null &&
      aveMode == null &&
      ave == null &&
      aveFinish == null &&
      variation == null &&
      paterMode == null &&
      pater == null &&
      chain == null &&
      seed == null;

  RosaryCustom copyWith({
    String? crucifix,
    String? centerpiece,
    String? aveMode,
    String? ave,
    String? aveFinish,
    String? variation,
    String? paterMode,
    String? pater,
    String? chain,
    int? seed,
  }) => RosaryCustom(
    crucifix: crucifix ?? this.crucifix,
    centerpiece: centerpiece ?? this.centerpiece,
    aveMode: aveMode ?? this.aveMode,
    ave: ave ?? this.ave,
    aveFinish: aveFinish ?? this.aveFinish,
    variation: variation ?? this.variation,
    paterMode: paterMode ?? this.paterMode,
    pater: pater ?? this.pater,
    chain: chain ?? this.chain,
    seed: seed ?? this.seed,
  );

  Map<String, dynamic> toJson() => {
    if (crucifix != null) 'crucifix': crucifix,
    if (centerpiece != null) 'centerpiece': centerpiece,
    if (aveMode != null) 'aveMode': aveMode,
    if (ave != null) 'ave': ave,
    if (aveFinish != null) 'aveFinish': aveFinish,
    if (variation != null) 'variation': variation,
    if (paterMode != null) 'paterMode': paterMode,
    if (pater != null) 'pater': pater,
    if (chain != null) 'chain': chain,
    if (seed != null) 'seed': seed,
  };

  factory RosaryCustom.fromJson(Map<String, dynamic> j) => RosaryCustom(
    crucifix: j['crucifix'] as String?,
    centerpiece: j['centerpiece'] as String?,
    aveMode: j['aveMode'] as String?,
    ave: j['ave'] as String?,
    aveFinish: j['aveFinish'] as String?,
    variation: j['variation'] as String?,
    paterMode: j['paterMode'] as String?,
    pater: j['pater'] as String?,
    chain: j['chain'] as String?,
    seed: (j['seed'] as num?)?.toInt(),
  );

  /// Applies these overrides to a decoded sheet.json map without mutating [raw], respecting locked patterns.
  Map<String, dynamic> applyToSheetJson(Map<String, dynamic> raw) {
    if (isEmpty) return raw;
    final out = _deepCopy(raw) as Map<String, dynamic>;
    final cfg = out['cfg'] as Map<String, dynamic>;
    final parts = cfg['parts'] as Map<String, dynamic>;
    final sizes = (out['sizes'] as Map<String, dynamic>?) ?? const {};
    final opts = RosaryOptions.fromSheet(raw);
    bool has(String? n) => n != null && sizes.containsKey(n);

    if (has(crucifix)) {
      parts['CX'] = crucifix;
      _applyEye(out, crucifix!, const ['CX', 'CX_centroid']);
    }
    if (has(centerpiece)) {
      parts['CP'] = centerpiece;
      _applyEye(out, centerpiece!, const ['CP']);
    }
    final gemPal = [
      for (final v in (cfg['ave_palette_gem'] as List?) ?? const [])
        if (has(v as String)) v,
    ];
    if (aveFinish == 'gem' && gemPal.isNotEmpty) {
      cfg['ave_palette'] = [...gemPal];
      parts['AB'] = gemPal.first;
      final intro = [
        for (final v in (cfg['intro_sequence_aves'] as List?) ?? const [])
          (v as String).replaceFirst('ave_pearl_', 'ave_gem_'),
      ];
      if (intro.isNotEmpty) cfg['intro_sequence_aves'] = intro;
    }
    if (!opts.aveLocked) {
      final mode = aveMode ?? opts.defaultAveMode;
      cfg['ave_pattern'] = mode;
      if (mode == 'mono') {
        final pick = has(ave) ? ave! : parts['AB'] as String;
        parts['AB'] = pick;
        cfg['ave_palette'] = [pick];
      } else if (opts.aves.length > 1) {
        cfg['ave_palette'] = [...opts.aves];
      }
    }
    if (variation != null) cfg['ave_variation'] = variation;
    if (seed != null) cfg['pattern_seed'] = seed;
    if (!opts.paterLocked) {
      final mode = paterMode ?? opts.defaultPaterMode;
      cfg['pater_pattern'] = mode;
      if (mode == 'series' && opts.paters.length > 1) {
        cfg['pater_palette'] = [...opts.paters];
      } else if (has(pater)) {
        parts['PB'] = pater;
        cfg['pater_palette'] = [pater];
      }
    }
    if (has(chain)) {
      final defChain = (raw['cfg']['parts'] as Map)['CC'] as String;
      parts['CC'] = chain;
      final chains = out['chains'] as Map<String, dynamic>?;
      if (chains != null && chains[chain] is Map<String, dynamic>) {
        out['chain'] = _deepCopy(chains[chain]);
      }
      out['chain_tile_name'] = chain == defChain
          ? 'chain_tile'
          : 'chain_tile_$chain';
    }
    return out;
  }

  static void _applyEye(
    Map<String, dynamic> sheet,
    String part,
    List<String> keys,
  ) {
    final map = sheet['part_eyes'] as Map<String, dynamic>?;
    final entry = map?[part] as Map<String, dynamic>?;
    if (entry == null) return;
    final fg = sheet['fg_eyes'] as Map<String, dynamic>;
    for (final k in keys) {
      if (entry.containsKey(k)) fg[k] = _deepCopy(entry[k]);
    }
  }
}

/// Available customizable variants and lock rules derived from any rosary's sheet.json.
class RosaryOptions {
  const RosaryOptions({
    required this.name,
    required this.crucifixes,
    required this.centerpieces,
    required this.paters,
    required this.aves,
    required this.chains,
    required this.aveLocked,
    required this.paterLocked,
    required this.hasGemPalette,
    required this.defaultAveMode,
    required this.defaultPaterMode,
    required this.defaultVariation,
    this.aveLockNote,
    this.paterLockNote,
  });

  final String name;
  final List<String> crucifixes, centerpieces, paters, aves, chains;
  final bool aveLocked, paterLocked, hasGemPalette;
  final String defaultAveMode, defaultPaterMode, defaultVariation;
  final String? aveLockNote, paterLockNote;

  factory RosaryOptions.fromSheet(Map<String, dynamic> raw) {
    final cfg = raw['cfg'] as Map<String, dynamic>;
    final parts = cfg['parts'] as Map<String, dynamic>;
    final opt = raw['options'] as Map<String, dynamic>?;
    List<String> list(String key, String fallbackKey, [String? palKey]) {
      final fromOpt = [
        for (final v in (opt?[key] as List?) ?? const []) v as String,
      ];
      if (fromOpt.isNotEmpty) return fromOpt;
      final out = <String>[parts[fallbackKey] as String];
      if (palKey != null) {
        for (final v in (cfg[palKey] as List?) ?? const []) {
          final s = v as String;
          if (!BeadPattern.isKnot(s) && !out.contains(s)) out.add(s);
        }
      }
      return out;
    }

    final avePat = (cfg['ave_pattern'] as String?) ?? 'mono';
    final introSeq = (cfg['intro_sequence_aves'] as List?) ?? const [];
    final paterPat = (cfg['pater_pattern'] as String?) ?? 'mono';
    final aveLocked = avePat == 'fixed' || introSeq.isNotEmpty;
    final paterLocked = paterPat == 'fixed';
    final hasGem = ((cfg['ave_palette_gem'] as List?) ?? const []).isNotEmpty;
    return RosaryOptions(
      name: (raw['name'] as String?) ?? '',
      crucifixes: list('crucifixes', 'CX'),
      centerpieces: list('centerpieces', 'CP'),
      paters: list('paters', 'PB', 'pater_palette'),
      aves: list('aves', 'AB', 'ave_palette'),
      chains: list('chains', 'CC'),
      aveLocked: aveLocked,
      paterLocked: paterLocked,
      hasGemPalette: hasGem,
      defaultAveMode: avePat == 'multi' || avePat == 'by_decade'
          ? avePat
          : 'mono',
      defaultPaterMode: paterPat == 'series' ? 'series' : 'mono',
      defaultVariation: (cfg['ave_variation'] as String?) ?? 'none',
      aveLockNote: aveLocked
          ? 'Fixed color pattern for this rosary (variability still adjustable).'
          : null,
      paterLockNote: paterLocked
          ? 'Fixed Our Father bead sequence for this rosary.'
          : null,
    );
  }
}

/// Converts a raw part stem (e.g. 'ave_option_atlantic_sea_glass') into a short readable label.
String partDisplayName(String id) {
  const exact = {
    'crucifix_default': 'Default',
    'crucifix_alt': 'Alternate',
    'centerpiece_default': 'Default',
    'centerpiece_alt': 'Alternate',
    'chain': 'Default Chain',
    'cord': 'Cord',
  };
  if (exact.containsKey(id)) return exact[id]!;
  var s = id;
  for (final pre in const [
    'ave_option_',
    'paternoster_option_',
    'pater_option_',
    'crucifix_default_',
    'crucifix_alt_',
    'cross_default_',
    'cross_',
    'centerpiece_default_',
    'centerpiece_alt_',
    'paternoster_',
    'pater_',
    'ave_',
    'crucifix_',
    'centerpiece_',
  ]) {
    if (s.startsWith(pre)) {
      s = s.substring(pre.length);
      break;
    }
  }
  s = s.replaceAll('_default', '').replaceAll('_alt', '');
  final words = s.split('_').where((w) => w.isNotEmpty).toList();
  if (words.isEmpty) return id;
  return words.map((w) => '${w[0].toUpperCase()}${w.substring(1)}').join(' ');
}

Object? _deepCopy(Object? v) {
  if (v is Map) {
    return {for (final e in v.entries) '${e.key}': _deepCopy(e.value)};
  }
  if (v is List) return [for (final x in v) _deepCopy(x)];
  return v;
}
