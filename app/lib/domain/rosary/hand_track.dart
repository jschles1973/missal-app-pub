// Pray-mode hand track (requirements "Hand track", Jason 2026-12-15 11:21): the hand climbs in equal steps from the
// bottom stop to the top stop; the rosary scrolls the other way to keep the current node under it. R23.

/// Scale and offset that put view-node [i] of [ys] (canvas y, bottom to top) under the hand; [span] fixes the scale.
({double scale, double dy, double handY}) handTrack(
  List<double> ys,
  int i,
  double topStop,
  double bottomStop, {
  double? span,
}) {
  final n = ys.length, track = bottomStop - topStop;
  final sp = span ?? (ys.first - ys.last).abs();
  final scale = track / (sp == 0 ? 1 : sp);
  final handY = bottomStop - (n > 1 ? i * track / (n - 1) : 0);
  return (scale: scale, dy: handY - ys[i] * scale, handY: handY);
}
