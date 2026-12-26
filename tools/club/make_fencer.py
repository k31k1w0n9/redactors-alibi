#!/usr/bin/env python3
"""Step 2 of 3 to make the fencer's body: one closed white suit with folds, made from soft shapes. No model from anybody else.
make_fencer.py <pose.json> <out.bin> [voxel in mm]. Needs numpy and scikit-image.
Every point remembers which parts of the body it follows, so shoulders, elbows and knees bend without gaps."""
import json, sys, struct
import numpy as np
from skimage.measure import marching_cubes

pose = {k: np.array(v, np.float32) for k, v in json.load(open(sys.argv[1])).items()}
VOX = float(sys.argv[3]) / 1000 if len(sys.argv) > 3 else 0.009
BONES = ["torso", "arm_r", "fore_r", "hand_r", "arm_l", "fore_l", "hand_l", "thigh_r", "shin_r", "thigh_l", "shin_l", "neck"]
UPPER, FORE, THIGH, SHIN = 0.30, 0.27, 0.45, 0.45


def local(part, P):
    m = pose[part]
    B = m[:9].reshape(3, 3)          # rows = the axes x, y, z of the part
    return (P - m[9:]) @ B.T


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def smax(a, b, k):
    return -smin(-a, -b, k)


def tube(L, rows, q, caps=(1.0, 1.0)):
    """A soft limb along y. rows: height, half width x, half width z, move x, move z"""
    rows = np.array(rows, np.float32)
    y = np.clip(q[:, 1], rows[0, 0], rows[-1, 0])
    u = np.linspace(rows[0, 0], rows[-1, 0], 200)
    from numpy import interp
    def smooth(col):                   # soft curve through the rows
        v = interp(u, rows[:, 0], rows[:, col])
        k = np.hanning(17); k /= k.sum()
        return np.convolve(np.pad(v, 8, mode="edge"), k, mode="valid")
    rx, rz, ox, oz = (interp(y, u, smooth(c)).astype(np.float32) for c in (1, 2, 3, 4))
    over = q[:, 1] - y
    ra = np.where(over > 0, rx * caps[1], rx * caps[0])
    e = np.sqrt(((q[:, 0] - ox) / rx) ** 2 + ((q[:, 2] - oz) / rz) ** 2 + (over / ra) ** 2)
    return (e - 1) * (rx + rz) * 0.5


# --- noise for the folds --------------------------------------------------------------------------------------
rng = np.random.default_rng(7)
LAT = rng.random((32, 32, 32)).astype(np.float32)


def noise(p):
    i = np.floor(p).astype(int); f = (p - i).astype(np.float32); f = f * f * (3 - 2 * f)
    def g(a, b, c): return LAT[(i[:, 0] + a) % 32, (i[:, 1] + b) % 32, (i[:, 2] + c) % 32]
    x = lambda b, c: g(0, b, c) * (1 - f[:, 0]) + g(1, b, c) * f[:, 0]
    y = lambda c: x(0, c) * (1 - f[:, 1]) + x(1, c) * f[:, 1]
    return y(0) * (1 - f[:, 2]) + y(1) * f[:, 2]


def ridge(t):
    """long soft hills with narrow valleys, like cloth"""
    s = 0.5 - 0.5 * np.cos(2 * np.pi * t)
    return s ** 0.7 - 0.55


def folds(q, turns, slant, seed):
    """folds that run around a limb. turns = how many per metre, slant = how much they climb"""
    ang = np.arctan2(q[:, 2], q[:, 0])
    w = noise(q * np.array([7, 5, 7]) + seed) - 0.5
    return ridge(q[:, 1] * turns + slant * np.sin(ang + seed) + 2.6 * w)


def bell(y, at, wide):
    return np.exp(-((y - at) / wide) ** 2)


