"""Eight individual visitors within reach of the cat. Units in metres.

Build with Blender 4.5 in factory mode after art/stands/mh_assets.py.
In construction space +Z is the front of the garment, +X the left side.
Each person is one skinned draw, using the existing HM08 face and skeleton.
"""

import math
import sys
from dataclasses import dataclass
from math import cos, exp, pi, sin
from pathlib import Path

import bpy
import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
bpy.ops.wm.read_factory_settings(use_empty=True)
import people as p
from people import (
    COAT,
    DENIM,
    HAIR,
    METAL,
    SHOE,
    WOOL,
    col,
    drop,
    ring,
    section,
    smooth,
    surf,
    tube,
)

A = np.asarray
T = 2 * pi
steps = np.linspace


@dataclass
class Look:
    guest: int
    kind: int
    size: float
    hem: float
    palette: str
    hat: str
    cut: str
    carry: float
    boot: float = 0.0
    tucked: bool = False

    def __post_init__(self):
        # Main cloth, lapel or yoke, scarf, hat, trousers, gloves, metal.
        fields = ["ink", "trim", "wrap", "cap", "trouser", "glove", "accent"]
        for name, value in zip(fields, self.palette.split(), strict=True):
            setattr(self, name, col(value))
        self.woman = p.FEMALE[self.kind]
        self.padded = self.cut in ("down", "sport", "long_down")
        self.tucked = self.guest in (37, 42, 44, 54)
        self.bag = self.guest in (37, 48)
        self.held = self.guest in (37, 39, 44)
        self.edge = self.guest in (37, 39, 42, 47)


CAST = [
    Look(
        37,
        2,
        0.945,
        0.595,
        "c8a47a 905337 893941 873337 4f3946 602f30 c9a166",
        "beret",
        "swing",
        0.68,
    ),
    Look(
        39,
        1,
        1.052,
        0.699,
        "314859 24323e b85b3c 3c4041 514f50 583830 c09354",
        "peak",
        "pea",
        0.47,
    ),
    Look(
        42,
        0,
        0.931,
        0.413,
        "a12935 7d1d2c f2c99e 602936 483541 612036 cca06a",
        "rib",
        "wrap",
        0.78,
    ),
    Look(
        44,
        5,
        0.979,
        0.736,
        "43658c 263a5b a73f4e e2b269 54566a a33948 c5c9d2",
        "pom",
        "down",
        0.35,
    ),
    Look(
        47,
        4,
        1.116,
        0.538,
        "a17b5b 644432 426773 51413b 514843 4b2b21 be9461",
        "brim",
        "wool",
        0.70,
    ),
    Look(
        48,
        1,
        1.031,
        0.648,
        "374e6a 2b3d56 914431 475762 405e7a 883e34 b2874a",
        "dock",
        "parka",
        0.52,
    ),
    Look(
        54,
        5,
        0.924,
        0.564,
        "296055 173938 d98c51 537956 483a45 a47b50 bda070",
        "bobble",
        "long_down",
        0.73,
    ),
    Look(
        69,
        3,
        0.999,
        0.822,
        "c68531 483c37 364355 303441 465145 313238 b89e71",
        "turnup",
        "sport",
        0.20,
    ),
]


def rounded(center, radius, depth, width, colour, material=COAT, segments=32):
    ring(center, radius, depth, width, colour, material, segments)


def rim(points, w, ink, kind=COAT, n=5):
    tube(list(points) + [points[0]], w, ink, kind, n)


def stud(at, r, colour, kind=METAL):
    drop(at, (r, r, r * 0.44), colour, kind, 11, 5)


