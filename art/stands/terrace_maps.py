"""Rebuild the stadium terrace finishes from Poly Haven scans.
Run with Python 3, requests, Pillow, numpy, scipy. Original 2k files stay in build/.
The source licenses and credits are in docs/ARENA_FINISHES.md.
"""
from pathlib import Path
import hashlib

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
import requests

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "build/maps"
DST = ROOT / "memory/arena/terrace"
NAMES = {"Diffuse":"diff", "Rough":"rough", "AO":"ao", "nor_gl":"nor_gl"}
SOURCES = {
    "cast": {
        "asset": "granular_concrete",
        "hashes": {
            "Diffuse": "37b70522207aff7a3ca7c70118b80ecc2d07a9fee983c2d544c5838e5fe8c8f5",
            "Rough": "a22a69325d033e2fb8751648c7b12918cc50ec3779877da6f2b080502b9e1887",
            "AO": "f1088e9bdff6260fe5988cb1a140162343e2713c98d65632c48dd327efedca49",
            "nor_gl": "56308c513a2aaebf532a01afcc7e9c0a5a0760b76a45ca2b6706215616a1ebd4"
        }
    },
    "shell": {
        "asset": "weathered_pvc_tank",
        "hashes": {
            "Diffuse": "061fbffe353a58feb4a14f5bd838367ec414d2ee3105da9be68b8d65985bb940",
            "Rough": "047e1f6481f0b9f183b83185facf78289143c7e8a853eacce8d5d8c65b7325e3",
            "AO": "a60fc897004e26547d95180d97699fdf032dc10e33c9fbd8d0971291209cc325",
            "nor_gl": "9c9f7205074f180f645a8e4a6c69a6f3cbfab4b3a8623797355c24e20f6c1fbf"
        }
    },
    "steel": {
        "asset": "metal_plate_02",
        "hashes": {
            "Diffuse": "2bf77bbcf18c862bf1e1501d1953ce9d511e80df6305b46e2f38b788bd37b581",
            "Rough": "7abccc92dfebe4c6fd21b57b4de659a3b8be7747434af39306fcff2059927734",
            "AO": "b7e47e7110c97c6d4bb31a4088321bed512686825c3fc7cc0d5753b50bc7deea",
            "nor_gl": "1da6ddb0f455d53636754b3b629942e6aec2f77fafaf6a53cee102ec107854c1"
        }
    }
}


def load(name, channel):
    entry = SOURCES[name]
    asset = entry["asset"]
    path = SRC / f"{name}_{channel}.jpg"
    if not path.exists():
        url = f"https://dl.polyhaven.org/file/ph-assets/Textures/jpg/2k/{asset}/{asset}_{NAMES[channel]}_2k.jpg"
        data = requests.get(url, headers={"User-Agent":"Murshrut-WinterJam/1.0"}, timeout=60)
        data.raise_for_status()
        path.write_bytes(data.content)
    if hashlib.sha256(path.read_bytes()).hexdigest() != entry["hashes"][channel]:
        raise ValueError(f"{path} does not match the reviewed source")
    mode = "RGB" if channel == "nor_gl" else "L"
    with Image.open(path) as image:
        return np.asarray(image.convert(mode), np.float32) / 255.


def write(name, data, size):
    pixels = np.rint(np.clip(data, 0., 1.) * 255.).astype(np.uint8)
    image = Image.fromarray(pixels)
    if image.size != (size, size):
        image = image.resize((size, size), Image.Resampling.LANCZOS)
    image.save(DST / (name+".jpg"), quality=95, subsampling=0, optimize=True)


def tile(a, x, y, flip_x=False, flip_y=False):
    """Use a flat patch between the PVC ribs or steel sheet edges.
    Mirror the corresponding vector components, too.
    """
    patch = a[y:y+256, x:x+256]
    horizontal = np.concatenate((patch, patch[:, ::-1] * (-1 if flip_x else 1)), axis=1)
    return np.concatenate((horizontal, horizontal[::-1] * (-1 if flip_y else 1)), axis=0)


def pack(name):
    gray = load(name,"Diffuse")
    rough = load(name,"Rough")
    ao = load(name,"AO")
    normal = 2.*load(name,"nor_gl")[:,:,:2]-1.
    normal -= normal.mean((0,1))
    # Amplify the narrow distributions before compression. The shaders restore
    # the material ranges. Luminance stays in the source sRGB code space.
    if name=="cast":
        rough = .5 + 6.*(rough-.754)
        gray = .5 + 1.68*(gray-.404)
        normal *= 1.43
    else:
        x,y = (1170,252) if name=="shell" else (560,55)
        gray,rough,ao = (tile(v,x,y) for v in (gray,rough,ao))
        normal = np.stack((tile(normal[:,:,0],x,y,flip_x=True),
                           tile(normal[:,:,1],x,y,flip_y=True)),axis=2)
        gain = 5. if name=="shell" else 2.8
        gray = .5 + gain*(gray-gray.mean())
        if name=="shell":
            rough = .5 + 12.*(rough-rough.mean())
        normal *= 7. if name=="shell" else 3.6
    # BC1 shares two RGB endpoints across each 4x4 block. These scans
    # have a strong negative luminance/roughness correlation. Complement
    # roughness so the two high-frequency signals have matching polarity.
    # Only the occlusion envelope needs to be smooth.
    ao = gaussian_filter(ao,1.42,mode="wrap")
    if name=="cast":
        gray = .5 + (gray-.5)*1.63
        rough = .5 + (rough-.5)*1.95
        ao = .5 + (ao-.5)*.49
    write(name+"_cra", np.stack((gray,1.-rough,ao),axis=2), 2048 if name=="cast" else 512)
    z = np.sqrt(np.maximum(.001, 1.-np.sum(normal**2,axis=2)))
    write(name+"_n", np.dstack((normal,z))*.5+.5, 1024 if name=="cast" else 512)


if __name__ == "__main__":
    SRC.mkdir(exist_ok=True,parents=True)
    DST.mkdir(exist_ok=True,parents=True)
    for material in SOURCES:
        pack(material)
