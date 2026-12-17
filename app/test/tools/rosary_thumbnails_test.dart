// Tool, not a test: draws each rosary's launch-screen picture (opening view, cupped hand) with the app's own engine
// into assets/rosary/<id>/thumb_{light,dark}.png; Rosary/pilot_B/tools/thumbs_webp.py then crops them to WebP.
// Run: THUMBS=1 flutter test test/tools/rosary_thumbnails_test.dart
import 'dart:io';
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'rosary launch pictures',
    () async {
      for (final id in rosaryPresets.keys) {
        await _thumb(id, true);
        await _thumb(id, false);
      }
    },
    skip: Platform.environment['THUMBS'] == null
        ? 'tool: set THUMBS=1 to redraw the pictures'
        : false,
  );
}
