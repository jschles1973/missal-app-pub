// The rosary's picture on the launch screen (Jason 2026-12-17): drawn ahead of time, its hand faded out below;
// press and hold magnifies under the finger; a pinch or double tap zooms, and then one finger moves it. R23.
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../ui/theme/materials.dart';

class RosaryThumb extends StatefulWidget {
  const RosaryThumb({super.key, required this.preset, required this.dark});
  final String preset;
  final bool dark;

  @override
  State<RosaryThumb> createState() => _RosaryThumbState();
}

class _RosaryThumbState extends State<RosaryThumb> {
  final _zoom = TransformationController();
  var _zoomed = false;
  var _tap = Offset.zero;

  /// 2.5 times, keeping the point [p] under the finger where it is.
  void _magnify(Offset p) => _zoom.value = Matrix4.identity()
    ..translateByDouble(p.dx * -1.5, p.dy * -1.5, 0, 1)
    ..scaleByDouble(2.5, 2.5, 1, 1);

  /// Double tap: zoom in around the tapped point, or back to the whole rosary.
  void _toggle() => _zoomed ? _zoom.value = Matrix4.identity() : _magnify(_tap);

  @override
  void initState() {
    super.initState();
    // one finger scrolls the page until the picture is zoomed
    _zoom.addListener(() {
      final z = _zoom.value.getMaxScaleOnAxis() > 1.01;
      if (z != _zoomed) setState(() => _zoomed = z);
    });
  }

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = context.material;
    return GestureDetector(
      onDoubleTapDown: (d) => _tap = d.localPosition,
      onDoubleTap: _toggle,
      // press and hold: a magnifying glass that follows the finger; letting go shows the whole rosary (Jason)
      onLongPressStart: (d) => _magnify(d.localPosition),
      onLongPressMoveUpdate: (d) => _magnify(d.localPosition),
      onLongPressEnd: (_) => _zoom.value = Matrix4.identity(),
      child: InteractiveViewer(
        transformationController: _zoom,
        maxScale: 3,
        panEnabled: _zoomed,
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
    );
  }
}
