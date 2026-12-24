// The whole rosary's picture (Jason 2026-12-17/18), now in the launch screen's expand window: pre-baked when default
// and rendered live via RosaryViews + RosaryPicture when customized (same pipeline as full-screen viewer, R23.22);
// press and hold magnifies under the finger, drag pans faster, release shows it whole; sideways swipe steps rosaries.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../domain/rosary/view_fit.dart';
import '../../state/rosary_custom_store.dart';
import '../../ui/theme/materials.dart';
import 'rosary_parts.dart';
import 'rosary_picture.dart';
import 'rosary_views.dart';
import 'view_render.dart';

class RosaryThumb extends StatefulWidget {
  const RosaryThumb({
    super.key,
    required this.preset,
    required this.dark,
    this.width = 178,
    this.onSwipe,
  });
  final String preset;
  final bool dark;
  final double width;
  final ValueChanged<int>? onSwipe; // -1 = previous rosary, 1 = next

  /// How long a press must last before it magnifies (a shorter touch can be a swipe).
  static const hold = Duration(milliseconds: 280);

  /// How much the magnifier enlarges.
  static const zoom = 2.5;

  @override
  State<RosaryThumb> createState() => RosaryThumbState();
}

class RosaryThumbState extends State<RosaryThumb> {
  /// Where the magnified picture's corner sits while a finger is down; null shows the whole rosary.
  Offset? shift;
  Offset _from = Offset.zero, _start = Offset.zero, _at = Offset.zero;
  int? _finger;
  Timer? _wait;
  RosaryViews? _views;

  @override
  void initState() {
    super.initState();
    RosaryCustomStore.instance.addListener(_syncCustom);
    _syncCustom();
  }

  @override
  void didUpdateWidget(RosaryThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.preset != widget.preset || oldWidget.dark != widget.dark) {
      _syncCustom();
    }
  }

  void _syncCustom() {
    final c = RosaryCustomStore.instance.forRosary(widget.preset);
    if (c.isEmpty) {
      final old = _views;
      _views = null;
      old?.removeListener(_viewsChanged);
      old?.dispose();
      if (mounted) setState(() {});
      return;
    }
    final look = RosaryLook(light: !widget.dark, paperLum: 227);
    if (_views == null) {
      _views = RosaryViews(widget.preset, look)..addListener(_viewsChanged);
      _views!.ensure(0);
      if (mounted) setState(() {});
    } else if (_views!.preset != widget.preset ||
        _views!.look.light != look.light) {
      _views!
          .reset(preset: widget.preset, look: look)
          .then<void>((_) => _views?.ensure(0));
    }
  }

  void _viewsChanged() {
    if (!mounted) return;
    final v = _views;
    if (v != null && v[0] == null) v.ensure(0);
    setState(() {});
  }

  void _down(PointerDownEvent e) {
    if (_finger != null) return; // a second finger is ignored
    _finger = e.pointer;
    _from = _at = e.localPosition;
    _wait = Timer(RosaryThumb.hold, () {
      if (!mounted || _finger == null) return;
      _from = _at;
      _start = _at * (1 - RosaryThumb.zoom); // magnified around the touch
      setState(() => shift = _start);
    });
  }

  /// The picture moves with the finger, faster by the zoom (Jason 2026-12-18), and never past its edges.
  void _move(PointerMoveEvent e) {
    if (e.pointer != _finger) return;
    _at = e.localPosition;
    if (shift == null) return;
    final size = context.size!, k = RosaryThumb.zoom - 1;
    final o = _start + (e.localPosition - _from) * RosaryThumb.zoom;
    setState(
      () => shift = Offset(
        o.dx.clamp(-size.width * k, 0),
        o.dy.clamp(-size.height * k, 0),
      ),
    );
  }

  void _end(PointerEvent e) {
    if (e.pointer != _finger) return;
    _wait?.cancel();
    final dx = _at.dx - _from.dx;
    if (shift == null && dx.abs() > 40) widget.onSwipe?.call(dx < 0 ? 1 : -1);
    setState(() => shift = _finger = null);
  }

  @override
  void dispose() {
    RosaryCustomStore.instance.removeListener(_syncCustom);
    _views?.removeListener(_viewsChanged);
    _views?.dispose();
    _wait?.cancel();
    super.dispose();
  }

  /// Fits the opening rosary and cupped holder hand inside the popup box, matching thumb_{dark,light}.webp.
  RosaryCamera _thumbCamera(ViewLayers l, RosaryParts parts, Size size) {
    final b = viewBox(l.plan);
    final h = parts.hands, holder = parts['hand:holder_H2'];
    final palm = h['palm'] as List;
    final hs = (h['hold_scale'] as num).toDouble();
    final cx = l.plan.crucifixCentre;
    final hx = cx.x - (palm[0] as num) * hs + (h['hold_dx'] as num);
    final hy = cx.y - (palm[1] as num) * hs;
    final full = (
      x0: math.min(b.x0, hx),
      y0: math.min(b.y0, hy),
      x1: math.max(b.x1, hx + holder.width * hs),
      y1: math.max(b.y1, hy + holder.height * hs),
    );
    final f = fitInto(full, 0, 0, size.width, size.height);
    return RosaryCamera(f.scale, f.dx, f.dy);
  }

  Widget _picture(ThemeMaterial m) {
    final v = _views;
    if (v != null) {
      final l = v[0], parts = v.parts;
      if (l == null || parts == null) {
        return const Center(
          child: SizedBox.square(
            dimension: 28,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        );
      }
      return LayoutBuilder(
        builder: (_, box) => RosaryPicture(
          key: Key('rosary-thumb-custom-${widget.preset}'),
          layers: l,
          parts: parts,
          camera: _thumbCamera(l, parts, box.biggest),
          node: -1,
          dark: widget.dark,
          pulse: 0,
          hands: true,
          glide: Duration.zero,
        ),
      );
    }
    return Align(
      alignment: Alignment.topCenter,
      child: Image.asset(
        'assets/rosary/${widget.preset}/thumb_${widget.dark ? 'dark' : 'light'}.webp',
        width: widget.width, // the loop at the box's top, the crucifix at its foot (Jason)
        fit: BoxFit.fitWidth,
        alignment: Alignment.topCenter,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => SvgPicture.asset(
          'assets/rosary/icons/icon-rosary.svg',
          colorFilter: ColorFilter.mode(m.cardMuted, BlendMode.srcIn),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = context.material, p = shift;
    const k = RosaryThumb.zoom;
    return Listener(
      behavior: HitTestBehavior
          .opaque, // the whole box answers, even before the picture loads
      // no wait: the magnifier comes on at the touch (Jason)
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _end,
      onPointerCancel: _end,
      // a drag here moves the magnifier, not the page
      child: GestureDetector(
        onVerticalDragStart: (_) {},
        onVerticalDragUpdate: (_) {},
        child: ClipRect(
          child: Transform(
            transform: p == null
                ? Matrix4.identity()
                : (Matrix4.identity()
                    ..translateByDouble(p.dx, p.dy, 0, 1)
                    ..scaleByDouble(k, k, 1, 1)),
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (r) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.95, 1],
                colors: [Colors.white, Colors.transparent],
              ).createShader(r),
              child: _picture(m),
            ),
          ),
        ),
      ),
    );
  }
}
