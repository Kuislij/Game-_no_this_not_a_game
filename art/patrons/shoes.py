"""Opera forecourt footwear, shaped in Blender through people.py's mesh helpers.

The last, sewing lines, closures, sole and tread are authored here in mm.
+Z is forward, the canonical left foot has its outside on +X. The module
only appends to people.V/F/C/M/W and uses the existing ankle skin zone.
"""

import itertools
from math import cos, pi, sin

import numpy as np

# Public fitting data, metres. Each top is centred over its ankle.
heights = {
    37: 0.238,
    39: 0.148,
    42: 0.345,
    44: 0.205,
    47: 0.154,
    48: 0.185,
    54: 0.267,
    69: 0.132,
}
cuffs = {
    37: (0.060, 0.066),
    39: (0.051, 0.056),
    42: (0.065, 0.073),
    44: (0.067, 0.073),
    47: (0.053, 0.057),
    48: (0.061, 0.065),
    54: (0.064, 0.072),
    69: (0.054, 0.058),
}
tucked = (37, 42, 44, 54)
# Half-width at the ball, sole, heel lift, toe spring, upper, trim, sole, thread.
cuts = {
    37: (50, 16, 34, 8, "773b35", "441f24", "231c1d", "bd8b71"),  # oxblood strap
    39: (56, 20, 9, 6, "593a2c", "312120", "201e21", "90633f"),  # cap-toe Derby
    42: (49, 15, 36, 8, "48272d", "703439", "211c20", "ae7958"),  # long riding boot
    44: (62, 33, 5, 10, "a39383", "504949", "474343", "c5b8a7"),  # insulated overshoe
    47: (56, 20, 17, 7, "8c4b2b", "472a25", "272126", "c69562"),  # Chelsea
    48: (63, 28, 8, 11, "966241", "453632", "202127", "c18859"),  # lugged mountaineer
    54: (54, 22, 12, 8, "4f3932", "302423", "302a28", "bc9672"),  # shearling lace-up
    69: (59, 24, 10, 14, "262b37", "505a60", "24262b", "ae8144"),  # runner
}
N = 32
TAU = 2 * pi
A = np.asarray


def ease(low, high, u):
    v = np.clip((u - low) / (high - low), 0.0, 1.0)
    return v * v * (3.0 - 2.0 * v)


