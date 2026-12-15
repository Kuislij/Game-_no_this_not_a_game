"""Re-pose the welded Grab3D tabby in millimetres. +Y up, -Z forward.

The source is one watertight-ish scan, with the head looking sideways and
the raised tail curling back on itself. Work on the geometric surface, never
on the hundreds of UV islands independently. Preserve per-corner UVs.
"""

import numpy as np
from scipy import sparse
from scipy.interpolate import CubicSpline, PchipInterpolator
from scipy.spatial import cKDTree
from source import WORK, rotate

EYES = np.array([0.0, 307.0, -287.0])
SCALE = np.array([0.865, 0.9, 0.898])
SOURCE_EYES = np.array([-84.44, 354.5, -225.65])
TORSION = rotate(-56.5)
TAIL = np.array([0.0, 264.0, 188.0])
TAIL_LENGTH = 304.0


def blend(a, b, t):
    return a + (b - a) * t


def ease(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def bell(x):
    return np.exp(-x * x)


def normals(p, f):
    ab = p[f[:, 1]] - p[f[:, 0]]
    ac = p[f[:, 2]] - p[f[:, 0]]
    w = np.cross(ab, ac)
    n = np.stack([np.bincount(f.ravel(), np.repeat(a, 3), minlength=len(p)) for a in w.T], axis=1)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-8)


def graph(p, f):
    e = sparse.coo_matrix(
        (np.ones(f.size), (f.ravel(), np.roll(f, -1, axis=1).ravel())), shape=(len(p), len(p))
    ).tocsr()
    e = e + e.T
    e.data[:] = 1.0
    return sparse.diags(1 / np.maximum(e.sum(1).A1, 1)) @ e


def fair(g, vertices, weight, count):
    # Low-pass only where we changed curvature. Laplacian in the projected
    # tangent plane elsewhere, so the tip of an ear never erodes.
    w = weight[:, None]
    p = vertices.copy()
    for _ in range(count):
        p += (g @ p - p) * w
    return p


def lacing(A, G, start, finish, t, sharp=0.05, stiff=0.0015):
    """Integrate a field of blended differential coordinates across a joint.

    Keep both collars fixed. The free band uses targets for the first
    derivative, not average coordinates of two very different poses.
    """
    mix = t[:, None]
    desired = blend(start, finish, mix)
    free = (t > 0.0) & (t < 1.0)
    if not free.any():
        return desired
    row = G[free, :]
    u, v = row.nonzero()
    w = row.data
    d = (t[free][u] + t[v]) * 0.5
    i = np.where(free)[0][u]
    grad = blend(start[i] - start[v], finish[i] - finish[v], d[:, None])
    rhs = np.stack([np.bincount(u, w * a) for a in grad.T], 1)
    pin = stiff + sharp * (t[free] * 2.0 - 1.0) ** 6
    L = sparse.diags(1.0 + pin) - row[:, free]
    rhs += row[:, ~free] @ desired[~free] + pin[:, None] * desired[free]
    desired[free] = sparse.linalg.spsolve(L.tocsc(), rhs)
    return desired


def torso(A):
    x, y, z = A.T
    # Slim, level back, modest abdominal tuck in front of the haunch.
    waist = bell((z - 37.0) / 58.0)
    hips = bell((z - 113.0) / 57.0)
    ribs = bell((z + 57.0) / 70.0)
    scap = bell((z + 116.0) / 40.0)
    girth = 0.812 - 0.103 * waist + 0.024 * hips + 0.056 * ribs - 0.05 * scap
    axis = 5.8 * bell((z + 30.0) / 105.0)
    X = (x - axis) * girth
    Y = 144 + (y - 130) * (0.791 - 0.020 * waist + 0.045 * hips + 0.03 * scap)
    Y += ease(282, 140, y) * (14 * waist - 10 * scap - 5 * ribs) - 5 * bell(z / 65.0)
    Z = z * 1.193 - 6.0 - 8 * bell((z + 75.0) / 82.0) + 4 * bell((z - 96.0) / 63.0)
    # Compress the chest just above the wrists, not the bridge of the ribs.
    Z += ease(-130, -202, z) * (28 - 7 * ease(210, 330, y))
    Z -= ease(125, 178, z) * 7.0
    return np.column_stack([X, Y, Z])


