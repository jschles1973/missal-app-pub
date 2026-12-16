// The rosary's sound settings (Jason 2026-12-16): read-aloud mode, voice speed, chant on/off and volume; saved. R23.
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The phone reads everything and moves on by itself, or reads the leader's part and waits for you.
enum ReadMode { all, lead }

class RosarySound extends ChangeNotifier {
  /// Reads the saved values and saves changes from now on.
  Future<void> load() async {
    final p = _prefs = await SharedPreferences.getInstance();
    mode = ReadMode.values.asNameMap()[p.getString('rosaryReadMode')] ?? mode;
    speed = p.getDouble('rosarySpeed') ?? speed;
    chant = p.getBool('rosaryChant') ?? chant;
    volume = p.getDouble('rosaryChantVolume') ?? volume;
    notifyListeners();
  }

  SharedPreferences? _prefs;
  ReadMode mode = ReadMode.all;
  double speed = 0.8; // slower than normal, for a reverent pace
  bool chant = false;
  double volume = 0.35;

  void update(void Function(RosarySound s) change) {
    change(this);
    notifyListeners();
    final p = _prefs;
    if (p == null) return;
    p.setString('rosaryReadMode', mode.name);
    p.setDouble('rosarySpeed', speed);
    p.setBool('rosaryChant', chant);
    p.setDouble('rosaryChantVolume', volume);
  }
}
