"""Derive a red mackerel tabby, preserving the original direction of the coat.
The nose, inner pinna, limbal ring, and light bib have separate transfer curves.
No screen-space noise or synthetic grain.
"""

import sys

import numpy as np
import strand
from PIL import Image
from scipy import ndimage as ndi
from sculpt import SOURCE_EYES, TORSION, blend, ease
from source import ASSET, RAW, WORK


def masks(raw, side=1024):
    x, y, z = ((raw["A"] - SOURCE_EYES) @ TORSION.T).T
    skin = ease(4.0, 15.0, y) * ease(21.0, 43.0, abs(x)) * ease(69.0, 39.0, z) * ease(7.0, 24.0, z)
    mask = ease(14.0, 9.0, abs(x)) * ease(12.0, 5.0, abs(y + 28)) * ease(-11.0, -17.0, z)
    lip = ease(22.0, 16.0, abs(x)) * ease(9.0, 3.0, abs(y + 39)) * ease(4.0, -7.0, z)
    eye = ease(21.0, 12.0, np.hypot((abs(x) - 26.0) * 0.86, y + 0.75)) * ease(19.0, 9.0, z)
    face = ease(37.0, 19.0, z) * ease(27.0, 15.0, abs(y + 2)) * ease(44.0, 35.0, abs(x))
    raw["A"]
    # Preserve the darker 'M' over the brows, peach around the lids. White
    # markings remain warm off-white all the way to the pads.
    channels = np.column_stack([mask, np.maximum(eye, lip), skin, face])
    col, row = np.floor(raw["t"].T * side).astype(int).clip(0, side - 1)
    atlas = np.full((side, side, 4), -1, dtype="f")
    atlas[row, col] = channels
    vacant = atlas[:, :, 0] < 0
    nearest = ndi.distance_transform_edt(vacant, return_distances=False, return_indices=True)
    atlas = atlas[nearest[0], nearest[1]]
    atlas = ndi.gaussian_filter(atlas, (0.83, 0.83, 0))
    return np.clip(atlas, 0, 1)


def paint(size):
    raw = np.load(WORK / "input.npz")
    fur = Image.open(RAW / "fur.jpg")
    orm = Image.open(RAW / "pbr.jpg")
    resample = Image.Resampling.LANCZOS
    out = np.empty((4096, 4096, 3), dtype="uint8")
    rough = np.empty_like(out[:, :, 0])
    mask = masks(raw)
    pos = np.load(WORK / "world.npy")
    hair = strand.fields()
    rgb = np.asarray(fur)
    pbr = np.asarray(orm)
    for i in range(0, 4096, 256):
        a = rgb[i : i + 256].astype(np.float32)
        r, g, b = a.transpose(2, 0, 1)
        lum = 0.26 * r + 0.61 * g + 0.13 * b
        # A subdued red undercoat with auburn bands. Preserve local contrast
        # around single hairs even in the violet penumbra of the arcade.
        keys = [0, 24, 54, 94, 125, 155, 183, 212, 237, 255]
        palette = np.array(
            [
                [77, 36, 18],
                [105, 52, 24],
                [134, 69, 32],
                [162, 85, 40],
                [181, 103, 49],
                [198, 126, 69],
                [211, 151, 95],
                [218, 178, 134],
                [223, 201, 163],
                [224, 214, 193],
            ]
        )
        color = np.stack([np.interp(lum, keys, p) for p in palette.T], -1)
        white = ease(146, 235, lum) * ease(58.0, 12.0, r - b)
        pearl = np.stack([lum * 0.826 + 19, lum * 0.843 + 10, lum * 0.861 - 3], -1)
        color = blend(color, pearl, white[:, :, None])
        mask4 = ndi.zoom(
            mask[i // 4 : (i + 256) // 4], (4.0, 4.0, 1.0), order=1, grid_mode=True, mode="nearest"
        )
        nose, eye, ear, face = mask4.transpose(2, 0, 1)
        eye = np.maximum(ease(242, 192, pbr[i : i + 256, :, 1].astype(float)), eye * 0.88)
        color = blend(
            color, a * [0.92, 0.94, 0.935] + [9.0, 5.0, 0.0], (face * 0.22 + eye * 0.78)[:, :, None]
        )
        color = blend(
            color,
            np.stack([lum * 0.97 + 34.0, lum * 0.75 + 21.0, lum * 0.704 + 17.0], -1),
            (ear * ease(20, 66, r - b) * 0.76)[:, :, None],
        )
        pink = np.stack([lum * 1.1 + 25, lum * 0.697 + 7.0, lum * 0.65 + 8.0], -1)
        color = blend(color, pink, nose[:, :, None])
        q = lum - ndi.gaussian_filter(lum, 0.89)
        world = ndi.zoom(
            pos[i // 2 : i // 2 + 128], (2.0, 2.0, 1.0), order=1, grid_mode=True, mode="nearest"
        )
        lustre = blend(
            198.0 + 0.071 * lum - 1.6 * q, pbr[i : i + 256, :, 1].astype(float) * 0.78, eye
        )
        color, lustre = strand.feather(world, hair, color, white, lum, q, lustre)
        rough[i : i + 256] = np.clip(lustre, 28, 241).astype("uint8")
        out[i : i + 256] = np.clip(color, 0, 255).astype("uint8")
    output = WORK / "4K" if "--trial" in sys.argv else ASSET
    output.mkdir(exist_ok=True)
    for name, p in [("Marmalade", out), ("Satin", rough)]:
        tex = Image.fromarray(p)
        if size != 4096:
            tex = tex.resize((size, size), resample)
        if name == "Marmalade":
            tone = tex.convert("L")
        if name == "Satin":
            # Tangent-space grain responds to the actual pale/ginger
            # direction field. GL uses positive texture Y pointing up.
            luminance = np.asarray(tone, dtype="f")
            strand_height = ndi.gaussian_filter(luminance, 0.38) - ndi.gaussian_filter(
                luminance, 1.22
            )
            dy, dx = np.gradient(strand_height)
            strength = 1.16
            n = np.stack(
                [
                    127.5 - np.clip(dx * strength, -54.0, 54.0),
                    127.5 + np.clip(dy * strength, -54.0, 54.0),
                    np.asarray(tex),
                ],
                axis=-1,
            )
            tex = Image.fromarray(np.round(n).astype("uint8"))
        tex.save(output / (name + ".jpg"), quality=96, subsampling=0, optimize=True)
    print(size, "colour and roughness ready")


if __name__ == "__main__":
    paint(int(sys.argv[1]) if len(sys.argv) > 1 else 2048)
