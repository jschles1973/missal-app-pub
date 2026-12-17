// The rosary's picture on the launch screen (Jason 2026-12-17): drawn ahead of time, its hand faded out below;
// touching it magnifies at once under the finger, dragging moves it with the finger, letting go shows it whole. R23.
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../ui/theme/materials.dart';

class RosaryThumb extends StatefulWidget {
  const RosaryThumb({super.key, required this.preset, required this.dark});
  final String preset;
  final bool dark;

  /// How much the magnifier enlarges.
  static const zoom = 2.5;

  @override
  State<RosaryThumb> createState() => RosaryThumbState();
}

class RosaryThumbState extends State<RosaryThumb> {
  /// Where the magnified picture's corner sits while a finger is down; null shows the whole rosary.
  Offset? shift;
  Offset _from = Offset.zero, _start = Offset.zero;
  int? _finger;

  void _down(PointerDownEvent e) {
    if (_finger != null) return; // a second finger is ignored
    _finger = e.pointer;
    _from = e.localPosition;
    _start = _from * (1 - RosaryThumb.zoom); // magnified around the touch
    setState(() => shift = _start);
  }

  /// The picture moves with the finger (Jason), and never past its edges.
  void _move(PointerMoveEvent e) {
    if (e.pointer != _finger) return;
    final size = context.size!, k = RosaryThumb.zoom - 1;
    final o = _start + e.localPosition - _from;
    setState(
      () => shift = Offset(
        o.dx.clamp(-size.width * k, 0),
        o.dy.clamp(-size.height * k, 0),
      ),
    );
  }

  void _end(PointerEvent e) {
    if (e.pointer != _finger) return;
    setState(() => shift = _finger = null);
  }

  @override
  Widget build(BuildContext context) {
    final m = context.material, p = shift;
    const k = RosaryThumb.zoom;
    return Listener(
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
                child: Image.asset(
                  'assets/rosary/${widget.preset}/thumb_${widget.dark ? 'dark' : 'light'}.webp',
                  width: 178, // the loop at the box's top, the crucifix at its foot (Jason)
                  fit: BoxFit.fitWidth,
                  alignment: Alignment.topCenter,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => SvgPicture.asset(
                    'assets/rosary/icons/icon-rosary.svg',
                    colorFilter: ColorFilter.mode(m.cardMuted, BlendMode.srcIn),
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
