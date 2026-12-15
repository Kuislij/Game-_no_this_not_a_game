"""Sample the posed surface at UV texel centres. Used to direct the grain
of the light coat across UV seams. This table is never shipped."""

import numpy as np
from scipy import ndimage as ndi
from source import WORK


def surface(size=2048):
    data = np.load(WORK / "skin.npz")
    uv = data["uv"].astype("f") * size - 0.5
    p = data["p"][data["f"]].astype("f")
    dst = np.full((size, size, 3), np.nan, dtype="f")
    start = np.floor(uv.min(1)).astype(int)
    extent = np.maximum(1, np.ceil(uv.max(1)).astype(int) - start + 1)
    pixels = np.prod(extent, axis=1)
    order = np.argsort(pixels)
    for indices in np.array_split(order, 64):
        counts = pixels[indices]
        for sub in np.array_split(indices, 1 + sum(counts) // 540000):
            amount = pixels[sub]
            if not len(amount):
                continue
            i = np.repeat(sub, amount)
            k = np.arange(len(i)) - np.repeat(np.cumsum(amount) - amount, amount)
            x = start[i, 0] + k % extent[i, 0]
            y = start[i, 1] + k // extent[i, 0]
            a, b, c = uv[i].transpose(1, 2, 0)
            dx, dy = b - a
            fx, fy = c - a
            X, Y = x - a[0], y - a[1]
            det = dx * fy - dy * fx
            det[np.abs(det) < 0.00001] = np.nan
            q = (X * fy - Y * fx) / det
            r = (Y * dx - X * dy) / det
            ok = (
                (q >= 0.0)
                & (r >= 0.0)
                & (q + r <= 1.0)
                & (x >= 0)
                & (y >= 0)
                & (x < size)
                & (y < size)
            )
            j = i[ok]
            B = q[ok, None]
            C = r[ok, None]
            A = 1.0 - B - C
            dst[y[ok], x[ok]] = p[j, 0] * A + p[j, 1] * B + p[j, 2] * C
    absent = np.isnan(dst[:, :, 0])
    print("UV Coverage", np.round(100 * (1 - absent.mean()), 1))
    nearest = ndi.distance_transform_edt(absent, return_distances=False, return_indices=True)
    dst = dst[tuple(nearest)]
    np.save(WORK / "world.npy", dst)


if __name__ == "__main__":
    surface()