def cap(look):
    ink = look.cap
    style = look.hat
    if style == "beret":
        p.beret(look.kind)
        drop((-0.088, 0.231, 0.086), (0.012, 0.012, 0.007), look.accent, METAL)
        return
    if style in ("brim", "peak"):
        gentleman = style == "brim"
        if gentleman:
            rim_profile = [
                (0.183, 0.082, 0.115),
                (0.177, 0.133, 0.154),
                (0.182, 0.147, 0.162),
                (0.188, 0.146, 0.161),
                (0.191, 0.096, 0.118),
                (0.202, 0.091, 0.115),
                (0.226, 0.093, 0.113),
                (0.269, 0.091, 0.108),
                (0.283, 0.083, 0.101),
                (0.287, 0.073, 0.085),
                (0.272, 0.051, 0.056),
                (0.268, 0.003, 0.003),
            ]
        else:
            rim_profile = [
                (0.171, 0.085, 0.107),
                (0.179, 0.093, 0.115),
                (0.185, 0.103, 0.119),
                (0.196, 0.112, 0.129),
                (0.217, 0.116, 0.14),
                (0.241, 0.094, 0.116),
                (0.264, 0.066, 0.089),
                (0.272, 0.033, 0.046),
                (0.275, 0.0005, 0.001),
            ]
        rows = []
        for y, w, d in rim_profile:
            row = []
            for t in np.arange(48) * T / 48:
                pitch = 0.023 * cos(t) if not gentleman else 0.018 * cos(t)
                sag = (
                    (-0.019 * cos(t) + 0.004 * sin(3 * t)) * smooth(0.186, 0.267, y)
                    if not gentleman and y > 0.2
                    else 0.0
                )
                row.append(
                    [w * sin(t), y + 0.009 * sin(t) + pitch + sag, d * cos(t) - 0.006]
                )
            rows.append(row)
        surf(rows, ink, WOOL)
        if gentleman:
            surf(
                [np.array(row) * [1.024, 1.0, 1.024] for row in rows[5:7]],
                ink * 0.49,
                SHOE,
            )
            rim(rows[2], 0.002, ink * 0.68)
            drop((0.085, 0.229, 0.045), (0.006, 0.013, 0.011), look.accent, METAL)
        else:
            visor = []
            for s in np.linspace(0, 1, 6):
                visor.append(
                    [
                        [
                            0.082 * sin(t),
                            0.191 + 0.011 * cos(t) - 0.016 * s,
                            (0.098 + 0.052 * s) * cos(t) + 0.01,
                        ]
                        for t in steps(-1.28, 1.28, 20)
                    ]
                )
            # A folded, tapered peak.
            for j, row in enumerate(visor):
                visor[j] = row + [[x, y - 0.005, z] for x, y, z in reversed(row)]
            surf(visor, ink * 0.88, WOOL)
            rim(visor[-1], 0.0018, ink * 0.49)
            for k in (0, 8, 16, 24, 32, 40):
                tube([row[k] for row in rows[3:]], 0.0015, ink * 0.78, WOOL, 4)
        return
    # Different ribbing, rolled cuffs, tilt and fall, all under the same rig.
    tall = {"rib": 0.031, "pom": 0.009, "bobble": 0.0, "dock": -0.015, "turnup": 0.022}[
        style
    ]
    brim = {
        "rib": 0.049,
        "pom": 0.029,
        "bobble": 0.038,
        "dock": 0.042,
        "turnup": 0.058,
    }[style]
    rows = []
    colors = []
    for j in range(24):
        q = j / 23
        y = (0.15 if style in ("bobble", "pom") else 0.158) + 0.145 * q
        roll = smooth(0.0, 0.011, 0.152 * q) * (
            1.0 - smooth(brim - 0.008, brim, 0.152 * q)
        )
        radius = math.sqrt(max(0.0001, 1.0 - max(0.0, (q - 0.396) / 0.605) ** 2))
        row = []
        pig = []
        for t in np.arange(80) * T / 80:
            rib = cos(31 * t + q * 0.5)
            trim_fit = (
                (0.015 if style == "pom" else 0.009)
                * max(0.0, -cos(t))
                * (1 - smooth(0.16, 0.42, q))
            )
            d = (
                0.102
                + 0.009 * roll
                + 0.00165 * rib
                + 0.0027 * sin(3 * t + q)
                - trim_fit
            ) * radius
            row.append(
                [
                    (d + 0.001) * sin(t) + tall * q * q,
                    y
                    + 0.031 * cos(t) * (1.0 - q * q)
                    + tall * q * q
                    + 0.004 * sin(2 * t + q * 7.0) * radius,
                    1.235 * d * cos(t) + 0.004 - 0.045 * q * q,
                ]
            )
            stripe = 1.0 if style != "turnup" or j not in (6, 8) else 1.65
            pig.append(ink * (0.959 + 0.12 * roll + 0.089 * rib) * stripe)
        rows.append(row)
        colors.append(pig)
    surf(rows, colors, WOOL)
    edge = A(rows[0])
    lip = edge * [0.938, 1.0, 0.945] + [0, -0.002, 0]
    lining = edge * [0.65, 1.0, 0.615] + [0, 0.013, 0]
    surf([edge, lip, lining], ink * 0.63, WOOL)
    rim(edge, 0.00195, ink * 0.86, WOOL, 4)
    k = int(brim / 0.144 * 23)
    rim(rows[k], 0.0032, ink * 0.79, WOOL)
    if style in ("bobble", "pom"):
        seed = np.random.default_rng(look.guest)
        pin = A([tall, 0.323 + tall, -0.041])
        drop(pin, (0.038, 0.042, 0.038), ink * 0.96, WOOL, 18, 10)
        for i in range(140):
            v = seed.normal(size=3)
            v /= np.linalg.norm(v)
            tip = pin + seed.uniform(0.041, 0.052) * v + seed.normal(0.0, 0.003, 3)
            tube(
                [pin + 0.032 * v, pin + 0.039 * v, tip],
                [0.007, 0.006, 0.0007],
                ink * (0.88 + 0.34 * seed.random()),
                WOOL,
                4,
            )
    else:
        pos = A(rows[max(3, k // 2)][9])
        drop(pos, (0.013, 0.011, 0.01), look.trim, SHOE)
        drop(pos + [0.007, 0, 0.006], (0.005, 0.005, 0.004), look.accent)
    if style == "rib":
        # A low plait, falling along the shoulder below the scarf.
        p.zone = "Plait"
        for k in range(3):
            path = []
            for u in steps(0, 1, 44):
                angle = 25 * u + k * T / 3
                path.append(
                    [
                        0.036 + 0.065 * sin(u * 2.7) + 0.008 * cos(angle),
                        0.143 - 0.32 * u,
                        -0.091 - 0.105 * smooth(0.0, 0.54, u) + 0.0074 * sin(angle),
                    ]
                )
            tube(
                path,
                steps(0.014, 0.007, 44),
                col("703c31") * (0.73 + 0.174 * k),
                HAIR,
                7,
            )
        drop(path[-1], (0.019, 0.011, 0.019), look.accent, WOOL)
        for k in range(8):
            tube(
                [
                    path[-1],
                    A(path[-1]) + [0.006 * cos(k), -0.019, 0.006 * sin(k)],
                    A(path[-1]) + [0.013 * cos(k), -0.049, 0.015 * sin(k)],
                ],
                [0.006, 0.007, 0.0008],
                col("703c31") * (0.72 + 0.05 * k),
                HAIR,
                5,
            )
        p.zone = "Head"
    if style == "bobble":
        # The green cap has a folded fleece lining covering the ears.
        for sign in (-1, 1):
            drop(
                (0.081 * sign, 0.14, 0.006),
                (0.018, 0.046, 0.048),
                ink * 0.72,
                WOOL,
                20,
                10,
            )
            drop(
                (0.09 * sign, 0.131, 0.004),
                (0.015, 0.033, 0.036),
                ink * 0.98,
                WOOL,
                18,
                10,
            )
        rim(rows[k - 2], 0.0021, look.accent, WOOL)
    if style in ("bobble", "pom", "rib"):
        for sign in (-1, 1):
            for i in range(6):
                curl = sign * (0.05 + 0.002 * i)
                h = 0.017 * sin(0.831 * i + look.guest)
                path = []
                for b in steps(0, 1, 14):
                    path.append(
                        [
                            curl * (1.0 - b)
                            + sign * b * (0.067 + 0.01 * cos(3 * b + i))
                            + 0.003 * sin(4 * b + i),
                            0.198 - b * (0.087 + 0.007 * cos(i * 2)) + h * 0.42,
                            0.062 - 0.031 * b + 0.016 * cos(5.1 * b + i * 0.32),
                        ]
                    )
                tube(
                    path,
                    steps(0.006, 0.00087, 14),
                    col(p.HAIR_TONE[look.kind]) * (0.78 + 0.38 * sin(i)),
                    HAIR,
                    5,
                )


class Cut:
    def __init__(self, l):
        self.l = l
        self.n = 64
        skirt = l.hem < 0.62
        belt = l.guest in (37, 42)
        # Neck, shoulder, and front depths are independent of back length.
        # The swing coat opens wider from the hips than the heavier guard coat.
        hem = {
            37: (0.308, 0.221),
            39: (0.240, 0.173),
            42: (0.327, 0.238),
            44: (0.228, 0.161),
            47: (0.263, 0.188),
            48: (0.244, 0.185),
            54: (0.262, 0.186),
            69: (0.218, 0.156),
        }[l.guest]
        self.coords = [
            (l.hem, *hem, -0.016),
            (0.853, 0.237 if skirt else 0.229, 0.173, -0.012),
            (0.923, 0.216, 0.162, -0.009),
            (0.996, 0.185 if belt else 0.209, 0.148, 0.002),
            (1.037, 0.174 if belt else 0.201, 0.136 if belt else 0.145, 0.003),
            (1.080, 0.185 if belt else 0.204, 0.146, 0.006),
            (1.159, 0.183 if l.woman else 0.211, 0.142, 0.004),
            (1.239, 0.192 if l.woman else 0.215, 0.155, 0.008),
            (1.301, 0.202 if l.woman else 0.224, 0.161, 0.011),
            (1.384, 0.217, 0.141, 0.003),
            (1.422, 0.201, 0.131, -0.001),
            (1.444, 0.141, 0.105, 0.0),
            (1.458, 0.089, 0.073, 0.0),
            (1.47, 0.063, 0.061, 0.0),
        ]
        self.width = {
            37: 0.93,
            39: 1.04,
            42: 0.92,
            44: 0.97,
            47: 1.05,
            48: 1.02,
            54: 0.982,
            69: 1.01,
        }[l.guest]
        self.quilt = {"down": 0.126, "sport": 0.165, "long_down": 0.093}.get(l.cut, 0.0)
        self.bias = 0.013 if l.padded else 0.004 if l.cut == "parka" else 0.0

    def fold(self, t, y):
        v = self.quilt
        if not v:
            return 0.0
        angle = (0.021 if self.l.cut == "sport" else 0.058) * abs(sin(t))
        cycle = abs(
            ((y - self.l.hem + angle + 0.01 * sin(2 * t + y * 13) + 0.015) / v + 0.5)
            % 1
            - 0.5
        )
        # Pinched quilt seams open into sprung, irregular baffles.
        return (
            0.158
            * v
            * (0.53 - exp(-56 * cycle**2) + 0.13 * sin(pi * cycle))
            * (0.93 + 0.126 * cos(6 * t + y * 8))
        )

    def overlap(self, y):
        l = self.l
        c = {37: -0.13, 42: -0.385, 39: -0.401, 47: -0.375}.get(l.guest, 0.0)
        loose = 1.0 - smooth(l.hem, 1.0, y)
        return (
            c
            + (0.156 if l.guest == 42 else 0.065) * loose
            + 0.019 * sin(y * 13 + l.kind)
        )

    def at(self, t, y, lift=0):
        l = self.l
        rx, rz, d = p.profile(self.coords, y)
        fall = 1.0 - smooth(l.hem, 1.02, y)
        # Cut panels nip into the belt, then hang in weighted ridges. Folds
        # run from the waist darts to the edge, with broad calm areas between.
        twill = 0.0023 * cos(6 * t + 10 * y + l.guest) + 0.0019 * sin(11 * t - 21 * y)
        skirt = 1.0 - smooth(0.95, 1.074, y)
        phase = 9 * t + 1.6 * fall + 0.39 * l.guest + 0.42 * cos(3 * t + y * 9)
        gathers = (
            0.013 * cos(phase)
            + 0.006 * sin(2 * phase + 1.16)
            + 0.009 * cos(5 * t - 1.6 * fall)
        )
        gathers *= (0.235 + 0.891 * fall) * skirt
        if l.guest in (37, 42):
            gathers *= 1.33
        elif l.guest in (39, 47):
            gathers *= 0.65
        else:
            gathers *= 0.37
        # Two long folds under the blades flow into the vent and a pair
        # of side darts. The parka's cords collect the canvas at its waist.
        back = max(0.0, -cos(t))
        yoke = max(0.0, 1.0 - ((y - 1.026) / 0.344) ** 2)
        if not l.padded:
            pinch = 0.021 if l.guest == 48 else 0.012
            gathers += (
                back
                * yoke
                * (0.0081 * cos(9 * t + 2.01 * y) + 0.0054 * sin(13 * t - 4.1 * y))
            )
            gathers += (
                back
                * (1.0 - smooth(0.78, 1.08, y))
                * (pinch * cos(10 * t + 2 * fall) + 0.008 * cos(6 * t - 1.321 * fall))
            )
            gathers += (
                back
                * 0.0058
                * sin(37 * y + 4.0 * sin(2 * t))
                * exp(-(((y - 1.174) / 0.15) ** 2))
            )
        if l.guest == 48:
            gathers -= 0.008 * exp(-(((y - 1.002) / 0.059) ** 2))
        # Compression from belt, armholes and the pair of pocket welts.
        waist = y - 1.041 + 0.015 * sin(2 * t) - 0.026 * cos(3 * t + l.guest)
        pocket = y - 0.928 - 0.072 * sin(t * 3 + l.kind)
        tension = 0.0048 * cos(waist * 86 - 0.8 * sin(t)) * exp(-((waist / 0.109) ** 2))
        tension += 0.006 * sin(pocket * 46 + 2 * t) * exp(-((pocket / 0.114) ** 2))
        tension += (
            0.009
            * sin(73 * y + 7 * t)
            * exp(-(((y - 1.284 + 0.092 * cos(t)) / 0.106) ** 2))
            * sin(t) ** 4
        )
        if l.padded:
            tension *= 0.51
        # More room through chest, under collar and across the blades.
        thickness = (
            (0.018 if l.woman else 0.008)
            * exp(-(((y - 1.29) / 0.094) ** 2))
            * max(0.0, cos(t)) ** 3
        )
        thickness += 0.008 * exp(-(((y - 1.31) / 0.089) ** 2)) * max(0.0, -cos(t))
        pleat = twill + gathers + tension + self.fold(t, y) + thickness
        if l.edge:
            overlap = self.overlap(y)
            gap = (t - overlap + pi) % T - pi
            pleat += 0.012 * exp(-(((gap - 0.118) / 0.166) ** 2)) - 0.007 * exp(
                -(((gap + 0.068) / 0.091) ** 2)
            )
            pleat += (
                0.0048
                * exp(-(((abs(gap) - 0.329) / 0.179) ** 2))
                * cos(51 * y + 2.7 * gap)
            )
        h = (
            y
            + 0.005 * cos(3 * t - 10 * y)
            + 0.014 * fall * sin(4 * t + 0.353 * l.guest)
        )
        if l.cut == "parka":
            h -= 0.074 * fall * max(0.0, -cos(t)) ** 3
        elif l.guest in (37, 42):
            h += fall * (0.023 * sin(t + 0.04) + 0.013 * cos(t))
        elif l.padded:
            h -= 0.021 * fall * max(0.0, -cos(t))
        else:
            h += 0.016 * fall * cos(t)
        shift = (pleat + self.bias + lift) * (1.0 - 0.91 * smooth(1.418, 1.46, y))
        return np.array(
            [self.width * (rx + shift) * sin(t), h, d + (rz + shift) * cos(t)]
        )

    def cord(self, angle, lo, hi, r, ink, lift=0.002, kind=COAT):
        tube([self.at(angle, y, lift) for y in steps(lo, hi, 48)], r, ink, kind, 5)

    def lapel(self, side):
        """Tailored notch, horn-buttoned double fronts or high folded revers."""
        l = self.l
        # The right front turns out over the left, above the fastening.
        low = {37: 1.05, 42: 1.051, 39: 1.157, 47: 1.128}[l.guest]
        crossover = {37: 0.11, 42: 0.32, 39: 0.355, 47: 0.255}[l.guest]
        peak = {37: 0.58, 42: 0.74, 39: 0.91, 47: 0.86}[l.guest]
        silhouette = [
            (low, -crossover, -crossover + 0.014),
            (low + 0.037, -crossover * 0.80, -crossover * 0.49),
            (1.284, -0.014, 0.487 if l.guest == 39 else 0.439),
            (1.317, 0.029, peak * 0.88),
            (1.344, 0.062, peak),
            (1.356, 0.081, peak * 0.709),
            (1.370, 0.089, peak * 1.029),
            (1.404, 0.125, peak * 0.91),
            (1.437, 0.201, 0.71),
            (1.462, 0.329, 0.575),
        ]
        if l.guest == 42:
            silhouette[4:7] = [
                (1.332, 0.042, 0.717),
                (1.365, 0.076, 0.778),
                (1.389, 0.106, 0.776),
            ]
        if side < 0:
            silhouette = [
                (max(y, low + 0.068) + 0.059 * (y - low), max(0.0, x), max(0.04, z))
                for y, x, z in silhouette
            ]
        rows = []
        for i, ((u0, x0, z0), (u1, x1, z1)) in enumerate(
            zip(silhouette, silhouette[1:])
        ):
            for f in steps(0, 1, max(2, round((u1 - u0) * 60)), endpoint=False):
                y = u0 + (u1 - u0) * f
                left = x0 + (x1 - x0) * f
                right = z0 + (z1 - z0) * f
                row = []
                for b in np.arange(20) * T / 20:
                    k = 0.5 + 0.5 * sin(b)
                    lift = (
                        0.009
                        + 0.006 * cos(b)
                        + (0.012 + 0.012 * k) * sin(pi * k) ** 0.8
                    )
                    lift += 0.006 * (1.0 - smooth(1.26, 1.33, y)) if side > 0 else 0.0
                    row.append(self.at(side * (left * (1.0 - k) + right * k), y, lift))
                rows.append(row)
        shade = l.trim if l.guest == 47 else l.ink * 1.09
        surf(rows, shade, COAT)
        tube([q[5] for q in rows], 0.0024, shade * 0.69, COAT, 5)
        tube([q[4] for q in rows], 0.0012, shade * 1.12, COAT, 4)
        if l.guest == 37 and side > 0:
            pos = A(rows[-6][1])
            for i in range(6):
                a = i * T / 6
                stud(pos + [0.012 * sin(a), 0.011 * cos(a), 0], 0.0078, l.wrap)
            stud(pos + [0, 0, 0.005], 0.007, l.accent)
        if l.guest == 39 and side == 1:
            line = [self.at(v, 1.341, 0.027) for v in steps(0.481, 0.594, 7)]
            tube(line, 0.0023, l.ink * 0.36, COAT, 5)
            tube(A(line) + [0.0, 0.0036, 0.0], 0.0019, l.ink * 1.31, COAT, 5)

    def facing(self):
        l = self.l
        # The turned-in facing has its own layer and casts its own shadow,
        # even down at the lower corner in the cat's eyeline.
        rows = []
        hi = {39: 1.174, 47: 1.154, 37: 1.081, 42: 1.063}.get(l.guest, 1.424)
        n = 51 if l.edge else 82
        for y in steps(l.hem + 0.002, hi, n):
            centre = self.overlap(y) if l.edge else -0.077
            row = []
            for u, h in [
                (-0.024, 0.002),
                (-0.019, 0.009),
                (-0.009, 0.013),
                (0.021, 0.015),
                (0.064, 0.012),
                (0.119, 0.011),
                (0.161, 0.008),
                (0.168, 0.003),
                (0.14, -0.003),
                (0.07, -0.005),
                (0.0, -0.005),
            ]:
                row.append(self.at(centre + u, y, h))
            rows.append(row)
        surf(rows, l.ink * (1.025 if l.edge else 0.82), COAT)
        tube([q[1] for q in rows], 0.0022, l.ink * 0.72, COAT, 5)
        tube([q[3] for q in rows], 0.00095, l.ink * 1.21, COAT, 4)
        if not l.edge:
            tube([q[4] for q in rows], 0.0032, l.accent, METAL, 5)
            tube([q[6] for q in rows], 0.0024, l.ink * 1.19, COAT, 4)

    def button(self, t, y):
        l = self.l
        if t < 0.1:
            t = self.overlap(y) + 0.078
        pt = self.at(t, y, 0.021 if t < 0.1 else 0.007)
        r = 0.0147 if l.guest in (39, 47) else 0.0128
        brass = l.guest == 42
        ink = l.accent if brass else col("392a24" if l.guest == 47 else "2c2525")
        material = METAL if brass else SHOE
        cx = A([cos(t), 0, -sin(t)])
        cz = A([sin(t), 0, cos(t)])
        cy = A([0, 1, 0])

        def at(x, y, z):
            return pt + cx * x * r + cy * y * r + cz * z

        tube([at(-1.15, 0, -0.006), at(1.22, 0, -0.006)], 0.0024, l.ink * 0.39, COAT, 5)
        rings = []
        for k, d in [
            (0.2, -0.01),
            (0.91, -0.002),
            (1.0, 0.001),
            (0.973, 0.006),
            (0.881, 0.008),
            (0.724, 0.007),
            (0.66, 0.004),
            (0.01, 0.004),
        ]:
            rings.append(
                [at(k * cos(q), k * sin(q), d) for q in np.arange(16) * T / 16]
            )
        surf(rings, ink, material)
        rim(
            rings[4],
            0.0011,
            l.accent * 0.81 if l.guest != 39 else ink * 1.73,
            material,
            5,
        )
        for s in (-1, 1):
            tube(
                [at(0.22 * s, -0.227, 0.004), at(0.22 * s, 0.227, 0.004)],
                0.00146,
                l.trim * 1.41,
                WOOL,
                4,
            )

    def belt(self):
        l = self.l
        # Folded wool sash, with a tucked knot and two differently hanging ends.
        base = l.trim if l.guest == 37 else l.ink * 0.86
        bands = []
        for u in (-1.0, -0.91, -0.63, 0.02, 0.56, 0.91, 1.0):
            bands.append(
                [
                    self.at(
                        a,
                        1.025 + 0.034 * u + 0.013 * sin(2 * a + l.guest),
                        0.015 + 0.009 * (1.0 - u * u),
                    )
                    for a in np.arange(64) * T / 64
                ]
            )
        surf(bands, base, COAT)
        for k in (0, -1):
            rim(bands[k], 0.0034, base * 0.69)
        for s in [-1, 1]:
            pos = [self.at(s * 1.124, y, 0.031) for y in steps(0.974, 1.082, 9)]
            tube(pos, 0.0085, l.ink)
        center = -0.521 if l.guest == 42 else 0.442
        length = 0.296 if l.guest == 42 else 0.173
        turn = 1 if l.guest == 42 else -1
        for k in (0, 1):
            rows = []
            for u in steps(0, 1, 22):
                a = center + turn * (0.094 if k else -0.194) * u + 0.035 * sin(4.1 * u)
                y = 1.03 - u * length * (1.0 - 0.236 * k)
                rows.append(
                    [
                        self.at(
                            a + 0.116 * sin(b),
                            y + 0.018 * u * sin(b),
                            0.025
                            + 0.009 * k
                            + 0.006 * cos(b)
                            + 0.01 * cos(7 * u + sin(b)),
                        )
                        for b in np.arange(14) * T / 14
                    ]
                )
            surf(rows, base * (1.031 - 0.095 * k), COAT)
            rim(rows[-1], 0.0026, base * 0.69)
            tube([row[3] for row in rows], 0.0014, base * 1.21, COAT, 4)
        knot = []
        for v in steps(-1, 1, 11):
            knot.append(
                [
                    self.at(
                        center + 0.192 * sin(b) + 0.065 * v,
                        1.021 + 0.042 * v + 0.018 * sin(b),
                        0.032 + 0.023 * cos(b) + 0.006 * sin(v * 6 + sin(b)),
                    )
                    for b in np.arange(18) * T / 18
                ]
            )
        surf(knot, base * 1.084, COAT)
        rim(knot[0], 0.0028, base * 0.7)

    def pocket(self, side):
        l = self.l
        if l.cut in ("parka", "sport", "wool"):
            y0 = 0.759 if l.cut == "wool" else 0.802 if l.cut == "parka" else 0.882
            for y1, y2, k in [(y0, y0 + 0.158, 0.010), (y0 + 0.115, y0 + 0.171, 0.022)]:
                rows = []
                for u in steps(0, 1, 11):
                    y = y1 + (y2 - y1) * u
                    rows.append(
                        [
                            self.at(
                                side * (0.852 + 0.323 * sin(a)),
                                y
                                + 0.014 * sin(a)
                                + 0.018 * (1.0 - u) ** 2 * abs(sin(a)) ** 4,
                                k + 0.006 * cos(a) + 0.0023 * sin(a * 3 + u * 5),
                            )
                            for a in np.arange(24) * T / 24
                        ]
                    )
                shade = l.trim if k > 0.012 and not l.edge else l.ink
                surf(rows, shade, COAT)
                rim(rows[0], 0.003, shade * 0.62)
                rim(rows[-1], 0.0018, shade * 0.81)
                for i in [6, 18]:
                    tube([row[i] for row in rows], 0.00175, shade * 0.79, COAT, 4)
            stud(self.at(side * 0.84, y0 + 0.14, 0.034), 0.0095, l.accent)
        else:
            start = 0.824 if l.guest != 39 else 0.854
            rows = []
            for q in steps(0, 1, 21):
                v = 0.588 + 0.257 * q if l.guest == 39 else 0.565 + 0.477 * q
                y = start + 0.152 * q
                rows.append(
                    [
                        self.at(
                            side * (v + 0.083 * sin(a)),
                            y + 0.002 * cos(a) - 0.009 * sin(a),
                            0.009 + 0.006 * cos(a),
                        )
                        for a in np.arange(14) * T / 14
                    ]
                )
            surf(rows, l.ink * 1.08, COAT)
            for i in [4, 10]:
                tube(
                    [row[i] for row in rows],
                    0.0024,
                    l.ink * (0.55 if i == 10 else 0.88),
                )
            if l.padded:
                tube([q[12] for q in rows], 0.0025, l.accent, METAL)
                tip = A(rows[-1][12])
                tube(
                    [tip, tip + [0, -0.01, 0.018], tip + [0.003, -0.04, 0.02]],
                    0.0033,
                    l.trim,
                    SHOE,
                    6,
                )

    def back(self):
        l = self.l
        if l.padded:
            # Princess seams where the cut panels change direction.
            for side in (-1, 1):
                path = [
                    self.at(pi + side * (0.83 + 0.088 * sin(y * 5.7)), y, 0.001)
                    for y in steps(l.hem + 0.004, 1.399, 62)
                ]
                tube(path, 0.002, l.ink * 0.63, COAT, 4)
            return
        # Overlapping side of the rear vent. Its free lower corner can
        # move with the turn of the skirt without opening the silhouette.
        rows = []
        for u in steps(0, 1, 29):
            y = l.hem + 0.006 + (0.888 - l.hem) * u
            t = pi + 0.118 * (1.0 - u) ** 1.39
            rows.append(
                [
                    self.at(
                        t + 0.154 * sin(a),
                        y + 0.008 * sin(a) * (1.0 - u),
                        (0.012 + 0.007 * cos(a)) * (1.0 - u**4),
                    )
                    for a in np.arange(14) * T / 14
                ]
            )
        surf(rows, l.ink * 0.964, COAT)
        for i in [3, 11]:
            tube([row[i] for row in rows], 0.0018, l.ink * 0.732, COAT, 4)
        if l.guest == 48:
            channel = []
            for y in steps(0.98, 1.009, 5):
                channel.append(
                    [
                        self.at(t, y, 0.009 + 0.003 * cos(174 * (y - 0.994)))
                        for t in np.arange(48) * T / 48
                    ]
                )
            surf(channel, l.ink * 0.881, COAT)
            for k in (0, -1):
                rim(channel[k], 0.0018, l.trim * 0.74)
            for side in (-1, 1):
                pt = self.at(pi + side * 0.258, l.hem + 0.012, 0.007)
                cord = [
                    pt,
                    pt + [side * 0.009, -0.026, -0.008],
                    pt + [-side * 0.009, -0.078, -0.013],
                ]
                tube(cord, 0.0028, l.trim, WOOL, 5)
                drop(cord[-1], (0.005, 0.011, 0.006), l.accent, METAL, 7, 4)

    def torso(self):
        l = self.l
        p.zone = "Coat"
        rows = []
        colors = []
        samples = 88 if l.padded else 55
        for y in steps(l.hem, 1.461, samples):
            row = []
            pig = []
            for a in np.arange(self.n) * T / self.n:
                row.append(self.at(a, y))
                shade = (
                    0.98
                    + 0.032 * cos(a * 3 + 13.0 * y + l.kind)
                    + 0.024 * cos(26 * y - 11 * a)
                )
                if self.quilt:
                    shade *= 0.938 + 7.8 * self.fold(a, y)
                else:
                    shade *= (
                        0.972
                        + 0.037 * cos(6 * a + y * 9)
                        + 0.039
                        * sin(
                            9 * a
                            + 1.6 * (1.0 - smooth(l.hem, 1.02, y))
                            + 0.39 * l.guest
                        )
                    )
                panel = (
                    l.trim
                    if l.cut == "sport" and y > 1.3 - 0.045 * abs(sin(a))
                    else l.ink
                )
                pig.append(shade * panel)
            rows.append(row)
            colors.append(pig)
        surf(rows, colors, COAT)
        rim(rows[0], 0.003, l.ink * 0.68)
        edge = A(rows[0])
        # Derive the lining from each individual section, especially on
        # the chevrons where an extruded edge can pierce the outer panel.
        folded = [
            edge,
            edge * [0.973, 1.0, 0.973] - [0, 0.003, 0],
            edge * [0.945, 1.0, 0.945],
        ]
        for i in range(1, 10):
            folded.append(A(rows[i]) * [0.933, 1.0, 0.933])
        surf(folded, A([[l.ink * s] for s in [0.84, 0.69, 0.49] + [0.43] * 9]), COAT)
        rim(rows[1], 0.0013, l.ink * 0.81, COAT, 4)
        for side in (-1, 1):
            self.pocket(side)
            self.cord(side * 1.362, l.hem + 0.005, 1.366, 0.0023, l.ink * 0.64)
            if l.edge:
                self.lapel(side)
        self.cord(pi, l.hem + 0.004, 1.42, 0.0021, l.ink * 0.78)
        self.back()
        self.facing()
        if l.edge:
            settings = {
                37: (0.718, 3, 0.109),
                42: (0.649, 3, 0.122),
                39: (0.884, 3, 0.142),
                47: (0.803, 4, 0.119),
            }
            start, count, pitch = settings[l.guest]
            for t in (
                [-0.279, 0.31]
                if l.guest in (39, 47)
                else [-0.222]
                if l.guest == 42
                else [0.012]
            ):
                for i in range(count):
                    self.button(t, start + pitch * i)
            if l.guest in (37, 42):
                self.belt()
            if l.guest == 47:
                rows = [
                    [
                        self.at(t, 1.016 + 0.056 * u + 0.013 * cos(3 * t), 0.013)
                        for t in steps(1.957, 4.326, 23)
                    ]
                    for u in steps(0, 1, 6)
                ]
                surf(rows, l.trim * 1.13, COAT)
                for k in (0, -1):
                    tube(rows[k], 0.003, l.trim * 0.79)
                for k in (1, -2):
                    drop(rows[3][k], (0.012, 0.012, 0.007), l.accent, METAL)
        else:
            pt = self.at(-0.043, 1.177 if l.guest == 69 else 1.276, 0.019)
            tube(
                [pt, pt + [0, -0.013, 0.018], pt + [0.012, -0.057, 0.029]],
                0.004,
                l.trim,
                SHOE,
                6,
            )
            stud(pt, 0.006, l.accent)

        if l.cut == "parka":
            for t in (0.258, -0.258):
                pt = self.at(t, 0.97, 0.019)
                tube(
                    [pt, pt + [0.004, -0.027, 0.023], pt + [0.005, -0.083, 0.019]],
                    0.0025,
                    l.trim,
                )
                drop(pt + [0.005, -0.073, 0.022], (0.007, 0.009, 0.007), l.accent)
        if l.guest == 54:
            for y in (1.04, 1.15, 1.26):
                points = [
                    self.at(t, y, 0.026 + 0.005 * cos(18 * t))
                    for t in steps(-0.371, 0.371, 17)
                ]
                tube(points, 0.004, l.accent, WOOL, 6)
                left = points[4]
                for side in (-1, 1):
                    pad = []
                    for u in steps(-1, 1, 6):
                        pad.append(
                            [
                                self.at(
                                    side * (0.361 + 0.082 * sin(a)),
                                    y + 0.015 * u + 0.007 * sin(a),
                                    0.017 + 0.005 * cos(a),
                                )
                                for a in np.arange(12) * T / 12
                            ]
                        )
                    surf(pad, l.trim, SHOE)
                    stud(self.at(side * 0.389, y, 0.026), 0.0063, l.accent)
                tube(
                    [left + [-0.005, -0.027, 0], left + [0.006, 0.019, 0.008]],
                    [0.007, 0.009],
                    l.accent * 0.74,
                    SHOE,
                    8,
                )
        if l.padded or l.cut == "parka":
            self.hood()
        self.scarf()

    def hood(self):
        l = self.l
        # A dropped hood is a pouch with an opening, not a closed solid.
        # The free edge loops back into the shell below the scarf.
        length = {48: 1.04, 69: 0.81, 54: 0.99, 44: 0.94}[l.guest]
        contour = A(
            [
                [1.144, 0.035, 0.017, -0.167],
                [1.163, 0.086, 0.029, -0.184],
                [1.206, 0.134, 0.042, -0.193],
                [1.247, 0.167, 0.051, -0.201],
                [1.312, 0.188, 0.064, -0.197],
                [1.366, 0.193, 0.070, -0.178],
                [1.412, 0.183, 0.076, -0.155],
                [1.461, 0.151, 0.067, -0.133],
            ]
        )
        rows = []
        for y in steps(1.144, 1.461, 29):
            row = []
            w, d, z = [
                np.interp(y, contour[:, 0], channel) for channel in contour.T[1:]
            ]
            t = smooth(1.263, 1.46, y)
            for a in np.arange(48) * T / 48:
                fold = (
                    0.0076 * sin(6 * a + 11 * y)
                    + 0.005 * cos(8 * a - y * 11)
                    + 0.0041 * cos(52 * y + 2 * a)
                )
                sag = 0.078 * max(0.0, -cos(a)) ** 2 * t
                pull = 0.026 * t * max(0.0, cos(a))
                row.append(
                    [
                        self.width * (w + fold) * sin(a),
                        1.461
                        - (1.461 - y) * length
                        + 0.017 * sin(2 * a + l.guest)
                        + 0.014 * cos(3 * a - y * 7)
                        - sag,
                        z + (d + fold) * cos(a) + pull - 0.013 * t * sin(a),
                    ]
                )
            rows.append(row)
        rows = A(rows)
        rows[1:-1] = 0.172 * rows[:-2] + 0.656 * rows[1:-1] + 0.172 * rows[2:]

        def return_fold(row, s, down):
            return (row - [0, 0, -0.124]) * [s, 1.0, s] + [0, -down, -0.124]

        edge = rows[-1]
        surf(rows, l.ink * 0.962, COAT)
        surf(
            [
                edge,
                return_fold(edge, 0.963, -0.004),
                return_fold(edge, 0.913, 0.0),
                return_fold(edge, 0.855, 0.011),
                return_fold(edge, 0.741, 0.066),
                return_fold(edge, 0.608, 0.149),
            ],
            A([[l.trim * k] for k in [1.09, 1.0, 0.88, 0.75, 0.56, 0.4]]),
            COAT,
        )
        rim(edge, 0.0035, l.trim)
        rim(rows[-3], 0.0017, l.ink * 0.742)
        tube([r[24] for r in rows], 0.0021, l.ink * 0.74, COAT, 4)
        for k in [15, 33]:
            tube([r[k] for r in rows], 0.0024, l.ink * 0.79, COAT, 4)
        if l.guest == 48:
            # Fleece bends over the edge with individual twisted strands.
            rng = np.random.default_rng(16)
            path = []
            for a in steps(11.0, 37.0, 61):
                f = a - int(a)
                q = edge[int(a)] * (1.0 - f) + edge[int(a) + 1] * f
                path.append(q + [0, 0.0, -0.007])
            tube(path, 0.023, "7b6853", WOOL, 9)
            for q in path:
                for j in range(4):
                    root = q + rng.normal(0, 0.007, 3)
                    n = rng.normal(0, 0.011, 3) + [q[0] * 0.101, -0.014, -0.021]
                    curve = [
                        root,
                        root + n * 0.6 + [0, 0.008, 0],
                        root + n,
                        root + 1.18 * n - [0, 0.009, 0],
                    ]
                    tube(
                        curve,
                        [0.010, 0.012, 0.008, 0.003],
                        col("9f866b") * (0.77 + 0.39 * rng.random()),
                        WOOL,
                        5,
                    )

        if l.guest in (44, 54):
            for side in (-1, 1):
                q = self.at(side * 0.535, 1.398, 0.028)
                tube(
                    [
                        q,
                        q + [side * 0.01, -0.043, 0.038],
                        q + [-side * 0.006, -0.131, 0.046],
                    ],
                    0.0033,
                    l.trim,
                    WOOL,
                    6,
                )
                drop(
                    q + [-side * 0.006, -0.118, 0.046],
                    (0.007, 0.009, 0.007),
                    l.accent,
                    METAL,
                )

    def scarf(self):
        l = self.l
        loose = l.guest in (42, 48, 54, 69)
        tall = l.guest in (44, 47, 54, 69)
        rows = []
        colors = []
        for j in range(22):
            t = j / 21.0
            row = []
            pig = []
            for a in np.arange(40) * T / 40:
                r = (
                    0.079
                    + 0.069 * sin(t * pi) ** 0.63
                    + 0.036 * (1.0 - t)
                    + 0.009 * cos(6 * t * pi + 2 * a)
                    + 0.009 * sin(2 * a + l.kind)
                )
                d = (
                    0.088
                    + 0.075 * sin(t * pi) ** 0.58
                    + 0.045 * (1.0 - t)
                    + 0.008 * cos(6 * t * pi + 2 * a)
                )
                d += 0.035 * max(0.0, cos(a)) ** 2 * sin(pi * t) ** 0.52
                if l.guest in (37, 39, 47):
                    r += 0.016 * sin(pi * t) ** 0.44
                    d += 0.015 * sin(pi * t) ** 0.44 + 0.011 * (1.0 - t)
                if l.guest in (44, 54, 48, 69):
                    d -= 0.027 * max(0.0, -cos(a))
                if l.guest == 69:
                    d += 0.029 * sin(pi * t) + 0.014 * (1.0 - t)
                    r += 0.009
                fold = (
                    0.011 * sin(2 * a + l.kind + t * 3.1)
                    + 0.018 * sin(a + t * 1.6 + 1.273 * l.kind)
                    - 0.018 * max(0.0, cos(a)) ** 3 * (1.0 - t)
                )
                row.append(
                    [
                        r * sin(a),
                        (1.403 if l.guest == 69 else 1.378)
                        + t * (0.13 if tall else 0.123)
                        + fold
                        - 0.013 * max(0.0, cos(a)),
                        d * cos(a) + 0.006,
                    ]
                )
                band = l.wrap
                if l.guest in (54, 39, 69) and j in [3, 5, 16]:
                    band = l.accent
                if l.guest == 42 and j in [7, 10, 12]:
                    band = l.trim * 0.76
                pig.append(band * (0.939 + 0.127 * cos(t * 18.0 + 2 * a)))
            rows.append(row)
            colors.append(pig)
        surf(rows, colors, WOOL)
        collar = A(rows[-1])
        surf(
            [
                collar,
                collar * [0.807, 1.0, 0.844] - [0, 0.003, 0],
                collar * [0.624, 1.0, 0.624] - [0, 0.023, 0],
            ],
            l.wrap * 0.67,
            WOOL,
        )
        rim(rows[-1], 0.0046, l.wrap * 0.78, WOOL)
        if l.guest in (44, 54, 39, 47):
            # The outer loop drapes diagonally under a second, tighter wrap.
            wrap = []
            for t in steps(-1.821, 1.821, 39):
                h = 1.414 + 0.031 * sin(1.63 * t + l.guest * 0.65) - 0.032 * cos(t)
                k = 0.81 + 0.19 * cos(t)
                end = 1.0 - 0.434 * smooth(1.19, 1.80, abs(t))
                wrap.append(
                    [
                        [
                            (0.161 + 0.019 * cos(a)) * sin(t) * end,
                            h + 0.038 * k * sin(a) + 0.008 * cos(a),
                            (0.205 + 0.019 * cos(a))
                            * (1.0 + 0.037 * sin(3 * a + t))
                            * cos(t)
                            * end,
                        ]
                        for a in np.arange(16) * T / 16
                    ]
                )
            surf(wrap, l.wrap * 1.043, WOOL)
            tube([row[12] for row in wrap], 0.0026, l.wrap * 0.78, WOOL, 5)
        if not loose:
            return
        p.zone = "Scarf"
        length = {42: 0.445, 48: 0.254, 54: 0.349, 69: 0.281}[l.guest]
        count = 2 if l.guest == 42 else 1
        for sign in (-1, 1) if count == 2 else (1,):
            sheets = []
            pig = []
            for i in range(39):
                t = i / 38.0
                tail = length * (1.0 - t) * (0.87 if sign < 0 else 1.0)
                a = (
                    sign * (0.389 - 0.11 * t)
                    + 0.056 * sin(t * 4.9 + l.kind)
                    + 0.22 * (1.0 - t)
                    if count == 2
                    else sign * (0.47 - 0.288 * t) + 0.139 * sin(t * 4.6 + l.kind)
                )
                cx = 0.176 * sin(a)
                y = 1.45 - tail
                rest = (
                    0.208
                    + 0.006 * cos(2 * t + l.kind)
                    + 0.005 * (1.0 - t) * sin(3 * t + l.guest)
                )
                depth = (
                    rest
                    + 0.008 * sin(t * 5.0)
                    - 0.079 * smooth(0.824, 1.0, t)
                    + 0.007 * sin(pi * t)
                )
                if count == 2 and sign < 0:
                    depth += 0.012
                if l.guest == 69:
                    depth += 0.016
                cx *= 1.0 - 0.33 * smooth(0.61, 1.0, t)
                w = (0.045 if count == 2 else 0.057) * (0.84 + 0.175 * (1.0 - t))
                row = []
                for b in np.arange(20) * T / 20:
                    row.append(
                        [
                            cx + w * sin(b) + 0.012 * t * (1.0 - t) * sin(b + t * 4.0),
                            y + 0.01 * sin(b) * sin(2 * t + l.guest),
                            depth
                            + 0.008 * cos(b)
                            + 0.008 * sin(3 * b + 4 * t + l.kind)
                            + 0.008 * sin(b),
                        ]
                    )
                sheets.append(row)
                hand = l.guest in (42, 54)
                shade = l.accent if i in (2, 4, 5, 9) and hand else l.wrap
                pig.append([shade * (0.98 - 0.086 * cos(4.39 * t))])
            surf(sheets, pig, WOOL)
            rim(sheets[0], 0.0032, l.wrap * 0.67, WOOL)
            for k, pt in enumerate(sheets[0][5:16]):
                pt = A(pt)
                tube(
                    [
                        pt,
                        pt + [-0.002, -0.018, 0.003],
                        pt + [0.004 * sin(k), -0.043 + 0.008 * sin(12 * k), 0.007],
                    ],
                    [0.003, 0.0027, 0.0019],
                    l.wrap,
                    WOOL,
                    5,
                )
        p.zone = "Coat"

    def satchel(self):
        l = self.l
        if not l.bag:
            return
        ink = col("643533" if l.guest == 37 else "564c3c")
        width = 0.135 if l.guest == 37 else 0.164
        high = 0.194 if l.guest == 37 else 0.253
        y = 0.784 if l.guest == 37 else 0.816
        # The strap follows the outside of the coat, ducks under the scarf
        # and emerges on the far shoulder before meeting the other buckle.
        line = []
        for t in steps(0, 1, 39):
            a = 1.16 - 2.04 * t
            h = y + 0.094 + (0.559 if l.guest == 37 else 0.523) * t
            line.append(self.at(a, h, 0.014))
        line[0] = [0.245, y + high * 0.5, 0.135]
        line[1] = [0.222, y + high * 0.5 + 0.024, 0.116]
        line.extend([[-0.121, 1.469, 0.027], [-0.123, 1.453, -0.078]])
        for t in steps(0, 1, 36):
            line.append(self.at(-2.33 - 2.026 * t, 1.421 - 0.50 * t, 0.016))
        line[-1] = [0.246, y + high * 0.5, -width + 0.017]
        strips = []
        prev = np.zeros(3)
        for i, pt in enumerate(line):
            pt = A(pt)
            d = A(line[min(i + 1, len(line) - 1)]) - line[max(0, i - 1)]
            east = np.cross(d, [0, 0, 1] if abs(d[1]) > abs(d[2]) else [0, -1, 0])
            east = east / (np.linalg.norm(east) + 1e-10)
            if i and east @ prev < 0:
                east = -east
            prev = east
            lean = np.cross(d, east)
            lean /= max(np.linalg.norm(lean), 0.0001)
            strips.append(
                [
                    pt + 0.013 * sin(a) * east + 0.003 * cos(a) * lean
                    for a in np.arange(12) * T / 12
                ]
            )
        surf(strips, ink * 0.86, SHOE)
        for side in (3, 9):
            tube([row[side] for row in strips], 0.0018, ink * 1.35, SHOE, 4)
        p.zone = "Bag"
        rows = []
        for t in [-0.5, -0.455, -0.38, 0.22, 0.405, 0.475, 0.5]:
            width_x = 0.052 if abs(t) < 0.47 else 0.046
            row = []
            for a in np.arange(32) * T / 32:
                u = math.copysign(abs(sin(a)) ** 0.45, sin(a))
                v = math.copysign(abs(cos(a)) ** 0.45, cos(a))
                row.append(
                    [
                        0.246 + u * width_x,
                        y + t * high + 0.003 * sin(5 * a),
                        v * width * (1.0 if abs(t) < 0.47 else 0.927),
                    ]
                )
            rows.append(row)
        surf(rows, ink, SHOE)
        for q in [0, -1]:
            rim(rows[q], 0.004, ink * 0.7, SHOE)
            surf(
                [
                    rows[q],
                    [A([0.246, y + (-0.5 if q == 0 else 0.49) * high, 0.0])] * 32,
                ],
                ink * 0.57,
                SHOE,
            )
        # Recessed flap, edging and a brass turn lock.
        flap = []
        for q in [0, 0.08, 0.23, 0.75, 1.0]:
            flap.append(
                [
                    [
                        0.298 + 0.008 * cos(a),
                        y
                        + high * (0.015 + 0.464 * q)
                        + 0.028 * abs(sin(a)) * (1.0 - q),
                        width * 0.926 * sin(a),
                    ]
                    for a in np.arange(28) * T / 28
                ]
            )
        surf(flap, ink * 1.11, SHOE)
        rim(flap[0], 0.0037, ink * 0.64, SHOE)
        drop((0.307, y + 0.012, 0.0), (0.008, 0.028, 0.021), l.accent, METAL, 12, 6)
        drop((0.314, y + 0.015, 0.0), (0.005, 0.007, 0.015), ink * 0.59, METAL)
        for side in [-1, 1]:
            drop(
                (0.251, y + high * 0.455, side * (width - 0.01)),
                (0.011, 0.013, 0.012),
                l.accent,
            )
        p.zone = "Coat"


def trousers(l, s, fit):
    """Press a leg on the calf, with compression only at the two hinge lines.

    Positive transverse radius goes toward the instep. Under each fold the
    cloth rolls over, cuts back toward the leg then relaxes onto the next row.
    The second leg has its own bias and break above the boot.
    """
    p.zone = "Leg" + ("L" if s > 0 else "R")
    h = l.boot
    tucked = l.tucked
    start = (
        h - 0.026 if tucked else {39: 0.094, 47: 0.091, 48: 0.131, 69: 0.094}[l.guest]
    )
    pressed = l.guest in (39, 47)
    leg = {
        37: 0.86,
        39: 1.04,
        42: 0.83,
        44: 0.85,
        47: 1.10,
        48: 1.0,
        54: 0.88,
        69: 1.06,
    }[l.guest]
    if l.hem < 0.62:
        end = l.hem + 0.18
    else:
        end = min(0.963, l.hem + 0.166)
    rr, dd = fit
    rows, colors = [], []
    n = 32
    angles = np.arange(n) * T / n
    z, x = np.cos(angles), np.sin(angles)
    outer = n // 4 if s > 0 else 3 * n // 4
    a = x * s
    phase = 0.71 * l.guest + 1.67 * s
    fw = np.maximum(0.0, z)
    back = np.maximum(0.0, -z)
    v = steps(start, end, max(25, round((end - start) / 0.0102)))[:, None]
    profile = A(
        [
            (0.078, 0.064, 0.083),
            (0.143, 0.065, 0.076),
            (0.230, 0.060, 0.062),
            (0.31, 0.063, 0.071),
            (0.349, 0.066, 0.076),
            (0.410, 0.064, 0.070),
            (0.461, 0.061, 0.071),
            (0.49, 0.062, 0.074),
            (0.536, 0.068, 0.075),
            (0.582, 0.074, 0.080),
            (0.65, 0.080, 0.091),
            (0.756, 0.091, 0.106),
            (0.864, 0.104, 0.116),
            (0.964, 0.099, 0.115),
        ]
    )
    width = np.interp(v, profile[:, 0], profile[:, 1]) * leg
    depth = np.interp(v, profile[:, 0], profile[:, 2]) * leg
    if tucked:
        clear = 1.0 - smooth(h - 0.010, h + 0.049, v)
        width += clear * (np.minimum(width, rr - 0.011) - width)
        depth += clear * (np.minimum(depth, dd - 0.016) - depth)
    else:
        clear = 1.0 - smooth(h + 0.012, h + 0.136, v)
        width += clear * np.maximum(0.0, rr + 0.009 - width)
        depth += clear * np.maximum(0.0, dd + 0.015 - depth)
    fullness = (0.65 if tucked else 0.769) if not pressed else 0.68
    knee = v - 0.474 + 0.013 * sin(phase)
    ankle = v - (start + 0.038 if not tucked else h + 0.008)
    fall = (
        smooth(h - 0.013, h + 0.043, v)
        if tucked
        else smooth(start + 0.007, start + 0.039, v)
    )

    # Construct a pair of crescent-shaped hollows behind the knee, and a
    # run of shallower bias folds terminating against the kneecap.
    def fold(u):
        return np.exp(-u * u) - 0.85 * np.exp(-1.6 * (u + 1.27) ** 2)

    crease = (
        0.0085 * fold((knee + 0.013 + 0.036 * a + 0.016 * z * z) / 0.022)
        + 0.0069 * fold((knee - 0.045 - 0.026 * a) / 0.019)
        + 0.0054 * fold((knee + 0.052 - 0.030 * a) / 0.017)
    ) * (0.29 + 0.8 * back + 0.35 * a * a)
    crease += 0.009 * fold((knee - 0.062 + 0.027 * a + 0.037 * z) / 0.021) * fw * a * a
    crease += 0.004 * fold((knee + 0.054 - 0.018 * a + 0.012 * fw) / 0.013) * fw
    crease += 0.009 * np.exp(-((knee / 0.043) ** 2)) * fw**4
    crease *= 1.0 - (0.56 if l.guest == 69 else 0.22) * back**2
    crease += 0.0018 * np.cos(6 * angles + 0.62 * np.sin(v * 9) + phase)
    if not tucked:
        crease += 0.0032 * np.sin(5 * angles + 0.372 * np.cos(13 * v + phase))
    # The boot arrests the falling cloth. Bias and local cushioning change
    # the pitch of each successive pleat. Pressed wool keeps a crisp break.
    distance = 0.054 if l.guest == 48 else 0
    line = ankle - distance + 0.020 * a * sin(phase) - 0.024 * z
    crease += (
        0.0108 * fold(line / 0.019)
        + 0.0083 * fold((line - 0.049 + 0.025 * a + 0.037 * z) / 0.023)
        + 0.004 * fold((line - 0.099 - 0.031 * a) / 0.022)
    ) * (0.85 + 0.22 * z)
    crease += 0.004 * fold((ankle - 0.021 + 0.021 * z - 0.04 * a) / 0.014) * back
    crease = crease * fullness * fall
    if pressed:
        crease += (
            0.0071 * np.abs(z) ** 62 * (1.0 - 0.73 * np.exp(-((knee / 0.065) ** 2)))
        )
    if l.guest == 48:
        crease *= 0.28 + 0.72 * smooth(start + 0.034, start + 0.062, v)
    # Inseam, outseam and the rolled inner return follow the same displaced points.
    crease -= 0.0027 * np.abs(x) ** 38
    yoke = smooth(0.697, 0.887, v)
    center_x = s * (0.098 - 0.014 * yoke + 0.003 * np.exp(-((knee / 0.13) ** 2)))
    center_z = (
        0.018 * np.exp(-(((v - 0.49) / 0.134) ** 2))
        - 0.006 * np.exp(-(((v - 0.32) / 0.115) ** 2))
        - 0.017 * yoke
    )
    center_z *= fall
    height = v + (0.0027 * np.sin(3 * angles + v * 12 + phase))
    if not tucked:
        height += (0.009 * fw**2 - 0.009 * back + 0.008 * a) * np.exp(-10 * (v - start))
    rows = np.stack(
        (center_x + (width + crease) * x, height, center_z + (depth + crease) * z),
        axis=-1,
    )
    rows[1:-1] = rows[1:-1] * 0.71 + 0.145 * (rows[2:] + rows[:-2])
    shade = 0.941 + 12.0 * crease + 0.036 * np.cos(2.4 * z + v * 11 + phase)
    shade *= (
        0.64 + 0.36 * smooth(h - 0.012, h + 0.063, v)
        if tucked
        else 0.82 + 0.18 * smooth(start, start + 0.065, v)
    )
    shade *= 1.0 - 0.33 * smooth(l.hem - 0.083, l.hem + 0.049, v)
    colors = l.trouser * shade[:, :, None]
    surf(rows, colors, DENIM)
    pos = rows[:, outer]
    tube(pos, 0.0019, l.trouser * 0.61, DENIM, 5)
    tube(rows[:, (outer + n // 2) % n], 0.0014, l.trouser * 0.66, DENIM, 4)
    if not tucked:
        rim(rows[0], 0.0025, l.trouser * 0.62, DENIM, 5)
        inner = rows[0] + [0, -0.0012, 0]
        inner[:, 0] = (inner[:, 0] - s * 0.098) * 0.89 + s * 0.098
        inner[:, 2] *= 0.84
        surf([rows[0], inner, inner + [0, 0.023, 0]], l.trouser * 0.39, DENIM)
        rim(rows[1], 0.0011, l.trouser * 1.14, DENIM, 4)
    if l.guest == 48:
        lip = rows[:5].copy()
        lip[:, :, 0] = (lip[:, :, 0] - s * 0.098) * 1.047 + s * 0.098
        lip[:, :, 2] *= 1.041
        surf([rows[0], *lip, rows[4]], l.trouser * 1.42, DENIM)
        rim(lip[-1], 0.0029, l.trouser * 0.83, DENIM)
        rim(lip[-2], 0.0011, l.trouser * 1.55, DENIM, 4)
        tube(pos + [s * 0.001, 0.0, 0.005], 0.0011, "906746", DENIM, 4)
        for k in range(1, len(pos) - 1, 2):
            tube(pos[k : k + 2] + [s * 0.001, 0.0, -0.005], 0.001, "936a47", DENIM, 4)
    if l.guest == 69:
        # Box pleat with a stitched flap on a storm trouser.
        idx = np.flatnonzero((v[:, 0] > 0.578) & (v[:, 0] < 0.769))
        aux = rows[idx, outer - 4 : outer + 5, :].copy()
        aux[:, :, 0] += s * np.array(
            [0.002, 0.009, 0.014, 0.017, 0.011, 0.017, 0.014, 0.009, 0.002]
        )
        surf(
            np.concatenate([aux, aux[:, ::-1] - [s * 0.016, 0, 0]], axis=1),
            l.trouser * 0.94,
            DENIM,
        )
        tube(aux[0], 0.0017, l.trouser * 0.64, DENIM, 5)
        flap = aux[-5:] + [s * 0.011, 0, 0]
        surf(
            np.concatenate([flap, flap[:, ::-1] - [s * 0.018, 0, 0]], axis=1),
            l.trouser * 1.11,
            DENIM,
        )
        tube(flap[0], 0.0029, l.trouser * 0.59, DENIM, 5)
        drop(flap[1][4] + [s * 0.006, 0, 0], (0.005, 0.007, 0.007), l.accent, METAL)
    if pressed:
        tube(rows[:, 0], 0.00115, l.trouser * 1.155, DENIM, 4)


def gloves(l, s):
    p.zone = "Palm" + ("L" if s > 0 else "R")
    c = A([s * 0.27, 0.817, 0.079])
    colour = l.glove
    holder = l.held and s < 0
    leather = l.guest in (37, 39, 47, 69)
    kind = SHOE if leather else WOOL
    sewn = colour * (1.15 if leather else 1.28)
    rows = []
    for y, w, d, z in [
        (-0.078, 0.001, 0.001, 0.011),
        (-0.073, 0.018, 0.033, 0.011),
        (-0.058, 0.027, 0.049, 0.009),
        (-0.029, 0.03, 0.046, 0.006),
        (-0.012, 0.03, 0.042, 0.002),
        (0.013, 0.034, 0.037, 0.0),
        (0.026, 0.037, 0.041, 0.0),
        (0.057, 0.041, 0.044, -0.003),
    ]:
        if holder and y <= -0.05:
            # Close off the back of the fist behind all four knuckles.
            w *= 0.886
            d *= 0.919
        rows.append(
            [
                c
                + [
                    (-0.009 if holder and y < -0.036 else 0) + w * sin(t),
                    y,
                    z + d * cos(t),
                ]
                for t in np.arange(20) * T / 20
            ]
        )
    surf(rows, colour, kind)
    for k in [4, 5, 6]:
        rim(rows[k], 0.0023, sewn, kind)
    if holder:
        # The handle runs through (0.024,-0.056,0.014), parallel to +Z.
        # Curl the fingers around a free 16 mm radius instead of attaching
        # the shaft to the surface of an open palm.
        for j in range(4):
            path = []
            z = 0.047 - 0.022 * j
            for q in steps(0, 1, 10):
                a = pi * (1.0 + q * 1.23)
                core = 0.025 if l.guest == 39 else 0.023
                path.append(
                    c
                    + [
                        0.024 + (core + 0.001 * j) * cos(a),
                        -0.056 + (core + 0.002) * sin(a),
                        z + 0.001 * sin(a),
                    ]
                )
            path[0] = c + [-0.003, -0.036, z * 0.74]
            path[1] = c + [-0.014, -0.053, z * 0.904]
            path[2] = c + [-0.011, -0.071, z * 0.964]
            tube(path, np.linspace(0.013, 0.010, 10), colour, kind, 9)
            drop(path[1], (0.014, 0.019, 0.013), colour, kind)
            drop(path[-1], (0.01, 0.01, 0.01), colour, kind)
        thumb = c + A(
            [
                [0.004, -0.007, 0.03],
                [0.031, -0.018, 0.047],
                [0.055, -0.033, 0.043],
                [0.063, -0.054, 0.021],
            ]
        )
    elif leather:
        for j in range(4):
            bend = 0.013 + 0.003 * j
            z = 0.045 - j * 0.022
            length = [0.064, 0.074, 0.069, 0.055][j]
            start = c + [0.006 * s, -0.056, z]
            finger = [
                start
                + [
                    -s * bend * (1.0 - cos(q * 1.82)) * 1.56,
                    -0.014 - length * q,
                    0.003 * q,
                ]
                for q in steps(0, 1, 8)
            ]
            finger[0] = start
            tube(
                finger,
                [0.013, 0.013, 0.012, 0.0122, 0.0113, 0.0109, 0.0104, 0.0093],
                colour,
                kind,
                9,
            )
            tube(A(finger) + [s * 0.010, 0.0, 0.005], 0.0011, sewn, kind, 4)
            drop(finger[-1], (0.0094, 0.01, 0.0094), colour, kind)
        thumb = c + A(
            [
                [-s * 0.016, -0.009, 0.025],
                [-s * 0.029, -0.034, 0.046],
                [-s * 0.037, -0.058, 0.051],
                [-s * 0.04, -0.071, 0.041],
            ]
        )
    else:
        section(
            [
                (s * 0.27 - s * x, 0.817 - y, 0.089, w, d)
                for x, y, w, d in [
                    (0.021, 0.138, 0.002, 0.006),
                    (0.018, 0.133, 0.018, 0.024),
                    (0.014, 0.122, 0.025, 0.039),
                    (0.008, 0.103, 0.03, 0.048),
                    (0.002, 0.076, 0.031, 0.048),
                    (0.0, 0.049, 0.028, 0.045),
                ]
            ],
            colour,
            kind,
            20,
        )
        thumb = c + A(
            [
                [-s * 0.014, -0.008, 0.031],
                [-s * 0.03, -0.034, 0.054],
                [-s * 0.038, -0.064, 0.058],
                [-s * 0.041, -0.078, 0.043],
            ]
        )
        for i in [0, 1, 2]:
            line = []
            for j in range(9):
                z = 0.033 - 0.008 * j
                line.append(
                    c
                    + [
                        s * (0.029 - 0.34 * abs(z)),
                        -0.042 - i * 0.011 + 0.005 * cos(j * pi * 0.75),
                        z + 0.008,
                    ]
                )
            tube(line, 0.0027 if i == 1 else 0.0018, l.accent, kind, 5)
    tube(thumb, [0.016, 0.018, 0.016, 0.012], colour, kind, 10)
    drop(thumb[-1], (0.013, 0.014, 0.013), colour, kind)
    if holder:
        return
    for j in (-1, 0, 1):
        inside = 0.009 + 0.018 * j
        tube(
            [
                c + [s * 0.024, -0.023, inside],
                c + [s * 0.028, -0.041, inside + 0.001],
                c + [s * 0.023, -0.064, inside + 0.002],
            ],
            0.0015,
            sewn,
            kind,
            4,
        )


def sleeve(l, s):
    p.zone = "Arm" + ("L" if s > 0 else "R")
    rows = []
    colors = []
    n = 28
    for t in steps(0, 1, 58):
        y = 1.439 - 0.616 * t
        cx = s * (0.176 + 0.100 * min(1.0, t * 1.63) - 0.006 * t)
        cz = 0.079 * t - 0.012 * sin(pi * t)
        radius = np.interp(
            t,
            [0, 0.035, 0.095, 0.26, 0.43, 0.58, 0.815, 0.946, 1.0],
            [0.026, 0.062, 0.080, 0.082, 0.074, 0.073, 0.065, 0.060, 0.057],
        )
        radius *= 0.944 if l.woman else 1.0
        if l.padded:
            radius += 0.009
        row = []
        pig = []
        for a in np.arange(n) * T / n:
            pleat = 0.0029 * sin(39 * t + 2 * a + l.guest) + 0.0018 * cos(7 * a + 8 * t)
            crease = t - 0.57 + 0.055 * s * sin(a)
            wrinkle = (
                0.0077 * sin(78 * crease + 0.73 * cos(a))
                + 0.0032 * sin(123 * crease + 1.3 * a)
            ) * exp(-58 * crease**2)
            wrinkle *= 0.92 + 0.413 * cos(a)
            wrinkle += (
                0.0041 * sin(96 * t + 3.1 * cos(a)) * exp(-257 * (t - 0.889) ** 2)
            )
            if l.padded:
                line = (4 if l.guest == 69 else 6) * t + 0.19 * sin(a) + 0.11 * cos(a)
                pleat += 0.013 * (0.342 - exp(-44 * (line - round(line)) ** 2))
            pleat *= 1.0 - 0.84 * smooth(0.912, 0.951, t)
            r = radius + pleat + wrinkle
            row.append(
                [
                    cx + r * sin(a),
                    y - 0.016 * sin(a) * s * exp(-168 * (t - 0.09) ** 2),
                    cz + r * cos(a),
                ]
            )
            ink = l.trim if t > 0.942 or (t < 0.22 and l.guest == 69) else l.ink
            pig.append(
                ink * (0.966 + pleat * 10 + wrinkle * 6 + 0.03 * cos(7 * a + 4 * y))
            )
        rows.append(row)
        colors.append(pig)
    soft = A(rows)
    soft[1:-1] = 0.674 * soft[1:-1] + 0.163 * (soft[2:] + soft[:-2])
    rows = soft
    surf(rows[::-1], colors[::-1], COAT)
    outer = n // 4 if s > 0 else 3 * n // 4
    tube([row[outer] for row in rows], 0.0021, l.ink * 0.63)
    for k in [-1, -4]:
        rim(rows[k], 0.003, l.trim)
    inner = (A(rows[-1]) - [s * 0.27, 0.823, 0.079]) * [0.63, 1.0, 0.66] + [
        s * 0.27,
        0.826,
        0.079,
    ]
    surf([rows[-1], inner, inner + [0, 0.037, 0]], l.trim * 0.37, COAT)
    # Turnback strap with rounded perimeter and a leather point above
    # a distinct ribbed storm cuff, anchored just above the wrist bone.
    cuff = []
    core = A([s * 0.27, 0.823, 0.079])
    for k in (-1, -2, -3, -4, -5):
        cuff.append((A(rows[k]) - core) * [1.063, 1.0, 1.063] + core)
    surf([rows[-1], *cuff, rows[-5]], l.trim if not l.edge else l.ink, COAT)
    for k in [0, -1]:
        rim(cuff[k], 0.0024, l.ink * 0.63)
    if l.edge:
        pad = []
        for u in steps(-1, 1, 7):
            pad.append(
                [
                    core
                    + [
                        s * (0.064 + 0.004 * cos(b)),
                        0.024 + 0.016 * u * (1.0 - 0.27 * sin(b) ** 4),
                        0.047 * sin(b),
                    ]
                    for b in np.arange(14) * T / 14
                ]
            )
        surf(pad, l.trim, SHOE)
        for k in (0, -1):
            rim(pad[k], 0.0018, l.ink * 0.67)
    else:
        rows_cuff = [
            core
            + [
                (r + 0.0017 * cos(19 * a)) * sin(a),
                h,
                (r + 0.0017 * cos(19 * a)) * cos(a),
            ]
            for h, r in (
                (-0.019, 0.039),
                (-0.016, 0.046),
                (-0.002, 0.049),
                (0.014, 0.048),
            )
            for a in np.arange(44) * T / 44
        ]
        surf(A(rows_cuff).reshape(4, 44, 3), l.trim * 0.73, WOOL)
    if l.edge:
        drop(
            core + [s * 0.069, 0.024, 0.027],
            (0.005, 0.009, 0.009),
            l.accent * 0.96,
            METAL,
            10,
            5,
        )
    else:
        rim(rows[-2], 0.0048, l.trim * 0.82, WOOL)
    if l.guest == 48 and s > 0:
        q = A(rows[14][outer])
        drop(q, (0.009, 0.041, 0.042), l.trim, COAT, 16, 10)
        drop(q + [0.006, 0.0, 0.0], (0.005, 0.029, 0.03), l.accent, SHOE, 14, 9)
        drop(q + [0.008, 0.0, 0.0], (0.005, 0.023, 0.024), l.trim * 0.62, WOOL, 12, 8)
    gloves(l, s)


def make(look):
    import shoes

    i = look.kind
    look.boot = shoes.heights[look.guest]
    male_age = {39: 0.31, 47: 0.813, 48: 0.13, 69: 0.014}.get(look.guest, 0.0)
    human = p.sculpt(
        **{
            "caucasian-female-young": 0.985 if look.woman else 0.0,
            "caucasian-male-young": 0.0 if look.woman else 0.97 - male_age,
            "caucasian-male-old": male_age,
            "mouth-open": 0.029 + 0.017 * cos(look.guest),
            "mouth-corner-puller": 0.294 + 0.156 * cos(look.guest * 4.0),
            "mouth-upward-retraction": 0.101,
            "eyebrows-left-up": 0.104,
            "eyebrows-right-up": 0.085,
            "eye-left-slit": 0.108,
            "eye-right-slit": 0.098,
            "eye-left-closure": 0.04,
            "eye-right-closure": 0.04,
        }
    )
    base = p.HAIR_TONE[i]
    p.HAIR_TONE[i] = {
        44: "462222",
        54: "815337",
        48: "40342b",
        69: "37211c",
        47: "808282",
    }.get(look.guest, base)
    p.zone = "Head"
    p.head(i, human, lambda: cap(look))
    # Keep the cut through HM08 inside the collar, also when the head turns.
    body = A(p.V)
    m = A(p.M)
    low = (1.0 - smooth(-0.014, 0.042, body[:, 1])) * (m == p.SKIN)
    body[:, 0] *= 1.0 - 0.711 * low
    body[:, 2] *= 1.0 - 0.653 * low
    if look.guest == 37:
        fringe = (m == HAIR) * smooth(0.153, 0.221, body[:, 1])
        body[:, 1] -= 0.033 * fringe
        body[:, 2] *= 1.0 - 0.144 * fringe
    if look.guest in (39, 47):
        pitch = 0.023 if look.guest == 39 else 0.018
        under = body[:, 1] - 0.009 * body[:, 0] / 0.11 - pitch * body[:, 2] / 0.121
        scalp = np.isin(m, [p.SKIN, p.HAIR]) * smooth(0.165, 0.184, under)
        radius = np.maximum(
            0.0001, np.hypot(body[:, 0] / 0.079, (body[:, 2] + 0.006) / 0.094)
        )
        compress = 1.0 - scalp * np.maximum(0.0, 1.0 - 1.0 / radius)
        body[:, 0] *= compress
        body[:, 2] = -0.006 + (body[:, 2] + 0.006) * compress
        body[:, 1] -= 0.014 * scalp
    p.V[:] = body.tolist()
    if look.guest in (42, 44, 48, 54, 69):
        # Distinguish the cheekbones, jaw and cap fit on the two ponytails.
        body = A(p.V)
        group = A(p.M)
        skin = np.isin(group, [p.SKIN, p.HAIR, p.EYES])
        u = 1.0 - smooth(0.104, 0.186, body[:, 1])
        if look.guest == 54:
            body[skin, 0] *= 1.006 + 0.088 * u[skin]
            body[skin, 1] += 0.008 * u[skin]
            body[skin, 2] += 0.002 * u[skin]
            colour = A(p.C)
            colour[group == p.SKIN] *= A([0.977, 0.92, 0.865])
            p.C[:] = colour.tolist()
        elif look.guest == 44:
            body[skin, 0] *= 1.0 - 0.076 * u[skin]
            body[skin, 1] -= 0.004 * u[skin]
        # Pull the scalp and flyaways under the cap, preserving the braid.
        relative = body[:, 1] - 0.031 * (body[:, 2] - 0.004) / 0.126
        covered = skin & (body[:, 2] > -0.126)
        radius = np.hypot(body[:, 0], (body[:, 2] - 0.004) / 1.232)
        radius = np.maximum(radius, 0.00001)
        inside = 1.0 - covered * smooth(0.142, 0.158, relative) * np.maximum(
            0.0, 1.0 - 0.094 / radius
        )
        body[:, 0] *= inside
        body[:, 2] = 0.004 + (body[:, 2] - 0.004) * inside
        p.V[:] = body.tolist()
    p.HAIR_TONE[i] = base
    pattern = Cut(look)
    pattern.torso()
    pattern.satchel()
    for side in (-1, 1):
        trousers(look, side, shoes.cuffs[look.guest])
        shoes.shoe(p, look.guest, side)
        sleeve(look, side)
    p.export_person(i, look)
    obj = bpy.data.objects[f"Winter{look.guest}"]
    obj.location.x = (CAST.index(look) - 3.5) * 0.98
    obj.scale = (look.size,) * 3


if __name__ == "__main__":
    for visitor in CAST:
        make(visitor)
    dest = p.ROOT / "memory/opera/patrons/front"
    dest.mkdir(parents=True, exist_ok=True)
    source = p.ROOT / "build/wardrobe"
    source.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(source / "front.blend"), compress=True)
    if "--fitting" in sys.argv:
        sys.exit(0)
    # Node scaling for the line-up is only for editing, the game applies
    # stature from patron.gd. Clear transforms before glTF skin binding.
    for visitor in CAST:
        obj = bpy.data.objects[f"Winter{visitor.guest}"]
        obj.scale = (1.0,) * 3
        obj.location.x = 0.0
    bpy.ops.export_scene.gltf(
        filepath=str(dest / "Near.glb"),
        export_format="GLB",
        export_animations=False,
        export_vertex_color="ACTIVE",
        export_skins=True,
        export_yup=True,
    )
