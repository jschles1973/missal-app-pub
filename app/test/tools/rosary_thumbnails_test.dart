// Tool, not a test: draws each rosary's launch-screen pictures with the app's own parts: the whole rosary (opening
// view, cupped hand) into thumb_{light,dark}.png, and the opening row on its side into strip.png; then to WebP q90.
// Run: THUMBS=1 flutter test test/tools/rosary_thumbnails_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/rosary/intro_layout.dart';
import 'package:missal/features/rosary/rosary_parts.dart';
import 'package:missal/features/rosary/rosary_views.dart';
import 'package:missal/features/rosary/view_render.dart';

Future<void> _thumb(String id, bool light) async {
  final parts = await RosaryParts.load(id);
  final plan = introPlan(parts.sheet, parts.geometry);
  final l = await renderView(
    plan,
    parts,
    RosaryLook(light: light, paperLum: 227),
  );
  final h = parts.hands, holder = parts['hand:holder_H2'];
  final palm = h['palm'] as List,
      s = (h['hold_scale'] as num).toDouble(),
      cx = plan.crucifixCentre;
  final at = Offset(
    cx.x - (palm[0] as num) * s + (h['hold_dx'] as num),
    cx.y - (palm[1] as num) * s,
  );
  // the rosary and the hand: x 0..1240, y 0..2000 of the canvas, drawn at 0.8 (sharp under the magnifier, Jason 2026-12-17)
  const crop = Rect.fromLTWH(0, 0, 1240, 2000), k = 0.8;
  final rec = ui.PictureRecorder(), c = Canvas(rec);
  c.scale(k);
  final q = Paint()..filterQuality = FilterQuality.high;
  c.drawImage(l.back, Offset.zero, q);
  c.drawImageRect(
    holder,
    Offset.zero & Size(holder.width.toDouble(), holder.height.toDouble()),
    at & Size(holder.width * s, holder.height * s),
    q,
  );
  c.drawImage(l.front, Offset.zero, q);
  final img = await rec.endRecording().toImage(
    (crop.width * k).round(),
    (crop.height * k).round(),
  );
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File('assets/rosary/$id/thumb_${light ? 'light' : 'dark'}.png')
      .writeAsBytesSync(Uint8List.view(png!.buffer));
  l.dispose();
}

/// The opening on its side (Jason 2026-12-18): crucifix, five beads, medal on one chain, strand scale, 180 px tall.
Future<void> _strip(String id) async {
  final parts = await RosaryParts.load(id);
  final sh = parts.sheet;
  ui.Image img(String kind) => parts[sh.part(kind)];
  double k(String kind) => sh.fgPx(kind, sh.part(kind));
  // each piece lies on its side: its height runs along the chain
  double len(String kind) => img(kind).height * k(kind);
  // the three Aves centred between the two Our Fathers (Jason 2026-12-20)
  final gap = len('AB') * 0.25, side = (gap + len('PB') * 1.2) / 2;
  final run = <(String?, double)>[
    ('CX', 0),
    (null, gap),
    ('PB', 0),
    (null, side),
    ('AB', 0),
    (null, gap),
    ('AB', 0),
    (null, gap),
    ('AB', 0),
    (null, side),
    ('PB', 0),
    (null, gap),
    ('CP', 0),
  ];
  final total = run.fold<double>(
    0,
    (a, r) => a + (r.$1 == null ? r.$2 : len(r.$1!)),
  );
  final tall = [
    for (final kind in ['CX', 'CP', 'PB', 'AB']) img(kind).width * k(kind),
  ].reduce(math.max);
  const outH = 180.0;
  final s = outH / tall, w = (total * s).ceil();
  final rec = ui.PictureRecorder(), c = Canvas(rec);
  c.scale(s);
  final q = Paint()..filterQuality = FilterQuality.high;
  final mid = tall / 2, t = parts.tile, ts = sh.tileScaleFg;
  // the chain from the crucifix's top to the medal's foot, one tile after another along x
  c.save();
  c.translate(len('CX') * 0.9, mid);
  c.rotate(-math.pi / 2);
  final chainLen = total - len('CX') * 0.9 - len('CP') * 0.9;
  for (var y = 0.0; y < chainLen; y += t.height * ts) {
    c.drawImageRect(
      t,
      Offset.zero & Size(t.width.toDouble(), t.height.toDouble()),
      Rect.fromLTWH(-t.width * ts / 2, y, t.width * ts, t.height * ts),
      q,
    );
  }
  c.restore();
  var x = 0.0;
  for (final (kind, g) in run) {
    if (kind == null) {
      x += g;
      continue;
    }
    final i = img(kind), kk = k(kind);
    c.save();
    c.translate(x + len(kind) / 2, mid);
    c.rotate(math.pi / 2); // crucifix top and medal foot point along the chain
    c.drawImageRect(
      i,
      Offset.zero & Size(i.width.toDouble(), i.height.toDouble()),
      Rect.fromCenter(
        center: Offset.zero,
        width: i.width * kk,
        height: i.height * kk,
      ),
      q,
    );
    c.restore();
    x += len(kind);
  }
  final out = await rec.endRecording().toImage(w, outH.round());
  final png = await out.toByteData(format: ui.ImageByteFormat.png);
  File('assets/rosary/$id/strip.png')
      .writeAsBytesSync(Uint8List.view(png!.buffer));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'rosary launch strips',
    () async {
      for (final id in rosaryPresets.keys) {
        await _strip(id);
      }
    },
    timeout: const Timeout(Duration(minutes: 30)), // 45 rosaries (2026-12-19)
    skip: Platform.environment['STRIPS'] == null
        ? 'tool: set STRIPS=1 to redraw the strips'
        : false,
  );
  test(
    'rosary launch pictures',
    () async {
      for (final id in rosaryPresets.keys) {
        await _thumb(id, true);
        await _thumb(id, false);
      }
    },
    timeout: const Timeout(Duration(minutes: 30)),
    skip: Platform.environment['THUMBS'] == null
        ? 'tool: set THUMBS=1 to redraw the pictures'
        : false,
  );
}
