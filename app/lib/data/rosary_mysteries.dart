// The rosary's mystery names, fruits, verse references and pictures (assets/rosary/mysteries/). Verse texts (NABRE)
// are licensed and wait for the licensed pack (covenant rule 9); the title box shows the reference until then. R23.
import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/rosary/rosary_steps.dart';

class Mystery {
  const Mystery(this.name, this.fruit, this.ref, this.picture);
  final String name, fruit, ref, picture;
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

  Mystery mystery(MysteryGroup g, int n) {
    final m = (_g(g)['mysteries'] as List)[n - 1] as Map<String, dynamic>;
    return Mystery(
      m['name'] as String,
      m['fruit'] as String,
      m['ref'] as String,
      'assets/rosary/mysteries/${g.name}/$n.webp',
    );
  }
}
