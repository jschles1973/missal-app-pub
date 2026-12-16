// The rosary's mystery names, fruits, verses and pictures (assets/rosary/mysteries/). Verses are Douay-Rheims
// (public domain) until NABRE is licensed (covenant rule 9). R23.
import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/rosary/rosary_steps.dart';

class Mystery {
  const Mystery(this.name, this.fruit, this.ref, this.verse, this.picture);
  final String name, fruit, ref, verse, picture;
}

class RosaryMysteries {
  RosaryMysteries._(this._j);
  final Map<String, dynamic> _j;

  static Future<RosaryMysteries> load([AssetBundle? b]) async =>
      RosaryMysteries._(
        jsonDecode(
          await (b ?? rootBundle).loadString(
            'assets/rosary/mysteries/mysteries.json',
          ),
        ) as Map<String, dynamic>,
      );

  Map<String, dynamic> _g(MysteryGroup g) =>
      (_j['groups'] as Map<String, dynamic>)[g.name] as Map<String, dynamic>;
  String title(MysteryGroup g) => _g(g)['title'] as String;
  String get openingRef => (_j['opening'] as Map)['ref'] as String;
  String get openingVerse => ((_j['opening'] as Map)['verse'] as String?) ?? '';

  Mystery mystery(MysteryGroup g, int n) {
    final m = (_g(g)['mysteries'] as List)[n - 1] as Map<String, dynamic>;
    return Mystery(
      m['name'] as String,
      m['fruit'] as String,
      m['ref'] as String,
      (m['verse'] as String?) ?? '',
      'assets/rosary/mysteries/${g.name}/$n.webp',
    );
  }
}
