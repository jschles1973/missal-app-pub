// Mouse cursors and mouse dragging for the Mass screen on desktop (Linux):
// open hand over what can be dragged, closed hand while the button is held.
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/gestures.dart' show kPrimaryMouseButton;
import 'package:flutter/material.dart';

/// [idle] (open hand) over [child]; a closed hand while the left button is held.
class GrabRegion extends StatefulWidget {
  const GrabRegion({
    super.key,
    required this.child,
    this.idle = SystemMouseCursors.grab,
  });

  final Widget child;
  final MouseCursor idle;

  @override
  State<GrabRegion> createState() => _GrabRegionState();
}

class _GrabRegionState extends State<GrabRegion> {
  bool _held = false;

  void _set(bool held) {
    if (held != _held && mounted) setState(() => _held = held);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (e) => _set(
      e.kind == PointerDeviceKind.mouse && e.buttons & kPrimaryMouseButton != 0,
    ),
    onPointerUp: (_) => _set(false),
    onPointerCancel: (_) => _set(false),
    child: MouseRegion(
      cursor: _held ? SystemMouseCursors.grabbing : widget.idle,
      child: widget.child,
    ),
  );
}

/// An arrow over a strip (the scroll bar) that still lets presses through.
class ArrowStrip extends StatelessWidget {
  const ArrowStrip({super.key});

  @override
  Widget build(BuildContext context) =>
      const MouseRegion(opaque: false, cursor: SystemMouseCursors.basic);
}

/// Lets the mouse drag scroll, as a finger does (the wheel still works).
class MouseDragScroll extends StatelessWidget {
  const MouseDragScroll({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final behavior = ScrollConfiguration.of(context);
    return ScrollConfiguration(
      behavior: behavior.copyWith(
        dragDevices: {...behavior.dragDevices, PointerDeviceKind.mouse},
      ),
      child: child,
    );
  }
}
