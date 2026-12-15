"""Sparse grazing tips on the outer coat. No shells, alpha cutoff or
screen-dependent displacement. Normals and colours come from the follicles."""

import numpy as np
from sculpt import ease, normals
from skeleton import strongest


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=1, keepdims=True), 0.0000001)


def edge(surface, tex):
    p, f = surface.p, surface.f
    normal = normals(p, f)
    tri = p[f]
    v = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0])
    area = np.linalg.norm(v, axis=1) * 0.5
    x, y, z = tri.mean(1).T
    # Short, fine coat along the back, the posterior margin of the forelimb,
    # jowls, tips of the ears, and bushier on the haunches and tail.
    cheek = ease(-203, -256, z) * ease(21, 47, abs(x)) * ease(326, 291, y)
    ear = ease(324, 357, y)
    limb = ease(145, 76, y) * ease(32, 95, y)
    chest = ease(-96, -196, z) * ease(120, 195, y) * ease(-274, -230, z)
    hip = ease(-58, 61, z) * ease(85, 147, y)
    tail = ease(164, 229, z)
    back = ease(215, 282, y) * ease(-190, -119, z)
    amount = (
        0.068 * hip
        + 0.071 * back
        + 0.096 * chest
        + 0.042 * limb
        + 0.26 * cheek
        + 0.17 * ear
        + 0.13 * tail
    )
    rng = np.random.default_rng(8149)
    mass = amount * area
    n = min(16000, int(mass.sum()))
    ix = rng.choice(len(mass), size=n, p=mass / mass.sum())
    abc = f[ix]
    bary = rng.exponential(size=(n, 3))
    bary /= bary.sum(axis=1, keepdims=True)

    def mix(a):
        return (a * bary[:, :, None]).sum(1)

    center = mix(p[abc])
    N = unit(mix(normal[abc]))
    X, _Y, _Z = center.T
    mask = cheek[ix]
    e = ear[ix]
    caudal = tail[ix]
    shoulder = chest[ix]
    trunk = back[ix]
    # Hair direction curves away from each whisker pad, down the bib,
    # along the sides towards the tail, and down both pairs of legs.
    direction = np.column_stack(
        [
            0.32 * mask * np.sign(X) + 0.11 * np.sign(X) * trunk,
            -0.76 * (1.0 - caudal) * (1.0 - trunk) + e * 1.65 - 0.15 * mask,
            0.78 - 0.61 * shoulder - 0.79 * limb[ix] + 0.38 * trunk,
        ]
    )
    direction += rng.normal(0.0, 0.091, direction.shape)
    tangent = unit(direction - (direction * N).sum(1, keepdims=True) * N)
    width = unit(np.cross(N, tangent))
    length = (1.68 + 0.98 * mask + 1.23 * caudal - 0.57 * e) * rng.uniform(0.65, 1.13, n)
    height = (0.61 + 0.56 * mask + 0.39 * caudal + 0.15 * shoulder) * rng.uniform(0.45, 1.22, n)
    breadth = (0.34 + 0.085 * mask + 0.072 * caudal) * rng.uniform(0.48, 1.18, n)
    a = center - N * 0.17 - width * breadth[:, None]
    b = center - N * 0.17 + width * breadth[:, None]
    c = center + N * height[:, None] + tangent * length[:, None]
    positions = np.stack([a, b, c], 1).reshape(-1, 3)
    triangles = np.arange(3 * n).reshape(n, 3)
    # The tips sample a small patch of the colour at their root. With
    # ordinary UVs the derivative selects a stable mip as the camera recedes.
    root = mix(tex[ix])
    uv = root[:, None, :] + np.array([[-0.00035, 0.0], [0.00035, 0.0], [0.0, 0.00081]])[None, :, :]
    weight = mix(surface.w[abc])
    order, values = strongest(weight)
    return (
        positions,
        triangles,
        uv,
        np.repeat(order, 3, axis=0),
        np.repeat(values, 3, axis=0),
        np.repeat(N, 3, axis=0),
    )
