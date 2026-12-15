"""Evaluate the exported pose trace recorded in tests/footfalls.gd.
Uses actual weighted skin samples in millimetres, not just bone positions.
Run build.py to generate the matching skin tables, then run this on a trace.
"""

import csv
from pathlib import Path

import numpy as np
from scipy import sparse
from source import WORK


def matrix(t, ids, selected):
    n = len(ids)
    p = t["p"][selected]
    order = t["order"][selected, :]
    weights = t["values"][selected, :]
    lookup = np.array([ids.index(name) for name in t["names"]])
    xyz = np.column_stack([p, np.ones(len(p))])
    coo = xyz[:, None, :] * weights[:, :, None]
    col = 4 * lookup[order[:, :, None]] + np.arange(4)[None, None, :]
    row = np.arange(len(p))[:, None, None]
    return sparse.coo_matrix(
        (coo.ravel(), (np.broadcast_to(row, coo.shape).ravel(), col.ravel())), shape=(len(p), 4 * n)
    ).tocsr()


def load_trace(folder):
    folder = Path(folder)
    names = (folder / "keys.txt").read_text(encoding="utf-8-sig").splitlines()
    rows = list(csv.DictReader((folder / "motion.csv").open()))
    frames = rows[::4]
    data = (
        np.fromfile(folder / "skin.bin", dtype="<f4")
        .reshape(-1, len(names) + 2, 4, 3)
        .astype(float)
    )
    assert len(data) == len(frames)
    data[:, :, 3, :] *= 1000.0
    return names, rows, data


def verify(folder):
    names, rows, data = load_trace(folder)
    model = np.load(WORK / "skin.npz")
    vertices = model["p"]
    x, y, z = vertices.T
    region = (z < -74) & (y > 60) & (y < 283) & (abs(x) < 68)
    upper = matrix(model, names, region)
    tris = model["f"]
    ix = np.zeros(len(vertices), dtype=int)
    ix[region] = np.arange(region.sum())
    selected = ix[tris[np.all(region[tris], axis=1)]]
    feet = {}
    for s, tag in [(1, ".R"), (-1, ".L")]:
        for label, sign in [("Forepaw", -1), ("Hindpaw", 1)]:
            foot = (s * x > 0) & (sign * z > 0) & (y < 4.0)
            feet[label + tag] = matrix(model, names, foot)
    floor = {}
    gap = []
    slide = []
    contacts = 0
    history = {}
    for frame, t in enumerate(data):
        markers = rows[4 * frame : 4 * frame + 4]
        shot = markers[0]["tag"]
        step = markers[0]["k"]
        skin = t[:-2].reshape(-1, 3)
        plate, world = t[-2:]
        # Local coordinates in the actual moving case. Test the rear plate
        # and corners against the vertices and centroids of the coat.
        q = ((upper @ skin) - plate[3]) @ plate[:3].T
        near = (np.abs(q[:, 0]) < 35) & (np.abs(q[:, 1]) < 26)
        field = np.vstack([q[near], q[selected[np.any(near[selected], axis=1)]].mean(1)])
        d = np.abs(field) - np.array([0.814 * 32, 0.814 * 20, 0.814 * 11.8])
        separation = np.linalg.norm(np.maximum(d, 0.0), axis=1) + np.minimum(d.max(1), 0.0)
        gap.append((float(separation.min()), shot, step))
        for marker in markers:
            bone = marker["bone"]
            if marker["fixed"] == "0":
                history.pop(bone, None)
                continue
            foot = feet[bone] @ skin
            points = foot @ world[:3] + world[3]
            sole = np.min(points[:, 1])
            contacts += 1
            floor.setdefault(shot, []).append(sole)
            if bone in history and int(step) > 0:
                prev = history[bone]
                move = points - prev
                slide.append((np.linalg.norm(move[:, [0, 2]], axis=1).max(), shot, step, bone))
            history[bone] = points
    for shot, heights in floor.items():
        local = [g for g in gap if g[1] == shot]
        print(
            shot,
            "case mm",
            np.round(np.percentile([a[0] for a in local], [0, 50, 100]), 3),
            "tightest",
            min(local)[2],
            "sole y / mm",
            np.round(np.percentile(heights, [0, 50, 100]), 3),
        )
    print(len(data), "frames", contacts, "grounded foot samples")
    print("case under 1 mm", sum(1 for g in gap if g[0] < 1.0), "max slip per sample", max(slide))
    return gap, slide, floor


if __name__ == "__main__":
    import sys

    verify(sys.argv[1])
