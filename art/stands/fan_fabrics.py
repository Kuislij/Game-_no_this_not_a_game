"""Prepare small linear masks and tangent normals. See docs/FANS.md."""
from pathlib import Path
import hashlib
from PIL import Image
import numpy as np
import requests

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT/"build/maps"
DST = ROOT/"memory/arena/bleachers"
SOURCES = {
    "brown_leather": {
        "albedo": "7e9e1d6566d1fd91d4ceb4966c4820361e85d53a7a828b6bab3b2a093a876cd1",
        "rough": "f9739ef2da2e3d17b9ec253f5042f61b10dc10f3ae28f6cf6491650d3d1b0ca3",
        "nor_gl": "506a0b7650c2dea285e247f26ed2d0d6ec38fc10dd584359f0d203e9c082236d"
    },
    "denim_fabric_03": {
        "diff": "4a1d34077a5c999f590a31a056be5f70edac19f254b6d970e41942b335788575",
        "rough": "1c92a2278fb834849ae2c16379a6f5a0e6c616c237654791a93bbdc86c7b1d43",
        "nor_gl": "9b72b5f97f71d4256acb7ee21e532d7fe8af93c49aabf196cc6692b63bd67c09"
    }
}


def read(name, channel):
    key = f"{name}_{channel}_1k.jpg"
    jpg = SRC / key
    if not jpg.exists():
        r = requests.get(f"https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/{name}/{key}",
                         headers={"User-Agent":"Murshrut-WinterJam/1.0"},timeout=40)
        r.raise_for_status()
        jpg.write_bytes(r.content)
    if hashlib.sha256(jpg.read_bytes()).hexdigest() != SOURCES[name][channel]:
        raise ValueError(f"{key} has changed since review")
    with Image.open(jpg) as img:
        img = img.convert("RGB" if channel=="nor_gl" else "L").resize((512,512), Image.Resampling.LANCZOS)
        return np.asarray(img, dtype=np.float32)/255.


def write(name, data):
    pixels = np.uint8(np.clip(data*255+.5, 0, 255))
    Image.fromarray(pixels).save(DST/(name+".jpg"),quality=97,subsampling=0,optimize=True)


if __name__ == "__main__":
    SRC.mkdir(parents=True,exist_ok=True)
    DST.mkdir(parents=True,exist_ok=True)
    for name in SOURCES:
        leather = name=="brown_leather"
        tag = "hide" if leather else "twill"
        albedo = read(name,"albedo" if leather else "diff")
        rough = read(name,"rough")
        diffuse = .5+(albedo-albedo.mean())*(3.74 if leather else 3.)
        polish = .5-(rough-rough.mean())*(.92 if leather else 4.35)
        write(tag+"_dr",np.stack([diffuse,polish,diffuse],axis=-1))
        normals = read(name,"nor_gl")[:,:,:2]
        slope = (normals-normals.mean((0,1)))*(3.6 if leather else 6.4)
        z = np.sqrt(np.maximum(.001,1.-(slope**2).sum(axis=-1)))
        write(tag+"_n",np.dstack([slope,z])*.5+.5)