def limbs(P, A):
    x, y, z = A.T
    for side in (-1, 1):
        for fore in (True, False):
            m = (x * side > 0) & ((z < 0) if fore else (z > 0)) & (y < 216)
            u, h, w = A[m].T
            if fore:
                origin = [-45, -37, -43, -46, -47, -46] if side < 0 else [44, 41, 46, 48, 48, 48]
                source = (
                    [-132, -118, -114, -111, -108, -111]
                    if side < 0
                    else [-140, -129, -123, -119, -115, -113]
                )
                ground = 1.71 if side < 0 else 3.27
                xs = [41, 39, 39, 40, 41, 42]
                zs = [-160, -145, -136, -118, -109, -117]
                height = [0.0, 34.0, 66.0, 100.0, 131.0, 172.0]
                width = [0.87, 0.834, 0.81, 0.808, 0.756, 0.83]
                depth = [0.942, 0.844, 0.815, 0.864, 0.851, 0.84]
                ax = -108.0
            else:
                origin = [-57, -49, -46, -45, -43, -42] if side < 0 else [58, 51, 46, 45, 43, 43]
                source = (
                    [143, 158, 159, 133, 117, 112] if side < 0 else [104, 128, 147, 129, 117, 112]
                )
                ground = 0 if side < 0 else 3.14
                xs = [43, 43, 43, 45, 45, 43]
                zs = [126, 148, 169, 139, 112, 112]
                height = [0.0, 33.0, 72.0, 105.0, 134.0, 172.0]
                width = [0.84, 0.77, 0.795, 0.8, 0.785, 0.83]
                depth = [0.931, 0.824, 0.823, 0.844, 0.908, 0.996]
                ax = 119.0
            knots = [ground, 35, 67, 99, 123, 167]

            def s(values, knots=knots, h=h):
                return PchipInterpolator(knots, values)(np.minimum(h, 167))

            new = np.column_stack(
                (
                    (u - s(origin)) * s(width) + side * s(xs),
                    s(height) + (h - 167).clip(min=0),
                    (w - s(source)) * s(depth) + s(zs),
                )
            )
            # The first metatarsal is behind, not below the knee. Keep height
            # around the hock; avoid changing the length of the pad at floor.
            new[:, 1] = np.maximum(0, (new[:, 1] - 0.92) * (0.954 + 0.046 * ease(0, 20, h)))
            extent = ease(220, 108, h) * ease(113.0, 43.0, abs(w - ax)) * ease(12.0, 38.0, u * side)
            extent = np.maximum(extent, ease(142.0, 88.0, h))
            P[m] = blend(P[m], new, extent[:, None])
    return P


def skull(P, A, G):
    x, y, z = A.T
    h = (A - SOURCE_EYES) @ TORSION.T
    u, v, w = h.T
    # Coordinate from the underside of the neck to the poll. The pins on
    # the chin and the two pinnae travel a full 56.5 degrees.
    t = y - 0.59 * (z + 147.0) - 0.27 * (x + 26.0)
    band = ease(242.0, 348.0, t) * ease(-42.0, -112.0, z)
    chin = ease(275.0, 302.0, y) * ease(64.0, 20.0, w)
    band = np.maximum(band, chin)
    ear = ease(326.0, 354.0, y) * ease(-60.0, -132.0, z)
    band = np.maximum(band, ear)
    band *= ease(77.0, -15.0, z)
    face = h * SCALE
    nose = bell(u / 17.0) * bell((v + 26.0) / 21.0) * ease(12.0, -21.0, w)
    face[:, 2] -= nose * 3.1
    face[:, 1] -= nose * 1.45
    face[:, 0] *= 1.0 + 0.055 * bell((v + 30.0) / 21.0) * ease(47, 12, w)
    face[:, 0] += 2.7 * ease(20, 77, v) * ease(11.0, 52.0, np.abs(u))
    face[:, 1] += 2.8 * ease(39, 75, v)
    face[:, 2] += 4.4 * ease(41, 72, v)
    # Ease the neck to a shallower angle than the high-headed reference.
    face[:, 1] -= ease(18.0, 112.0, w) * 6.0
    face += EYES
    return lacing(A, G, P, face, band, 0.034, 0.00063)


