// The rosary screen's engine: the six presets of this build (throwaway picker), loading a preset's parts and rendering
// its views on demand, kept in a small cache (current, next, opening). Task 1 (engine) / R23.
import 'package:flutter/foundation.dart';

import '../../domain/rosary/decade_layout.dart';
import '../../domain/rosary/intro_layout.dart';
import '../../domain/rosary/plan.dart';
import 'rosary_parts.dart';
import 'view_render.dart';

/// Presets shipped for this build (Jason 2026-12-16: 09b, 13b and 25b required for the multicolour looks).
const rosaryPresets = {
  '18': 'Classic Everyday',
  '02': 'Franciscan Tau',
  '13a': 'Jeweled Sapphire',
  '09b': 'Sacred Heart',
  '13b': 'Guadalupe (multicolour)',
  '25b': 'Blue and Fuchsia Glass',
};

class RosaryViews extends ChangeNotifier {
  RosaryViews(this.preset, this.look);
  String preset;
  RosaryLook look;
  RosaryParts? _parts;
  final _views = <int, ViewLayers>{};
  final _pending = <int, Future<ViewLayers>>{};
  int _gen = 0;

  ViewLayers? operator [](int v) => _views[v];

  /// Switch preset or theme: drop every picture and start again.
  Future<void> reset({String? preset, RosaryLook? look}) async {
    _gen++;
    this.preset = preset ?? this.preset;
    this.look = look ?? this.look;
    _views.values.forEach(_retire);
    _views.clear();
    _pending.clear();
    if (preset != null) _parts = null; // a render in flight may still use the old images: let them go with it
    notifyListeners();
  }

  /// Render view [v] if it isn't ready; keep at most [keep] (plus the opening) in memory.
  Future<ViewLayers> ensure(int v, {Set<int> keep = const {}}) {
    final ready = _views[v];
    if (ready != null) return SynchronousFuture(ready);
    return _pending[v] ??= _render(v, _gen, keep);
  }

  Future<ViewLayers> _render(int v, int gen, Set<int> keep) async {
    _parts ??= await RosaryParts.load(preset);
    final p = _parts!;
    final plan = v == 0
        ? introPlan(p.sheet, p.geometry)
        : decadePlan(p.sheet, p.geometry, v);
    final l = await renderView(plan, p, look);
    if (gen != _gen) {
      l.dispose();
      return ensure(v, keep: keep);
    }
    for (final k in _views.keys.toList()) {
      if (k != v && !keep.contains(k)) {
        _retire(_views.remove(k)!); // only the views in use stay in memory
      }
    }
    _views[v] = l;
    _pending.remove(v);
    notifyListeners();
    return l;
  }

  RosaryParts? get parts => _parts;

  /// The opening view's layout (no pictures): its size sets the praying zoom for every view.
  ViewPlan? get opening {
    final p = _parts;
    if (p == null) return null;
    if (_openingFor != p) {
      _opening = introPlan(p.sheet, p.geometry);
      _openingFor = p;
    }
    return _opening;
  }

  ViewPlan? _opening;
  RosaryParts? _openingFor;

  /// A dropped view may still be fading out on screen: free it a little later.
  void _retire(ViewLayers l) =>
      Future<void>.delayed(const Duration(seconds: 2), l.dispose);

  @override
  void dispose() {
    for (final l in _views.values) {
      l.dispose();
    }
    _parts?.dispose();
    super.dispose();
  }
}
