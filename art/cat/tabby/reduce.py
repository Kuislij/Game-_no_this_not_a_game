"""Reduce the welded sculpt with a separate detail budget for the face/pads."""

import sys

import bmesh
import bpy
import numpy as np
from mathutils.bvhtree import BVHTree
from sculpt import bell, ease, fair, graph
from source import WORK


def mesh(name, P, F, UV):
    xyz = np.column_stack([P[:, 0], -P[:, 2], P[:, 1]]) * 0.001
    mesh = bpy.data.meshes.new(name)
    mesh.vertices.add(len(P))
    mesh.vertices.foreach_set("co", np.ascontiguousarray(xyz, dtype=np.float32).ravel())
    mesh.loops.add(len(F) * 3)
    mesh.loops.foreach_set("vertex_index", np.ascontiguousarray(F, dtype=np.int32).ravel())
    mesh.polygons.add(len(F))
    mesh.polygons.foreach_set("loop_start", np.arange(0, len(F) * 3, 3, dtype=np.int32))
    mesh.update()
    mesh.polygons.foreach_set("use_smooth", np.ones(len(F), dtype=bool))
    if UV is not None:
        layer = mesh.uv_layers.new(name="tabby")
        uv = UV.reshape((-1, 2)).copy()
        uv[:, 1] = 1 - uv[:, 1]
        layer.data.foreach_set("uv", np.ascontiguousarray(uv, dtype=np.float32).ravel())
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    return obj


def extract(m):
    p = np.empty(len(m.vertices) * 3, np.float32)
    m.vertices.foreach_get("co", p)
    q = p.reshape((-1, 3))
    p = np.column_stack([q[:, 0], q[:, 2], -q[:, 1]]).astype(float) * 1000
    f = np.empty(len(m.loops), np.int32)
    m.loops.foreach_get("vertex_index", f)
    uv = np.empty(len(f) * 2, np.float32)
    m.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape((-1, 3, 2))
    uv[:, :, 1] = 1 - uv[:, :, 1]
    return p, f.reshape((-1, 3)), uv


def check(obj, p, f):
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bm.edges.ensure_lookup_table()
    bm.faces.ensure_lookup_table()
    print("non manifold edges", sum(1 for e in bm.edges if not e.is_manifold))
    tree = BVHTree.FromBMesh(bm)
    bad = np.asarray(
        [u for u, v in tree.overlap(tree) if u != v and not set(f[u]).intersection(f[v])]
    )
    if len(bad):
        q = p[f[bad]].mean(1)
        print("intersections", len(bad), "bounds", np.round([q.min(0), q.max(0)]))
        from collections import Counter

        print(
            "areas",
            Counter(tuple(t) for t in (np.round(q / 25) * 25).astype(int).tolist()).most_common(10),
        )
    bm.free()


def clean(p, f, uv):
    # Keep both UVs of split vertices when healing microscopic folds.
    g = graph(p, f)
    for it in range(10):
        tree = BVHTree.FromPolygons(p.tolist(), f.tolist(), all_triangles=True)
        bad = np.asarray(
            [u for u, v in tree.overlap(tree) if u != v and not set(f[u]).intersection(f[v])]
        )
        if not len(bad):
            break
        affected = np.zeros(len(p))
        affected[f[bad].ravel()] = 1.0
        affected = np.maximum(affected, g @ affected * 0.62)
        p = fair(g, p, 0.7 * affected, 2)
    print("self-intersections after relaxation", len(bad))
    return p


def reduce(budget=90000):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = np.load(WORK / "sculpt.npz")
    p, f, uv = s["p"], s["f"], s["uv"]
    cat = mesh("Ember", p, f, uv)
    x, y, z = p.T
    head = ease(-222, -282, z) * ease(221, 262, y)
    eyes = bell((abs(x) - 22.0) / 18.0) * bell((y - 307.0) / 19.0) * ease(-270, -283, z)
    protect = (
        0.102 * ease(156.0, 51.0, y)
        + 0.031 * ease(68.0, 20.0, y)
        + 0.076 * ease(142.0, 195.0, z)
        + 0.05 * ease(-62.0, -166.0, z)
        + head * 0.165
        + eyes * 0.59
        + ease(325, 365, y) * 0.2
        + 0.05 * bell((y - 162.0) / 57.0) * ease(32.0, 118.0, abs(z))
    )
    group = cat.vertex_groups.new(name="features")
    importance = np.round(protect * 200).astype(int)
    for i in np.unique(importance):
        if i:
            group.add(np.where(importance == i)[0].tolist(), i / 200, "REPLACE")
    mod = cat.modifiers.new("adaptive", "DECIMATE")
    mod.ratio = budget / len(f)
    mod.vertex_group = group.name
    mod.invert_vertex_group = True
    mod.vertex_group_factor = 0.12
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    cat.vertex_groups.clear()
    points, tri, uv = extract(cat.data)
    print(
        "Reduced vertices",
        points.shape,
        tri.shape,
        "face verts",
        np.count_nonzero(points[:, 2] < -258),
    )
    check(cat, points, tri)
    points = clean(points, tri, uv)
    cat.data.vertices.foreach_set(
        "co", np.ascontiguousarray(points[:, [0, 2, 1]] * [0.001, -0.001, 0.001], dtype="f").ravel()
    )
    cat.data.update()
    np.savez(WORK / "low.npz", p=points, f=tri, uv=uv)
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK / "shape.blend"), compress=True)


if __name__ == "__main__":
    reduce(int(sys.argv[1]) if len(sys.argv) > 1 else 90000)
