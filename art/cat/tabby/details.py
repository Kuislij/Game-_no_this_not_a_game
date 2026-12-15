"""Braid in contact with the actual neck, whisker pads and chest probes."""

import math

import numpy as np
from mathutils.bvhtree import BVHTree
from scipy.spatial.transform import Rotation
from sculpt import blend, ease
from skeleton import strongest
from source import ASSET

EYELET = np.array([32.4, 15.25, 0.0])
REST_TILT = -0.365
SIZE = 0.814
CENTER = np.array([0.0, 196.0, -233.0])


def unit(v):
    return v / max(1e-8, np.linalg.norm(v))


class Surface:
    def __init__(self, p, f, order, values, names):
        self.bvh = BVHTree.FromPolygons(p.tolist(), f.tolist(), all_triangles=True)
        self.p = p
        self.f = f
        self.names = names
        self.w = np.zeros((len(p), len(names)))
        np.put_along_axis(self.w, order, values, axis=1)

    def ray(self, o, d):
        p, n, i, _dist = self.bvh.ray_cast(o, d)
        if p is None:
            raise ValueError((o, d))
        face = self.f[i]
        a, b, c = self.p[face]
        p = np.array(p)
        n = np.array(n)
        k, third = np.linalg.lstsq(np.stack([b - a, c - a], axis=-1), p - a, rcond=None)[0]
        w = np.array([1 - k - third, k, third]) @ self.w[face]
        w[w < 0.001] = 0
        return p, n, w / w.sum()

    def pin(self, name):
        a = np.zeros(len(self.names))
        a[self.names.index(name)] = 1.0
        return a


class Strokes:
    def __init__(self):
        self.xyz = []
        self.indices = []
        self.uv = []
        self.skin = []

    def tube(self, line, weight, thickness, sides=8):
        line = np.array(line)
        arc = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line, axis=0), axis=1))]
        t = np.gradient(line, axis=0)
        t /= np.linalg.norm(t, axis=1)[:, None]
        first = len(self.xyz)
        width = np.array([0.0, 1.0, 0.0]) if abs(t[0, 1]) < 0.9 else np.array([0.0, 0.0, 1.0])
        for i, k in enumerate(t):
            width = unit(width - k * (k @ width))
            across = np.cross(k, width)
            for j in range(sides):
                angle = 2 * math.pi * j / sides
                self.xyz.append(
                    line[i] + thickness[i] * (math.cos(angle) * width + math.sin(angle) * across)
                )
                self.skin.append(weight[i])
                if i == 0:
                    continue
                a = first + (i - 1) * sides + j
                b = first + (i - 1) * sides + (j + 1) % sides
                c = a + sides
                d = b + sides
                self.indices.extend([[a, b, c], [c, b, d]])
                ak = arc[i - 1] / arc[-1]
                end = arc[i] / arc[-1]
                j0 = j / sides
                j1 = (j + 1) / sides
                self.uv.extend([[[ak, j0], [ak, j1], [end, j0]], [[end, j0], [ak, j1], [end, j1]]])

    def data(self):
        order, v = strongest(np.asarray(self.skin))
        return np.array(self.xyz), np.array(self.indices), np.array(self.uv), order, v


def cord(surface):
    arc = []
    factors = []
    center = np.array([0.0, 256.0, -190.0])
    dorsal = unit(np.array([0.0, 0.813, 0.582]))
    for angle in np.linspace(-2.154, 2.154, 89):
        r = np.array([np.sin(angle), 0.0, 0.0]) + dorsal * np.cos(angle)
        p, _n, w = surface.ray(center, r)
        arc.append(p + r * 2.35)
        factors.append(w)
    line = ndi_smooth(np.asarray(arc))
    pinned = surface.pin("Finder")
    strands = Strokes()
    for s, k in [(-1, 0), (1, -1)]:
        a = line[k]
        goal = CENTER + Rotation.from_rotvec([REST_TILT, 0.0, 0.0]).apply(EYELET * [s, 1, 1]) * SIZE
        b = a + np.array([-s * 1.0, -12.0, -8.0])
        c = goal + np.array([s * 6.0, 8.5, -1.7])
        t = np.linspace(0, 1, 17)[:, None]
        pts = a * (1 - t) ** 3 + 3 * b * t * (1 - t) ** 2 + 3 * c * t * t * (1 - t) + goal * t**3
        w = blend(factors[k][None, :], pinned[None, :], t)
        if s < 0:
            line = np.concatenate([pts[:0:-1], line])
            factors = np.concatenate([w[:0:-1], factors])
        else:
            line = np.concatenate([line, pts[1:]])
            factors = np.concatenate([factors, w[1:]])
    radius = np.full(len(line), 1.72)
    radius[:4] = [1.66, 1.98, 2.01, 2.03]
    radius[-4:] = radius[:4][::-1]
    strands.tube(line, factors, radius, 10)
    return strands.data()


