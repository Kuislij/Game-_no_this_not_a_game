"""Offline short-fibre colour on the pale regions of the tabby.
Fibre direction follows anatomical coordinates (shoulders to flank,
down the bib, ankle to digit). Never sample a moving screen-space hash.
"""

import numpy as np
from scipy import ndimage as ndi
from sculpt import bell, blend, ease


def fields():
    gen = np.random.default_rng(61473)

    def layer(a, b):
        values = gen.standard_normal((1024, 1024), dtype="f")
        out = ndi.gaussian_filter(values, (a, b), mode="wrap")
        return out / out.std()

    return (
        layer(8.0, 0.78) * 0.65
        + layer(15.0, 1.97) * 0.28
        + layer(23.0, 5.8) * 0.21
        + layer(1.7, 0.52) * 0.28
    )


def comb(plane, hair):
    x, y, z = plane.transpose(2, 0, 1)

    def tuft(a, b):
        coords = np.array(
            [
                b * 5.0,
                (a + 0.48 * np.sin(b * 0.22 + 0.086 * a) + 0.52 * np.sin(b * 0.097 - a * 0.22))
                * 5.0,
            ]
        )
        return ndi.map_coordinates(hair, coords, mode="wrap", order=1)

    # Paws have short fibres that grow out over the toes. The radial
    # parameter stays continuous through the inner face of each sock.
    front = ease(0, -100, z)
    foot = z - (-146.0 * front + 143.0 * (1.0 - front))
    legs = tuft(
        23.8 * np.arctan2(abs(x) - 43.0, foot) + 1.2 * np.sin(foot * 0.09), y * 0.84 + foot * 0.42
    )
    body = tuft(np.arctan2(x, y - 222.0) * 75.0 + y * 0.08, z + 0.45 * abs(x))
    bib = tuft(x * 1.12 - 0.083 * z + 0.05 * y, y + 0.12 * z)
    cheek = tuft(y * 0.89 + 0.18 * z + 0.38 * abs(x), x + np.sign(x) * (z - 186) * 0.51)
    fibre = blend(body, legs, ease(142.0, 82.0, y))
    fibre = blend(fibre, bib, ease(-108, -197, z) * ease(104, 168, y))
    fibre = blend(fibre, cheek, ease(236, 279, y) * ease(-221, -254, z))
    return fibre


def feather(world, hair, colour, white, lum, q, rough):
    x, y, z = world.transpose(2, 0, 1)
    f = comb(world, hair)
    # Bring the bib forward after de-twisting the neck. Taper from chin
    # to chest, then break it up at the two shoulders.
    width = blend(28.0, 38.0, bell((y - 234.0) / 32.0))
    shift = 4.2 * np.sin(y * 0.066) + 2.4 * np.sin(y * 0.18)
    throat = ease(width + 13.0, width - 6.0, abs(x + shift) + 2.62 * f)
    throat *= ease(-141.0, -207.0, z) * ease(290.0, 250.0, y) * ease(135.0, 202.0, y)
    light = np.maximum(white, throat)
    # Preserve the stripe edges in the transition from white to red. The
    # new directed layer replaces the flat, fully clipped white of the scan.
    strength = light * ease(291, 265, y)
    tint = np.clip((lum - 184) * 0.52, -32.0, 29.0) * ease(0.6, 0.95, white)
    level = 174.0 + tint + f * 10.0 + 2.5 * np.sin(x * 0.183 + z * 0.074)
    ivory = np.stack([level * 1.017, level * 0.964, level * 0.853 + 6.0], -1)
    colour = blend(colour, ivory, strength[:, :, None])
    colour += f[:, :, None] * (1.0 - strength[:, :, None]) * 2.4
    rough = rough - f * 7.0
    return colour, rough
