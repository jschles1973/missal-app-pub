import 'dart:io';

import 'package:flutter/services.dart';

import '../data/content_pack.dart';

/// The packs the app opens: core (calendar, readings, 1962 Propers) and the modern Ordinary.
class Packs {
  const Packs(this.core, this.ordinary);
  final ContentPack core;
  final ContentPack ordinary;
}

/// Copies the bundled packs to the cache once per build (SQLite needs a real file), opens them.
Future<Packs> openBundledPacks() async {
  final dir = Directory('${Directory.systemTemp.path}/packs');
  await dir.create(recursive: true);
  Future<ContentPack> open(String name) async {
    final file = File('${dir.path}/$name.sqlite');
    final manifest = await rootBundle.loadString('assets/packs/$name.json');
    final stamp = File('${dir.path}/$name.json');
    final fresh =
        await file.exists() &&
        await stamp.exists() &&
        await stamp.readAsString() == manifest;
    if (!fresh) {
      final data = await rootBundle.load('assets/packs/$name.sqlite');
      await file.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
      await stamp.writeAsString(manifest, flush: true);
    }
    return ContentPack.open(file.path);
  }

  return Packs(await open('core'), await open('of-ordinary-en'));
}