def brush(P, A, G):
    # Arc-length unwrap of the curled tail. A parallel-transport frame
    # keeps individual tabby rings from twisting relative to their neighbours.
    _x, y, z = A.T
    knots = np.array(
        [
            [-6, 256, 156],
            [-12, 281, 170],
            [-19, 306, 181],
            [-26, 332, 193],
            [-33, 356, 202],
            [-40, 385, 214],
            [-44, 416, 219],
            [-43, 437, 217],
            [-39, 454, 210],
            [-31, 467, 196],
            [-18, 477, 177],
            [-13, 479, 168],
            [-4, 482, 151],
            [3, 485, 135],
        ],
        float,
    )
    s = np.r_[0.0, np.cumsum(np.linalg.norm(np.diff(knots, axis=0), axis=-1))]
    curve = CubicSpline(s, knots)
    dist = np.arange(-56.0, s[-1], 0.35)
    line = curve(dist)
    tang = curve(dist, 1)
    tang /= np.linalg.norm(tang, axis=1, keepdims=True)
    U = np.zeros_like(line)
    U[0] = [1, 0, 0]
    for i, t in enumerate(tang):
        a = U[i - 1] if i > 0 else U[0]
        u = a - t * (t @ a)
        U[i] = u / np.linalg.norm(u)
    V = np.cross(tang, U)
    mask = (y > 188) & (z > 76)
    _, near = cKDTree(line).query(A[mask])
    d = A[mask] - line[near]
    arc = dist[near] + (d * tang[near]).sum(-1)
    dx = (d * U[near]).sum(-1)
    dy = (d * V[near]).sum(-1)
    strength = np.zeros_like(y)
    strength[mask] = ease(0, 80, arc) * ease(89.0, 149.0, z[mask])
    t = arc - 24.0
    # Gradually slim towards the dark tip.
    r = blend(0.716, 0.634, ease(30.0, 240.0, t)) - 0.048 * ease(210.0, 245.0, t)
    target = P.copy()
    target[mask] = TAIL + np.column_stack([dx * r, dy * r, t * 1.224])
    return lacing(A, G, P, target, strength, 0.024, 0.0008)


def sculpt():
    raw = np.load(WORK / "input.npz")
    A, _ix, inv = np.unique(raw["A"], axis=0, return_index=True, return_inverse=True)
    tri = raw["f"]
    F = inv.ravel()[tri].astype(np.int32)
    G = graph(A, F)
    P = torso(A)
    P = limbs(P, A)
    P = skull(P, A, G)
    P = brush(P, A, G)
    x, y, z = P.T
    face = ease(-180, -238, z) * ease(207.0, 265.0, y)
    # Blend folds at the neck and tail junction before retopology.
    w = np.maximum(
        ease(194, 242, y) * ease(-53, -141, z) * (1 - face), ease(175, 256, y) * ease(96, 180, z)
    )
    P = fair(G, P, (1.0 - face) * 0.19 + 0.38 * w, 8)
    np.savez(WORK / "sculpt.npz", p=P, f=F, uv=raw["t"][tri], orig=A)
    print(P.shape, F.shape, "bounds / mm", np.round([P.min(0), P.max(0)], 2))
    print(
        "floor",
        [
            (round(a[:, 1].min(), 2))
            for s in (-1, 1)
            for t in (-1, 1)
            if len(a := P[(s * x > 0) & (t * z > 0)])
        ],
    )


if __name__ == "__main__":
    sculpt()
