// Rosary engine: interpolating curves through knots (scipy splprep s=0 k=3: chord-length parameters,
// not-a-knot cubic), resampled by arc length. Port of render_poc chainpath.curve / decades.dense. Task 1 (engine).
import 'dart:math' as math;
import 'dart:typed_data';

/// A 2-D point (plain Dart: the domain layer has no Flutter).
typedef Pt = ({double x, double y});

Pt pt(double x, double y) => (x: x, y: y);
Pt add(Pt a, Pt b) => (x: a.x + b.x, y: a.y + b.y);
Pt sub(Pt a, Pt b) => (x: a.x - b.x, y: a.y - b.y);
Pt mul(Pt a, double k) => (x: a.x * k, y: a.y * k);
double dot(Pt a, Pt b) => a.x * b.x + a.y * b.y;
double dist(Pt a, Pt b) =>
    math.sqrt((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y));

/// Not-a-knot cubic spline of one coordinate over increasing parameters [u].
class _Cubic {
  _Cubic(this.u, this.y) : m = _second(u, y);
  final List<double> u, y, m;

  static List<double> _second(List<double> x, List<double> y) {
    final n = x.length;
    final h = [for (var i = 0; i < n - 1; i++) x[i + 1] - x[i]];
    final a = List.generate(n, (_) => List<double>.filled(n + 1, 0));
    a[0][0] = h[1];
    a[0][1] = -(h[0] + h[1]);
    a[0][2] = h[0];
    for (var i = 1; i < n - 1; i++) {
      a[i][i - 1] = h[i - 1];
      a[i][i] = 2 * (h[i - 1] + h[i]);
      a[i][i + 1] = h[i];
      a[i][n] = 6 * ((y[i + 1] - y[i]) / h[i] - (y[i] - y[i - 1]) / h[i - 1]);
    }
    a[n - 1][n - 3] = h[n - 2];
    a[n - 1][n - 2] = -(h[n - 3] + h[n - 2]);
    a[n - 1][n - 1] = h[n - 3];
    return _solve(a);
  }

  static List<double> _solve(List<List<double>> a) {
    final n = a.length;
    for (var c = 0; c < n; c++) {
      var p = c;
      for (var r = c + 1; r < n; r++) {
        if (a[r][c].abs() > a[p][c].abs()) p = r;
      }
      final t = a[c];
      a[c] = a[p];
      a[p] = t;
      for (var r = c + 1; r < n; r++) {
        final f = a[r][c] / a[c][c];
        if (f == 0) continue;
        for (var k = c; k <= n; k++) {
          a[r][k] -= f * a[c][k];
        }
      }
    }
    final x = List<double>.filled(n, 0);
    for (var r = n - 1; r >= 0; r--) {
      var s = a[r][n];
      for (var k = r + 1; k < n; k++) {
        s -= a[r][k] * x[k];
      }
      x[r] = s / a[r][r];
    }
    return x;
  }

  double at(double t, int i) {
    final h = u[i + 1] - u[i], a = (u[i + 1] - t) / h, b = (t - u[i]) / h;
    return a * y[i] +
        b * y[i + 1] +
        ((a * a * a - a) * m[i] + (b * b * b - b) * m[i + 1]) * h * h / 6;
  }
}

/// A curve sampled every [step] px of arc length: positions, unit tangents, arc length.
class Curve {
  Curve._(this.step, this.s, this.x, this.y, this.tx, this.ty);
  final double step;
  final Float64List s, x, y, tx, ty;

  int get length => s.length;
  double get len => s[s.length - 1];
  Pt p(int i) => pt(x[i], y[i]);
  Pt t(int i) => pt(tx[i], ty[i]);
  int index(double sv) => math.max(0, math.min(length - 1, sv ~/ step));

  /// Interpolating curve through [knots] (repeated knots dropped), as splprep(s=0, k=min(3, n-1)).
  factory Curve.through(
    List<Pt> knots, {
    double step = 0.5,
    int samples = 20001,
  }) {
    final k = <Pt>[knots.first];
    for (final q in knots.skip(1)) {
      if (dist(q, k.last) > 1e-6) k.add(q);
    }
    final n = k.length;
    final u = <double>[0];
    for (var i = 1; i < n; i++) {
      u.add(u.last + dist(k[i], k[i - 1]));
    }
    for (var i = 0; i < n; i++) {
      u[i] /= u.last == 0 ? 1 : u[n - 1];
    }
    Pt Function(double) f;
    if (n >= 4) {
      final cx = _Cubic(u, [for (final q in k) q.x]),
          cy = _Cubic(u, [for (final q in k) q.y]);
      var seg = 0;
      f = (t) {
        while (seg < n - 2 && t > u[seg + 1]) {
          seg++;
        }
        return pt(cx.at(t, seg), cy.at(t, seg));
      };
    } else if (n == 3) {
      f = (t) {
        final l0 = (t - u[1]) * (t - u[2]) / ((u[0] - u[1]) * (u[0] - u[2]));
        final l1 = (t - u[0]) * (t - u[2]) / ((u[1] - u[0]) * (u[1] - u[2]));
        final l2 = (t - u[0]) * (t - u[1]) / ((u[2] - u[0]) * (u[2] - u[1]));
        return pt(
          l0 * k[0].x + l1 * k[1].x + l2 * k[2].x,
          l0 * k[0].y + l1 * k[1].y + l2 * k[2].y,
        );
      };
    } else {
      f = (t) => add(k[0], mul(sub(k[n - 1], k[0]), t));
    }
    final qx = Float64List(samples),
        qy = Float64List(samples),
        arc = Float64List(samples);
    for (var i = 0; i < samples; i++) {
      final q = f(i / (samples - 1));
      qx[i] = q.x;
      qy[i] = q.y;
      if (i > 0) {
        arc[i] =
            arc[i - 1] +
            math.sqrt(
              math.pow(qx[i] - qx[i - 1], 2) + math.pow(qy[i] - qy[i - 1], 2),
            );
      }
    }
    return Curve._resample(qx, qy, arc, step);
  }

  factory Curve._resample(
    Float64List qx,
    Float64List qy,
    Float64List arc,
    double step,
  ) {
    final total = arc[arc.length - 1];
    final m = (total / step).ceil();
    final s = Float64List(m), x = Float64List(m), y = Float64List(m);
    var j = 0;
    for (var i = 0; i < m; i++) {
      final sv = i * step;
      while (j < arc.length - 2 && arc[j + 1] < sv) {
        j++;
      }
      final d = arc[j + 1] - arc[j], f = d == 0 ? 0.0 : (sv - arc[j]) / d;
      s[i] = sv;
      x[i] = qx[j] + (qx[j + 1] - qx[j]) * f;
      y[i] = qy[j] + (qy[j + 1] - qy[j]) * f;
    }
    final tx = Float64List(m), ty = Float64List(m);
    for (var i = 0; i < m; i++) {
      final a = math.max(0, i - 1), b = math.min(m - 1, i + 1);
      final dx = (x[b] - x[a]) / (b - a), dy = (y[b] - y[a]) / (b - a);
      final l = math.sqrt(dx * dx + dy * dy);
      tx[i] = l == 0 ? 0 : dx / l;
      ty[i] = l == 0 ? 1 : dy / l;
    }
    return Curve._(step, s, x, y, tx, ty);
  }
}