def body(P, parts=None):
    """How far every point is from the suit. parts collects the distance to each part, for the weights and the colours."""
    d = {}
    # jacket
    t = local("torso", P)
    d["torso"] = tube(0, [[-0.075, 0.168, 0.128, 0, 0.002], [-0.02, 0.160, 0.124, 0, 0], [0.09, 0.148, 0.116, 0, 0.0], [0.20, 0.154, 0.116, 0, -0.004], [0.31, 0.168, 0.122, 0, -0.010],
                         [0.39, 0.176, 0.112, 0, -0.006], [0.45, 0.152, 0.088, 0, 0.0], [0.488, 0.088, 0.074, 0, 0.0], [0.53, 0.066, 0.068, 0, 0.0]], t, (0.10, 0.35))
    ang = np.arctan2(t[:, 2], t[:, 0])
    w = noise(t * np.array([7, 5, 7]) + 3.0) - 0.5
    waist = ridge(t[:, 1] * 11 + 0.9 * np.sin(ang * 2 + 0.6) + 3.0 * w) * (0.0042 * bell(t[:, 1], 0.09, 0.07) + 0.0006)
    chest = ridge(t[:, 1] * 5 + np.abs(t[:, 0]) * 9 + 2.4 * w + 0.3) * 0.0030 * bell(t[:, 1], 0.29, 0.10)
    d["torso"] = d["torso"] - waist - chest
    for s in "rl":
        a = local("arm_" + s, P)
        f = local("fore_" + s, P)
        up = tube(UPPER, [[0.0, 0.060, 0.062, 0, 0], [0.06, 0.064, 0.066, 0, 0], [0.12, 0.064, 0.064, 0, 0], [0.22, 0.057, 0.057, 0, 0], [UPPER, 0.053, 0.053, 0, 0]], a, (0.55, 1.0))
        up -= folds(a, 13, 1.0, 1.7 if s == "r" else 5.1) * (0.0060 * bell(a[:, 1], UPPER - 0.01, 0.075) + 0.0030 * bell(a[:, 1], 0.05, 0.06) + 0.0006)
        if s == "r":
            fo = tube(FORE, [[0.0, 0.053, 0.053, 0, 0], [0.07, 0.052, 0.052, 0, 0], [0.112, 0.047, 0.047, 0, 0]], f, (1, 0.12))
            fo -= folds(f, 24, 0.7, 2.9) * (0.0052 * bell(f[:, 1], 0.0, 0.07) + 0.0012)
            glove = tube(FORE, [[0.098, 0.0585, 0.0585, 0, 0], [0.125, 0.057, 0.057, 0, 0], [0.18, 0.047, 0.046, 0, 0], [0.235, 0.036, 0.035, 0, 0], [FORE, 0.036, 0.033, 0, 0]], f, (0.10, 1.0))
            glove -= folds(f, 30, 0.5, 8.3) * 0.0022 * bell(f[:, 1], 0.21, 0.04)
            h = local("hand_r", P)
            palm = tube(0.07, [[0.0, 0.040, 0.032, 0, 0], [0.04, 0.043, 0.036, 0.002, 0], [0.066, 0.040, 0.034, 0.004, 0]], h, (0.8, 0.5))
            for k in range(3):       # the fingers around the grip
                palm += 0.0028 * bell(h[:, 1], 0.012 + 0.020 * k, 0.0035) * (h[:, 0] > 0.0)
            glove = smin(glove, palm, 0.018)
            d["fore_r"], d["glove"] = fo, glove
        else:
            fo = tube(FORE, [[0.0, 0.053, 0.053, 0, 0], [0.10, 0.048, 0.048, 0, 0], [0.20, 0.039, 0.039, 0, 0], [0.242, 0.036, 0.035, 0, 0]], f, (1, 0.12))
            fo -= folds(f, 24, 0.7, 6.4) * (0.0052 * bell(f[:, 1], 0.0, 0.07) + 0.0022 * bell(f[:, 1], 0.2, 0.04) + 0.0010)
            d["fore_l"] = fo
        d["arm_" + s] = smin(up, fo, 0.022)
    jacket = d["torso"]
    for s in "rl":
        jacket = smin(jacket, d["arm_" + s], 0.075)
    # collar: a soft standing edge
    collar = tube(0, [[0.487, 0.074, 0.076, 0, 0], [0.535, 0.069, 0.071, 0, 0]], t, (0.12, 0.12))
    jacket = smin(jacket, collar, 0.008)
    # breeches: hips and both legs down to under the knee
    legs = tube(0, [[-0.095, 0.095, 0.085, 0, 0], [-0.06, 0.138, 0.110, 0, 0.004], [0.0, 0.148, 0.114, 0, 0.004], [0.10, 0.128, 0.100, 0, 0]], t, (0.8, 0.5))
    for s in "rl":
        th = local("thigh_" + s, P)
        sh = local("shin_" + s, P)
        a = tube(THIGH, [[0.0, 0.106, 0.102, -0.004, 0], [0.12, 0.100, 0.097, 0.004, 0], [0.28, 0.086, 0.084, 0.004, 0], [THIGH, 0.069, 0.067, 0, 0]], th)
        a -= folds(th, 12, 1.1, 3.3 if s == "r" else 9.2) * (0.0065 * bell(th[:, 1], 0.05, 0.09) + 0.0055 * bell(th[:, 1], THIGH - 0.02, 0.075) + 0.0010)
        b = tube(SHIN, [[0.0, 0.069, 0.067, 0, 0], [0.05, 0.066, 0.064, -0.003, 0], [0.092, 0.060, 0.057, -0.008, 0], [0.105, 0.0595, 0.056, -0.009, 0]], sh, (1, 0.10))
        b -= folds(sh, 19, 0.9, 4.7 if s == "r" else 1.2) * (0.0050 * bell(sh[:, 1], 0.03, 0.05) + 0.001)
        d["thigh_" + s] = smin(a, b, 0.03)
        legs = smin(legs, d["thigh_" + s], 0.055)
        sock = tube(SHIN, [[0.07, 0.0535, 0.0505, -0.009, 0], [0.16, 0.0565, 0.0535, -0.013, 0], [0.26, 0.048, 0.046, -0.008, 0], [0.37, 0.0375, 0.037, 0, 0], [0.425, 0.039, 0.037, 0.0, 0]], sh, (0.3, 0.6))
        sock -= 0.0008 * folds(sh, 30, 0.4, 2.2) + folds(sh, 34, 0.5, 6.6) * 0.0022 * bell(sh[:, 1], 0.385, 0.03)
        d["shin_" + s] = sock
    if parts is not None:
        parts.update(d); parts["jacket"], parts["legs"] = jacket, legs
    # the jacket lies over the breeches, the breeches over the socks
    out = smin(jacket, legs, 0.007)
    out = smin(out, d["glove"], 0.006)
    for s in "rl":
        out = smin(out, d["shin_" + s], 0.007)
    return out


