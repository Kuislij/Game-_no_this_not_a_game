"""Blender 4.5 in background, --python inspection.py -- front.blend label.
The workbench uses the export poses with one neutral studio clay colour.
"""

import math
from pathlib import Path
import sys
import bpy
from mathutils import Vector

dest = Path(__file__).resolve().parents[2] / "build/wardrobe"
dest.mkdir(exist_ok=True, parents=True)
src, label, *options = sys.argv[sys.argv.index("--") + 1 :]
bpy.ops.wm.read_factory_settings(use_empty=True)
if src.endswith(".blend"):
    bpy.ops.wm.open_mainfile(filepath=str(Path(src).resolve()))
else:
    bpy.ops.import_scene.gltf(filepath=str(Path(src).resolve()))
scene = bpy.context.scene
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.render_aa = "8"
s = scene.display.shading
s.light = "STUDIO"
s.studio_light = "paint.sl"
s.show_cavity = True
s.cavity_type = "WORLD"
s.cavity_ridge_factor = 0.37
s.cavity_valley_factor = 0.61
scene.display.matcap_ssao_distance = 0.065
scene.display.matcap_ssao_samples = 12
s.show_specular_highlight = False
s.color_type = "SINGLE" if "color" not in options else "VERTEX"
s.single_color = (0.54, 0.54, 0.54)
scene.view_settings.view_transform = "Standard"
bpy.ops.object.camera_add(location=(0, 4, 0.78))
cam = bpy.context.object
cam.data.type = "ORTHO"
scene.camera = cam


def lineup(name, angle, ids, width, height, z, scale, dx):
    for obj in bpy.data.objects:
        if obj.name.startswith(("Person", "Distant")) and obj.type == "MESH":
            distant = obj.name.startswith("Distant")
            i = int(obj.name[7:] if distant else obj.name[6:])
            obj.hide_render = i not in ids or distant != ("reduced" in options)
            if obj.hide_render:
                continue
            rig = obj.parent
            rig.location.x = (0.5 * (len(ids) - 1) - ids.index(i)) * dx
            rig.rotation_mode = "XYZ"
            rig.rotation_euler.z = math.radians(angle[ids.index(i)])
            rig.scale = Vector((1.0, 1.0, 1.0))
    cam.location.z = z if "boots" not in name else z + 0.63
    cam.rotation_euler = (
        (Vector((0, 0, z)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    )
    cam.data.ortho_scale = scale
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.filepath = str(dest / f"{label}-{name}.png")
    bpy.ops.render.render(write_still=True)


if "Person0" in bpy.data.objects:
    lineup(
        "crowd",
        [-25, 12, 16, 146, 12, -16],
        [0, 1, 2, 3, 4, 5],
        1800,
        856,
        0.9,
        4.24,
        0.7,
    )
    lineup("boots", [-40, 142, 36], [0, 3, 2], 1560, 940, 0.344, 1.30, 0.42)
else:
    lineup("wool", [-18, 23, -12, -30], [42, 47, 37, 39], 1584, 1080, 0.9, 2.85, 0.704)
    lineup("down", [26, 152, 15, -32], [44, 48, 54, 69], 1584, 1080, 0.9, 2.85, 0.704)
    lineup("boots", [-46, 154, 20], [42, 48, 47], 1560, 940, 0.344, 1.30, 0.42)
    lineup("boots2", [40, 26, -26], [44, 54, 69], 1560, 940, 0.344, 1.30, 0.42)
    lineup("heads", [22, -30, 10], [37, 47, 54], 1540, 784, 1.48, 1.61, 0.53)
    lineup("hems", [20, -41], [42, 47], 1310, 806, 0.86, 1.48, 0.71)
    lineup(
        "reverse", [159, -125, 167, 134], [42, 47, 69, 44], 1584, 1080, 0.9, 2.85, 0.704
    )
