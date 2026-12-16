// Rosary engine: the decade views' zoom ramp and bead placement solvers (render_poc/decades.py ramp() and place()):
// a branch leaves the strand at foreground size and shrinks to background size; beads blend fixed and loop spacing.
import 'dart:math' as math;
import 'dart:typed_data';

const rampS = 320.0; // canvas px over which a branch zooms from foreground to background size
const shortMm = 16.0,
    longMm = 22.0; // Jason's fixed centre-to-centre spacing (mm), foreground

/// Zoom along a branch of canvas length L: u = flat (unzoomed) arc length in background px.
class Ramp {
  Ramp(double L, this.bigK, {double? k0, this.k1 = 1.0}) : k0 = k0 ?? bigK {
    r0 = this.k0 > 1 ? rampS * 2 / (1 + this.k0) : 0.0;
    r1 = k1 > 1 ? rampS * 2 / (1 + k1) : 0.0;
    var lo = L / math.max(this.k0, math.max(k1, 1.0)), hi = L;
    for (var i = 0; i < 50; i++) {
      u = (lo + hi) / 2;
      if (_total(u) < L) {
        lo = u;
      } else {
        hi = u;
      }
    }
    for (var i = 0; i <= _n; i++) {
      _g[i] = u * i / _n;
      if (i > 0) {
        _sl[i] =
            _sl[i - 1] + (k(_g[i]) + k(_g[i - 1])) / 2 * (_g[i] - _g[i - 1]);
      }
    }
  }
  final double bigK, k0, k1;
  late final double r0, r1;
  double u = 0;
  static const _n = 4000;
  final _g = Float64List(_n + 1), _sl = Float64List(_n + 1);

  bool get _straight => r0 + r1 > u;
  double _total(double uu) {
    u = uu;
    return _straight
        ? uu * (k0 + k1) / 2
        : uu + (k0 - 1) * r0 / 2 + (k1 - 1) * r1 / 2;
  }

  double k(double x) {
    if (_straight) return k0 + (k1 - k0) * (x / u).clamp(0.0, 1.0);
    return 1 +
        (r0 > 0 ? (k0 - 1) * (1 - x / r0).clamp(0.0, 1.0) : 0) +
        (r1 > 0 ? (k1 - 1) * (1 - (u - x) / r1).clamp(0.0, 1.0) : 0);
  }

  /// Depth from zoom: 0 = foreground size, 1 = background size.
  double z(double x) =>
      (1 - (k(x) - 1) / math.max(bigK - 1, 1e-6)).clamp(0.0, 1.0);

  /// Canvas arc length at flat length x, and back.
  double s(double x) => _interp(x, _g, _sl);
  double uAt(double sv) => _interp(sv, _sl, _g);

  static double _interp(double x, Float64List xs, Float64List ys) {
    if (x <= xs[0]) return ys[0];
    if (x >= xs[xs.length - 1]) return ys[ys.length - 1];
    var lo = 0, hi = xs.length - 1;
    while (hi - lo > 1) {
      final m = (lo + hi) >> 1;
      if (xs[m] <= x) {
        lo = m;
      } else {
        hi = m;
      }
    }
    final f = (x - xs[lo]) / (xs[hi] - xs[lo]);
    return ys[lo] + (ys[hi] - ys[lo]) * f;
  }
}

/// Bead places (flat u) on a branch: fixed spacing blends into loop spacing with depth, loop gaps stretch to fit.
({List<double> u, double lam}) placeBeads(
  List<String> seq,
  double U,
  double Function(double) z,
  double firstMm,
  double endMmFg,
  double mmPx,
  double Function(String, String) bgPitch,
) {
  if (seq.isEmpty) return (u: <double>[], lam: 1.0);
  double fg(String a, String b) => a == 'AB' && b == 'AB' ? shortMm : longMm;
  (List<double>, double) run(double lam) {
    final u = [firstMm * mmPx];
    for (var i = 0; i < seq.length - 1; i++) {
      final zz = z(u.last);
      u.add(
        u.last +
            ((1 - zz) * fg(seq[i], seq[i + 1]) +
                    zz * lam * bgPitch(seq[i], seq[i + 1])) *
                mmPx,
      );
    }
    final zz = z(u.last);
    return (
      u,
      u.last + ((1 - zz) * endMmFg + zz * lam * bgPitch(seq.last, 'CP')) * mmPx,
    );
  }

  var lo = 0.2, hi = 8.0, lam = 1.0;
  for (var i = 0; i < 60; i++) {
    lam = (lo + hi) / 2;
    if (run(lam).$2 < U) {
      lo = lam;
    } else {
      hi = lam;
    }
  }
  return (u: run(lam).$1, lam: lam);
}