# --- the surface ----------------------------------------------------------------------------------------------
org = np.array([v[9:] for k, v in pose.items() if k not in ("bell", "button")])
lo, hi = org.min(0) - 0.24, org.max(0) + 0.24
lo[1] = 0.02
n = np.ceil((hi - lo) / VOX).astype(int)
ax = [lo[i] + VOX * np.arange(n[i]) for i in range(3)]
vol = np.empty(n, np.float32)
for i in range(0, n[0], 12):
    g = np.stack(np.meshgrid(ax[0][i:i + 12], ax[1], ax[2], indexing="ij"), -1).reshape(-1, 3).astype(np.float32)
    vol[i:i + 12] = body(g).reshape(-1, n[1], n[2])
v, f, _, _ = marching_cubes(vol, 0.0, spacing=(VOX,) * 3)
v = (v + lo).astype(np.float32)

# only the one big piece
par = np.arange(len(v))
def find(a):
    while par[a] != a:
        par[a] = par[par[a]]; a = par[a]
    return a
for t in f:
    a, b, c = find(t[0]), find(t[1]), find(t[2]); par[b] = a; par[find(c)] = a
rootof = np.array([find(i) for i in range(len(v))]); big = np.bincount(rootof).argmax()
keep = rootof == big; new = np.cumsum(keep) - 1
f = new[f[keep[f[:, 0]]]]; v = v[keep]

