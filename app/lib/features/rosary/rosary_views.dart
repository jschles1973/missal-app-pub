// The rosary screen's engine: the six presets of this build (throwaway picker), loading a preset's parts and rendering
// its views on demand, kept in a small cache (current, next, opening). Task 1 (engine) / R23.
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../domain/rosary/decade_layout.dart';
import '../../domain/rosary/intro_layout.dart';
import '../../domain/rosary/plan.dart';
import '../../domain/rosary/rosary_custom.dart';
import '../../state/rosary_custom_store.dart';
import 'rosary_parts.dart';
import 'view_render.dart';

/// Every standard rosary, 18 (the default) first; the seasonal double-chain 27a-e follow (Jason 2026-12-19).
const rosaryPresets = {
  '18': 'Classic Everyday',
  '01': 'Dominican Habit',
  '02': 'Franciscan Tau',
  '02b': 'Franciscan Crown',
  '03': 'Cistercian Paternoster',
  '04': 'Irish Penal Cord',
  '05': 'Holy Land Pilgrim',
  '06': 'Camino Wayfarer',
  '07': 'St. Benedict Abbey',
  '08': 'Loreto Rose Petal',
  '09a': 'Immaculate Heart',
  '09b': 'Sacred Heart',
  '10': 'Crusader Cross',
  '11': 'Machined Aluminum',
  '12': 'Carbon Fiber Titanium',
  '13a': 'Jeweled Sapphire',
  '13b': 'Our Lady of Guadalupe',
  '13c': 'Our Lady of Fátima',
  '13d': 'Our Lady of La Salette',
  '14': 'Alpine Paracord',
  '15': 'St. Michael',
  '16a': 'Miraculous Medal, Cord',
  '16b': 'Miraculous Medal, Gem',
  '17': 'Murano Cobalt',
  '19': 'Terra Catacombe',
  '19a': 'Terra Sancta',
  '20a': 'African Heritage',
  '20b': 'Philippine Filigree',
  '20c': 'Goan Coral and Gold',
  '20d': 'Bohemian Crystal',
  '21': 'Garden of Mary',
  '22': 'Joan of Arc',
  '23': 'Flemish Memento Mori',
  '23b': 'Rockhounder',
  '24a': 'Aparecida Earth and Pearl',
  '24b': 'Aparecida Aqua and Silver',
  '24c': 'Aparecida Royal Blue',
  '25a': 'Rainbow Clay',
  '25b': 'Blue and Fuchsia Glass',
  '26': 'World Mission',
  '27a': 'Advent',
  '27b': 'Christmas',
  '27c': 'Lent',
  '27d': 'Holy Easter',
  '27e': 'Pentecost',
  '28': 'Miraculous Bronze Lapis',
  '29': 'Pastel Crystal',
  '30': 'WWII Combat',
  'S1': 'Holy Face',
  'S2': 'Four Mysteries',
};

class RosaryViews extends ChangeNotifier {
  RosaryViews(
    this.preset,
    this.look, {
    RosaryCustomStore? custom,
    this.customOverride,
  }) : _custom = custom ?? RosaryCustomStore.instance {
    _custom.addListener(_customChanged);
  }
  String preset;
  RosaryLook look;
  final RosaryCustomStore _custom;
  RosaryCustom? customOverride;
  RosaryParts? _parts;
  final _views = <int, ViewLayers>{};
  final _pending = <int, Future<ViewLayers>>{};
  int _gen = 0;
  bool _closed = false; // the screen left while a view was still drawing

  void _customChanged() {
    if (_closed) return;
    final id = _custom.lastChangedId;
    if (id != null && id != preset) return;
    reset(preset: preset);
  }

  ViewLayers? operator [](int v) => _views[v];

  /// Switch preset or theme: drop every picture and start again.
  Future<void> reset({String? preset, RosaryLook? look}) async {
    _gen++;
    if (preset != null && preset != this.preset) customOverride = null;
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
    if (_closed) {
      return Completer<ViewLayers>().future; // never: nothing to draw on
    }
    return _pending[v] ??= _render(v, _gen, keep);
  }

  Future<ViewLayers> _render(int v, int gen, Set<int> keep) async {
    _parts ??= await RosaryParts.load(
      preset,
      custom: customOverride ?? _custom.forRosary(preset),
    );
    final p = _parts!;
    final plan = v == 0
        ? introPlan(p.sheet, p.geometry)
        : decadePlan(p.sheet, p.geometry, v);
    final l = await renderView(plan, p, look);
    if (_closed) {
      l.dispose();
      return l;
    }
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
    _closed = true;
    _custom.removeListener(_customChanged);
    for (final l in _views.values) {
      l.dispose();
    }
    _parts?.dispose();
    super.dispose();
  }
}
