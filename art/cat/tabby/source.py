"""Source-specific shape and colour inputs. Original tabby by Grab3D (CC0 1.0).
Use the download model (not the lighter preview). All working data lives outside res://.
"""

import hashlib
import io
import json
import math
import struct
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
WORK = ROOT / "build/dec15/tabby"
ASSET = ROOT / "memory/cat/tabby"
RAW = WORK / "raw"
RAW.mkdir(exist_ok=True, parents=True)
ASSET.mkdir(exist_ok=True, parents=True)
URL = "https://grab3d.com/dl/cat/cat.glb"
DIGEST = "1f6af2bf9d0cb49765c7fd681f9d94cef0f014ddb1a000a2cb5bcc8dd3a8140c"


def source():
    path = RAW / "cat.glb"
    if not path.exists():
        from urllib.request import urlopen

        data = urlopen(URL, timeout=140).read()
        if hashlib.sha256(data).hexdigest() != DIGEST:
            raise RuntimeError("Check that the original file and its licence have not changed.")
        path.write_bytes(data)
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != DIGEST:
        raise RuntimeError("Unexpected GLB digest")
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20 : 20 + size])
    buf = memoryview(data)[28 + size :]
    assert doc["nodes"][0]["extras"]["license"] == "CC0-1.0"

    def arr(index):
        a = doc["accessors"][index]
        view = doc["bufferViews"][a["bufferView"]]
        n = {"SCALAR": 1, "VEC3": 3, "VEC2": 2}[a["type"]]
        typ = {5125: "<u4", 5126: "<f4"}[a["componentType"]]
        return np.ndarray(
            (a["count"], n),
            dtype=typ,
            buffer=buf,
            offset=view.get("byteOffset", 0) + a.get("byteOffset", 0),
            strides=(view.get("byteStride", n * 4), 4),
        ).copy()

    def texture(i):
        image = doc["images"][doc["textures"][i]["source"]]
        view = doc["bufferViews"][image["bufferView"]]
        off = view.get("byteOffset", 0)
        return bytes(buf[off : off + view["byteLength"]])

    m = doc["meshes"][0]["primitives"][0]
    attr = m["attributes"]
    return (
        arr(attr["POSITION"]).astype("d") * 1000.0,
        arr(m["indices"]).reshape((-1, 3)).astype(np.int32),
        arr(attr["TEXCOORD_0"]),
        arr(attr["NORMAL"]),
        texture,
    )


def rotate(yaw):
    a = math.radians(yaw)
    return np.array(
        [[math.cos(a), 0, math.sin(a)], [0.0, 1.0, 0.0], [-math.sin(a), 0.0, math.cos(a)]]
    )


def oriented(P):
    return (P - np.array([-14.37, 0, -41.641])) @ rotate(-140.0).T


if __name__ == "__main__":
    P, F, T, N, pix = source()
    print(P.shape, F.shape, T.shape)
    for n, name in enumerate(("fur", "normal", "pbr")):
        b = pix(n)
        (RAW / (name + ".jpg")).write_bytes(b)
        print(name, Image.open(io.BytesIO(b)).size, len(b))
    np.savez(WORK / "input.npz", p=P, f=F, t=T, n=N, A=oriented(P))