e = 0.0022
nor = np.stack([body(v + np.eye(3, dtype=np.float32)[i] * e) - body(v - np.eye(3, dtype=np.float32)[i] * e) for i in range(3)], -1)
nor /= np.linalg.norm(nor, axis=1, keepdims=True) + 1e-9
fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
if (fn * nor[f[:, 0]]).sum() > 0:    # Godot: the front side turns clockwise
    f = f[:, ::-1]

parts = {}
body(v, parts)
# shade in the folds and under the arms
ao = np.ones(len(v), np.float32)
for h, k in ((0.006, 0.9), (0.014, 0.8), (0.03, 0.55), (0.06, 0.35)):
    ao -= k * np.clip(h - body(v + nor * h), 0, None) / h * 0.42
ao = np.clip(ao, 0.25, 1)

# which parts each point follows
near = {"torso": ["arm_r", "arm_l", "thigh_r", "thigh_l", "neck"], "arm_r": ["torso", "fore_r"], "fore_r": ["arm_r", "hand_r"], "hand_r": ["fore_r"], "arm_l": ["torso", "fore_l"], "fore_l": ["arm_l"], "hand_l": [],
        "thigh_r": ["torso", "shin_r"], "shin_r": ["thigh_r"], "thigh_l": ["torso", "shin_l"], "shin_l": ["thigh_l"], "neck": ["torso"]}
def bone(part, L, r):
    q = local(part, v); y = np.clip(q[:, 1], 0, L)
    return np.sqrt(q[:, 0] ** 2 + (q[:, 1] - y) ** 2 + q[:, 2] ** 2) - r
D = np.full((len(v), len(BONES)), 9.0, np.float32)
q = local("torso", v); y = np.clip(q[:, 1], -0.03, 0.44)
flat = np.sqrt((np.maximum(np.abs(q[:, 0]) - 0.055, 0)) ** 2 + (q[:, 1] - y) ** 2 + q[:, 2] ** 2)
D[:, 0] = flat - 0.095
for name, L, r in (("arm_r", UPPER, 0.058), ("fore_r", FORE, 0.05), ("hand_r", 0.07, 0.04), ("arm_l", UPPER, 0.058), ("fore_l", FORE, 0.045), ("thigh_r", THIGH, 0.09), ("shin_r", SHIN, 0.055), ("thigh_l", THIGH, 0.09), ("shin_l", SHIN, 0.055)):
    D[:, BONES.index(name)] = bone(name, L, r)
first = D.argmin(1)
W = np.zeros_like(D)
soft = 0.020
for i, name in enumerate(BONES):
    m = first == i
    if not m.any(): continue
    W[m, i] = 1
    for o in near[name]:
        j = BONES.index(o)
        W[np.ix_(m, [j])] = np.exp(-(D[m, j] - D[m, i]) / soft)[:, None]
# the same change everywhere: a few rounds of mixing with the neighbours
edges = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
cnt = np.bincount(edges.ravel(), minlength=len(v)).astype(np.float32)[:, None]
W /= W.sum(1, keepdims=True)
for _ in range(14):
    S = np.zeros_like(W)
    np.add.at(S, edges[:, 0], W[edges[:, 1]]); np.add.at(S, edges[:, 1], W[edges[:, 0]])
    W = 0.4 * W + 0.6 * S / cnt
top = np.argsort(-W, 1)[:, :4]
tw = np.take_along_axis(W, top, 1); tw /= tw.sum(1, keepdims=True)

# colours: r, g, b, shade
white = np.array([0.90, 0.905, 0.90]); col = np.tile(white, (len(v), 1)).astype(np.float32)
jk, lg = parts["jacket"], parts["legs"]
others = np.minimum.reduce([jk, lg])
g = parts["glove"] < np.minimum(others, np.minimum(parts["shin_r"], parts["shin_l"]))
col[g] = [0.78, 0.775, 0.755]
is_sock = np.minimum(parts["shin_r"], parts["shin_l"]) < others
col[is_sock] = [0.83, 0.845, 0.86]
def calm(a, rounds):               # soft edges between two colours, and no dark dots
    for _ in range(rounds):
        S = np.zeros_like(a)
        np.add.at(S, edges[:, 0], a[edges[:, 1]]); np.add.at(S, edges[:, 1], a[edges[:, 0]])
        a = 0.35 * a + 0.65 * S / (cnt if a.ndim > 1 else cnt[:, 0])
    return a
