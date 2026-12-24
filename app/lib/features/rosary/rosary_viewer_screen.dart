// The full-screen rosary viewer (Jason 2026-12-19/21, Build 27/34): one rosary filling the screen on the theme's
// background; 2-level zoom in/out controls with drag pan; press-and-hold quick zoom when unzoomed; tap a piece to glow
// it; ‹ › change rosary; up and down cycle its six views (opening, decades 1-5). R23.13, R23.22.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../domain/rosary/rosary_custom.dart';
import '../../domain/rosary/view_fit.dart';
import '../../ui/theme/tokens.dart';
import '../../ui/widgets/home_button.dart';
import '../../ui/widgets/round_button.dart';
import '../../ui/widgets/surface/background.dart';
import 'customize_icon.dart';
import 'rosary_custom_screen.dart';
import 'rosary_parts.dart';
import 'rosary_picture.dart';
import 'rosary_views.dart';
import 'view_render.dart';

/// The names of the six views, in order.
const viewNames = [
  'Opening',
  'Decade 1',
  'Decade 2',
  'Decade 3',
  'Decade 4',
  'Decade 5',
];

class RosaryViewerScreen extends StatefulWidget {
  const RosaryViewerScreen({
    super.key,
    required this.preset,
    this.onPreset,
    this.customOverride,
  });
  final String preset;
  final ValueChanged<String>?
  onPreset; // ‹ › also change the chosen rosary, as in the picker window
  final RosaryCustom?
  customOverride; // live draft preview when opened from Customize Rosary

  static Future<void> open(
    BuildContext context,
    String preset, {
    ValueChanged<String>? onPreset,
    RosaryCustom? customOverride,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => RosaryViewerScreen(
        preset: preset,
        onPreset: onPreset,
        customOverride: customOverride,
      ),
    ),
  );

  @override
  State<RosaryViewerScreen> createState() => _RosaryViewerScreenState();
}

class _RosaryViewerScreenState extends State<RosaryViewerScreen> {
  late String preset = widget.preset;
  RosaryViews? views;
  int view = 0, node = -1, pulse = 0;

  /// Two zoom-in levels above default fit (Jason 2026-12-21, Build 34).
  static const zoomLevels = [1.0, 2.0, 4.0];
  int _zoomLevel = 0;
  Offset _pan = Offset.zero, _panStart = Offset.zero;

