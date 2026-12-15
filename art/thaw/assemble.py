"""Bake small packed material sets for the Opera. Python 3, Pillow, numpy, scipy.
Uses only CC0 textures listed in docs/THAW.md. Never imports raw source scans.
"""
from pathlib import Path
import argparse
import hashlib
import shutil
import tempfile
from urllib.request import Request, urlopen

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = Path(__file__).resolve().parents[2]
SRC = "https://dl.polyhaven.org/file/ph-assets/Textures/jpg/"
# Verified against Poly Haven's checksums, then pinned here.
MAPS = {
    ("snow_01", "Diffuse"): ("snow_01_diff_2k.jpg", "57bd6eb1f35fe9184dc6f2034c65921126e406986f5e6d853bf8628568dd86d5"),
    ("snow_01", "Rough"): ("snow_01_rough_2k.jpg", "e1424ffd03f5a0256b9576400c79b08ac473cabd1cd9fd903b515297700a5bda"),
    ("snow_01", "AO"): ("snow_01_ao_2k.jpg", "bb79e60ee14a3fcbac81befac8bddfb6520fd7523dcee66c3ca3184fe64c5077"),
    ("snow_01", "nor_gl"): ("snow_01_nor_gl_2k.jpg", "fdc0a004eafbad2f91a7843a06219df39913df7451b1085aa1b9c7c42a8832ef"),
    ("snow_01", "Displacement"): ("snow_01_disp_2k.jpg", "c9acb37b5396bf9d1d9dffecc19b8617e22619681e8c8a411f58fee26c41f542"),
    ("snow_02", "Diffuse"): ("snow_02_diff_2k.jpg", "d185c2853c7e674161789db4eed1c5708d85e4f6e3dcb5698209568adf02aa98"),
    ("snow_02", "Rough"): ("snow_02_rough_2k.jpg", "9cfa994318ef190d4540875a166c7c745184c1a166e82271bca7c0a628f8820f"),
    ("snow_02", "AO"): ("snow_02_ao_2k.jpg", "3bb1a13af0ce8d5b8a0cc80e1d5b4f36a36b0d612b65b3dc16ebc4b7ea36f4cb"),
    ("snow_02", "nor_gl"): ("snow_02_nor_gl_2k.jpg", "288539ee33387e91035be4dc8d10da574bf6a95c8374d33b6b1dc465c6949e8f"),
    ("snow_02", "Displacement"): ("snow_02_disp_2k.jpg", "c3fe9fe26907138e23e685c53c43152858f27042b802931e0f71bc0c62286fdd"),
    ("pavement_01", "Diffuse"): ("pavement_01_diff_2k.jpg", "af8c79f49ca34a0996c0a5581eb721ee1622404bde2a6214f48c900ac71c25dc"),
    ("pavement_01", "Rough"): ("pavement_01_rough_2k.jpg", "eec4b847ef0ed6731ac1da56458f84959958095b60b3a2249696389dad0c4d19"),
    ("pavement_01", "AO"): ("pavement_01_ao_2k.jpg", "e53c17058797230b02824aa860c3482ff766e697f8349d35513fbaabaf635548"),
    ("pavement_01", "nor_gl"): ("pavement_01_nor_gl_2k.jpg", "90f63249f6e7323fc659644956deffebbe68cf814163b4e75edd351948879646"),
    ("pavement_01", "Displacement"): ("pavement_01_disp_2k.jpg", "b562789309a237a8d2d2a0f449c7b70c1ef2eb38a7c4273bba37a6455d4440c7"),
    ("granite_tile_03", "Diffuse"): ("granite_tile_03_diff_2k.jpg", "afb8a91d3f8d9a091698285025b50dfa46e4dd27c4f55645ed458dbf68ac302c"),
    ("granite_tile_03", "Rough"): ("granite_tile_03_rough_2k.jpg", "a96689e55c4e08b8a610cd8181134e9f357cc1ac5db62c72d501545a25ef7622"),
    ("granite_tile_03", "AO"): ("granite_tile_03_ao_2k.jpg", "33f97dad5ef91b0b8584fb3eda7772265b4417d8b0a78c2e72b3e684873619c0"),
    ("granite_tile_03", "nor_gl"): ("granite_tile_03_nor_gl_2k.jpg", "dcc19d681cbf97a1cd4c16eeef0e6a82198d89183860abadb94049ade1216c94"),
    ("granite_tile_03", "Displacement"): ("granite_tile_03_disp_2k.jpg", "ea38503d9ee64af1ed4ef561afe650a521bd73fa8070b558a97d6fcce078d1bc"),
}