col, ao = calm(col, 2), calm(ao, 4)
# which half: 1 = your own eyes may see it (sword arm and both legs below the knee), 0 = head side
mine = np.isin(top[:, 0], [BONES.index(b) for b in ("arm_r", "fore_r", "hand_r", "thigh_r", "shin_r", "shin_l")])
order = np.argsort(~mine[f].all(1), kind="stable"); f = f[order]; split = int(mine[f].all(1).sum())


# --- the small stiff parts: glove, shoe, mask. They are made around their own middle --------------------------
def solid(fun, lo, hi, vox, paint):
    """a stiff part from a distance function"""
    lo, hi = np.array(lo, np.float32), np.array(hi, np.float32)
    n = np.ceil((hi - lo) / vox).astype(int)
    g = np.stack(np.meshgrid(*[lo[i] + vox * np.arange(n[i]) for i in range(3)], indexing="ij"), -1).reshape(-1, 3).astype(np.float32)
    v, f, _, _ = marching_cubes(fun(g).reshape(n), 0.0, spacing=(vox,) * 3)
    v = (v + lo).astype(np.float32)
    E = np.eye(3, dtype=np.float32) * vox * 0.3
    nor = np.stack([fun(v + E[i]) - fun(v - E[i]) for i in range(3)], -1)
    nor /= np.linalg.norm(nor, axis=1, keepdims=True) + 1e-9
    if (np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]) * nor[f[:, 0]]).sum() > 0:
        f = f[:, ::-1]
    ao = np.ones(len(v), np.float32)
    for h, k in ((0.005, 0.8), (0.012, 0.7), (0.03, 0.4)):
        ao -= k * np.clip(h - fun(v + nor * h), 0, None) / h * 0.42
    return v, nor, np.concatenate([paint(v, nor), np.clip(ao, 0.25, 1)[:, None]], 1).astype(np.float32), f


def rod(p, a, b, ra, rb):
    a, b = np.array(a, np.float32), np.array(b, np.float32); ab = b - a
    h = np.clip((p - a) @ ab / (ab @ ab), 0, 1)
    return np.linalg.norm(p - a - h[:, None] * ab, axis=1) - (ra + (rb - ra) * h)


def back_hand(p):
    """the other hand in a thin white glove, soft and a little open. y = away from the arm, x = up"""
    d = np.sqrt((p[:, 0] / 0.0165) ** 2 + ((p[:, 1] - 0.045) / 0.052) ** 2 + (p[:, 2] / 0.040) ** 2)
    d = (d - 1) * 0.017
    d = smin(d, rod(p, (0, -0.03, 0), (0, 0.02, 0), 0.031, 0.024) * 0.9, 0.02)
    for i, (z, l, c) in enumerate(((-0.029, 0.062, 0.010), (-0.010, 0.074, 0.014), (0.010, 0.070, 0.020), (0.028, 0.054, 0.028))):
        m = (-c * 0.35, 0.088 + l * 0.42, z * 1.08)
        d = smin(d, smin(rod(p, (0, 0.078, z), m, 0.0098, 0.0088), rod(p, m, (-c * 1.5, 0.086 + l * 0.94, z * 1.10), 0.0086, 0.0070), 0.003), 0.006)
    t = (-0.012, 0.062, -0.050)
    return smin(d, smin(rod(p, (0, 0.022, -0.026), t, 0.0125, 0.0105), rod(p, t, (-0.018, 0.094, -0.056), 0.0100, 0.0080), 0.004), 0.010)


