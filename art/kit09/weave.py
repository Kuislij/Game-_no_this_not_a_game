"""Generate plain fabric swatches and unbranded printed digits. NumPy and Pillow only.

The local shield never goes through this script or any GLB texture.
"""
from pathlib import Path
import math
import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "memory" / "arena" / "squad"
OUT.mkdir(exist_ok=True, parents=True)


def fabric():
    # 12.8 cm swatch. Curved warp-knit loops spaced 1 and 2 mm.
    n = 512
    y, x = np.indices((n, n), dtype=np.float64) / n
    rng = np.random.default_rng(20090520)
    tau = math.tau
    def thread():
        return rng.uniform(-1, 1, (n, n))
    def wave(u, v):
        return np.sin(tau * (u * x + v * y) + rng.random() * tau)
    def derivative(h, axis):
        return .5 * (np.roll(h, -1, axis) - np.roll(h, 1, axis))

    yard = sum(wave(dx, dy) for dx, dy in [(2, 1), (-1, 3), (3, 5), (7, -2)]) * .25
    grain = sum(wave(dx, dy) for dx, dy in [(3, 42), (1, 13), (55, -1), (96, 2)]) * .25
    wales = tau * (x * 128 + .043 * wave(2, 3) + .061 * yard + .018 * thread())
    courses = tau * (y * 64 + .092 * wave(7, 1) + .015 * thread())
    crown = np.sin(courses) * .17
    loops = np.cos(wales + np.sin(courses) * .96)
    reverse = np.cos(wales - np.sin(courses) * .98)
    height = .68 * np.maximum(.11 + crown + .69 * loops, reverse * .57 - crown)
    # Piqué drainage apertures, offset every other wale.
    tunnels = np.maximum(0., np.cos(wales * .25) * np.cos(courses * .5)) ** 4
    height += .034 * thread() + .116 * grain - .42 * tunnels
    nx, ny = -.61 * derivative(height, 1), .52 * derivative(height, 0)
    fac = 1. / np.sqrt(1. + nx**2 + ny**2)
    nap = .17 + height * .48 + .11 * grain + .07 * yard + .065 * thread()
    rough = .52 - .39 * nap + .105 * thread() + .13 * yard - .13 * grain
    # RG tangent normal, B perceptual roughness variation, A local luminance.
    swatch = np.stack((.5 + .5 * nx * fac, .5 + .5 * ny * fac, rough, nap), axis=-1)
    Image.fromarray(np.uint8(np.clip(swatch * 255. + .5, 0., 255.))).save(OUT / 'interlock.png')


def numbers():
    # Individual transfer cutouts with a heavy curved top and a short flat foot.
    # Metric digit space is 100 x 200, with gutters for trilinear filtering.
    scale = 6
    atlas = Image.new('L', (640 * scale, 512 * scale), 0)
    draw = ImageDraw.Draw(atlas)
    def shape(i, path, ink=255):
        dx, dy = i % 5 * 128 + 14, i // 5 * 256 + 28
        seq = []
        for v in path:
            if len(v) == 2:
                seq.append(v)
            else:
                x, y = seq[-1]
                for t in range(1, 21):
                    a, b = 1.-t/20., t/20.
                    seq.append((a**3*x + 3*a*a*b*v[0] + 3*a*b*b*v[2] + b**3*v[4],
                                a**3*y + 3*a*a*b*v[1] + 3*a*b*b*v[3] + b**3*v[5]))
        draw.polygon([((dx+x)*scale, (dy+y)*scale) for x, y in seq], fill=ink)
    def lozenge(i, top, bottom, margin, radius, ink=255):
        m, r, a, b = margin, radius, top, bottom
        k = .55228
        shape(i, [(50, a), (m, a, m, a+r*(1-k), m, a+r), (m, b-r),
                  (m, b-r*(1-k), m, b, 50, b), (100-m, b, 100-m, b-r*(1-k), 100-m, b-r),
                  (100-m, a+r), (100-m, a+r*(1-k), 100-m, a, 50, a)], ink)
    lozenge(0,0,200,1,51)
    lozenge(0,31,169,36,19,0)
    shape(1,[(11,23),(33,20,45,13,51,2),(75,2),(75,198),(38,198),(38,52),(11,52)])
    shape(2,[(1,60),(1,23,11,0,51,0),(86,0,99,21,99,52),(99,82,82,100,65,123),
             (44,149,40,154,40,165),(99,165),(99,198),(0,198),(0,183),
             (0,145,16,131,43,96),(55,80,63,69,63,52),(63,37,59,31,50,31),
             (41,31,36,37,36,60)])
    shape(3,[(1,54),(1,17,14,0,49,0),(89,0,98,19,98,55),(98,79,93,85,80,93),
             (96,100,100,114,100,141),(100,181,88,200,49,200),(11,200,1,181,1,145),(1,136),
             (36,136),(36,145),(36,165,40,169,50,169),(60,169,63,163,63,137),
             (63,116,59,112,43,112),(34,112),(34,80),(42,80),(58,80,62,75,62,55),
             (62,35,59,30,50,30),(40,30,36,35,36,54)])
    shape(4,[(0,119),(44,2),(86,2),(86,121),(100,121),(100,152),(86,152),(86,198),
             (52,198),(52,152),(0,152)])
    shape(4,[(28,121),(55,45),(55,121)],0)
    shape(5,[(7,2),(94,2),(94,34),(38,34),(36,74),(56,55,99,60,99,110),
             (99,146),(99,181,85,200,49,200),(14,200,1,185,1,144),(1,134),(36,134),
             (36,148),(36,164,41,169,50,169),(60,169,63,163,63,146),(63,110),
             (63,89,42,87,36,104),(3,104)])
    def six(i):
        def flip(path):
            return [tuple((100 if j%2==0 else 200)-v for j,v in enumerate(pt)) for pt in path]
        outer=[(98,53),(98,17,84,0,50,0),(12,0,1,22,1,62),(1,142),(1,181,14,200,51,200),
               (87,200,99,180,99,145),(99,118),(99,71,68,61,36,82),(36,50),
               (36,33,42,30,50,30),(61,30,63,39,63,53)]
        shape(i,outer if i==6 else flip(outer))
        lozenge(i,102 if i==6 else 31,169 if i==6 else 98,36,21,0)
    six(6)
    shape(7,[(1,2),(99,2),(99,33),(72,88,58,138,58,198),(18,198),
             (23,134,33,90,61,35),(1,35)])
    lozenge(8,0,106,4,43)
    lozenge(8,83,200,0,47)
    lozenge(8,30,80,37,19,0)
    lozenge(8,109,170,35,20,0)
    six(9)
    atlas.resize((640,512), Image.Resampling.LANCZOS).save(OUT / 'digits.png')


if __name__ == '__main__':
    fabric()
    numbers()
