// Rosary engine: loads one rosary's sheet.json and part images from assets/rosary/<id>/, plus the shared layout and
// the hand images. Images are decoded once and kept while the rosary is shown. Task 1 (engine).
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../../domain/rosary/geometry.dart';
import '../../domain/rosary/plan.dart';
import '../../domain/rosary/rosary_custom.dart';
import '../../domain/rosary/sheet.dart';

class RosaryParts {
  RosaryParts._(this.sheet, this.geometry, this.images, this.hands);
  final RosarySheet sheet;
  final RosaryGeometry geometry;
  final Map<String, ui.Image> images;
  final Map<String, dynamic> hands;

  ui.Image get tile => images['chain_tile']!;
  ui.Image operator [](String name) => images[name]!;

  static Future<ui.Image> _decode(AssetBundle b, String path) async {
    final data = await b.load(path);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    return (await codec.getNextFrame()).image;
  }

  static Future<RosaryParts> load(
    String id, {
    RosaryCustom? custom,
    AssetBundle? bundle,
  }) async {
    final b = bundle ?? rootBundle;
    final raw = jsonDecode(
      await b.loadString('assets/rosary/$id/sheet.json'),
    ) as Map<String, dynamic>;
    final applied = custom == null || custom.isEmpty
        ? raw
        : custom.applyToSheetJson(raw);
    final sheet = RosarySheet(id, applied);
    final geo = RosaryGeometry(
      jsonDecode(await b.loadString('assets/rosary/geometry.json'))
          as Map<String, dynamic>,
    );
    final hands = jsonDecode(
      await b.loadString('assets/rosary/hands/hands.json'),
    ) as Map<String, dynamic>;
    final cfg = sheet.cfg;
    final names = <String>{
      for (final v in (cfg['parts'] as Map).values) v as String,
      for (final k in const [
        'ave_palette',
        'pater_palette',
        'decade_sequence',
        'intro_sequence_aves',
      ])
        for (final v in (cfg[k] as List?) ?? const []) v as String,
      if (cfg['construction'] == 'double_chain') ...const [
        'connector_ex',
        'connector_triangle',
      ],
    };
    for (final n in names.toList()) {
      if (sheet.nohole.contains(n)) names.add('$n.nohole');
    }
    final images = <String, ui.Image>{};
    for (final n in names) {
      if (!sheet.sizeNames.contains(n)) continue;
      images[n] = await _decode(
        b,
        'assets/rosary/$id/$n.webp',
      ); // WebP q90 (Jason 2026-12-19)
    }
    final tileName = (applied['chain_tile_name'] as String?) ?? 'chain_tile';
    images['chain_tile'] = await _decode(b, 'assets/rosary/$id/$tileName.webp');
    for (final h in ['holder_H2', 'pointer_P2_fingers', 'pointer_P2_thumb']) {
      images['hand:$h'] = await _decode(b, 'assets/rosary/hands/$h.png');
    }
    return RosaryParts._(sheet, geo, images, hands);
  }

  void dispose() {
    for (final i in images.values) {
      i.dispose();
    }
  }
}

/// The two pictures of one view: the blurred loop (behind the hand) and the sharp strand (in front of the fingers).
class ViewLayers {
  ViewLayers(this.plan, this.back, this.front, {this.near, this.nearAt});
  final ViewPlan plan;
  final ui.Image back, front;
  final ui.Image? near; // the loop near the strand, over the fingers; drawn at [nearAt] (canvas px)
  final Offset? nearAt;
  void dispose() {
    back.dispose();
    front.dispose();
    near?.dispose();
  }
}
