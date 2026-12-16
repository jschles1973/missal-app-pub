// Rosary engine: one rosary's parts and measurements, read from assets/rosary/<id>/sheet.json (written by
// render_poc/export_app.py from the approved Python renderer). Task 1 (engine).
import 'dart:math' as math;

import 'bead_pattern.dart';
import 'spline.dart';

const bgPpm = 31.0 / 8; // background px per mm (sheet 18's 8 mm Ave = 31 px)
const fgPpm = 9.0; // strand px per mm (build_fixed)
const bgK = 31 / 72; // chainpath.BG_K
const canvasW = 1444.0,
    canvasH = 2056.0; // compose_final canvas: 1024 + 420 by 1536 + 520
const lineX = 771.0; // the bead line x in every view

class RosarySheet {
  RosarySheet(this.id, Map<String, dynamic> j)
    : cfg = j['cfg'] as Map<String, dynamic>,
      measured = j['measured'] as Map<String, dynamic>,
      place = j['place'] as Map<String, dynamic>,
      _sizes = {
        for (final e in (j['sizes'] as Map<String, dynamic>).entries)
          e.key: ((e.value as List)[0] as num).toDouble(),
      },
      _heights = {
        for (final e in (j['sizes'] as Map<String, dynamic>).entries)
          e.key: ((e.value as List)[1] as num).toDouble(),
      },
      chain = j['chain'] as Map<String, dynamic>,
      fgEyes = j['fg_eyes'] as Map<String, dynamic>,
      nohole = {for (final v in j['nohole'] as List) v as String},
      name = (j['name'] as String?) ?? id {
    pattern = BeadPattern(cfg);
  }

  final String id, name;
  final Map<String, dynamic> cfg, measured, place, chain, fgEyes;
  final Map<String, double> _sizes, _heights;
  final Set<String> nohole;
  late final BeadPattern pattern;

  String part(String kind) => (cfg['parts'] as Map)[kind] as String;
  double mm(String kind) => ((cfg['mm'] as Map)[kind] as num).toDouble();
  bool byHeight(String kind) =>
      ((cfg['mm_by'] as Map?) ?? const {})[kind] == 'height';
  Set<String> get rotate => {
    for (final v in (cfg['rotate'] as List?) ?? const []) v as String,
  };
  int get chainW => (cfg['chain_w'] as int?) ?? 20;
  double w(String name) => _sizes[name]!;
  Iterable<String> get sizeNames => _sizes.keys;
  double h(String name) => _heights[name]!;

  double m(String k) => (measured[k] as num).toDouble();
  Pt mpt(Map<String, dynamic> src, String k) => pt(
    ((src[k] as List)[0] as num).toDouble(),
    ((src[k] as List)[1] as num).toDouble(),
  );
  double get fit => m('FIT');
  double get zoomK => m('K');
  double get pbTail => m('PB_TAIL');
  double get wcorr => m('WCORR');
  double get scale => (place['scale'] as num).toDouble();

  /// Hole-filled copy for background beads (round beads only, as stage_dx / decades).
  String loopImage(String name) =>
      nohole.contains(name) && !rotate.contains(name) ? '$name.nohole' : name;

  /// Background px per part px for a bead of [kind] drawn with part [name] (stage_dx.bead_px).
  double bgPx(String kind, String name) {
    final k = kind == 'PB' || kind.startsWith('Q') ? 'PB' : kind;
    return mm(k) * bgPpm / (byHeight(k) ? h(name) : w(name));
  }

  /// Strand px per part px (build_fixed.sized): crucifix and medal by height.
  double fgPx(String kind, String name) =>
      mm(kind) *
      fgPpm /
      (kind == 'CX' || kind == 'CP' || byHeight(kind) ? h(name) : w(name));

  /// Bead length along the cord, background px at FIT 1 (stage_dx.along).
  double along(String kind) {
    final n = part(kind);
    return (rotate.contains(n) ? h(n) : math.max(w(n), h(n))) * bgPx(kind, n);
  }

  // Chain tile (native px, cut and upright): its width is the cord body (cords) or the outer link width.
  double get tileW => ((chain['size'] as List)[0] as num).toDouble();
  double get tileH => ((chain['size'] as List)[1] as num).toDouble();
  double get _tileBody =>
      chain['iscord'] == true ? (chain['body'] as num).toDouble() : tileW;

  /// Canvas px per tile px for a chain drawn [widthPx] wide at strand scale (chain_tile / build_fixed).
  double tileScaleBg(double widthPx) => widthPx * bgK / _tileBody;
  double get tileScaleFg => chainW / _tileBody;
}
