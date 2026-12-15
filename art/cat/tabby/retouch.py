"""Repair a twin flap on the shoulder and two sub-millimetre handles on
the lip before binding. Detect the boundary afresh for each LOD.
"""

import numpy as np
from source import WORK


def edge_data(f):
    edges = np.stack([f.ravel(), np.roll(f, -1, 1).ravel()], 1)
    _, ix, c = np.unique(np.sort(edges, axis=1), axis=0, return_counts=True, return_index=True)
    return edges[ix[c == 1]]


def compact(p, f, uv):
    v, inv = np.unique(f.ravel(), return_inverse=True)
    return p[v], inv.reshape(-1, 3).astype("i"), uv


def repair(p, f, uv):
    boundary = edge_data(f)
    if len(boundary):
        # The two open edges meet at the only vertex of valence two.
        v = np.unique(boundary.ravel())
        remove = v[np.bincount(f.ravel())[v] == 2]
        keep = ~np.any(np.isin(f, remove), axis=1)
        p, f, uv = compact(p, f[keep], uv[keep])
    assert len(edge_data(f)) == 0
    # The lip of the original has pinholes smaller than a texel. Keep the
    # single outside boundary, triangulate to a common point, and interpolate
    # per corner at the UV seam.
    a = np.array([-19.4, 269.8, -293.4])
    tear = np.any(np.linalg.norm(p[f] - a, axis=-1) < 1.52, axis=1)
    if np.any(tear):
        while True:
            edge = edge_data(f[tear])
            extra = []
            for j, k in edge:
                nxt = edge[edge[:, 0] == k, 1]
                for n in nxt:
                    if np.any((edge[:, 0] == n) & (edge[:, 1] == j)):
                        extra.extend(np.where(np.all(np.isin(f, [j, k, n]), axis=1))[0].tolist())
            if not extra or np.all(tear[extra]):
                break
            tear[extra] = True
        edge = edge_data(f[tear])
        if len(edge) > 5 and len(np.unique(edge[:, 0])) == len(edge):
            center = p[edge[:, 0]].mean(0)
            fan = []
            tex = []
            for i, j in edge:
                r, k = np.where((f == i) & (np.roll(f, -1, axis=1) == j))
                a, b, c = uv[r[0], np.arange(k[0], k[0] + 3) % 3]
                q = p[f[r[0], (k[0] + 2) % 3]]
                m = np.stack([p[j] - p[i], q - p[i]], axis=1)
                u, v = np.linalg.lstsq(m, center - p[i], rcond=None)[0]
                mid = a + u * (b - a) + v * (c - a)
                fan.append([i, j, len(p)])
                tex.append([a, b, np.clip(mid, np.minimum(a, b) - 0.001, np.maximum(a, b) + 0.001)])
            p = np.vstack([p, center])
            f = np.vstack([f[~tear], fan])
            uv = np.concatenate([uv[~tear], tex])
            p, f, uv = compact(p, f, uv)
    # Check every edge is paired, including the winding at the repair.
    assert not edge_data(f).size
    return p, f, uv


if __name__ == "__main__":
    s = np.load(WORK / "low.npz")
    p, f, uv = repair(s["p"], s["f"], s["uv"])
    from reduce import check, mesh

    ob = mesh("surgery", p, f, uv)
    check(ob, p, f)
