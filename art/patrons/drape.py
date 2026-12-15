"""Short range occlusion at seams, in the deep folds and between layers.

Traced only during tailoring, kept with the linear vertex pigment.
The two senses allow turned edges and thin pieces with a visible reverse.
"""

import numpy as np
from mathutils.bvhtree import BVHTree


def shade(mesh, dye, group):
    mesh.update()
    shape = (len(mesh.vertices), 3)
    v, n = np.empty(shape, np.float32), np.empty(shape, np.float32)
    mesh.vertices.foreach_get("co", v.ravel())
    mesh.vertices.foreach_get("normal", n.ravel())
    k = mesh.loop_triangles
    verts = np.empty((len(k), 3), np.int32)
    k.foreach_get("vertices", verts.ravel())
    tree = BVHTree.FromPolygons(v.tolist(), verts.tolist(), all_triangles=True)
    # A spherical Fibonacci net. Rays are fixed to the rest mesh, so two
    # runs have the same penumbra, even if the actor faces another way.
    count = 30
    theta = (np.arange(count) * 2.39996323)[:, None]
    y = (0.5 + np.arange(count))[:, None] * 2.0 / count - 1.0
    radius = np.sqrt(1.0 - y * y)
    directions = np.hstack([radius * np.cos(theta), y, radius * np.sin(theta)]).astype(
        np.float32
    )
    sums = np.zeros((len(v), 2), float)
    totals = np.zeros_like(sums)
    trace = tree.ray_cast
    reach = 0.086
    for d in directions:
        h = n @ d
        indices = np.flatnonzero(abs(h) > 0.14)
        face = (h[indices] > 0).astype(np.int32)
        weight = abs(h[indices]) ** 0.83
        origin = (v[indices] + d * 0.00137).tolist()
        ray = d.tolist()
        hit = np.fromiter(
            (trace(o, ray, reach)[3] or reach for o in origin), float, len(indices)
        )
        sums[indices, face] += weight * (1.0 - hit / reach) ** 1.11
        totals[indices, face] += weight
    ao = np.min(sums / np.maximum(totals, 1.0e-6), axis=1)
    edges = np.empty((len(mesh.edges), 2), np.int32)
    mesh.edges.foreach_get("vertices", edges.ravel())
    i, j = edges.T
    degree = np.maximum(np.bincount(edges.ravel(), minlength=len(ao)), 1)
    for _ in range(2):
        neighbours = np.bincount(i, ao[j], minlength=len(ao)) + np.bincount(
            j, ao[i], minlength=len(ao)
        )
        ao = 0.66 * ao + 0.34 * neighbours / degree
    depth = np.choose(group, [0.36, 0.42, 0.55, 0.61, 0.51, 0.5, 0.38, 0.15, 0.57])
    return np.clip(dye * (1.0 - depth[:, None] * ao[:, None]), 0, 1)