def shoe(p):
    """a flat fencing shoe. x = to the toes, the ankle is at 0, the ground at -0.085"""
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    u = np.clip((x + 0.085) / 0.295, 0, 1)
    half = np.interp(u, [0, 0.10, 0.35, 0.62, 0.80, 0.93, 1.0], [0.020, 0.032, 0.034, 0.043, 0.045, 0.034, 0.012])
    high = np.interp(u, [0, 0.10, 0.28, 0.45, 0.65, 0.85, 1.0], [0.060, 0.082, 0.086, 0.066, 0.044, 0.030, 0.012])
    over = np.maximum(np.maximum(-0.085 - x, x - 0.210), 0)
    e = np.sqrt((z / half) ** 2 + (np.maximum(y + 0.068, 0) / high) ** 2 + (over / 0.012) ** 2)
    up = np.maximum((e - 1) * np.minimum(half, high) * 0.8, -(y + 0.070))
    up += 0.0016 * bell(z, 0, 0.012) * (np.sin((x - 0.03) * 380) > 0.2) * bell(x, 0.075, 0.040)      # laces
    ank = tube(0, [[-0.02, 0.040, 0.036, 0, 0], [0.022, 0.043, 0.039, -0.004, 0]], np.stack([x + 0.008, y, z], 1), (1, 0.15))
    d = smin(up, ank, 0.018)
    e2 = np.sqrt((z / (half * 1.05)) ** 2 + (over / 0.014) ** 2)
    return np.minimum(d, np.maximum((e2 - 1) * half * 0.9, np.abs(y + 0.0755) - 0.0095))


def shoe_paint(v, nor):
    c = np.tile(np.array([0.80, 0.81, 0.82]), (len(v), 1))
    c[(v[:, 1] < -0.0655)] = [0.10, 0.11, 0.13]
    c[(np.abs(v[:, 2]) < 0.010) & (v[:, 0] > 0.035) & (v[:, 0] < 0.12) & (v[:, 1] > -0.06)] *= 0.86
    return c


def hood(p):
    """what covers the head behind the wire: white cloth, so nobody sees any hair"""
    d = (np.sqrt(((p[:, 0] + 0.012) / 0.106) ** 2 + ((p[:, 1] + 0.004) / 0.148) ** 2 + (p[:, 2] / 0.094) ** 2) - 1) * 0.10
    w = noise(p * 14 + 2.0) - 0.5
    d -= ridge(p[:, 1] * 16 + 2.2 * w + 0.5) * 0.0024 * (p[:, 0] < 0.03) * np.clip(0.03 - p[:, 1], 0, 0.1) * 10
    # the bib: thick cloth over the throat
    q = np.stack([p[:, 0] - 0.018 + 0.10 * (p[:, 1] + 0.12), p[:, 1], p[:, 2]], 1)
    b = tube(0, [[-0.205, 0.098, 0.082, 0.010, 0], [-0.19, 0.112, 0.098, 0.008, 0], [-0.13, 0.104, 0.098, 0.004, 0], [-0.075, 0.108, 0.100, 0, 0], [-0.05, 0.106, 0.098, 0, 0]], q, (0.10, 0.6))
    b -= ridge(p[:, 1] * 13 + 0.8 * np.sin(np.arctan2(p[:, 2], p[:, 0]) * 2) + 1.4 * w) * 0.0028 * bell(p[:, 1], -0.15, 0.04)
    return smin(d, b, 0.010)


MR, MC = np.array([0.150, 0.170, 0.114]), np.array([-0.004, -0.004, 0.0])      # the wire front: half sizes and middle
def on_wire(lon, lat, more=0.0):
    r = MR + more
    return MC + np.stack([np.cos(lat) * np.cos(lon) * r[0], np.sin(lat) * r[1], np.cos(lat) * np.sin(lon) * r[2]], -1)
def rim(t):
    c, s = np.cos(t), np.sin(t)
    return 1.72 * np.sign(c) * np.abs(c) ** 0.86, np.where(s > 0, 1.18, 0.98) * np.sign(s) * np.abs(s) ** 0.86