def raw(key, channel):
    slug, expected = MAPS[key, channel]
    f = CACHE / slug
    if not f.exists():
        url = f"{SRC}{slug[-6:-4]}/{key}/{slug}"
        with urlopen(Request(url, headers={"User-Agent": "Murshrut-WinterJam/1.0"}), timeout=80) as r:
            data = r.read()
        if hashlib.sha256(data).hexdigest() != expected:
            raise ValueError(f"Unverified scan at {url}")
        f.write_bytes(data)
    if hashlib.sha256(f.read_bytes()).hexdigest() != expected:
        raise ValueError(f"Source mismatch: {f}")
    return f


def read(key, channel, mode="L"):
    return np.asarray(Image.open(raw(key, channel)).convert(mode), np.float32) / 255.0


def sat(v):
    return np.clip(v, 0, 1)


def soft(x, lo=0.0, hi=1.0):
    t = sat((x - lo) / (hi - lo))
    return t * t * (3 - 2 * t)


def write(name, channels, size=None, q=95):
    v = np.dstack(channels) if isinstance(channels, list) else channels
    img = Image.fromarray((sat(v) * 255 + .5).astype("uint8"))
    if size:
        img = img.resize(size, Image.Resampling.LANCZOS)
    img.save(OUT / (name + ".jpg"), quality=q, subsampling=0, optimize=True)


def settled_snow():
    # Snow 01 contains shoe marks. The companion scan is loose powder with a
    # few patches of exposed soil. Soft-select clean crystals for the cornice.
    for prefix, ref, side in (("press", "snow_01", 2048), ("loose", "snow_02", 1024)):
        lum = read(ref, "Diffuse")
        height = read(ref, "Displacement")
        rough = read(ref, "Rough")
        occ = read(ref, "AO")
        clean = lum
        slopes = read(ref, "nor_gl", "RGB")
        if prefix == "loose":
            weight = soft(ndi.gaussian_filter(lum, 9, mode="wrap"), .35, .63)
            clean = np.maximum(.60, lum) * weight + np.roll(lum, 679, axis=0) * (1 - weight)
            clean = np.maximum(.61, clean)
            slopes = slopes * weight[:, :, None] + np.roll(slopes, 679, axis=0) * (1 - weight[:, :, None])
        # Scalar grayscale reflectance stays in its native scan encoding.
        # Green is roughness remapped to [0.65, 1] for greater precision.
        d = (rough - .65) / .35
        intensity = .50 + 1.77 * (clean - .69) + .25 * (occ - .79)
        if prefix == 'loose':
            intensity = .50 + (intensity - .37) / .37
            d = .50 + (d - .43) / .32
        write(prefix + "_crh", [intensity, d, height], (side, side), q=95)
        if prefix == "loose":
            write(prefix + "_n", slopes, (side, side), q=96)
        else:
            shutil.copyfile(raw(ref, "nor_gl"), OUT / (prefix + "_n.jpg"))


