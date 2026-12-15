"""Second pass at gameplay scale. Glass of the two eyes is continuous
with the orbital rims. UV2 is orbital space, not another UV unwrap.
"""

import numpy as np
from scipy.interpolate import PchipInterpolator
from sculpt import bell, blend, ease, fair, graph


def refine(p, f):
    p = p.copy()
    x, y, z = p.T
    brisket = bell((y - 217) / 43) * ease(-137, -207, z)
    cuff = bell((y - 234) / 60) * bell((z + 173) / 48)
    x *= 1 - 0.063 * cuff
    z += brisket * 10.0
    y += 9.5 * bell((z + 164.0) / 41.0) * ease(243, 305, y) * ease(341, 309, y)
    z -= 7 * bell((y - 102) / 48.0) * ease(-56, -104, z) * ease(-177, -136, z)
    z -= 3.4 * bell((y - 61) / 32.0) * ease(-56, -104, z)
    # Rebuild the oblique cross sections under the strap. The old twist
    # compressed the right of the neck by 14 mm under the ear. Blend a
    # symmetric volume from the withers up to the base of the skull.
    origin = np.array([0.0, 256.0, -190.0])
    dorsal = np.array([0.0, 0.813, 0.582])
    dorsal /= np.linalg.norm(dorsal)
    axis = np.cross(dorsal, [1.0, 0.0, 0.0])
    axial = (p - origin) @ axis
    h = (p - origin) @ dorsal
    radius = np.maximum(0.01, np.hypot(x, h))
    cross = abs(x) / radius
    keys = [-46.0, -30.0, -15.0, 0.0, 16.0, 30.0, 43.0, 55.0]

    def profile(r):
        return PchipInterpolator(keys, r)(axial.clip(-46, 55))

    upper = profile([85, 73, 64, 57, 51, 50, 53, 56])
    lower = profile([68, 61, 57, 52, 43, 39, 39, 41])
    wide = profile([66, 64, 62, 58, 54, 53, 56, 59])
    desired = blend(np.where(h > 0, upper, lower), wide, cross * cross)
    weight = ease(-37.0, -5.0, axial) * ease(47.0, 21.0, axial) * ease(99.0, 76.0, radius) * 0.929
    p += (p - origin - axial[:, None] * axis) * (weight * (desired / radius - 1.0))[:, None]
    p[:] = fair(graph(p, f), p, weight * 0.24, 3)
    # A shorter pad-to-hock distance, slightly rounder heel.
    z -= 6.9 * bell((y - 76) / 31.0) * ease(106, 165, z)
    z += 2.6 * bell((y - 119.0) / 21.0) * ease(150, 91, z) * ease(20, 66, z)
    # Corneal caps: about 20 mm aperture across a 118 mm cheek span.
    # Reshape the old painted eyes using a common pair of spherical caps.
    # Unfold the inner canthus before projection. Otherwise a small
    # overhang on the left eye gets projected twice onto the same cap.
    g = graph(p, f)
    orbit = ease(19.0, 11.0, np.hypot(abs(x) - 22.3, y - 306.0)) * ease(-260.0, -281.0, z)
    p[:, :2] = fair(g, p[:, :2], 0.775 * orbit, 24)
    u = abs(x) - 22.3
    v = y - 306.3
    r = np.hypot(u / 10.2, (v - 0.21 * u) / 8.28)
    sphere = np.sqrt(np.clip(14.55**2 - (u + 1.90) ** 2 - (v - 1.10) ** 2, 4, 300.0))
    target = -273.84 - sphere
    # Lower lid and brow turn back towards the eye.
    rim = bell((r - 1.14) / 0.21)
    target -= rim * 2.35
    mask = ease(-265.0, -278.0, z) * ease(1.38, 0.88, r)
    z[:] = blend(z, target, mask)
    # Fuller whisker pads, slight overbite.
    z -= 1.7 * bell((abs(x) - 13.0) / 9) * bell((y - 277) / 6.7) * ease(-280, -294, z)
    return p


def orbital_uv(mesh, p, f):
    x, y, z = p[f].transpose(2, 0, 1)
    uv = np.stack([x / 128.0 + 0.5, 1.0 - (y - 260.0) / 96.0], -1)
    mask = (z.mean(1) < -267) & (y.mean(1) > 279) & (y.mean(1) < 334)
    uv[~mask] = 0.0
    layer = mesh.uv_layers.new(name="orbit")
    layer.data.foreach_set("uv", np.ascontiguousarray(uv, dtype="f").ravel())
    mesh.uv_layers.active_index = 0