def wire():
    A, R = 72, 22
    t = np.linspace(0, 2 * np.pi, A + 1); k = np.linspace(0, 1, R + 1)
    lon, lat = rim(t)
    v = on_wire(np.outer(k, lon), np.outer(k, lat)).reshape(-1, 3)
    nor = (v - MC) / MR ** 2; nor /= np.linalg.norm(nor, axis=1, keepdims=True)
    f = []
    for i in range(R):
        for j in range(A):
            a = i * (A + 1) + j
            f += [[a, a + 1, a + A + 1], [a + 1, a + A + 2, a + A + 1]]
    f = np.array(f)
    if (np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]) * nor[f[:, 0]]).sum() > 0: f = f[:, ::-1]
    return v.astype(np.float32), nor.astype(np.float32), np.ones((len(v), 4), np.float32), f


def trim(p):
    """the dark edge of the wire, the band behind the head and the little tongue"""
    d = np.full(len(p), 9.0, np.float32)
    t = np.linspace(0, 2 * np.pi, 97)
    pts = on_wire(*rim(t), more=-0.001)
    for i in range(96):
        d = np.minimum(d, rod(p, pts[i], pts[i + 1], 0.0085, 0.0085))
    shell = np.abs((np.sqrt(((p[:, 0] + 0.012) / 0.110) ** 2 + ((p[:, 1] + 0.004) / 0.152) ** 2 + (p[:, 2] / 0.098) ** 2) - 1) * 0.10) - 0.0024
    behind = p[:, 0] + 0.0
    band = np.maximum(np.maximum(shell, np.abs(p[:, 1] - 0.018) - 0.017), behind)
    tongue = np.maximum(np.maximum(shell, np.abs(p[:, 2]) - 0.014), np.maximum(-(p[:, 1] - 0.0), behind - 0.02))
    return np.minimum(d, np.minimum(band, tongue))


def flat(c):
    return lambda v, nor: np.tile(np.array(c), (len(v), 1))


def bib(p):
    """only the cloth under an empty mask, open at the top"""
    q = np.stack([p[:, 0] - 0.018 + 0.10 * (p[:, 1] + 0.12), p[:, 1], p[:, 2]], 1)
    w = noise(p * 14 + 2.0) - 0.5
    b = tube(0, [[-0.205, 0.098, 0.082, 0.010, 0], [-0.19, 0.112, 0.098, 0.008, 0], [-0.13, 0.104, 0.098, 0.004, 0], [-0.075, 0.108, 0.100, 0, 0], [-0.05, 0.108, 0.100, 0, 0]], q, (0.10, 0.2))
    b -= ridge(p[:, 1] * 13 + 0.8 * np.sin(np.arctan2(p[:, 2], p[:, 0]) * 2) + 1.4 * w) * 0.0028 * bell(p[:, 1], -0.15, 0.04)
    return smax(b, -(b + 0.011), 0.003)


def flat_glove(p):
    """an empty fencing glove that lies on its palm, for the RIGHT hand (the thumb is at -z). x = to the fingers, y = up.
    ClubParts.glove() turns it around for the left hand"""
    x, y, z = p[:, 0], p[:, 1] - 0.012, -p[:, 2]
    q = np.stack([x, y, z], 1)
    d = (np.sqrt((x / 0.052) ** 2 + (y / 0.0135) ** 2 + (z / 0.047) ** 2) - 1) * 0.015
    for zz, l, a in ((-0.036, 0.060, -0.16), (-0.013, 0.074, -0.05), (0.011, 0.070, 0.05), (0.034, 0.052, 0.17)):
        d = smin(d, rod(q, (0.030, 0.0, zz * 0.92), (0.045 + l, -0.002 + 0.10 * l, zz + a * l), 0.0125, 0.0095), 0.007)
    d = smin(d, rod(q, (-0.022, 0.0, 0.030), (0.036, 0.001, 0.083), 0.0145, 0.0105), 0.012)
    u = np.clip((-0.035 - x) / 0.155, 0, 1)
    half, thick = 0.036 + 0.026 * u, 0.012 + 0.004 * u
    over = np.maximum(np.maximum(-0.190 - x, x + 0.03), 0)
    cuff = (np.sqrt((z / half) ** 2 + (np.abs(y) / thick) ** 2.6 + (over / 0.010) ** 2) - 1) * thick
    w = noise(p * np.array([22, 10, 22]) + 4) - 0.5
    d = smin(d, cuff, 0.012)
    d -= ridge(x * 26 + 2.4 * w) * 0.0016 * (y > 0) * bell(x, -0.05, 0.05) + 0.0012 * w
    return np.maximum(d, -(y + 0.0115))


