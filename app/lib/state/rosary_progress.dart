// Where an unfinished rosary stopped, saved at every step so Continue Previous Rosary can return to it
// after the app is left, closed or the phone dies. R23.16.
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/rosary/rosary_steps.dart';

/// An unfinished rosary: its mysteries, its step and the optional prayers it was begun with.
typedef RosaryProgress = ({
  MysteryGroup group,
  int at,
  List<String> opening,
  List<String> closing,
});

/// Saved to the phone at each step (Jason 2026-12-20); cleared when a rosary is finished.
class RosaryProgressStore {
  static const _key = 'rosaryProgress';

  static Future<RosaryProgress?> load() async {
    final l = (await _prefs())?.getStringList(_key);
    if (l == null || l.length < 2) return null;
    final g = MysteryGroup.values.asNameMap()[l[0]], at = int.tryParse(l[1]);
    if (g == null || at == null || at <= 0) return null;
    List<String> part(int i) =>
        l.length > i && l[i].isNotEmpty ? l[i].split(',') : const [];
    return (group: g, at: at, opening: part(2), closing: part(3));
  }

  static Future<void> save(RosaryProgress p) async =>
      (await _prefs())?.setStringList(_key, [
        p.group.name,
        '${p.at}',
        p.opening.join(','),
        p.closing.join(','),
      ]);

  static Future<void> clear() async => (await _prefs())?.remove(_key);

  /// No saved place where the phone's store is missing (as in widget tests without it), never a crash.
  static Future<SharedPreferences?> _prefs() => SharedPreferences.getInstance()
      .then<SharedPreferences?>((p) => p, onError: (Object _) => null);
}
