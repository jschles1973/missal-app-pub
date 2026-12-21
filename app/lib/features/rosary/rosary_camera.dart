// The rosary screen's camera: Stage fits the whole rosary, Pray uses one fixed zoom and the hand track. R23.
part of 'rosary_screen.dart';

extension _RosaryCamera on _RosaryScreenState {
  /// Stage fits the rosary; Pray: one zoom (B08), the hand track (B02), centred beside the crucifix (B03).
  RosaryCamera _camera(
    Size body,
    int view,
    int node, {
    RosaryStep? asStep,
    double? titleHeight,
  }) {
    final s = asStep ?? step;
    final plan = views[view]!.plan;
    if ((asStep == null && phase != 0) ||
        (s.mode == RosaryMode.stage && s.title == TitleKind.mystery)) {
      return _fit(body, plan);
    }
    if (s.mode == RosaryMode.stage || (view == 0 && node <= 0)) {
      // opening: in place until the Our Father (B04)
      final ys = [
        for (final b in plan.beads) b.at.y,
        for (final n in plan.nodes) n.at.y,
        plan.crucifixCentre.y + 60,
      ];
      final y0 = ys.reduce(math.min) - 40, y1 = ys.reduce(math.max) + 40;
      final room = body.height - _RosaryScreenState.controlsH;
      final k = math.min(body.width / 1150, room / (y1 - y0));
      final dy = math.min(
        body.height * s.anchor - k * (y0 + y1) / 2,
        room - k * y1,
      );
      return RosaryCamera(k, body.width / 2 - k * 560, dy);
    }
    final top = (titleHeight ?? titleH) + 12 + 50,
        bottom = body.height - _RosaryScreenState.controlsH - 50;
    final intro = views.opening ?? plan;
    // one zoom for every view: the opening's, under its small card, whatever card is showing now (Jason 23:43)
    final k = trackZoom(
      [for (final n in intro.nodes) n.at.y],
      slimH + 12 + 50,
      bottom,
    );
    final ys = [for (final n in plan.nodes) n.at.y];
    final i = node.clamp(0, ys.length - 1);
    // decades: the hand starts higher and ends where it did (Jason 2026-12-17); the zoom stays the same
    final r = view == 0
        ? (bottom: bottom, climb: 0.7)
        : raisedStart(top, bottom);
    final tr = handTrack(ys, i, top, r.bottom, k, climb: r.climb);
    final x = plan.nodes[i].kind == 'crucifix' ? 0.7 : 0.8;
    return RosaryCamera(k, body.width * x - k * lineX, tr.dy);
  }

  /// Zoomed out and centred: the whole rosary and the whole hand between the card and the controls (Jason 2026-12-17).
  RosaryCamera _fit(Size body, ViewPlan plan) {
    // the old and the new view share one camera, so the crossfade doesn't jump (both views included)
    var box = viewBox(plan);
    if (views[step.view] case final v?) box = unionBox(box, viewBox(v.plan));
    final hand = _handBox(views[step.view]?.plan ?? plan, step.node);
    if (hand != null) box = unionBox(box, hand);
    final f = fitInto(
      box,
      8,
      cardH + 12,
      body.width - 8,
      body.height - _RosaryScreenState.controlsH - 8,
    );
    return RosaryCamera(f.scale, f.dx, f.dy);
  }

  /// The pointer hand's drawn rectangle at [node] (as rosary_picture.dart places it), in canvas px.
  Box? _handBox(ViewPlan plan, int node) {
    final parts = views.parts;
    if (parts == null || node < 0 || node >= plan.nodes.length) return null;
    final h = parts.hands, img = parts['hand:pointer_P2_fingers'];
    final n = plan.nodes[node], tip = h['tip'] as List;
    final s = (h['point_scale'] as num).toDouble();
    final x = n.at.x + 12 * s - (tip[0] as num) * s;
    final y = n.at.y + n.half + (h['tip_gap'] as num) * s - (tip[1] as num) * s;
    return (x0: x, y0: y, x1: x + img.width * s, y1: y + img.height * s);
  }

  /// Tapping the current or the next bead moves on (Jason 2026-12-16).
  void _tapBead(Offset p, Size body) {
    final l = views[step.view];
    if (l == null) return;
    final cam = _camera(body, step.view, step.node);
    final c = (p - Offset(cam.dx, cam.dy)) / cam.scale;
    final nodes = l.plan.nodes,
        next = at + 1 < steps.length ? steps[at + 1] : null;
    final near = [
      if (step.node >= 0) nodes[step.node],
      if (next != null && next.view == step.view && next.node >= 0)
        nodes[next.node],
    ];
    if (near.any(
      (n) => (Offset(n.at.x, n.at.y) - c).distance * cam.scale < 40,
    )) {
      _go(1);
    }
  }

  /// The current view, and while it fades in, the previous one gliding to the new camera and fading out (B07).
  Widget _rosary(Size size, PictureLayer layer) {
    final f = from,
        early = phase == 1 && f != null; // still the old view, zooming out
    var view = early ? f.view : step.view, node = early ? f.node : step.node;
    final back = f ?? old; // the new view still drawing: stay on the one we came from, never a spinner
    if (views[view] == null && back != null && views[back.view] != null) {
      (view, node) = (back.view, back.node);
    }
    final l = views[view], parts = views.parts;
    if (l == null || parts == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final o = old,
        ol = o == null || early || o.view == view ? null : views[o.view];
    final direct = ol != null && phase == 0;
    final t = ol == null ? 1.0 : Curves.easeInOut.transform(fade.value);
    // one picture, one hand: only the rosary crossfades while the hand glides on (Jason 2026-12-20)
    final pic = RosaryPicture(
      key: ValueKey('${views.preset}-${look?.light}'),
      layers: l,
      parts: parts,
      camera: _camera(size, view, node),
      node: node,
      dark: !(look?.light ?? false),
      pulse: at,
      from: ol,
      fromCamera: direct
          ? _camera(size, o!.view, o.node, asStep: o, titleHeight: oldTitleH)
          : null,
      fromNode: direct ? o!.node : null,
      mix: t,
      layer: layer,
    );
    return GestureDetector(
      onTapUp: (d) => _tapBead(d.localPosition, size),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (r) => LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: const [Colors.white, Colors.white, Colors.transparent],
          stops: [0, 1 - 28 / r.height, 1],
        ).createShader(r),
        child: ClipRect(
          child: layer == PictureLayer.light
              ? pic
              : CustomPaint(foregroundPainter: _veil(size), child: pic),
        ),
      ),
    );
  }

  /// Where the prayer box sits over the rosary (the Column's padding, title and gap above it).
  PrayerVeil? _veil(Size size) => boxH <= 0
      ? null
      : PrayerVeil(
          Rect.fromLTWH(12, 18 + titleH, (size.width - 24) * 0.6, boxH),
        );
}
