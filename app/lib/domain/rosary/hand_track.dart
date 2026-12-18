// Pray-mode hand track (requirements "Hand track"; Jason 2026-12-16 B02, B08): one zoom for every view; the hand
// climbs from the bottom stop in proportion to how far up the view the current node is, covering only part of the
// way, so the rosary always scrolls the other way (down) to keep that node under the hand. R23.

/// Offset and hand height that put node [i] of [ys] (canvas y, bottom to top) under the hand at zoom [scale].
({double dy, double handY}) handTrack(
  List<double> ys,
  int i,
  double topStop,
  double bottomStop,
  double scale, {
  double climb = 0.7, // the hand's share of the climb; the rosary scrolls down for the rest (B02)
}) {
  final span = ys.first - ys.last;
  final f = span <= 0 ? 0.0 : ((ys.first - ys[i]) / span).clamp(0.0, 1.0);
  final handY = bottomStop - f * climb * (bottomStop - topStop);
  return (dy: handY - ys[i] * scale, handY: handY);
}

/// The common zoom: the opening view's nodes just span the track (Jason B08: decades as zoomed as the opening).
double trackZoom(List<double> introYs, double topStop, double bottomStop) =>
    (bottomStop - topStop) / (introYs.first - introYs.last);

/// Decades: the hand starts [raise] of the track higher but ends where it did (Jason 2026-12-17); new bottom, climb.
({double bottom, double climb}) raisedStart(
  double topStop,
  double bottomStop, {
  double raise = 0.15,
  double climb = 0.7,
}) {
  final end = bottomStop - climb * (bottomStop - topStop);
  final b = bottomStop - raise * (bottomStop - topStop);
  return (bottom: b, climb: (b - end) / (b - topStop));
}
