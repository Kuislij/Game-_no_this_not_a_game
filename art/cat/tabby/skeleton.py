"""Landmarks and smooth muscle envelopes for the new neutral stance.
All joints are authored here explicitly, in millimetres. Blender keeps the
hierarchy. In Godot the paws are planted in world space before solving it.
"""

import numpy as np
from sculpt import TAIL, ease, graph


def joints():
    js = {}

    def joint(name, parent, position):
        js[name] = (parent, np.asarray(position, float))

    joint("Body", None, [0, 0, 0])
    joint("Sacrum", "Body", [0, 226, 137])
    joint("Waist", "Sacrum", [0, 225, 57])
    joint("Spine", "Waist", [0, 222, -21])
    joint("Ribs", "Spine", [0, 225, -100])
    joint("Brisket", "Ribs", [0, 220, -159])
    joint("Neck", "Brisket", [0, 246, -184])
    joint("Atlas", "Neck", [0, 274, -209])
    joint("Head", "Atlas", [0, 300, -238])
    joint("Jaw", "Head", [0, 286, -251])
    for s, tag in [(1, ".R"), (-1, ".L")]:
        joint("Ear" + tag, "Head", [36 * s, 334, -242])
        joint("Fan" + tag, "Head", [15 * s, 279, -297])
        joint("Blade" + tag, "Ribs", [s * 46, 262, -116])
        joint("Arm" + tag, "Blade" + tag, [s * 42, 211, -157])
        joint("Radius" + tag, "Arm" + tag, [s * 41, 128, -107])
        joint("Wrist" + tag, "Radius" + tag, [s * 40, 46, -141])
        joint("Forepaw" + tag, "Wrist" + tag, [s * 42, 14, -157])
        joint("Foretoe" + tag, "Forepaw" + tag, [s * 42, 12, -171])
        joint("Thigh" + tag, "Sacrum", [s * 42, 232, 142])
        joint("Tibia" + tag, "Thigh" + tag, [s * 45, 134, 86])
        joint("Heel" + tag, "Tibia" + tag, [s * 43, 83, 159])
        joint("Hindpaw" + tag, "Heel" + tag, [s * 45, 14, 128])
        joint("Hindtoe" + tag, "Hindpaw" + tag, [s * 45, 12, 112])
    for i in range(20):
        joint(f"Tail{i}", f"Tail{i - 1}" if i else "Sacrum", TAIL + [0, 0, i * 16])
    joint("Finder", "Brisket", [0, 196, -233])
    return js


def weights(p, f, names):
    x, y, z = p.T
    w = np.zeros((len(p), len(names)))

    def put(name, amount):
        w[:, names.index(name)] = amount

    def series(weight, chain, cuts):
        left = weight
        for bone, t in zip(chain, cuts):
            put(bone, left * (1.0 - t))
            left = left * t
        put(chain[-1], left)

    # The crease at the thigh is behind the ribcage on the outside and
    # almost two centimetres lower on the inside. Avoid pinning the belly
    # to the inner face of either leg.
    lateral = ease(11.0, 52.0, abs(x))
    fore = ease(-52, -111, z) * ease(-209, -159, z)
    hind = ease(32, 78, z) * ease(215, 166, z)
    fore *= ease(171 + 96 * lateral, 115 + 62 * lateral, y)
    hind *= ease(154 + 88 * lateral, 102 + 74 * lateral, y)
    fore = np.maximum(fore, ease(140.0, 108.0, y) * ease(-30.0, -84.0, z))
    hind = np.maximum(hind, ease(140.0, 108.0, y) * ease(31.0, 78.0, z))
    # The sternum between the legs belongs to the core.
    gap = ease(0.0, 21.0, abs(x))
    fore *= gap
    hind *= gap
    torso = 1.0 - fore - hind
    tail = ease(164.0, 222.0, z) * ease(202.0, 246.0, y)
    tail = np.maximum(tail, ease(198.0, 224.0, z))
    tail *= torso
    torso -= tail
    for i in range(20):
        centre = TAIL[2] + i * 16
        heat = 1 - np.abs((z - centre) / 16)
        if i == 0:
            heat = np.maximum(heat, (z < centre).astype(float))
        if i == 19:
            heat = np.maximum(heat, (z > centre).astype(float))
        put(f"Tail{i}", tail * np.maximum(heat, 0))

    # Blended diagonal from the jaw to the back of the skull.
    axial = -z + 0.56 * (y - 278.0)
    skull = torso * ease(192.0, 244.0, axial)
    torso -= skull
    jaw = skull * ease(289.0, 268.0, y) * ease(-254.0, -279.0, z) * ease(-313.0, -296.0, z)
    put("Jaw", jaw * 0.67)
    skull -= jaw * 0.67
    ears = skull * ease(326, 352, y) * ease(10, 32, abs(x))
    skull -= ears
    put("Head", skull)
    series(
        torso,
        ["Sacrum", "Waist", "Spine", "Ribs", "Brisket", "Neck", "Atlas"],
        [
            ease(148, 35, z),
            ease(83, -43, z),
            ease(-10, -114, z),
            ease(-76, -163, z),
            ease(115, 192, axial),
            ease(166, 217, axial),
        ],
    )
    for tag, s in [(".R", 1), (".L", -1)]:
        side = ease(-5, 5, x * s)
        put("Ear" + tag, ears * side)
        arm_t = y + 0.20 * (z + 158)
        series(
            side * fore,
            [n + tag for n in ("Blade", "Arm", "Radius", "Wrist", "Forepaw", "Foretoe")],
            [
                ease(245.0, 182.0, arm_t),
                ease(169.0, 99.0, y + 0.05 * (z + 119.0)),
                ease(62.0, 34.0, y),
                ease(40.0, 18.0, y),
                ease(-162.0, -177.0, z),
            ],
        )
        series(
            side * hind,
            [n + tag for n in ("Thigh", "Tibia", "Heel", "Hindpaw", "Hindtoe")],
            [
                ease(165.0, 101.0, y + 0.175 * (z - 100.0)),
                ease(101.0, 65.0, y),
                ease(40.0, 19.0, y),
                ease(122.0, 104.0, z),
            ],
        )
    # Smooth on the welded low mesh. No leaking through the armpit or across
    # the seam of a sock. Only the four strongest influences survive export.
    g = graph(p, f)
    influence = 0.56 * (1.0 - ease(184, 229, z)) * (1.0 - ease(-241, -286, z))
    for _ in range(3):
        w += (g @ w - w) * influence[:, None]
    return strongest(w)


def strongest(w):
    order = np.argpartition(w, -4, axis=1)[:, -4:]
    values = np.take_along_axis(w, order, axis=1)
    values[values < 0.003] = 0
    assert np.all(values.sum(axis=1) > 0.75)
    values /= values.sum(axis=1, keepdims=True)
    return order, values
