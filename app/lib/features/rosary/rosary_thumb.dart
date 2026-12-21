// The whole rosary's picture (Jason 2026-12-17/18), now in the launch screen's expand window: drawn ahead of time,
// its hand faded out below; press and hold magnifies under the finger, a drag moves it faster than the finger (so
// the finger never leaves the box), letting go shows it whole; a quick sideways swipe steps to the next rosary. R23.
import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../state/rosary_custom_store.dart';
import '../../ui/theme/materials.dart';
import 'custom_renders.dart';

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
  ui.Image? _live;
  int _gen = 0;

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
    final g = ++_gen;
    if (c.isEmpty) {
      if (_live != null && mounted) setState(() => _live = null);
      return;
    }
    final hit = CustomRosaryRenders.cachedThumb(widget.preset, widget.dark, c);
    if (hit != null) {
      if (mounted) setState(() => _live = hit);
      return;
    }
    CustomRosaryRenders.thumb(widget.preset, widget.dark, c)
        .then((img) {
          if (mounted && g == _gen) setState(() => _live = img);
        })
        .catchError((Object _) {});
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
    _wait?.cancel();
    super.dispose();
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
              child: Align(
                alignment: Alignment.topCenter,
                child: _live != null
                    ? RawImage(
                        key: Key('rosary-thumb-custom-${widget.preset}'),
                        image: _live,
                        width: widget.width,
                        fit: BoxFit.fitWidth,
                        alignment: Alignment.topCenter,
                      )
                    : Image.asset(
                        'assets/rosary/${widget.preset}/thumb_${widget.dark ? 'dark' : 'light'}.webp',
                        width: widget.width, // the loop at the box's top, the crucifix at its foot (Jason)
                        fit: BoxFit.fitWidth,
                        alignment: Alignment.topCenter,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => SvgPicture.asset(
                          'assets/rosary/icons/icon-rosary.svg',
                          colorFilter: ColorFilter.mode(
                            m.cardMuted,
                            BlendMode.srcIn,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
