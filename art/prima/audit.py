"""Check Blender's five GLBs before importing them in Godot. Requires NumPy."""
import json
import struct
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2] / "memory/opera/prima"
COMPONENTS = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def check(path, tip, reference):
    # Read the tightly packed arrays written by solo.py. Check the actual
    # streams, since scene frame ranges and Blender metadata can differ.
    data = path.read_bytes()
    end = 20 + struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:end])

    def read(index):
        a = doc["accessors"][index]
        view = doc["bufferViews"][a["bufferView"]]
        assert "byteStride" not in view
        start = end + 8 + view.get("byteOffset", 0) + a.get("byteOffset", 0)
        size = WIDTH[a["type"]]
        values = np.frombuffer(data, COMPONENTS[a["componentType"]], a["count"] * size, start)
        assert np.isfinite(values).all(), (path, index)
        return values.reshape(-1, size)

    skin, = doc["skins"]
    joints = [doc["nodes"][j]["name"] for j in skin["joints"]]
    bind = read(skin["inverseBindMatrices"])
    assert len(set(joints)) == len(bind) == 163
    if reference:
        assert joints == reference[0]
        np.testing.assert_allclose(bind, reference[1], atol=1e-6)
    action, = doc["animations"]
    assert action["name"] == "Snowbound" and action["channels"]
    for channel in action["channels"]:
        sampler = action["samplers"][channel["sampler"]]
        times = read(sampler["input"])[:, 0]
        values = read(sampler["output"])
        assert abs(times[0]) < 1e-6 and abs(times[-1] - 3.9) < 1e-6
        assert np.all(np.diff(times) > 0) and len(times) == len(values)
        if channel["target"]["path"] == "rotation":
            np.testing.assert_allclose(np.linalg.norm(values, axis=1), 1., atol=1e-5)

    mesh, = doc["meshes"]
    assert len(mesh["primitives"]) == 2
    count, errors = 0, []
    for surface, prim in enumerate(mesh["primitives"]):
        a = {name: read(i) for name, i in prim["attributes"].items()}
        v, w, j = a["POSITION"], a["WEIGHTS_0"], a["JOINTS_0"]
        assert w.shape == j.shape == (len(v), 4) and j.max() < len(joints)
        assert "WEIGHTS_1" not in a and w.min() >= 0.
        np.testing.assert_allclose(w.sum(axis=1), 1., atol=1e-5)
        triangles = read(prim["indices"]).reshape(-1, 3)
        count += len(triangles)
        # UV2.x selects one finish for each triangle. Only the gauze
        # belongs in the second, translucent pass.
        kind = np.rint(a["TEXCOORD_1"][:, 0] * 16).astype(int)
        assert np.all(np.ptp(kind[triangles], axis=1) == 0)
        assert np.all((kind == 8) == bool(surface))
        for layer in ((8,) if surface else (7, 9)):
            cloth = v[triangles[kind[triangles[:, 0]] == layer]]
            n = np.cross(cloth[:, 1] - cloth[:, 0], cloth[:, 2] - cloth[:, 0])
            assert n[:, 1].sum() > 0, ("inverted tutu", path, layer)
        if surface:
            continue
        for sign, side in ((1, "L"), (-1, "R")):
            plate = (sign * v[:, 0] > 0) & (v[:, 1] <= v[:, 1].min() + 1e-5)
            assert plate.sum() >= 3 and np.all(w[plate, 0] > .9999)
            assert np.all(j[plate, 0] == joints.index("foot." + side))
            centre = (v[plate].max(axis=0) + v[plate].min(axis=0)) / 2
            errors.append(1000 * np.linalg.norm(centre - tip * [-sign, 1, 1]))
    assert max(errors) < .1, ("toe platform error in mm", path, errors)
    print(f"{path.name}: {count} triangles, {len(joints)} joints, 0..3.90 s, max toe error {max(errors):.5f} mm")
    return joints, bind


if __name__ == "__main__":
    script = (ROOT / "pointe.gd").read_text(encoding="utf-8")
    tip = np.fromstring(script.split("Vector3(")[1].split(")")[0], sep=",")
    rig = check(ROOT / "Aurore.glb", tip, None)
    for i in range(1, 5):
        check(ROOT / f"Corps{i}.glb", tip, rig)