def hung_jacket(p):
    """a white jacket on a hook. y = 0 at the collar, it hangs down. x = side, z = front"""
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    ax = np.abs(x)
    w = noise(p * np.array([8, 4, 8]) + 5) - 0.5
    b = tube(0, [[-0.60, 0.185, 0.062, 0, 0], [-0.45, 0.170, 0.066, 0, 0], [-0.30, 0.172, 0.068, 0, 0], [-0.14, 0.178, 0.066, 0, 0], [-0.07, 0.140, 0.055, 0, 0], [-0.02, 0.070, 0.050, 0, 0], [0.025, 0.056, 0.048, 0, 0]], p, (0.05, 0.15))
    b -= ridge(x * 9 + 2.2 * w + 0.4 * y) * 0.007 * np.clip(-y - 0.10, 0, 0.4) * 2.5
    q = np.stack([ax, y, z], 1)
    arm = smin(rod(q, (0.165, -0.10, 0.0), (0.222, -0.36, 0.012), 0.052, 0.046), rod(q, (0.222, -0.36, 0.012), (0.214, -0.60, 0.030), 0.045, 0.036), 0.02)
    arm -= ridge(y * 15 + 2.6 * w + ax * 6) * 0.0045
    return smin(b, arm, 0.03)


stiff = {
    "hand_l": solid(back_hand, (-0.06, -0.06, -0.085), (0.05, 0.19, 0.06), 0.0042, flat([0.80, 0.80, 0.79])),
    "shoe": solid(shoe, (-0.12, -0.10, -0.07), (0.24, 0.05, 0.07), 0.0045, shoe_paint),
    "hood": solid(hood, (-0.15, -0.24, -0.14), (0.17, 0.17, 0.14), 0.0065, flat([0.88, 0.885, 0.88])),
    "bib": solid(bib, (-0.15, -0.24, -0.14), (0.17, 0.0, 0.14), 0.0055, flat([0.88, 0.885, 0.88])),
    "glove_flat": solid(flat_glove, (-0.21, -0.012, -0.11), (0.14, 0.05, 0.08), 0.0042, flat([0.78, 0.775, 0.755])),
    "jacket_hung": solid(hung_jacket, (-0.32, -0.68, -0.12), (0.32, 0.06, 0.14), 0.009, flat([0.88, 0.885, 0.88])),
    "wire": wire(),
    "trim": solid(trim, (-0.15, -0.20, -0.14), (0.18, 0.19, 0.14), 0.0040, flat([0.105, 0.115, 0.135])),
}


a, b, c, g = stiff["wire"]             # the inside of the wire, for an empty mask
stiff["wire_back"] = (a, -b, c, g[:, ::-1])


def write(o, name, v, nor, rgba, top, tw, f):
    o.write(struct.pack("<16s2i", name.encode(), len(v), len(f)))
    for a in (v.astype("<f4"), nor.astype("<f4"), rgba.astype("<f4"), top.astype("<i4"), tw.astype("<f4"), f.astype("<i4")):
        o.write(np.ascontiguousarray(a).tobytes())


with open(sys.argv[2], "wb") as o:
    rgba = np.concatenate([col, ao[:, None]], 1)
    for name, ff in (("suit_seen", f[:split]), ("suit_rest", f[split:])):
        used = np.unique(ff); back = np.zeros(len(v), int); back[used] = np.arange(len(used))
        write(o, name, v[used], nor[used], rgba[used], top[used], tw[used], back[ff])
    for name, (a, b, c, g) in stiff.items():
        write(o, name, a, b, c, np.zeros((len(a), 4)), np.tile([1.0, 0, 0, 0], (len(a), 1)), g)
        print(name, "points", len(a), "faces", len(g))
print("suit: points", len(v), "faces", len(f), "own eyes", split, "shade", ao.min().round(2), ao.mean().round(2))