  /// Pressed while unzoomed: magnified by [zoom] and shifted by [shift] (screen px); null = not held.
  Offset? shift;
  static const zoom = 1.5;
  static const hold = Duration(milliseconds: 220);
  Offset _from = Offset.zero, _start = Offset.zero, _at = Offset.zero;
  int? _finger;
  Timer? _wait;
  Size _body = Size.zero;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final t = context.tokens;
    final look = RosaryLook(
      light: Theme.of(context).brightness == Brightness.light,
      paperLum: (t.paper.r + t.paper.g + t.paper.b) / 3 * 255,
    );
    if (views == null) {
      views = RosaryViews(preset, look, customOverride: widget.customOverride)
        ..addListener(_changed);
      _load();
    } else if (views!.look.light != look.light) {
      views!.reset(look: look).then((_) => _load());
    }
  }

  void _changed() {
    if (!mounted) return;
    if (views?[view] == null) _load();
    setState(() {});
  }

  /// This view first, then its neighbours, so up and down are quick.
  void _load() {
    final v = views!, next = (view + 1) % 6, prev = (view + 5) % 6;
    v
        .ensure(view, keep: {next, prev})
        .then((_) => v.ensure(next, keep: {view, prev}))
        .then((_) => v.ensure(prev, keep: {view, next}));
  }

  void _section(int d) {
    final z = zoomLevels[_zoomLevel];
    setState(() {
      view = (view + d + 6) % 6; // rolls over both ways (Jason)
      node = -1;
      _pan = z <= 1.0
          ? Offset.zero
          : _clampPan(
              Offset(-_body.width * (z - 1) / 2, -_body.height * (z - 1) / 2),
              z,
            );
    });
    _load();
  }

  void _rosary(int d) {
    final ids = rosaryPresets.keys.toList(), i = ids.indexOf(preset);
    setState(() {
      preset = ids[(i + d + ids.length) % ids.length];
      node = -1;
      _zoomLevel = 0;
      _pan = Offset.zero;
    });
    widget.onPreset?.call(preset);
    views!.reset(preset: preset).then((_) => _load());
  }

  Offset _clampPan(Offset o, double z) {
    final k = z - 1;
    if (k <= 0) return Offset.zero;
    return Offset(
      o.dx.clamp(-_body.width * k, 0.0),
      o.dy.clamp(-_body.height * k, 0.0),
    );
  }

  void _stepZoom(int delta) {
    final next = (_zoomLevel + delta).clamp(0, zoomLevels.length - 1);
    if (next == _zoomLevel) return;
    final zOld = zoomLevels[_zoomLevel], zNew = zoomLevels[next];
    final center = Offset(_body.width / 2, _body.height / 2);
    // Keep the viewport center anchored when stepping zoom in or out.
    final u = (center - _pan) / zOld;
    setState(() {
      _zoomLevel = next;
      shift = null;
      _pan = zNew <= 1.0 ? Offset.zero : _clampPan(center - u * zNew, zNew);
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    views?.dispose();
    super.dispose();
  }

  /// The whole rosary fitted to the body, zoomed by [_zoomLevel] or by press-and-hold [shift].
  RosaryCamera _camera(ViewLayers l) {
    final f = fitInto(viewBox(l.plan), 4, 4, _body.width - 4, _body.height - 4);
    if (_zoomLevel > 0) {
      final z = zoomLevels[_zoomLevel];
      return RosaryCamera(f.scale * z, f.dx * z + _pan.dx, f.dy * z + _pan.dy);
    }
    final s = shift;
    if (s == null) return RosaryCamera(f.scale, f.dx, f.dy);
    return RosaryCamera(f.scale * zoom, f.dx * zoom + s.dx, f.dy * zoom + s.dy);
  }

  void _down(PointerDownEvent e) {
    if (_finger != null) return; // a second finger is ignored
    _finger = e.pointer;
    _from = _at = e.localPosition;
    if (_zoomLevel > 0) {
      _panStart = _pan;
      return;
    }
    _wait = Timer(hold, () {
      if (!mounted || _finger == null) return;
      _from = _at;
      _start = _at * (1 - zoom); // magnified around the touch
      setState(() => shift = _start);
    });
  }

  /// Pans smoothly while zoomed in; when unzoomed, moves the press-and-hold magnifier.
  void _move(PointerMoveEvent e) {
    if (e.pointer != _finger) return;
    _at = e.localPosition;
    if (_zoomLevel > 0) {
      setState(
        () =>
            _pan = _clampPan(_panStart + (_at - _from), zoomLevels[_zoomLevel]),
      );
      return;
    }
    if (shift == null) return;
    final k = zoom - 1, o = _start + (_at - _from) * zoom;
    setState(
      () => shift = Offset(
        o.dx.clamp(-_body.width * k, 0),
        o.dy.clamp(-_body.height * k, 0),
      ),
    );
  }

  void _up(PointerEvent e) {
    if (e.pointer != _finger) return;
    _wait?.cancel();
    final d = _at - _from;
    if (shift == null && d.distance < 12) _tap(_at);
    if (_zoomLevel == 0 &&
        shift == null &&
        d.dx.abs() > 60 &&
        d.dx.abs() > d.dy.abs() * 2) {
      _rosary(d.dx < 0 ? 1 : -1); // a sideways swipe, as in the picker window
    }
    setState(() => shift = _finger = null);
  }

  /// A gesture the system took over (such as the back swipe): no tap, no swipe, just let go.
  void _cancel(PointerCancelEvent e) {
    if (e.pointer != _finger) return;
    _wait?.cancel();
    setState(() => shift = _finger = null);
  }

  /// Tapping a bead, the medal, a chain step or the crucifix glows it, as the current bead does when praying.
  void _tap(Offset p) {
    final l = views?[view];
    if (l == null) return;
    final cam = _camera(l), c = (p - Offset(cam.dx, cam.dy)) / cam.scale;
    var best = -1;
    var gap = double.infinity;
    for (final (i, n) in l.plan.nodes.indexed) {
      final at = n.kind == 'crucifix'
          ? Offset(l.plan.crucifixCentre.x, l.plan.crucifixCentre.y)
          : Offset(n.at.x, n.at.y);
      final reach = n.kind == 'crucifix' ? 120.0 : n.half + 20;
      final d = (at - c).distance;
      if (d < reach && d < gap) (best, gap) = (i, d);
    }
    setState(() {
      node = best;
      pulse++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return ThemedBackground(
      ornaments: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          leading: const NavLeading(),
          leadingWidth: NavLeading.width,
          centerTitle: false,
          titleSpacing: 0,
          title: Text(
            rosaryPresets[preset] ?? preset,
            key: const Key('viewer-name'),
            overflow: TextOverflow.ellipsis,
            style: screenTitleStyle(t)
                .copyWith(fontSize: 22), // full room for the rosary's name
          ),
          actions: [
            if (widget.customOverride == null)
              RosaryCustomizeButton(
                color: t.ink,
                size: 22,
                onPressed: () => RosaryCustomScreen.open(context, preset),
              ),
            const SizedBox(width: 4),
          ],
        ),
        body: LayoutBuilder(builder: (_, box) => _stage(t, box.biggest)),
      ),
    );
  }

  Widget _zoomButton(
    String key,
    String tip,
    IconData icon,
    VoidCallback? onTap, {
    double gap = 8,
  }) => Opacity(
    opacity: onTap == null ? 0.4 : 1,
    child: RoundButton(
      buttonKey: Key(key),
      tip: tip,
      icon: icon,
      gap: gap,
      onTap: onTap,
    ),
  );

  /// The rosary, top-row view-cycle and 2-level zoom buttons, ‹ › arrows, and the section's name.
  Widget _stage(MissalTokens t, Size size) {
    _body = size;
    final l = views?[view], parts = views?.parts;
    Widget jump(
      String key,
      String tip,
      IconData icon,
      int d, {
      double gap = 8,
    }) => RoundButton(
      buttonKey: Key(key),
      tip: tip,
      icon: icon,
      gap: gap,
      onTap: () => _section(d),
    );
    Widget arrow(String key, String tip, IconData icon, int d) => IconButton(
      key: Key(key),
      tooltip: tip,
      icon: Icon(icon, size: 56),
      color: t.ink,
      onPressed: () => _rosary(d),
    );
    return Stack(
      children: [
        if (l == null || parts == null)
          const Center(child: CircularProgressIndicator())
        else
          Positioned.fill(
            child: Listener(
              onPointerDown: _down,
              onPointerMove: _move,
              onPointerUp: _up,
              onPointerCancel: _cancel,
              child: RosaryPicture(
                key: ValueKey('$preset-$view'),
                layers: l,
                parts: parts,
                camera: _camera(l),
                node: node,
                dark: !views!.look.light,
                pulse: pulse,
                hands: false,
                glide: Duration(milliseconds: _finger == null ? 240 : 0),
              ),
            ),
          ),
        // View-cycle (left) and 2-level zoom (right) buttons inline at top of stage (Jason 2026-12-24, Build 35).
        Positioned(
          top: 10,
          left: 12,
          right: 12,
          child: Row(
            children: [
              jump(
                'viewer-up',
                'Previous section',
                Icons.keyboard_arrow_up,
                -1,
                gap: 0,
              ),
              jump('viewer-down', 'Next section', Icons.keyboard_arrow_down, 1),
              const Spacer(),
              _zoomButton(
                'viewer-zoom-out',
                'Zoom out',
                Icons.zoom_out,
                _zoomLevel > 0 ? () => _stepZoom(-1) : null,
                gap: 0,
              ),
              _zoomButton(
                'viewer-zoom-in',
                'Zoom in',
                Icons.zoom_in,
                _zoomLevel < zoomLevels.length - 1 ? () => _stepZoom(1) : null,
              ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: arrow(
            'viewer-prev',
            'Previous rosary',
            Icons.chevron_left,
            -1,
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: arrow('viewer-next', 'Next rosary', Icons.chevron_right, 1),
        ),
        Positioned(
          left: 14,
          bottom: 12,
          child: Text(
            viewNames[view],
            key: const Key('viewer-section'),
            style: TextStyle(
              fontFamily: t.textFont,
              fontSize: 15,
              color: t.ink,
            ),
          ),
        ),
      ],
    );
  }
}
