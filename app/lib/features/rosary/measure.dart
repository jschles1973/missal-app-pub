// Reports a widget's height after layout (the rosary title box decides where Pray mode's hand track starts). R23.
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Reports its child's height after layout (the title box decides where Pray mode's hand track starts).
class Measure extends SingleChildRenderObjectWidget {
  const Measure({super.key, required this.onHeight, super.child});
  final void Function(double) onHeight;
  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderMeasure(onHeight);
  @override
  void updateRenderObject(BuildContext context, RenderMeasure renderObject) =>
      renderObject.onHeight = onHeight;
}

class RenderMeasure extends RenderProxyBox {
  RenderMeasure(this.onHeight);
  void Function(double) onHeight;
  double? _last;
  @override
  void performLayout() {
    super.performLayout();
    final h = size.height;
    if (h != _last) {
      _last = h;
      WidgetsBinding.instance.addPostFrameCallback((_) => onHeight(h));
    }
  }
}
