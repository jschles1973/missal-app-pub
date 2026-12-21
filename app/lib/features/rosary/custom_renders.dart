// Live on-device strip and full-rosary thumbnail renderer for customized rosaries (R23.21, Jason 2026-12-21):
// mirrors rosary_thumbnails_test.dart using the user's RosaryCustom overrides so launcher and picker update at once.
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../../domain/rosary/bead_pattern.dart';
import '../../domain/rosary/intro_layout.dart';
import '../../domain/rosary/rosary_custom.dart';
import 'rosary_parts.dart';
import 'view_render.dart';

/// In-memory cache of rendered custom strips and thumbnails, keyed by preset + look + customization JSON.
class CustomRosaryRenders {
  static final _strips = <String, ui.Image>{};
  static final _thumbs = <String, ui.Image>{};

  static String _key(String preset, RosaryCustom c, [String suffix = '']) =>
      '$preset|$suffix|${jsonEncode(c.toJson())}';

  static ui.Image? cachedStrip(String preset, RosaryCustom c) =>
      _strips[_key(preset, c)];

  static ui.Image? cachedThumb(String preset, bool dark, RosaryCustom c) =>
      _thumbs[_key(preset, c, dark ? 'd' : 'l')];

  /// Renders the horizontal launch strip (crucifix, Pater 0, 3 intro Aves, Pater 1, centerpiece on chosen chain).
  static Future<ui.Image> strip(String preset, RosaryCustom custom) async {
    final key = _key(preset, custom);
    if (_strips[key] case final hit?) return hit;
    final parts = await RosaryParts.load(preset, custom: custom);
    try {
      final sh = parts.sheet, pat = sh.pattern;
      final cxName = sh.part('CX'), cpName = sh.part('CP');
      final p0 = pat.paterPart(0), p1 = pat.paterPart(1);
      final a1 = pat.avePart(introAve(1)),
          a2 = pat.avePart(introAve(2)),
          a3 = pat.avePart(introAve(3));
      double k(String kind, String name) => sh.fgPx(kind, name);
      double len(String kind, String name) =>
          parts[name].height * k(kind, name);
      final gap = len('AB', a1) * 0.25;
      final side = (gap + len('PB', p0) * 1.2) / 2;
      final items = <(String, String, Variation?)>[
        ('CX', cxName, null),
        ('PB', p0, null),
        ('AB', a1, pat.variation(introAve(1))),
        ('AB', a2, pat.variation(introAve(2))),
        ('AB', a3, pat.variation(introAve(3))),
        ('PB', p1, null),
        ('CP', cpName, null),
      ];
      final gaps = [gap, side, gap, gap, side, gap];
      final total =
          items.fold<double>(0, (s, e) => s + len(e.$1, e.$2)) +
          gaps.fold<double>(0, (s, g) => s + g);
      final tall = [for (final e in items) parts[e.$2].width * k(e.$1, e.$2)]
          .reduce(math.max);
      const outH = 180.0;
      final s = outH / tall, w = (total * s).ceil().clamp(1, 4096);
      final rec = ui.PictureRecorder(), c = Canvas(rec);
      c.scale(s);
      final q = Paint()..filterQuality = FilterQuality.high;
      final mid = tall / 2, tile = parts.tile, ts = sh.tileScaleFg;
      final cxLen = len('CX', cxName), cpLen = len('CP', cpName);
      c.save();
      c.translate(cxLen * 0.9, mid);
      c.rotate(-math.pi / 2);
      final chainLen = math.max(0.0, total - cxLen * 0.9 - cpLen * 0.9);
      for (var y = 0.0; y < chainLen; y += tile.height * ts) {
        c.drawImageRect(
          tile,
          Offset.zero & Size(tile.width.toDouble(), tile.height.toDouble()),
          Rect.fromLTWH(
            -tile.width * ts / 2,
            y,
            tile.width * ts,
            tile.height * ts,
          ),
          q,
        );
      }
      c.restore();
      var x = 0.0;
      for (var i = 0; i < items.length; i++) {
        final (kind, name, vary) = items[i];
        final img = parts[name], kk = k(kind, name), l = img.height * kk;
        c.save();
        c.translate(x + l / 2, mid);
        c.rotate(math.pi / 2);
        final p = Paint()..filterQuality = FilterQuality.high;
        if (vary != null) {
          p.colorFilter = ColorFilter.matrix(
            varyMatrix(vary.bright, vary.warm, vary.sat),
          );
        }
        c.drawImageRect(
          img,
          Offset.zero & Size(img.width.toDouble(), img.height.toDouble()),
          Rect.fromCenter(
            center: Offset.zero,
            width: img.width * kk,
            height: img.height * kk,
          ),
          p,
        );
        c.restore();
        x += l + (i < gaps.length ? gaps[i] : 0);
      }
      final pic = rec.endRecording();
      final out = await pic.toImage(w, outH.round());
      pic.dispose();
      _evictOld(_strips, 12);
      return _strips[key] = out;
    } finally {
      parts.dispose();
    }
  }

  /// Renders the full-rosary thumbnail (opening view + cupped hand, identical framing to thumb_{dark,light}.webp).
  static Future<ui.Image> thumb(
    String preset,
    bool dark,
    RosaryCustom custom,
  ) async {
    final key = _key(preset, custom, dark ? 'd' : 'l');
    if (_thumbs[key] case final hit?) return hit;
    final parts = await RosaryParts.load(preset, custom: custom);
    try {
      final plan = introPlan(parts.sheet, parts.geometry);
      final l = await renderView(
        plan,
        parts,
        RosaryLook(light: !dark, paperLum: 227),
        res: 0.6,
      );
      try {
        final h = parts.hands, holder = parts['hand:holder_H2'];
        final palm = h['palm'] as List,
            hs = (h['hold_scale'] as num).toDouble(),
            cx = plan.crucifixCentre;
        final at = Offset(
          cx.x - (palm[0] as num) * hs + (h['hold_dx'] as num),
          cx.y - (palm[1] as num) * hs,
        );
        const cropW = 1240.0, cropH = 2000.0, k = 0.6;
        final rec = ui.PictureRecorder(), c = Canvas(rec);
        c.scale(k);
        final q = Paint()..filterQuality = FilterQuality.high;
        c.drawImageRect(
          l.back,
          Offset.zero & Size(l.back.width.toDouble(), l.back.height.toDouble()),
          const Rect.fromLTWH(0, 0, 1444, 2056),
          q,
        );
        c.drawImageRect(
          holder,
          Offset.zero & Size(holder.width.toDouble(), holder.height.toDouble()),
          at & Size(holder.width * hs, holder.height * hs),
          q,
        );
        c.drawImageRect(
          l.front,
          Offset.zero &
              Size(l.front.width.toDouble(), l.front.height.toDouble()),
          const Rect.fromLTWH(0, 0, 1444, 2056),
          q,
        );
        final pic = rec.endRecording();
        final out = await pic.toImage((cropW * k).round(), (cropH * k).round());
        pic.dispose();
        _evictOld(_thumbs, 8);
        return _thumbs[key] = out;
      } finally {
        l.dispose();
      }
    } finally {
      parts.dispose();
    }
  }

  static void _evictOld(Map<String, ui.Image> cache, int max) {
    while (cache.length >= max) {
      final first = cache.keys.first;
      cache.remove(first);
    }
  }
}
