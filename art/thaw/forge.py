"""Derive two linear maps from CC0 Poly Haven scans and a small reflection
panorama from six 90 degree Godot cameras. See docs/FORGE.md.
"""

import argparse
import tempfile
from pathlib import Path

import assemble as a
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

a.MAPS.update(
    {
        ("cast_iron_sheet", "Diffuse"): (
            "cast_iron_sheet_diff_2k.jpg",
            "0a43362e923c20de601814a8e057bbb4322646d10c83e0ef9c458ddb0ed14174",
        ),
        ("cast_iron_sheet", "Rough"): (
            "cast_iron_sheet_rough_2k.jpg",
            "78fb5a40fd57e37c334e57697f093834eab25665ac44ac40a1393572865627bd",
        ),
        ("cast_iron_sheet", "nor_gl"): (
            "cast_iron_sheet_nor_gl_2k.jpg",
            "4507dd9a58fc84c4b3ab2b4aad655767a1c66a923eabb34c8dd282f35308756a",
        ),
        ("rusty_iron", "Diffuse"): (
            "rusty_iron_diff_2k.jpg",
            "ca3ae445dadfbc7b010d8923fc71c447722f85d2b06e48d0d575b588ce923657",
        ),
        ("rusty_iron", "Rough"): (
            "rusty_iron_rough_2k.jpg",
            "bd437f897fee1319a5750f3ee99d74d1f927b58c0b6d13167e3170d1b8fdfef0",
        ),
        ("rusty_iron", "nor_gl"): (
            "rusty_iron_nor_gl_2k.jpg",
            "1d64a5507303e39a878e6cf4a8188dea9b8caf871427cbf106385d75309a3bf1",
        ),
    }
)


def coating():
    # Keep an iron base under the cold black coating. Only where pitting is
    # significant does the warmer oxide carry through to the top layer.
    mill = "cast_iron_sheet"
    wear = "rusty_iron"
    sheet = a.read(mill, "Diffuse")
    oxide = a.read(wear, "Diffuse", "RGB")
    luma = oxide @ np.array([0.299, 0.587, 0.114], np.float32)
    pits = oxide[:, :, 0] - oxide[:, :, 2]
    tarnish = a.soft(pits + 0.65 * (luma - 0.17), 0.081, 0.235)
    # R represents relative reflectance, G roughness, B exposed oxide.
    surface = 0.47 + (sheet - 0.137) * 5.5 + (luma - 0.17) * 1.95
    matte = a.read(mill, "Rough")
    rust = a.read(wear, "Rough")
    rough = matte + (rust - matte) * (0.24 + 0.5 * tarnish)
    a.write("mottling", [surface, rough, tarnish], (1024, 1024), 96)
    # +Y points up the photograph. Boost the relief before BC5 storage.
    slope = np.zeros((2048, 2048, 2), np.float32)
    for scan, gain in ((mill, 5.25), (wear, 2.1)):
        n = a.read(scan, "nor_gl", "RGB")[:, :, :2]
        slope += gain * (n - np.mean(n, axis=(0, 1), dtype=np.float64))
    normal = np.dstack((slope * 2.0, np.ones_like(surface)))
    normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
    a.write("struck_n", normal * 0.5 + 0.5, (1024, 1024), 97)


def panorama(directory, prefix="", name="winter_sky"):
    # Corresponds to Godot Camera3D looking from the centre of the alley.
    # Bilinear sampling on the camera tangent planes, then supersample 2x.
    out = np.zeros((1024, 2048, 3), np.float32)
    v, u = np.mgrid[:1024, :2048].astype(np.float32)
    u = ((u + 0.5) / 2048 - 0.5) * 2 * np.pi
    v = (0.5 - (v + 0.5) / 1024) * np.pi
    ray = np.dstack((np.sin(u) * np.cos(v), np.sin(v), np.cos(u) * np.cos(v)))
    key = np.argmax(abs(ray), axis=-1)
    for i, forward in enumerate(np.repeat(np.eye(3), 2, axis=0)):
        if i % 2:
            forward = -forward
        up = np.array([0, 0, 1] if forward[1] else [0, 1, 0])
        right = np.cross(forward, up)
        allowed = (key == i // 2) & ((ray[:, :, i // 2] > 0) == (i % 2 == 0))
        points = ray[allowed]
        z = points @ forward
        x, y = points @ right / z, -(points @ up) / z
        img = (
            np.asarray(Image.open(directory / f"{prefix}{i}.png").convert("RGB"), np.float32)
            / 255
        )
        coords = np.array([y + 1, x + 1]) * img.shape[0] * 0.5 - 0.5
        out[allowed] = np.stack(
            [
                ndi.map_coordinates(c, coords, order=1, mode="nearest")
                for c in img.transpose(2, 0, 1)
            ],
            axis=-1,
        )
    a.write(name, out, (1024, 512), 96)


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--out", type=Path, default=a.ROOT / "memory/winter/forge")
    p.add_argument(
        "--cache", type=Path, default=Path(tempfile.gettempdir()) / "murshrut-iron"
    )
    p.add_argument("--faces", type=Path, default=a.ROOT / "build/park-pano")
    args = p.parse_args()
    a.CACHE, a.OUT = args.cache, args.out
    a.CACHE.mkdir(parents=True, exist_ok=True)
    a.OUT.mkdir(parents=True, exist_ok=True)
    coating()
    panorama(args.faces)
    panorama(args.faces, "gold-", "sunrise")
