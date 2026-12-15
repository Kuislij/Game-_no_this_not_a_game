"""Additional skin pass for Ember.blend before changing vertex positions.
All adjustments are in mesh space. Do not mix weights across nearby limbs.
"""
import numpy as np
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform
from mathutils import Vector


def _stock(obj):
    m = obj.data
    p = np.empty((len(m.vertices), 3), dtype='f')
    m.vertices.foreach_get('co', p.ravel())
    w = np.zeros((len(p), len(obj.vertex_groups)))
    for v in m.vertices:
        for g in v.groups:
            w[v.index, g.group] = g.weight
    return p.astype(float) * 1000., w / w.sum(axis=1, keepdims=True)


def _trim(w):
    # Return to four channels for GL Compatibility, leaving a unit sum.
    i = np.arange(len(w))[:, None]
    j = np.argpartition(w, -4, axis=1)[:, -4:]
    keep = np.zeros_like(w)
    keep[i, j] = w[i, j]
    keep[keep < .002] = 0.
    return keep / keep.sum(axis=1, keepdims=True)


def _apply(obj, rows, weight):
    if not len(rows):
        return
    for group in obj.vertex_groups:
        group.remove(rows.tolist())
    for i, j in zip(*np.nonzero(weight)):
        obj.vertex_groups[int(j)].add([int(rows[i])], float(weight[i, j]), 'REPLACE')


def _fade(a, b, x):
    t = np.clip((x-a)/(b-a), 0., 1.)
    return t*t*(3.-2.*t)


def settle(coat, fringe):
    """Soften only the leg roots, with the original sole and head held fixed."""
    p, before = _stock(coat)
    x, y, z = p.T
    mask = (_fade(54., 107., z) * _fade(275., 212., z) * _fade(6., 61., abs(y))
            * _fade(188., 157., y) * _fade(-194., -166., y))
    rows = np.flatnonzero(mask > .0001)
    f = np.array([face.vertices[:] for face in coat.data.polygons])
    # Each edge occurs in both directions on the closed manifold.
    a = f.ravel()
    b = np.roll(f, -1, axis=1).ravel()
    strength = 1. / np.maximum(.4, np.linalg.norm(p[a]-p[b], axis=1))
    strength /= np.bincount(a, strength, minlength=len(p))[a]
    halo = (z > 26.) & (z < 290.) & (y < 201.) & (y > -209.)
    m = halo[a]
    a, b, strength = a[m], b[m], strength[m]
    smooth = before.copy()
    for col in np.flatnonzero(before[halo].sum(axis=0) > 0):
        s = smooth[:, col].copy()
        for _ in range(20):
            neighbor = np.bincount(a, strength*s[b], minlength=len(p))
            s[halo] = .28*s[halo]+.72*neighbor[halo]
        smooth[:, col] = s
    after = before.copy()
    after[rows] = _trim(before[rows] + (smooth[rows]-before[rows])*mask[rows, None])
    changed = np.max(abs(after-before), axis=1) > 1e-4
    rows = np.flatnonzero(changed)
    _apply(coat, rows, after[rows])

    # The source puts every 3-vertex fibre 0.17 mm below its follicle.
    # Advect the change of skin influences at each root to all three corners.
    assert [g.name for g in coat.vertex_groups] == [g.name for g in fringe.vertex_groups]
    hair, _ = _stock(fringe)
    mesh = fringe.data
    normal = np.empty_like(hair)
    for loop in mesh.loops:
        normal[loop.vertex_index] = mesh.corner_normals[loop.index].vector
    roots = hair.reshape(-1, 3, 3)[:, :2].mean(axis=1) + normal[::3]*.17
    tree = BVHTree.FromPolygons(p.tolist(), f.tolist(), all_triangles=True)
    identity = [Vector(v) for v in np.eye(3)]
    result = []
    strands = []
    for i, root in enumerate(roots):
        if not (42. < root[2] < 293. and -222. < root[1] < 209.):
            continue
        at, _, index, _ = tree.find_nearest(root)
        face = f[index]
        if not np.any(changed[face]):
            continue
        bary = np.array(barycentric_transform(at, *[Vector(v) for v in p[face]], *identity))
        result.append(bary@after[face])
        strands.append(i)
    anchors = (np.array(strands)[:, None]*3 + np.arange(3)[None, :]).ravel()
    _apply(fringe, anchors, np.repeat(_trim(np.array(result)), 3, axis=0))
    print("Smoothed limb vertices", len(rows), "anchored guard hairs", len(strands))
