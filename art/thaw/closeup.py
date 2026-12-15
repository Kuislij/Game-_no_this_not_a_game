"""Prepare the scanned surfaces at the bench and along the jumps.
Run from the root using py -3 art/thaw/closeup.py. Uses the same CC0
source verification and optional cache as the paving generator.
"""
import argparse
import tempfile
from pathlib import Path
import numpy as np
from scipy import ndimage as ndi

import assemble as a

a.MAPS.update({
    ("green_metal_rust", "Diffuse"): ("green_metal_rust_diff_2k.jpg", "727515554ffb6410be82d3625a2837fe46612cb186ec391f77c50bd52c4d7ab2"),
    ("green_metal_rust", "Rough"): ("green_metal_rust_rough_2k.jpg", "0a691b35df773ab86dbbc86b787f8efaa81497780820abec0832b1e7aac309a6"),
    ("green_metal_rust", "AO"): ("green_metal_rust_ao_2k.jpg", "3d33ff3a82c9b52080b0ee8667b019f388f2f14d7ecc3d06f4826d1a62103378"),
    ("green_metal_rust", "nor_gl"): ("green_metal_rust_nor_gl_2k.jpg", "45ec5d256c91ccf4a87dd4c4a90f6c58b460f3862287f014bfde432055ece239"),
    ("wood_floor_worn", "Diffuse"): ("wood_floor_worn_diff_2k.jpg", "aff7c4037c3d4d900d2702d9f676ea86338099e98f69fc91b3e3c5de9f488cbf"),
    ("wood_floor_worn", "Rough"): ("wood_floor_worn_rough_2k.jpg", "05bd5421169324f2d5103370f416f09aaf96a93fce70df2b32524cfd424feadb"),
    ("wood_floor_worn", "AO"): ("wood_floor_worn_ao_2k.jpg", "a1eb32afa4cba06e7a201b3a24c258aa7fc1ce557a2b9f6dea2ba42269206c0d"),
    ("wood_floor_worn", "nor_gl"): ("wood_floor_worn_nor_gl_2k.jpg", "f9b32fe92b13b4a1de3041408f5cc2fd8d9f6caae1a2dbfea780e141982760e0"),
    ("white_plaster_02", "Diffuse"): ("white_plaster_02_diff_2k.jpg", "0ca5245ba70777d3e41ff4566c9f8d363855461891802c55cb7dc0f6f85f084e"),
    ("white_plaster_02", "Rough"): ("white_plaster_02_rough_2k.jpg", "a3dc1911f6e25d88fdb0031fe0cfb602eec5496084c508774c60691bed087417"),
    ("white_plaster_02", "AO"): ("white_plaster_02_ao_2k.jpg", "4dd72e594056fae1653118bdc86638381c65605edcbdf37e6a27c762782d55fe"),
    ("white_plaster_02", "nor_gl"): ("white_plaster_02_nor_gl_2k.jpg", "083579b03a8f31ec1886512e5972f3b893610bf26a2098f97910e0f46745cdc9"),
})


def boards():
    # From the 13 original courses cut out eight interiors, excluding both
    # joints. A 128px lane holds one complete plank, sampled along +X.
    ref = "wood_floor_worn"
    rows = (1412, 308, 938, 1727, 624, 1570, 781, 459)
    def strips(channel, mode="L"):
        image = a.read(ref, channel, mode)
        return np.concatenate([image[y-64:y+64] for y in rows])
    pine = strips("Diffuse", "RGB")
    shade = strips("AO")
    rough = strips("Rough")
    slope = strips("nor_gl", "RGB")
    # Keep a light satin sheen on intact varnish. Scale narrow scan ranges
    # for the BC1 endpoints, then decode before lighting.
    a.write("pine_rgb", pine, q=96)
    a.write("pine_n", slope, q=94)
    a.write("pine_rao", [(rough-.47)/.15+.5, shade, .5+(pine[:,:,0]-.53)*2.1], (1024,512))


def rendering():
    ref = "white_plaster_02"
    mineral = a.read(ref, "Diffuse")
    rough = a.read(ref, "Rough")
    ao = a.read(ref, "AO")
    # Replace the overall tint with plaster pigments defined by the building.
    # Preserve the physical grain, relief and aggregate contrast of the scan.
    # Give the mineral grain the highest frequency band of the BC1 block.
    # Preserve the measured roughness and AO at a slightly coarser scale.
    rough = ndi.gaussian_filter(rough, 1.37, mode="wrap")
    ao = ndi.gaussian_filter(ao, 1.5, mode="wrap")
    a.write("lime_cra", [(mineral-.53)*2.65+.5, (rough-.905)/.30+.5, ao], q=95)
    a.write("lime_n", a.read(ref, "nor_gl", "RGB"), q=96)


def iron():
    ref = "green_metal_rust"
    plate = a.read(ref, "Diffuse", "RGB")
    rough = a.read(ref, "Rough")
    ao = a.read(ref, "AO")
    slope = a.read(ref, "nor_gl", "RGB")
    stain = a.soft(plate[:,:,0]-plate[:,:,1], -.045, .12)
    stain = np.maximum(stain, a.soft(.25 - plate[:,:,1], .045, .16))
    lightness = .5 + 2.4*(plate[:,:,1] - .30) + .66*(ao - .87)
    # Amplify the very shallow original normal map before downsampling,
    # retaining the scratches and the thin raised edges of the enamel.
    slope[:,:,:2] = .5 + (slope[:,:,:2] - .5) * 5.
    slope[:,:,2] = .5 + .5 * np.sqrt(a.sat(1 - ((2*slope[:,:,:2]-1)**2).sum(axis=2)))
    a.write("enamel_n", slope, (1024,1024), q=96)
    a.write("enamel_crw", [lightness, (rough-.5)/.105+.5, stain], (1024,1024), q=95)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--cache", type=Path, default=Path(tempfile.gettempdir()) / "murshrut-thaw")
    p.add_argument("--out", type=Path, default=a.ROOT / "memory/opera/touch")
    args = p.parse_args()
    a.CACHE, a.OUT = args.cache, args.out
    a.CACHE.mkdir(exist_ok=True, parents=True)
    a.OUT.mkdir(exist_ok=True, parents=True)
    for job in (boards, rendering, iron):
        print(job.__name__)
        job()
