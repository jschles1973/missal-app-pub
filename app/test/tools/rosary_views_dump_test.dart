// Tool, not a test: draws a rosary's opening view and decade 2 with the app's own engine into /tmp-like files, to check
// a layout change (Jason 2026-12-19: the double chain) against the Python screens. Run:
// DUMP=27a flutter test test/tools/rosary_views_dump_test.dart  (writes build/dump_<id>_{intro,d2}.png)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:missal/domain/rosary/decade_layout.dart';
import 'package:missal/domain/rosary/intro_layout.dart';
import 'package:missal/features/rosary/rosary_parts.dart';
import 'package:missal/features/rosary/view_render.dart';

Future<void> _save(ViewLayers l, String path) async {
  final rec = ui.PictureRecorder(), c = Canvas(rec);
  c.drawColor(const Color(0xFF1E1A17), BlendMode.src);
  c.drawImage(l.back, Offset.zero, Paint());
  c.drawImage(l.front, Offset.zero, Paint());
  final img = await rec.endRecording().toImage(l.back.width, l.back.height);
  final png = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(png!.buffer.asUint8List());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final id = Platform.environment['DUMP'];
  test('dump views', () async {
    final parts = await RosaryParts.load(id!);
    const look = RosaryLook(light: false, paperLum: 227);
    await _save(
      await renderView(introPlan(parts.sheet, parts.geometry), parts, look),
      'build/dump_${id}_intro.png',
    );
    await _save(
      await renderView(decadePlan(parts.sheet, parts.geometry, 2), parts, look),
      'build/dump_${id}_d2.png',
    );
  }, skip: id == null ? 'tool: set DUMP=<rosary id>' : false);
}