def ndi_smooth(arc):
    from scipy.ndimage import gaussian_filter1d

    return gaussian_filter1d(arc, 0.94, axis=0, mode="nearest")


def muzzle(surface):
    hairs = Strokes()
    rng = np.random.default_rng(746)
    head = surface.pin("Head")
    for s in (-1, 1):
        whisker = surface.pin("Fan.R" if s > 0 else "Fan.L")
        # Staggered rows, tapered from the socket. At normal camera
        # distance only the longer, pale vibrissae survive MSAA.
        follicles = [
            (11.9, 276.0, 49.0, -21.0),
            (17.2, 276.0, 57.0, -15.0),
            (21.0, 277.0, 53.0, -8.0),
            (13.7, 279.0, 58.0, -10.0),
            (19.0, 280.0, 62.0, -4.0),
            (22.0, 279.0, 61.0, 1.0),
            (13.0, 282.0, 53.0, -2.0),
            (17.0, 282.5, 60.0, 3.5),
            (20.0, 284.0, 58.0, 9.0),
        ]
        for x, y, reach, lift in follicles:
            o, n, _ = surface.ray([s * x, y, -346], [0.0, 0.0, 1.0])
            o -= n * 0.42
            tip = o + [s * reach, lift + rng.uniform(-1.1, 1.1), rng.uniform(-1.0, 8.0)]
            forward = rng.uniform(13.0, 23.0)
            a = o + [s * 13, lift * 0.23 + rng.uniform(1.0, 4.0), -forward * 0.52]
            b = o + [s * reach * 0.68, lift * 0.51 + 4.0, -forward * 0.86]
            t = np.linspace(0, 1, 12)[:, None]
            pts = o * (1 - t) ** 3 + 3 * a * t * (1 - t) ** 2 + 3 * b * t * t * (1 - t) + tip * t**3
            w = blend(head[None, :], whisker[None, :], ease(0, 0.45, t))
            hairs.tube(pts, w, 0.14 * (1.0 - t[:, 0]) ** 0.8 + 0.017, 5)
        for k in range(2):
            o, n, _ = surface.ray([s * (24.0 + 4 * k), 322.0 - 3 * k, -335], [0.0, 0.0, 1.0])
            t = np.linspace(0, 1, 11)[:, None]
            pts = (
                o
                - 0.46 * n
                + t * np.array([s * (12.0 + 5 * k), 34.0 - 4 * k, -15.0])
                + t * t * np.array([s * 6, -5, 18.0])
            )
            hairs.tube(
                pts, np.repeat(head[None, :], len(t), axis=0), 0.104 * (1.0 - t[:, 0]) + 0.014, 5
            )
    return hairs.data()


def gauges(surface):
    # Sparse surface samples in the shadow of the case. Each probe moves
    # with the same weighted bones as the coat directly beneath it.
    probes = []
    for y in range(168, 237, 6):
        for x in range(-20, 21, 10):
            p, _, w = surface.ray([x, y, -292], [0.0, 0.0, 1.0])
            use = np.flatnonzero(w > 0.001)
            names = ",".join('"' + surface.names[i] + '"' for i in use)
            weights = ",".join(f"{w[i] / w[use].sum():.7f}" for i in use)
            coords = ", ".join(f"{n:.7f}" for n in p * 0.001)
            probes.append(f"\t[Vector3({coords}),[{names}],[{weights}]]")
    text = "extends RefCounted\n## Generated by art/cat/tabby/details.py from the skinned chest.\n"
    text += "const POINTS:=[\n" + ",\n".join(probes) + "\n]\n"
    (ASSET / "gauges.gd").write_text(text, encoding="utf-8")