def stone():
    for prefix, ref, side in (("setts", "pavement_01", 2048), ("plinth", "granite_tile_03", 2048)):
        for channel, suffix in (("Diffuse", "_rgb.jpg"), ("nor_gl", "_n.jpg")):
            shutil.copyfile(raw(ref, channel), OUT / (prefix + suffix))
        height = read(ref, "Displacement")
        rough = read(ref, "Rough")
        ao = read(ref, "AO")
        # Narrow dips and occluded cells are most likely to retain liquid.
        # The scan contains long-wave slope. Flatten it for the wet edge only.
        relief = height - ndi.gaussian_filter(height, 27, mode="wrap")
        pits = sat(.46 + 2.85 * relief)
        # Expand the small range of roughness before BC1 compression.
        # This preserves variance despite the shared colour endpoints.
        rough = .5 + (rough - .90) / .086 if prefix == "plinth" else (rough - .58) / .42
        write(prefix + "_rah", [rough, ao, pits], (side // 2, side // 2), q=94)


def square():
    # Top-down mask. Red is traffic, green is the local water film and blue
    # modulates settlement of powder. One unique map, no repeats on the route.
    w, h = 2048, 1024
    x = -13 + (np.arange(w, dtype="f") + .5) * 44 / w
    z = -4 + (np.arange(h, dtype="f")[:, None] + .5) * 22 / h
    rng = np.random.default_rng(20261215)

    def field(scale):
        cells = max(3, round(22 / scale))
        grid = rng.normal(0., .62, (cells, 2 * cells)).astype("f")
        return ndi.zoom(grid, (h / cells, w / (2 * cells)), order=3)

    broad = field(1.34)
    middle = field(.42)
    small = field(.126)
    chips = field(.044)
    wiggle = .24 * broad + .14 * middle + .055 * small
    px, pz = x + wiggle, z + .18 * field(.81)
    route = np.exp(-((px - 22.65 - .15 * np.sin(.87 * z)) / (1.09 + .13 * np.sin(1.42 * z))) ** 2)
    route *= soft(pz, 1.28, 2.18) * soft(17.39 - pz, 0., 4.7)
    across = np.exp(-((pz - 9.31 + .43 * np.sin(.61 * x)) / 1.24) ** 2)
    across *= soft(px, -12., -5.) * soft(27. - px, 0., 5.)
    doors = np.exp(-((pz - 6.46 - .09 * px) / 1.8) ** 2) * soft(px, -11., -7.) * soft(24. - px, 0., 4.)
    fork = np.exp(-((pz + .45 * (px - 19.) - 9.) / .94) ** 2) * soft(px, 7., 13.) * soft(24. - px, 0., 4.)
    traffic = 1 - (1 - route) * (1 - .84 * across) * (1 - .79 * doors) * (1 - .83 * fork)
    traffic += .13 * np.exp(-((px - 22.55) / .66) ** 2 - ((pz - 3.28) / 1.3) ** 2)
    # Snow gathers at the walls, windward side of the poster case, tree pits,
    # railings, lamp foot and below the unoccupied bench.
    for cx, cz, width, length in [(21.22, 4.73, 1., 1.), (25.47, 4.1, .52, .69),
                                  (18.91, 11.44, .6, .75), (22.65, 1.22, 1.26, .63)]:
        traffic *= 1 - .95 * np.exp(-((x - cx) / width) ** 2 - ((z - cz) / length) ** 2)
    traffic *= soft(26.65 - px, 0., 2.)
    edge = sat(traffic * 3.3) * .81 + .19
    wear = traffic * .9 + edge * (.17 * middle + .17 * small + .126 * chips + .061 * broad)
    wet = .41 + .16 * field(1.58) + .18 * field(.32) + .082 * chips + .13 * traffic
    drift = .46 + .25 * broad + .14 * small - .15 * middle + .10 * chips
    write("traffic", [wear, wet, drift], q=94)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--cache", type=Path, default=Path(tempfile.gettempdir()) / "murshrut-thaw")
    p.add_argument("--out", type=Path, default=ROOT / "memory/opera/thaw")
    args = p.parse_args()
    CACHE, OUT = args.cache, args.out
    CACHE.mkdir(exist_ok=True, parents=True)
    OUT.mkdir(exist_ok=True, parents=True)
    for job in (square, settled_snow, stone):
        print(job.__name__)
        job()
