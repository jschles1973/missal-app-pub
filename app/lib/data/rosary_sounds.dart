// The rosary's ambient sounds (assets/rosary/sound/sounds.json): music tracks to choose from and the rain, water and
// wind-chime loops. Pixabay Content License; made by Rosary/pilot_B/tools/sound_assets.py. R23.
import 'dart:convert';

import 'package:flutter/services.dart';

class RosarySounds {
  RosarySounds._(this._j);
  final Map<String, dynamic> _j;
  static RosarySounds? _cache;

  static Future<RosarySounds> load([AssetBundle? b]) async =>
      _cache ??= RosarySounds._(
        jsonDecode(
          await (b ?? rootBundle).loadString('assets/rosary/sound/sounds.json'),
        ) as Map<String, dynamic>,
      );

  /// (id, title) of every music track.
  List<(String, String)> get music => [
    for (final m in _j['music'] as List)
      ((m as Map)['id'] as String, m['title'] as String),
  ];

  String title(String layer) => layer == 'music'
      ? 'Music'
      : ((_j['layers'] as Map)[layer] as Map)['title'] as String;

  /// The asset to loop for [layer] ('music' plays [track]).
  String file(String layer, String track) {
    if (layer != 'music') {
      return ((_j['layers'] as Map)[layer] as Map)['file'] as String;
    }
    final m = (_j['music'] as List).cast<Map>();
    return (m.firstWhere(
          (x) => x['id'] == track,
          orElse: () => m.first,
        ))['file']
        as String;
  }
}
