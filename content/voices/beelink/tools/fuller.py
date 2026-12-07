"""Fuller throat: a low-shelf boost (RBJ cookbook biquad), a ~10-line filter the app can copy in Dart."""
import sys, math, numpy as np, soundfile as sf

def biquad(x, b, a):
    y = np.zeros_like(x); x1 = x2 = y1 = y2 = 0.0
    for n, v in enumerate(x):
        o = b[0]*v + b[1]*x1 + b[2]*x2 - a[1]*y1 - a[2]*y2
        x2, x1, y2, y1 = x1, v, y1, o; y[n] = o
    return y

def shelf(fs, f0, gain_db, kind):
    A = 10 ** (gain_db / 40); w = 2*math.pi*f0/fs; c, s = math.cos(w), math.sin(w); al = s/2*math.sqrt(2)
    sq = 2*math.sqrt(A)*al
    if kind == "low":
        b = [A*((A+1)-(A-1)*c+sq), 2*A*((A-1)-(A+1)*c), A*((A+1)-(A-1)*c-sq)]
        a = [(A+1)+(A-1)*c+sq, -2*((A-1)+(A+1)*c), (A+1)+(A-1)*c-sq]
    else:
        b = [A*((A+1)+(A-1)*c+sq), -2*A*((A-1)+(A+1)*c), A*((A+1)+(A-1)*c-sq)]
        a = [(A+1)-(A-1)*c+sq, 2*((A-1)-(A+1)*c), (A+1)-(A-1)*c-sq]
    return [v/a[0] for v in b], [1.0] + [v/a[0] for v in a[1:]]

src, out, low_db, high_db = sys.argv[1], sys.argv[2], float(sys.argv[3]), float(sys.argv[4])
x, fs = sf.read(src)
y = biquad(x, *shelf(fs, 300, low_db, "low"))        # more chest and throat below ~300 Hz
if high_db: y = biquad(y, *shelf(fs, 4000, high_db, "high"))  # soften the bright top
y *= 0.95 / max(1e-9, np.abs(y).max())
sf.write(out, y, fs); print(out)
