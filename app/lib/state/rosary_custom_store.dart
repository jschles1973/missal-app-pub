// Per-rosary customization persistence (R23.20, Jason 2026-12-21): stores each rosary's custom parts and bead pattern
// settings in SharedPreferences and notifies active views to redraw when saved or reset.
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/rosary/rosary_custom.dart';

class RosaryCustomStore extends ChangeNotifier {
  RosaryCustomStore();
  static final instance = RosaryCustomStore();
  static const _prefKey = 'rosaryCustomizations';

  final _byId = <String, RosaryCustom>{};
  SharedPreferences? _prefs;
  String? _lastChangedId;

  String? get lastChangedId => _lastChangedId;

  RosaryCustom forRosary(String id) => _byId[id] ?? const RosaryCustom();

  Future<void> load() async {
    final p = _prefs = await SharedPreferences.getInstance();
    final raw = p.getString(_prefKey);
    _byId.clear();
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        for (final e in decoded.entries) {
          if (e.value is Map<String, dynamic>) {
            final c = RosaryCustom.fromJson(e.value as Map<String, dynamic>);
            if (!c.isEmpty) _byId[e.key] = c;
          }
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> save(String id, RosaryCustom custom) async {
    if (custom.isEmpty) {
      _byId.remove(id);
    } else {
      _byId[id] = custom;
    }
    _lastChangedId = id;
    notifyListeners();
    final p = _prefs ??= await SharedPreferences.getInstance();
    final map = {for (final e in _byId.entries) e.key: e.value.toJson()};
    await p.setString(_prefKey, jsonEncode(map));
  }

  Future<void> reset(String id) => save(id, const RosaryCustom());
}
