"""Roll a pierced sheet for the replica's pedestal. Dimensions in millimetres.
Run in a separate Python 3.11 process with bpy 4.5, NumPy and scikit-image.
The silhouettes follow the reference photographs listed in docs/FORGE.md.
"""

import math
from pathlib import Path

import bpy  # isort: split

# bmesh becomes available after importing bpy in standalone Python.
import bmesh
import numpy as np
from skimage.measure import marching_cubes

ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / "memory/winter/forge"
RADIUS = 252.0
PITCH = 2 * math.pi / 5
ARC = RADIUS * PITCH


def union(a, b, r):
    return np.minimum(a, b) - 0.25 / r * np.maximum(r - np.abs(a - b), 0) ** 2


def bar(x, y, lo, hi, centre):
    u, v = centre
    along = np.clip(x * u + y * v, lo, hi)
    return np.hypot(x - along * u, y - along * v)


def relief(x, y, d):
    # A five-sided boss, five spokes, a hoop and the upright between motifs.
    # Filleted welds are part of the sheet instead of intersecting cylinders.
    blank = np.abs(np.abs(x) - ARC / 2) - 5.25
    for level in (155, 451):
        local = y - level
        ring = np.abs(np.hypot(x, local) - 149) - 10.15
        sectors = np.arange(5) * PITCH
        hub = (
            np.maximum.reduce([x * np.sin(a) + local * np.cos(a) for a in sectors])
            - 46.0
        )
        item = union(ring, hub, 3.0)
        for a in sectors + PITCH / 2:
            line = bar(x, local, 36, 149, (np.sin(a), np.cos(a))) - 7.7
            item = union(item, line, 9.0)
        blank = union(blank, item, 6.0)
    # Top and bottom lips sit flush with the existing enamel collar and snow.
    lips = np.minimum(y - 21.0, 585.0 - y)
    plate = union(blank, lips, 7.0)
    plate = np.maximum(plate, np.maximum(-y - 1, y - 609.0))
    depth = 5.4 + 3.7 * np.clip(0.5 - lips / 5.0, 0, 1)
    # Quarter round of 2.5 mm. The lifted rim carries the sky highlight.
    h = np.abs(d) - depth
    r = 2.5
    a, b = plate + r, h + r
    return (
        np.hypot(np.maximum(a, 0), np.maximum(b, 0))
        + np.minimum(np.maximum(a, b), 0)
        - r
    )


def mesh():
    pitch = 1.65
    xs = np.linspace(-ARC / 2, ARC / 2, 193, dtype=np.float32)
    ys = np.arange(-5.0, 615.0, pitch, dtype=np.float32)
    zs = np.arange(-12.0, 12.5, 1.3, dtype=np.float32)
    field = relief(xs[:, None, None], ys[None, :, None], zs[None, None, :])
    v, t, _, _ = marching_cubes(field, level=0.0, allow_degenerate=False)
    xx = v[:, 0] * (ARC / (len(xs) - 1)) - ARC * 0.5
    yy = v[:, 1] * pitch + ys[0]
    rr = RADIUS + v[:, 2] * 1.3 + zs[0]
    section = []
    for i in range(5):
        a = i * PITCH + xx / RADIUS
        section.append(np.stack((rr * np.sin(a), -rr * np.cos(a), yy), axis=1))
    coords = np.concatenate(section) * 0.001
    faces = np.concatenate([t + len(v) * i for i in range(5)])
    data = bpy.data.meshes.new("Forged piercings")
    data.vertices.add(len(coords))
    data.vertices.foreach_set("co", coords.astype(np.float32).ravel())
    data.loops.add(3 * len(faces))
    data.loops.foreach_set("vertex_index", faces.astype(np.int32).ravel())
    data.polygons.add(len(faces))
    data.polygons.foreach_set("loop_start", np.arange(len(faces), dtype=np.int32) * 3)
    data.update(calc_edges=True)
    data.validate(verbose=False)
    return data


def close_edges(data):
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.000003)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bad = sum(not e.is_manifold for e in bm.edges)
    print("Non-manifold edges:", bad, "volume:", round(bm.calc_volume(), 6))
    assert bad == 0
    bm.to_mesh(data)
    bm.free()


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    data = mesh()
    close_edges(data)
    obj = bpy.data.objects.new("Gefest", data)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    simplify = obj.modifiers.new("Preserve rolled lips", "DECIMATE")
    simplify.ratio = min(1.0, 34500 / len(obj.data.polygons))
    bpy.ops.object.modifier_apply(modifier=simplify.name)
    close_edges(obj.data)
    bpy.ops.object.shade_smooth()
    print(len(obj.data.polygons), "triangles", obj.dimensions[:])
    assert "FINISHED" in bpy.ops.export_scene.gltf(
        filepath=str(DEST / "Gefest.glb"),
        export_format="GLB",
        export_yup=True,
        export_animations=False,
        export_texcoords=False,
        export_normals=True,
        export_materials="NONE",
    )


if __name__ == "__main__":
    build()
