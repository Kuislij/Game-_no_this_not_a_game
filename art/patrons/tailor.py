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
        "b69473 815641 653840 873337 43343a 402d2f c9a166",
        "beret",
        "swing",
        0.68,
    ),
    Look(
        39,
        1,
        1.052,
        0.699,
        "293941 1d252c 9a5945 3c4041 3e4043 422e29 c09354",
        "peak",
        "pea",
        0.47,
    ),
    Look(
        42,
        0,
        0.931,
        0.413,
        "862e32 9f4138 e0b58a 47232c 322b35 432633 c79e61",
        "rib",
        "wrap",
        0.78,
    ),
    Look(
        44,
        5,
        0.979,
        0.736,
        "365575 233550 8b3740 c4a465 464b57 8c393e b0b6b6",
        "pom",
        "down",
        0.35,
    ),
    Look(
        47,
        4,
        1.116,
        0.538,
        "967154 63503c 516167 4e4442 413b3a 42281e a99771",
        "brim",
        "wool",
        0.70,
    ),
    Look(
        48,
        1,
        1.031,
        0.648,
        "34465e 3d5872 75392c 475762 304158 813d34 b2874a",
        "dock",
        "parka",
        0.52,
    ),
    Look(
        54,
        5,
        0.924,
        0.564,
        "305450 243a3b bb7349 557452 393341 946c44 bda070",
        "bobble",
        "long_down",
        0.73,
    ),
    Look(
        69,
        3,
        0.999,
        0.822,
        "b07a32 644c35 364355 303441 393e36 313238 a28d71",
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
                pitch = 0.037 * cos(t) if not gentleman else 0.018 * cos(t)
                sag = (
                    (-0.027 * cos(t) + 0.008 * sin(3 * t))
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
                            0.204 + 0.011 * cos(t) - 0.013 * s,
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
        drop(pin, (0.038, 0.042, 0.038), ink * 1.04, WOOL, 18, 10)
        for i in range(45):
            v = seed.normal(size=3)
            v = v / np.linalg.norm(v)
            drop(
                pin + 0.036 * v,
                (0.008, 0.01, 0.009),
                ink * (0.89 + 0.31 * seed.random()),
                WOOL,
                6,
                3,
            )
    else:
        pos = A(rows[max(3, k // 2)][9])
        drop(pos, (0.013, 0.011, 0.01), look.trim, SHOE)
        drop(pos + [0.007, 0, 0.006], (0.005, 0.005, 0.004), look.accent)
    if style == "rib":
        p.braid(0)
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
        self.n = 40
        w = 0.94 if l.woman else 1.0
        f = l.padded or l.cut == "parka"
        skirt = l.hem < 0.62
        self.coords = [
            (l.hem, 0.293 if skirt else 0.231, 0.206 if skirt else 0.166, -0.007),
            (0.845, 0.235 if skirt else 0.226, 0.17, -0.007),
            (0.93, 0.213, 0.16, -0.008),
            (1.04, 0.178 if l.woman else 0.203, 0.145, 0.0),
            (1.14, 0.186 if l.woman else 0.205, 0.146, 0.006),
            (1.248, 0.193, 0.162, 0.01),
            (1.344, 0.205, 0.157, 0.01),
            (1.407, 0.201, 0.132, 0.003),
            (1.45, 0.151, 0.117, 0.001),
            (1.48, 0.078, 0.073, 0.0),
        ]
        self.width = w * (1.042 if f else 1.0)
        self.quilt = {"down": 0.108, "sport": 0.144, "long_down": 0.075}.get(l.cut, 0.0)
        self.bias = 0.011 if f else 0.0

    def fold(self, t, y):
        if not self.quilt:
            return 0.0
        v = self.quilt
        # The front of a down jacket is stitched in offset chevrons.
        angle = (0.008 if self.l.cut == "sport" else 0.049) * abs(sin(t))
        cycle = abs(
            ((y - self.l.hem + angle + 0.008 * sin(3 * t + y * 13)) / v + 0.5) % 1 - 0.5
        )
        return (
            (0.115 if self.l.cut == "long_down" else 0.155)
            * v
            * ((1.0 - exp(-51 * cycle * cycle)) - 0.55)
        )

    def at(self, t, y, lift=0):
        l = self.l
        rx, rz, d = p.profile(self.coords, y)
        crease = 0.003 * cos(8 * t + 15 * y + l.guest) + 0.0023 * sin(13 * t - 28 * y)
        fall = 1.0 - smooth(l.hem, 0.984, y)
        gather = 0.0088 * fall * cos(12 * t - 1.11 * y + 0.35 * l.guest)
        pocket = 0.006 * exp(-190 * (y - 0.926) ** 2) * cos(4 * t)
        pleat = crease + gather + self.fold(t, y) + pocket
        h = y + 0.005 * cos(3 * t - 10 * y) + 0.011 * fall * sin(4 * t)
        if l.cut == "parka":
            h -= 0.063 * fall * max(0.0, -cos(t)) ** 3
        shift = pleat + self.bias + lift
        return np.array(
            [self.width * (rx + shift) * sin(t), h, d + (rz + shift) * cos(t)]
        )

    def cord(self, angle, lo, hi, r, ink, lift=0.002, kind=COAT):
        tube([self.at(angle, y, lift) for y in steps(lo, hi, 48)], r, ink, kind, 5)

    def lapel(self, side):
        l = self.l
        # Bias-cut collar with a notched edge and a folded underlayer.
        a = 0.03 if l.cut == "pea" else 0.0
        profile = [
            (1.087, 0.005, 0.037),
            (1.162, 0.018, 0.22),
            (1.23, 0.035, 0.36),
            (1.312, 0.064, 0.63 + a),
            (1.331, 0.086, 0.525),
            (1.348, 0.104, 0.71 + a),
            (1.378, 0.131, 0.675),
            (1.412, 0.191, 0.58),
            (1.439, 0.306, 0.51),
        ]
        rows = []
        for y, left, right in profile:
            row = []
            for v in np.arange(24) * T / 24:
                factor = 0.5 + 0.5 * sin(v)
                row.append(
                    self.at(
                        side * (left * (1.0 - factor) + right * factor),
                        y,
                        0.015 + 0.009 * cos(v) + 0.012 * factor,
                    )
                )
            rows.append(row)
        shade = l.trim if l.cut in ("wool", "pea") else l.ink * 1.07
        surf(rows, shade, COAT)
        tube([q[6] for q in rows], 0.0021, shade * 0.72, COAT, 5)
        if l.guest == 37 and side > 0:
            pos = self.at(0.517, 1.357, 0.038)
            for i in range(6):
                a = i * T / 6
                stud(pos + [0.012 * sin(a), 0.011 * cos(a), 0], 0.0078, l.wrap)
            stud(pos + [0, 0, 0.005], 0.007, l.accent)

    def pocket(self, side):
        l = self.l
        if l.cut in ("parka", "sport", "wool"):
            y0 = 0.811 if l.cut != "sport" else 0.867
            for y1, y2, k in [(y0, y0 + 0.145, 0.009), (y0 + 0.119, y0 + 0.166, 0.021)]:
                rows = []
                for y in steps(y1, y2, 8):
                    rows.append(
                        [
                            self.at(
                                side * (0.852 + 0.306 * sin(a)), y, k + 0.005 * cos(a)
                            )
                            for a in np.arange(24) * T / 24
                        ]
                    )
                surf(rows, l.trim if k > 0.012 else l.ink, COAT)
                rim(rows[0], 0.0023, l.ink * 0.6)
            stud(self.at(side * 0.84, y0 + 0.14, 0.034), 0.0095, l.accent)
        else:
            seam = [
                self.at(side * (0.422 + 0.501 * q), 0.823 + 0.173 * q, 0.008)
                for q in steps(0, 1, 24)
            ]
            tube(seam, 0.013, l.ink * 0.57)
            tube(A(seam) + A([0.003 * side, 0.003, 0.004]), 0.0097, l.ink * 1.06)
            if l.padded:
                tube(A(seam) - [0.0034 * side, 0, -0.013], 0.0023, l.accent, METAL)
                tip = A(seam[-1])
                tube(
                    [tip, tip + [0, -0.01, 0.018], tip + [0.003, -0.04, 0.02]],
                    0.0033,
                    l.trim,
                    SHOE,
                    6,
                )

    def torso(self):
        l = self.l
        p.zone = "Coat"
        rows = []
        colors = []
        samples = 81 if l.padded else 51
        for y in steps(l.hem, 1.48, samples):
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
                    shade *= 0.97 + 11.0 * self.fold(a, y)
                panel = (
                    l.trim
                    if l.cut == "sport" and y > 1.3 - 0.045 * abs(sin(a))
                    else l.ink
                )
                pig.append(shade * panel)
            rows.append(row)
            colors.append(pig)
        surf(rows, colors, COAT)
        rim(rows[0], 0.004, l.ink * 0.67)
        surf(
            [
                rows[0],
                A(rows[0]) * [0.94, 1.0, 0.94],
                A(rows[0]) * [0.885, 1.06, 0.885],
            ],
            l.trim * 0.57,
            COAT,
        )
        for side in (-1, 1):
            self.pocket(side)
            self.cord(side * 1.362, l.hem + 0.005, 1.366, 0.0023, l.ink * 0.64)
            if l.edge:
                self.lapel(side)
        self.cord(pi, l.hem + 0.004, 1.42, 0.0021, l.ink * 0.78)
        centre = -0.24 if l.cut == "wrap" else -0.16 if l.edge else 0.0
        self.cord(centre, l.hem + 0.001, 1.421, 0.0058, l.ink * 0.54)
        if l.edge:
            for t in [-0.254, 0.255] if l.guest in (39, 47) else [0.045]:
                for y in np.arange(max(0.66, l.hem + 0.057), 1.237, 0.104):
                    if l.guest in (37, 42) and abs(y - 1.026) < 0.05:
                        continue
                    pt = self.at(t, y, 0.003)
                    stud(pt, 0.014, l.trim * 0.51, SHOE)
                    stud(pt + [0, 0, 0.005], 0.009, l.accent * 0.78)
        else:
            self.cord(0.015, l.hem + 0.019, 1.416, 0.003, l.accent, 0.011, METAL)
            self.cord(0.055, l.hem + 0.018, 1.416, 0.0024, l.ink * 1.09, 0.009)
            pt = self.at(-0.043, 1.177 if l.guest == 69 else 1.276, 0.017)
            tube(
                [pt, pt + [0, -0.013, 0.018], pt + [0.012, -0.057, 0.029]],
                0.004,
                l.trim,
                SHOE,
                6,
            )
            stud(pt, 0.006, l.accent)
        if l.guest in (37, 42):
            rows = [
                [self.at(t, y, 0.016) for t in np.arange(64) * T / 64]
                for y in [1.002, 1.028, 1.054]
            ]
            surf(rows, l.trim * 0.94, COAT)
            for q in (0, -1):
                rim(rows[q], 0.0027, l.trim * 0.72)
            pt = self.at(-0.126, 1.028, 0.029)
            frame = A(
                [
                    [-0.036, -0.024, 0],
                    [0.035, -0.024, 0.005],
                    [0.035, 0.024, 0.005],
                    [-0.036, 0.024, 0],
                ]
            )
            rim(pt + frame, 0.004, l.accent, METAL, 7)
            tube(
                [pt + frame[0] + [0, 0.024, 0], pt + [0.011, 0, 0.006]],
                0.0027,
                l.accent,
                METAL,
                6,
            )
            for s in [-1, 1]:
                tube(
                    [self.at(s * 0.991, y, 0.024) for y in steps(0.996, 1.062, 6)],
                    0.0095,
                    l.ink,
                )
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
                points = [self.at(t, y, 0.023) for t in steps(-0.371, 0.371, 17)]
                tube(points, 0.004, l.accent, WOOL, 6)
                left = points[4]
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
        rows = []
        for y, w, d, z in [
            (1.135, 0.015, 0.013, -0.156),
            (1.17, 0.071, 0.032, -0.165),
            (1.222, 0.143, 0.044, -0.172),
            (1.295, 0.184, 0.062, -0.177),
            (1.374, 0.199, 0.071, -0.147),
            (1.425, 0.186, 0.06, -0.145),
            (1.467, 0.146, 0.043, -0.119),
            (1.486, 0.135, 0.037, -0.107),
            (1.481, 0.127, 0.016, -0.095),
        ]:
            row = []
            for a in np.arange(36) * T / 36:
                row.append(
                    [
                        self.width * w * sin(a),
                        y + 0.014 * sin(2 * a + l.guest),
                        z + d * cos(a) + 0.006 * sin(6 * a + 11 * y),
                    ]
                )
            rows.append(row)
        surf(rows, l.ink * 0.94, COAT)
        rim(rows[6], 0.004, l.trim)
        if l.guest == 48:
            # Fleece ruff on the outer side, clear of the ears.
            path = []
            for t in steps(-1.0, 1.0, 45):
                path.append(
                    [
                        0.178 * t,
                        1.416 - 0.112 * t * t - 0.026 * cos(6 * t),
                        -0.213 + 0.064 * t * t,
                    ]
                )
            tube(path, 0.023, "78675a", WOOL, 9)
            rng = np.random.default_rng(16)
            for q in path:
                drop(
                    q + rng.normal(0, 0.006, 3),
                    (0.019, 0.024, 0.021),
                    col("887665") * (0.86 + 0.25 * rng.random()),
                    WOOL,
                    8,
                    4,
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
                    0.076
                    + 0.051 * sin(t * pi) ** 0.63
                    + 0.036 * (1.0 - t)
                    + 0.009 * cos(6 * t * pi + 2 * a)
                    + 0.009 * sin(2 * a + l.kind)
                )
                d = (
                    0.086
                    + 0.071 * sin(t * pi) ** 0.58
                    + 0.045 * (1.0 - t)
                    + 0.008 * cos(6 * t * pi + 2 * a)
                )
                d += 0.033 * max(0.0, cos(a)) ** 2 * sin(pi * t) ** 0.52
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
        rim(rows[-1], 0.0046, l.wrap * 0.78, WOOL)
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
    p.zone = "Leg" + ("L" if s > 0 else "R")
    h = l.boot
    tucked = l.tucked
    start = (
        h - 0.056 if tucked else {39: 0.108, 47: 0.109, 48: 0.131, 69: 0.102}[l.guest]
    )
    leg = 1.0 if not l.woman else 0.895
    if l.guest == 69:
        leg = 1.03
    rr, dd = fit
    rows = []
    colors = []
    for y in steps(start, 0.966, 52):
        w, d = p.profile(
            [
                (0.084, 0.071, 0.085),
                (0.154, 0.069, 0.083),
                (0.28, 0.057, 0.068),
                (0.384, 0.060, 0.074),
                (0.476, 0.063, 0.078),
                (0.54, 0.066, 0.074),
                (0.636, 0.077, 0.082),
                (0.823, 0.093, 0.104),
                (0.961, 0.092, 0.114),
            ],
            y,
        )
        w *= leg
        d *= leg
        if tucked:
            clear = 1.0 - smooth(h - 0.007, h + 0.067, y)
            w = w + clear * (min(w, rr - 0.011) - w)
            d = d + clear * (min(d, dd - 0.012) - d)
        else:
            clear = 1.0 - smooth(h + 0.012, h + 0.16, y)
            w += clear * max(0.0, rr + 0.016 - w)
            d += clear * max(0.0, dd + 0.018 - d)
        pressed = l.guest in (39, 47)
        yoke = smooth(0.708, 0.87, y)
        center_x = s * (0.098 - 0.016 * yoke)
        center_z = 0.017 * exp(-23.0 * (y - 0.474) ** 2) - 0.018 * yoke
        row = []
        pig = []
        for t in np.arange(24) * T / 24:
            bottom = exp(-19.0 * max(0.0, y - h))
            line = cos(t * 2.7 + 0.019 * l.guest)
            turn = 0.0031 * cos(9.0 * t + 6.6 * y) + 0.0023 * sin(7.0 * t + y * 18.0)
            wave = 0.005 * exp(-128.0 * (y - 0.457) ** 2) * sin(
                77.0 * y + 3 * t
            ) + 0.0027 * line * sin(117 * y + 2 * t)
            crease = (
                turn
                + 0.7 * wave
                + (0.0027 * sin(137 * y + 5 * t) + 0.003 * cos(103 * y + t)) * bottom
            )
            if tucked:
                crease *= smooth(h - 0.018, h + 0.021, y)
            if pressed:
                crease = crease * 0.52 + 0.0052 * abs(cos(t)) ** 54
            pt = [
                center_x + (w + crease) * sin(t),
                y + 0.004 * sin(3 * t + y * 19.0),
                center_z + (d + crease) * cos(t),
            ]
            row.append(pt)
            pig.append(l.trouser * (0.96 + 0.04 * cos(3 * t + l.guest) + crease * 8))
        rows.append(row)
        colors.append(pig)
    surf(rows, colors, DENIM)
    outer = 6 if s > 0 else 18
    pos = [q[outer] for q in rows]
    tube(pos, 0.0019, l.trouser * 0.68, DENIM, 5)
    if not tucked:
        rim(rows[0], 0.0035, l.trouser * 0.59, DENIM, 6)
        inner = A(rows[0]) + [0, -0.0012, 0]
        inner[:, 0] = (inner[:, 0] - s * 0.098) * 0.89 + s * 0.098
        inner[:, 2] *= 0.84
        surf([rows[0], inner, inner + [0, 0.023, 0]], l.trouser * 0.38, DENIM)
    if l.guest == 48:
        # A folded denim cuff, contrasting piping and a flat-felled seam.
        lip = [
            [
                (A(pt) - [s * 0.098, 0, 0.0]) * [1.045, 1.0, 1.045]
                + [s * 0.098, 0, 0.0]
                for pt in row
            ]
            for row in rows[:4]
        ]
        surf(lip, l.trouser * 1.52, DENIM)
        rim(lip[3], 0.0034, l.trouser * 0.73, DENIM)
        tube(A(pos) + [s * 0.001, 0.0, 0.005], 0.0012, "936a47", DENIM, 4)
        for k in range(1, len(pos) - 1, 3):
            tube(
                A(pos[k : k + 2]) + [s * 0.001, 0.0, -0.005], 0.0011, "936a47", DENIM, 4
            )
    if l.guest == 69:
        # A gusset and flap on the outer thigh.
        aux = []
        for row in rows[30:41]:
            lower = A(row)[outer - 3 : outer + 4] + [s * 0.013, 0, 0]
            face = np.concatenate([lower, lower[::-1] - [s * 0.015, 0, 0]])
            aux.append(face)
        surf(aux, l.trouser * 0.92, DENIM)
        rim(aux[-3], 0.0032, l.trouser * 0.59, DENIM)
        drop(aux[-2][3], (0.005, 0.007, 0.007), l.accent, METAL)
    if pressed:
        tube([q[0] for q in rows], 0.00165, l.trouser * 1.15, DENIM, 4)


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
            [c + [w * sin(t), y, z + d * cos(t)] for t in np.arange(20) * T / 20]
        )
    surf(rows, colour, kind)
    for k in [3, 4, 5]:
        rim(rows[k], 0.0023, sewn, kind)
    if holder:
        # The handle runs through (0.024,-0.056,0.014), parallel to +Z.
        # Curl the fingers around a free 16 mm radius instead of attaching
        # the shaft to the surface of an open palm.
        for j in range(4):
            path = []
            z = 0.047 - 0.022 * j
            for q in steps(0, 1, 10):
                a = pi * (1.0 + q * 1.11)
                path.append(
                    c
                    + [
                        0.023 + 0.031 * cos(a),
                        -0.055 + 0.033 * sin(a),
                        z + 0.001 * sin(a),
                    ]
                )
            path[0] = c + [-0.003, -0.036, z * 0.74]
            path[1] = c + [-0.016, -0.052, z * 0.904]
            path[2] = c + [-0.017, -0.071, z * 0.964]
            tube(path, np.linspace(0.013, 0.010, 10), colour, kind, 9)
            drop(path[1], (0.014, 0.019, 0.013), colour, kind)
            drop(path[-1], (0.01, 0.01, 0.01), colour, kind)
        thumb = c + A(
            [
                [0.004, -0.007, 0.03],
                [0.031, -0.018, 0.047],
                [0.048, -0.033, 0.043],
                [0.052, -0.05, 0.026],
            ]
        )
    elif leather:
        for j in range(4):
            bend = 0.011 + 0.002 * j
            z = 0.045 - j * 0.022
            length = [0.064, 0.074, 0.069, 0.055][j]
            start = c + [0.006 * s, -0.056, z]
            finger = [
                start
                + [
                    s * bend * (1.0 - cos(q * 1.61)) * (-1.5),
                    -0.014 - length * q,
                    0.003 * q,
                ]
                for q in steps(0, 1, 8)
            ]
            finger[0] = start
            tube(finger, steps(0.013, 0.0093, 8), colour, kind, 9)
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
    n = 24
    for t in steps(0, 1, 54):
        y = 1.429 - 0.606 * t
        cx = s * (0.169 + 0.108 * min(1.0, t * 1.54) - 0.007 * t)
        cz = 0.079 * t
        radius = np.interp(
            t,
            [0, 0.035, 0.095, 0.26, 0.43, 0.58, 0.815, 0.946, 1.0],
            [0.015, 0.056, 0.084, 0.076, 0.075, 0.069, 0.062, 0.059, 0.058],
        )
        radius *= 0.944 if l.woman else 1.0
        if l.padded:
            radius += 0.009
        row = []
        pig = []
        for a in np.arange(n) * T / n:
            pleat = 0.0022 * sin(39 * t + 2 * a + l.guest) + 0.0026 * cos(9 * a + 8 * t)
            wrinkle = 0.0053 * sin(89 * t - 3 * a) * exp(-53 * (t - 0.56) ** 2)
            if l.padded:
                pleat += 0.0052 * cos((29 if l.guest == 69 else 40) * t + 1.31 * sin(a))
            r = radius + pleat + wrinkle
            row.append([cx + r * sin(a), y, cz + r * cos(a)])
            ink = l.trim if t > 0.942 or (t < 0.22 and l.guest == 69) else l.ink
            pig.append(
                ink * (0.966 + pleat * 10 + wrinkle * 6 + 0.03 * cos(7 * a + 4 * y))
            )
        rows.append(row)
        colors.append(pig)
    surf(rows, colors, COAT)
    outer = n // 4 if s > 0 else 3 * n // 4
    tube([row[outer] for row in rows], 0.0021, l.ink * 0.63)
    for k in [-1, -4]:
        rim(rows[k], 0.003, l.trim)
    inner = (A(rows[-1]) - [s * 0.27, 0.823, 0.079]) * [0.63, 1.0, 0.66] + [
        s * 0.27,
        0.826,
        0.079,
    ]
    surf([rows[-1], inner], l.trim * 0.37, COAT)
    if l.edge:
        for k in range(-4, -9, -2):
            drop(rows[k][outer], (0.005, 0.009, 0.009), l.accent * 0.84, METAL, 9, 5)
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
    source = p.ROOT / "build/patrons"
    source.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(source / "front.blend"), compress=True)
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