class Boot:
    def __init__(self, p, guest, side):
        self.p, self.id, self.side = p, guest, side
        self.h = heights[guest] * 1000.0
        self.cuff = A(cuffs[guest]) * 1000.0
        self.w, self.sole, self.lift, self.spring, *palette = cuts[guest]
        self.hide, self.trim, self.dark, self.thread = map(p.col, palette)
        self.rubber = getattr(p, "RUBBER", 8)
        self.gold = p.col("b99058" if guest in (37, 42, 54) else "8c8375")
        self.heavy = guest in (44, 48, 54, 69)
        self.slim = guest in (37, 42)
        self.angles = np.arange(N) * TAU / N
        self.c = np.cos(self.angles)
        self.s = np.sin(self.angles)
        self.rng = np.random.default_rng(1161 + guest * 2 + side)

    def m(self, v):
        return (A(v) + [98.0, 0.0, 0.0]) * [0.001 * self.side, 0.001, 0.001]

    def closed(self, rows, ink, mat=None):
        rows = self.m(rows)
        if self.side < 0:
            rows = rows[:, ::-1]
            if np.ndim(ink) == 3:
                ink = ink[:, ::-1]
        self.p.surf(rows, ink, self.p.SHOE if mat is None else mat)

    def line(self, pts, width, ink, mat=None, n=5):
        self.p.tube(
            self.m(pts), A(width) * 0.001, ink, self.p.SHOE if mat is None else mat, n
        )

    def stud(self, pos, size, ink, mat=None, n=7):
        self.p.drop(
            self.m(pos),
            A(size) * 0.001,
            ink,
            self.p.METAL if mat is None else mat,
            n,
            4,
        )

    def strip(self, v, ink, mat=None):
        """Open patch. Orient all seams in the same direction as the upper."""
        v = self.m(v)
        m, n = v.shape[:2]
        j = np.arange(n * (m - 1)).reshape(m - 1, n)[:, :-1]
        faces = np.stack((j, j + 1, j + n + 1, j + n), axis=-1).reshape(-1, 4)
        if self.side < 0:
            faces = faces[:, ::-1]
        color = np.broadcast_to(self.p.col(ink), v.shape).reshape(-1, 3)
        self.p.append(
            v.reshape(-1, 3), faces, color, self.p.SHOE if mat is None else mat
        )

    def foot(self, z):
        # The medial arch is hollow and the big toe sits inboard of the ankle.
        tip = {
            37: 0.501,
            42: 0.423,
            39: 0.595,
            44: 0.744,
            47: 0.57,
            48: 0.727,
            54: 0.661,
            69: 0.62,
        }[self.id]
        u = np.interp(
            z,
            [
                -94,
                -91,
                -84,
                -70,
                -52,
                -31,
                -7,
                19,
                44,
                74,
                108,
                132,
                151,
                172,
                184,
                191,
                194,
            ],
            [
                0,
                0.31,
                0.52,
                0.71,
                0.79,
                0.80,
                0.77,
                0.77,
                0.82,
                0.92,
                1.0,
                0.992,
                0.94,
                tip + 0.115,
                tip,
                0.31,
                0,
            ],
        )
        if self.slim:
            u *= 1.0 - 0.081 * ease(139, 192, z)
        shift = 5.2 * np.exp(-(((z - 18.0) / 46.0) ** 2)) - (
            9.2 if self.slim else 6.3
        ) * ease(97.0, 189.0, z)
        return shift, u * self.w

    def floor(self, z):
        return self.spring * ease(139, 201, z) + 2.4 * (1.0 - ease(-96, -67, z))

    def level(self, z):
        return self.sole + self.floor(z) + self.lift * (1.0 - ease(-19, 91, z))

    def bottom(self, everyday=False):
        z = 50.0 + 144.0 * self.c
        offset, radius = self.foot(z)
        half = np.sign(self.s) * radius
        arch = (1.0 - ease(48.0, 86.0, z)) * ease(-34.0, 8.0, z)
        # Recessed waist, segmented midsole, outsole and rolled storm welt.
        rise = self.lift if self.id not in (44, 48, 69) else 1.7
        lo = (
            self.floor(z)
            + (7.2 if self.heavy else 4.0)
            + rise * (1.0 - ease(-19.0, 77.0, z))
        )
        lo += arch * (6.0 if self.slim else 4.0)
        hi = self.level(z)
        edge = self.thread * 0.68 if self.id != 69 else self.p.col("777877")
        middle = self.dark * 1.17
        if self.id in (69, 44):
            middle = self.p.col("767778" if self.id == 69 else "837668")
        if self.id in (37, 47):
            middle = self.trim * 1.11
        stack = [
            (0.0, 0.93, 0.978, self.dark * 0.81),
            (0.065, 0.988, 0.996, self.dark),
            (0.23, 1.0, 1.0, self.dark * 1.06),
            (0.29, 0.991, 0.999, self.dark * 0.86),
            (0.34, 0.994, 1.0, middle * 0.88),
            (0.68, 0.988, 0.998, middle),
            (0.74, 0.962, 0.993, self.dark * 0.76),
            (0.805, 0.994, 0.998, edge),
            (0.94, 0.982, 0.993, edge * 1.14),
            (1.0, 0.91, 0.982, self.dark * 0.83),
        ]
        sole = []
        pigment = []
        for f, b, k, color in stack:
            y = lo + (hi - lo) * f
            sole.append(np.c_[offset + half * b, y, 50.0 + (z - 50.0) * k])
            salt = self.rng.random((N, 1)) ** 3 * (1.0 - f)
            pigment.append(
                color * (0.94 + 0.10 * self.rng.random((N, 1)))
                + salt * [0.043, 0.044, 0.048]
            )
        self.closed(sole, A(pigment), self.rubber)
        # Cap with a narrow strip through the centre lines, matching the toe spring.
        lower, upper = sole[0], sole[-1]
        self.strip(
            [[lower[0], *lower[:15:-1]], lower[:17]], self.dark * 0.77, self.rubber
        )
        self.strip(
            [upper[:17], [upper[0], *upper[:15:-1]]], self.dark * 0.73, self.rubber
        )
        self.line([*sole[8], sole[8][0]], 1.19, edge * 1.26, self.rubber, 5)
        if self.heavy:
            self.line([*sole[5], sole[5][0]], 1.54, self.dark * 0.72, self.rubber, 4)
        if not everyday:
            self.stitch([*sole[8], sole[8][0]], self.thread * 1.22)
        if self.id in (37, 39, 42, 47, 54):
            self.heel()
        if everyday:
            # A continuous wear layer replaces the individual beveled cleats.
            if self.id in (44, 48, 69):
                land = self.floor(z)
            else:
                land = self.floor(z) + rise * (1.0 - ease(-19.0, 77.0, z))
            pad = np.c_[offset + half * 0.904, land, 50.0 + (z - 50.0) * 0.971]
            self.closed([pad, lower], self.dark, self.rubber)
            self.strip([[pad[0], *pad[:15:-1]], pad[:17]], self.dark, self.rubber)
        else:
            self.tread()

    def heel(self):
        # Stacked leather on a non-slip rubber lift. The heel breast is
        # almost flat, and the back narrows towards the contact patch.
        rear = -88.0 if self.slim else -91.0
        front = -25.0 if self.slim else -16.0
        z = rear + (front - rear) * (0.5 + 0.5 * np.sign(self.c) * abs(self.c) ** 0.65)
        x = (
            self.w
            * (0.594 if self.slim else 0.717)
            * np.sign(self.s)
            * abs(self.s) ** 0.59
        )
        tint = 0.40 * self.hide + 0.60 * self.dark
        layers = [
            (0.0, 0.86, self.dark * 0.68),
            (3.8, 0.92, self.dark),
            (5.0, 0.87, tint * 0.81),
            (6.0, 0.90, tint * 1.2),
            (self.lift * 0.62 + 3.0, 0.965, tint),
            (self.lift * 0.62 + 4.0, 0.95, tint * 1.31),
            (self.lift + 8.0, 1.0, tint),
        ]
        rows = []
        for y, b, _ in layers:
            k = b if not self.slim else b * b
            rows.append(np.c_[x * k, np.full(N, y), z * k - 53.0 * (1.0 - k)])
        self.closed(rows, A([[v[2]] for v in layers]), self.rubber)
        self.strip(
            [[rows[0][0], *rows[0][:15:-1]], rows[0][:17]],
            self.dark * 0.83,
            self.rubber,
        )

    def tread(self):
        # Bevelled V blocks with broad ground contacts. Melted snow collects
        # in selected recesses rather than forming an even white stripe.
        start = -74 if self.id in (44, 48, 69) else 42
        pitch = {44: 20, 48: 22, 69: 19, 54: 17}.get(self.id, 15)
        for k, z in enumerate(range(start, 179, pitch)):
            shift, r = self.foot(z)
            if z < -45 or z > 141:
                r = min(self.foot(z - 0.53 * pitch)[1], self.foot(z + 0.53 * pitch)[1])
            land = self.floor(z)
            if -23 < z < 64:
                land += self.lift * (1.0 - ease(-23.0, 72.0, z)) + 3.4
            height = self.level(z) - land
            for sign in (-1, 1):
                u0 = 0.06
                u1 = 1.016 if self.heavy else 0.89
                length = pitch * 0.295
                slant = (4.1 if self.heavy else 2.0) * (1 if k % 2 else -1)
                points = [
                    (u0, -length),
                    (u1 - 0.1, -length),
                    (u1, -0.51 * length),
                    (u1, 0.68 * length),
                    (u1 - 0.1, length),
                    (u0, length),
                ]
                if sign > 0:
                    points.reverse()

                def row(
                    y,
                    scale,
                    shift=shift,
                    sign=sign,
                    r=r,
                    land=land,
                    z=z,
                    slant=slant,
                    points=points,
                ):
                    return [
                        [
                            shift + sign * r * (0.5 + (u - 0.5) * scale),
                            land + y,
                            z + t * scale + u * slant,
                        ]
                        for u, t in points
                    ]

                color = self.dark * (0.86 + 0.27 * self.rng.random())
                self.closed(
                    [
                        row(0.0, 0.86),
                        row(1.3, 1.0),
                        row(min(height - 3.0, 13.0 if z < 0.0 else 17.0), 1.0),
                    ],
                    A([[color * 0.76], [color * 1.11], [color * 0.82]]),
                    self.rubber,
                )
                base = row(0.0, 0.86)
                self.strip([base[:3], base[5:2:-1]], color, self.rubber)

    def upper(self):
        # Continuous quarters from the welt, around the instep and up the calf.
        # Each line is a differently shaped horizontal cut through the last.
        P, C = [], []
        off, width = self.foot(50.0 + 144.0 * self.c)
        ox = off + np.sign(self.s) * width
        toe = {
            37: 0.79,
            39: 0.906,
            42: 0.72,
            44: 1.19,
            47: 0.886,
            48: 1.046,
            54: 0.979,
            69: 0.845,
        }[self.id]
        ankle = self.w * 0.55 + self.cuff[0] * 0.325
        top = 117.0 if self.id == 69 else 126.0
        # Rise, front Z, back Z, side fullness, transition to ankle ellipse.
        profiles = [
            (-2, 187, -88, 0.931, 0.0),
            (4, 189, -90, 0.937, 0.0),
            (17, 186, -91, 0.966, 0.02),
            (28, 173, -91, 0.955, 0.10),
            (36, 150, -91, 0.914, 0.17),
            (42, 119, -90, 0.89, 0.27),
            (48, 98, -89, 0.905, 0.37),
            (55, 80, -87, 0.894, 0.50),
            (64, 69, -84, 0.885, 0.66),
            (74, 62, -80, 0.88, 0.80),
            (85, 56, -77, 0.86, 0.92),
            (96, 53, -74, 0.858, 1.0),
        ]
        toe_bend = 3.0 if self.slim else 5.0 if self.heavy else 0.0
        for j, (rise, front, back, full, b) in enumerate(profiles):
            front -= toe_bend * ease(3.0, 7.0, j) * (1.0 - ease(7.0, 10.0, j))
            if self.id not in tucked:
                back += 12.5 * ease(5.0, 11.0, j)
                front -= 3.8 * ease(6.0, 11.0, j)
            z = back + (front - back) * (0.5 + 0.5 * self.c)
            # Migrate the arch gently from the medial side to under the ankle.
            x = ox * full * (1.0 - b) + ankle * self.s * b
            y = self.level(z) + rise * (1.0 + (toe - 1.0) * ease(-21.0, 111.0, z))
            y = y * (1.0 - ease(7.0, 11.0, j)) + (top + (j - 11) * 8) * ease(
                7.0, 11.0, j
            )
            fold = np.sin(self.angles * 3.0 + 0.81 * j + self.id)
            y += 0.94 * fold * ease(1.0, 4.0, j)
            # Fine compression lines where the vamp flexes, fading into the quarters.
            pinch = max(0.0, 1.0 - abs(j - 6.0) * 0.29) * np.maximum(self.c, 0.0) ** 2
            bend = (1.16 * sin(j * 2.7 + 0.61 * self.id) + 0.83 * fold) * pinch
            y += bend * (0.64 if self.id == 69 else 1.43)
            z += bend * 1.43
            # Rounded, polished toe. Hollow the waist below the lacing and
            # bring the ankle bones out as the vamp starts to turn vertical.
            y -= (
                (5.4 if self.heavy else 4.2)
                * self.s**2
                * ease(58.0, 133.0, z)
                * ease(1.0, 4.0, j)
            )
            hollow = np.exp(-(((z - 13.0) / 35.0) ** 2)) * ease(1.0, 4.0, j)
            x -= self.s * (hollow * (4.6 - self.s * 2.7))
            y += 2.35 * ease(82.0, 126.0, z) * ease(1.0, 4.0, j) * self.c**4
            tint = (0.78 + 0.215 * ease(0, 2, j)) * (
                0.946 + 0.086 * self.c + 0.047 * fold
            )
            tint += 0.055 * bend
            if self.id in (44, 48, 69):
                # Sewn mudguards rise at the heel and tip.
                fabric = self.trim if j < 3 else self.hide
                if self.id == 48 and j < 3:
                    fabric = self.dark
            else:
                fabric = self.hide
            if self.id == 39:
                tint *= 1.0 - 0.16 * ease(132.0, 142.0, z)
            if self.id in (37, 42):
                tint *= 1.0 - 0.152 * ease(138.0, 180.0, z)
            if self.id == 47:
                tint *= 1.0 - 0.225 * ease(134.0, 184.0, z)
            P.append(np.c_[x, y, z])
            C.append(fabric * tint[:, None])
        h = self.h
        steps = max(3, round((h - top) / 11.0))
        for i in range(1, steps + 1):
            t = i / steps
            y = top + (h - top) * t
            belly = ease(0.0, 1.0, t)
            a = self.angles
            wr = np.exp(-(((y - 153.0) / 33.0) ** 2)) * sin(2.42 * i) * (1.0 - t)
            rx = ankle * (1.0 - belly) + self.cuff[0] * belly
            rz = (63.5 if self.id in tucked else 55.35) * (1.0 - belly) + self.cuff[
                1
            ] * belly
            wave = wr * (1.9 + 1.23 * np.sin(3.0 * a + 0.8 * i))
            tension = np.exp(-(((y - 162.0) / 43.0) ** 2)) * (1.0 - ease(0.52, 0.92, t))
            arch = np.exp(-(((y - 142.0) / 38.0) ** 2)) * np.sin(pi * t)
            short = 3.12 * tension * np.sin(2.24 * i + 2.42 * self.s + 0.33 * self.side)
            wave += short
            if self.slim:
                wave -= arch * 5.25
                wave += 3.87 * np.sin(pi * t) ** 2
            if self.id == 44:
                wave += 3.4 * sin(5.0 * pi * t)
            if self.id in (42, 54):
                wave += 1.4 * np.sin(2 * a + 0.94 * i) * np.sin(pi * t)
            z = (-10.5 if self.id in tucked else -6.15) * (1.0 - belly) + (
                rz + wave
            ) * self.c
            x = (rx + wave) * self.s
            rank = y + (1.0 - belly) * np.sin(2 * a + 1.64 * i) * 1.57
            if self.id == 42:
                rank += 8.7 * self.s * belly
                z -= 5.81 * np.sin(t * pi) ** 2
            tint = (
                0.934
                + 0.014 * wave
                + 0.033 * short
                + 0.046 * self.c
                + 0.045 * np.sin(3.0 * a + 1.2 * i)
            )
            fabric = self.trim if self.id == 48 and t > 0.66 else self.hide
            P.append(np.c_[x, rank, z])
            C.append(fabric * tint[:, None])
        self.rows = A(P)
        self.rim = len(P) - 1
        self.closed(P, A(C))
        # Fold the top edge back inside the boot, leaving room for the cuff.
        inners = [P[-1]]
        for x, y, z in [
            (0.968, -0.4, 0.968),
            (0.91, -0.9, 0.915),
            (0.88, -3.0, 0.88),
            (0.86, -27.0, 0.83),
        ]:
            inners.append(
                np.c_[
                    self.cuff[0] * self.s * x,
                    P[-1][:, 1] + y,
                    self.cuff[1] * self.c * z,
                ]
            )
        self.closed(inners, A([[self.hide * v] for v in (1.0, 1.12, 0.87, 0.55, 0.24)]))
        # Drape all attachments on this same surface, including eyelets.
        tangent = np.roll(self.rows, -1, axis=1) - np.roll(self.rows, 1, axis=1)
        normal = np.cross(tangent, np.gradient(self.rows, axis=0))
        self.normals = normal / np.maximum(
            1e-8, np.linalg.norm(normal, axis=2, keepdims=True)
        )

    def q(self, t, j, raised=0.0):
        """Bilinear position on the upper. t is a cut, j is a meridian."""
        t = min(max(t, 0.0), self.rim)
        j = j % N
        r = min(int(t), self.rim - 1)
        k = int(j)
        k2 = (k + 1) % N
        u, v = t - r, j - k

        def bilinear(m):
            return (1.0 - u) * ((1.0 - v) * m[r, k] + v * m[r, k2]) + u * (
                (1.0 - v) * m[r + 1, k] + v * m[r + 1, k2]
            )

        return bilinear(self.rows) + raised * bilinear(self.normals)

    def cut(self, t, start=0, stop=N, raised=1.0):
        return [
            self.q(t, j, raised)
            for j in np.linspace(start, stop, round(abs(stop - start)) + 1)
        ]

    def seam(self, t, start, stop, thread=None, weight=1.0):
        c = self.thread if thread is None else thread
        self.line(self.cut(t, start, stop, 0.91), 1.25 * weight, self.trim * 0.79, n=4)
        self.line(self.cut(t + 0.16, start, stop, 1.36), 0.69 * weight, c, n=4)

    def stalk(self, j, r0, r1, ink):
        path = [
            self.q(t, j, 1.12) for t in np.linspace(r0, r1, round(abs(r1 - r0)) + 1)
        ]
        self.line(path, 1.26, ink, n=4)

    def band(self, low, high, tint, bulge=2.0, material=None):
        rows, tones = [], []
        for t, d, f in [
            (low, 0.23, 0.55),
            (low, bulge, 1.0),
            (high, bulge, 1.08),
            (high, 0.23, 0.75),
        ]:
            if self.id == 44 and bulge > 3.0:
                # The baffle is sewn under the facing. Leave the eye stays
                # and the full lace chain exposed, even when the shin bends.
                rows.append(
                    [
                        self.q(t, j, 0.14 + d * ease(3.0, 4.7, min(j, N - j)))
                        for j in range(N)
                    ]
                )
            elif self.id == 69:
                rows.append(self.cut(t, -10.65, 10.65, d))
            else:
                rows.append(self.cut(t, raised=d)[:-1])
            tones.append([tint * f])
        (self.strip if self.id == 69 else self.closed)(rows, A(tones), material)

    def stitch(self, path, color):
        # Interrupted stitching on the welt. Triangular yarn is sufficient
        # at a width of a millimetre in the ground-level camera.
        for a, b in itertools.pairwise(path):
            if np.linalg.norm(b - a) < 6.0:
                continue
            mid = (a + b) * 0.5
            self.line([mid * 0.35 + a * 0.65, mid * 0.35 + b * 0.65], 0.96, color, n=4)

    def toe_cap(self, station):
        """Close the toe-cap seam at both sides of the welt, at constant Z."""
        lines = []
        for z in (station, station - 2.85):
            level = np.interp(z, self.rows[:8, 0, 2][::-1], np.arange(8)[::-1])
            half = []
            for t in np.linspace(0.11, level, 10):
                # Denser samples near the crown keep a smooth arch across the toe.
                r = level * (1.0 - (1.0 - t / level) ** 1.61)
                profile = [self.q(r, j)[2] for j in range(10, -1, -1)]
                j = np.interp(z, profile, np.arange(10, -1, -1))
                half.append((r, j))
            pattern = half + [(t, -j) for t, j in half[-2::-1]]
            lines.append([self.q(t, j, 0.88) for t, j in pattern])
        self.line(lines[0], 0.92, self.trim * 0.88, n=4)
        self.stitch(lines[1], self.thread * 0.82)

    def backstay(self, start=12.0, tint=None):
        """Rear counter rising from the sole, stitched on both quarters."""
        if tint is None:
            tint = self.hide * 1.08
        rise = range(6)
        run = [
            start,
            start + 0.07,
            start + 0.31,
            start + 0.74,
            start + 1.29,
            start + 2.28,
        ]
        panel = []
        for t, j in zip(rise, run):
            panel.append([self.q(t, k, 2.31) for k in np.linspace(j, 32.0 - j, 19)])
        self.strip(panel, tint)
        path = (
            [row[0] for row in panel[:-1]]
            + panel[-1]
            + [row[-1] for row in panel[-2::-1]]
        )
        self.line(path, 1.16, self.trim * 0.82, n=4)
        self.stitch(path, self.thread * 1.13)

    def quarters(self, start):
        for s in (-1, 1):
            # Avoid a loose end in the middle of the quarter.
            path = [
                self.q(t, j * s, 1.22)
                for t, j in (
                    (0.13, 7.44),
                    (1.0, 7.28),
                    (2.0, 6.98),
                    (3.0, 6.71),
                    (4.0, 6.11),
                    (5.0, 5.46),
                    (start - 0.4, 4.18),
                    (start, 3.24),
                )
            ]
            self.line(path, 1.14, self.trim * 0.91, n=4)
            self.stitch(path, self.thread * 1.19)

    def strap(self, top, width):
        self.band(top - width, top, self.trim, 3.0)
        self.line(self.cut(top - 0.21, 1, 7, 3.8), 0.64, self.thread, n=4)
        # Rounded buckle, tongue and keeper sitting on the outside of the ankle.
        corners = [
            (0.0, 6.15),
            (0.1, 5.85),
            (0.91, 5.85),
            (1.0, 6.15),
            (1.0, 8.86),
            (0.89, 9.12),
            (0.1, 9.12),
            (0.0, 8.86),
            (0.0, 6.15),
        ]
        pts = [self.q(top - f * width, j, 6.0) for f, j in corners]
        self.line(pts, 1.98, self.gold, self.p.METAL, 6)
        self.line(
            [self.q(top - width * 0.5, j, 6.6) for j in (5.8, 6.9, 8.35)],
            1.24,
            self.gold,
            self.p.METAL,
        )
        for j in (4.6, 3.72):
            self.stud(
                self.q(top - width * 0.5, j, 3.16),
                (1.0, 1.4, 1.47),
                self.dark,
                self.p.SHOE,
            )
        self.line(
            [self.q(top - f * width, 10.3, 4.0) for f in (0.0, 0.5, 1.0)],
            2.42,
            self.hide,
        )

    def lace(self, cuts, cord, width, loops=True):
        # A separate tongue, eye stays and sunken eyelets. One crossing is
        # deliberately above the other and both follow the changing instep.
        wool = self.p.WOOL
        first, last = cuts[0], cuts[-1]
        a = np.linspace(first - 0.32, last + 0.38, max(6, round(last - first) + 3))
        tongue = [
            [self.q(t, j, 1.66) for j in (-2.67, -2.0, -1.0, 0.0, 1.0, 2.0, 2.67)]
            for t in a
        ]
        self.strip(tongue, self.trim * 1.12)
        for side in (-1, 1):
            js = np.array([1.59, 1.76, 2.52, 3.47, 3.59]) * side
            if side < 0:
                js = js[::-1]
            rows = [
                [self.q(t, j, 2.95 if 1.6 < abs(j) < 3.55 else 1.4) for j in js]
                for t in a
            ]
            self.strip(rows, self.hide * 1.11)
            self.line([self.q(t, 3.2 * side, 3.24) for t in a], 0.71, self.thread, n=4)
            self.line(
                [self.q(t, 1.75 * side, 3.07) for t in a], 1.08, self.trim * 0.79, n=4
            )
            for i, t in enumerate(cuts):
                j = 2.26 * side
                # A rolled eyelet sits flush to the local normal of the facing.
                angle = np.arange(7) * TAU / 7.0
                mid = self.q(t, j, 3.0)
                n = self.q(t, j, 4.0) - mid
                e = self.q(t, j + 0.2) - self.q(t, j - 0.2)
                e = e / np.linalg.norm(e)
                f = np.cross(n, e)
                radial = np.outer(np.cos(angle), e) + np.outer(np.sin(angle), f)
                r = 3.42 if self.id == 39 else 4.2
                eye = [
                    mid + (r * b) * radial + n * h
                    for b, h in ((1.0, -0.7), (1.0, 1.4), (0.56, 1.35), (0.57, -0.86))
                ]
                self.closed(eye, self.gold, self.p.METAL)
        count = 7
        for a, b in itertools.pairwise(cuts):
            for side in (-1, 1):
                path = []
                for f in np.linspace(0.0, 1.0, count):
                    t = a + (b - a) * f
                    j = 2.26 * side * (1.0 - 2.0 * f)
                    high = 4.26 + width * (
                        0.77 + (2.2 if side > 0 else 0.19) * sin(pi * f)
                    )
                    path.append(self.q(t, j, high))
                self.line(path, width, cord, wool, 5)
        self.line(self.cut(first, -2.26, 2.26, 5.62), width, cord, wool, 5)
        for s in (-1, 1):
            self.line(
                [self.q(last, j * s, 6.2) for j in (2.26, 1.0, 0.0)], width, cord, wool
            )
        self.stud(self.q(last, 0.0, 7.4), (5.66, 4.17, 4.86), cord, wool)
        if loops:
            for sign in (-1, 1):
                path = []
                for a in np.linspace(0.0, TAU, 10):
                    u = 0.5 - 0.5 * cos(a)
                    path.append(
                        self.q(
                            last + 0.71 * sin(a) - 0.3 * u,
                            sign * 3.75 * u,
                            8.0 + 10.0 * u,
                        )
                    )
                self.line(path, width * 0.92, cord, wool)
                self.line(
                    [
                        self.q(last - t, j * sign, 9.0 + sin(j) * 1.5)
                        for t, j in (
                            (0.0, 0.0),
                            (0.25, 1.35),
                            (0.76, 2.73),
                            (1.54, 3.33),
                            (2.3, 3.67),
                        )
                    ],
                    [width, width, width, width, 0.91],
                    cord,
                    wool,
                )

    def elastic(self):
        for side in (-1, 1):
            ts = np.linspace(4.21, self.rim - 0.35, 10)
            grid = []
            tones = []
            for t in ts:
                depth = 0.43 + 0.57 * ease(4.21, 7.27, t)
                row, shade = [], []
                for i, j in enumerate(np.linspace(-1.0, 1.0, 19)):
                    a = 8.19 * side + (2.6 * j) * depth
                    row.append(self.q(t, a, 1.61 + (i % 2) * 0.94))
                    shade.append(self.trim * (0.78 + (i % 2) * 0.35))
                grid.append(row)
                tones.append(shade)
            self.strip(grid, A(tones), self.p.DENIM)
            for i in (0, -1):
                self.line([row[i] for row in grid], 1.56, self.hide * 1.18)
            self.line(grid[0], 1.03, self.thread)
        self.loop(16, self.trim)

    def loop(self, j, tint):
        pts = [
            self.q(self.rim - f - 0.91, j, d)
            for f, d in ((2.0, 1.0), (0.6, 5.0), (0.04, 4.0), (0.0, -0.5), (0.7, -1.7))
        ]
        self.line(pts, 3.15, tint, self.p.WOOL)

    def collar(self):
        # Vary the height of curled shearling tufts along a fleece lining.
        base = self.p.col("cebda7")
        peak = self.h
        a = np.arange(68) * TAU / 68
        curl = self.rng.uniform(-1.0, 1.0, len(a))
        rings, shades = [], []
        for y, w, v in [
            (-29, -1.0, 0.51),
            (-24, 4.0, 0.77),
            (-17, 5.0, 0.97),
            (-8, 6.0, 0.84),
            (-3, 4.0, 1.0),
            (-2, -4.0, 0.88),
            (-12, -7.0, 0.63),
        ]:
            k = self.rng.uniform(-1.0, 1.0, len(a))
            u = w + curl * 2.0 + k * 1.73
            rings.append(
                np.c_[
                    (self.cuff[0] + u) * np.sin(a),
                    peak + y + 1.94 * k,
                    (self.cuff[1] + u) * np.cos(a),
                ]
            )
            shades.append(base * (v + 0.095 * k + 0.063 * curl)[:, None])
        self.closed(rings, A(shades), self.p.WOOL)

    def runner(self):
        self.band(1.71, 2.28, self.trim, 1.84, self.rubber)
        self.backstay(10.01, self.dark)
        for sign in (-1, 1):
            # A climbing zigzag support overlay running from sole to tongue.
            grid = []
            knots = [
                (3.12, 8.52),
                (4.02, 6.89),
                (5.68, 3.32),
                (7.17, 7.01),
                (8.44, 4.27),
                (10.05, 7.02),
                (12.48, 4.57),
            ]
            for a, b in itertools.pairwise(knots):
                for f in np.linspace(0.0, 1.0, 7, endpoint=False):
                    j, t = A(a) * (1.0 - f) + A(b) * f
                    grid.append(
                        [
                            self.q(t + shift, j * sign, 2.65)
                            for shift in (-0.59, 0.0, 0.59)
                        ]
                    )
            grid.append(
                [
                    self.q(4.57 + shift, sign * 12.48, 2.25)
                    for shift in (-0.59, 0.0, 0.59)
                ]
            )
            if sign > 0:
                grid.reverse()
            self.strip(grid, self.trim * 1.21, self.rubber)
            self.line([row[2] for row in grid], 1.28, self.thread, self.p.WOOL, 4)
        self.loop(16, self.dark)

    def brogue(self):
        """A low wing on the burnished Chelsea toe with punched medallion."""
        for side in (-1, 1):
            route = [
                (4.66, 0.0),
                (4.21, 0.56),
                (3.955, 1.31),
                (3.78, 1.94),
                (3.74, 2.52),
                (3.88, 3.04),
                (4.03, 3.61),
                (4.0, 4.18),
                (3.72, 4.87),
                (3.32, 5.51),
                (2.86, 6.14),
                (2.17, 6.59),
                (0.16, 7.27),
            ]
            band = [
                [self.q(t + d, j * side, h) for t, j in route]
                for d, h in [(-0.16, 0.45), (-0.07, 1.37), (0.20, 1.85), (0.36, 0.36)]
            ]
            self.strip(band, self.trim * 1.35)
            self.line(band[2], 0.91, self.trim * 0.88)
            for d, j in [
                (0.14, 0.46),
                (0.6, 0.81),
                (1.2, 0.43),
                (1.6, 0.95),
                (1.46, 1.66),
                (1.0, 1.85),
            ]:
                pt = self.q(2.94 + 0.34 * d, j, 1.12)
                pt[0] *= side
                self.stud(pt, (1.33, 0.68, 1.25), self.trim * 0.71, self.p.SHOE, n=6)

    def stay(self):
        """Reinforced heel pull and rounded copper rivets in the backstay."""
        for s in [-1, 1]:
            self.stud(self.q(3.1, 12.42 * s, 3.13), (2.2, 2.21, 2.29), self.gold, n=7)
        grid = [
            [
                self.q(t, 16 + d, 4.92 + 2.42 * ease(3.0, 6.0, t))
                for d in (-1.0, -0.8, 0.0, 0.8, 1.0)
            ]
            for t in np.linspace(0.878, 7.15, 10)
        ]
        self.strip(grid, self.trim)
        for i in [1, -2]:
            self.line([row[i] for row in grid], 1.0, self.thread, n=4)
        self.line(grid[0], 1.4, self.trim * 0.83, n=4)
        self.stud(self.q(3.96, 16.0, 6.41), (3.04, 3.04, 1.8), self.thread, n=8)

    def details(self):
        i, h = self.id, self.rim
        self.stalk(15.51, 1.5, h - 0.2, self.trim * 1.27)
        self.stalk(16.49, 1.5, h - 0.2, self.trim * 1.27)
        if i in (37, 39, 42, 47, 54):
            self.stitch(self.cut(0.37, -15, 15, 2.27), self.thread * 0.89)
        if i == 37:
            self.strap(14.0, 1.71)
            self.seam(h - 0.87, -16, 16, self.hide * 1.46)
            self.stalk(-8.0, 0.14, h - 0.04, self.dark)
            self.stalk(-8.23, 0.14, h - 0.04, self.thread * 0.8)
            for side in (-1, 1):
                self.line(
                    [
                        self.q(t, side * j, 1.45)
                        for t, j in (
                            (0.09, 6.1),
                            (2.0, 5.98),
                            (4.0, 5.17),
                            (5.0, 4.4),
                            (6.0, 3.98),
                            (7.0, 3.87),
                            (8.0, 3.74),
                            (9.0, 3.73),
                            (10.0, 3.82),
                            (11.0, 4.12),
                            (12.47, 4.59),
                        )
                    ],
                    0.93,
                    self.trim,
                )
        elif i == 39:
            self.toe_cap(137.0)
            self.backstay(10.73)
            self.quarters(6.26)
            self.lace([5.84, 6.79, 7.92, 9.17, 10.57], self.p.col("835f4b"), 1.64)
        elif i == 42:
            self.strap(h - 2.0, 1.88)
            self.backstay(10.61)
            self.quarters(7.21)
            self.stalk(9.0, 0.1, h - 0.1, self.trim * 1.23)
            self.stalk(-8.4, 0.1, h - 0.1, self.trim)
            self.stalk(-8.0, 0.1, h - 0.4, self.gold * 0.76)
            self.stud(self.q(h - 1.0, -8.0, 3.0), (2.6, 6.54, 2.3), self.gold)
            self.strap(11.66, 1.48)
            self.band(h - 0.84, h - 0.27, self.trim)
        elif i == 44:
            for t in (10.4, 12.6, 14.7, 16.9):
                self.band(t - 0.67, t + 0.75, self.hide * 1.035, 4.1, self.p.WOOL)
            self.band(h - 1.0, h - 0.17, self.trim, 2.1, self.p.WOOL)
            self.seam(3.21, -16.0, 16.0, self.thread * 0.76)
            self.backstay(10.58, self.trim)
            self.toe_cap(137.0)
            self.lace([6.33, 8.55, 10.85, 13.89, 16.14], self.p.col("603f32"), 2.65)
            self.loop(16, self.trim)
        elif i == 47:
            self.brogue()
            self.elastic()
            self.backstay(10.73)
        elif i == 48:
            self.toe_cap(138.0)
            self.seam(2.71, -16.0, 16.0, self.thread * 0.87)
            self.quarters(6.13)
            self.backstay(10.3, self.trim)
            self.stay()
            self.band(h - 2.26, h - 0.35, self.p.col("34323a"), 4.3, self.p.WOOL)
            self.lace(
                [5.38, 6.56, 7.71, 9.1, 10.8, 12.84, 14.16], self.p.col("c59a72"), 2.02
            )
            self.loop(16, self.trim)
        elif i == 54:
            self.toe_cap(141.0)
            self.quarters(6.43)
            self.backstay(10.34)
            self.collar()
            self.lace(
                [5.83, 7.43, 9.17, 11.38, 13.57, 15.76, 18.05, 20.36], self.thread, 2.16
            )
        else:
            self.runner()
            self.lace([5.86, 6.78, 7.96, 9.16, 10.67], self.p.col("555761"), 1.98)


def shoe(p, guest_id, side):
    """Emit one fully weighted shoe for the guest on side +1 (L) or -1 (R)."""
    if side not in (-1, 1):
        raise ValueError("shoe side must be +1 or -1")
    p.zone = "Foot" + ("L" if side > 0 else "R")
    boot = Boot(p, guest_id, side)
    boot.bottom()
    boot.upper()
    boot.details()
