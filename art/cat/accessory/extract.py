"""Extract only the small rangefinder, unrigged, from Ginger v2.

Run with the Blender Python environment from docs/CAT.md.
    python art/cat/accessory/extract.py build/Ginger-v2.blend
If only the original V2 GLB is available, pass its path instead.
"""
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector


ROOT = Path(__file__).resolve().parents[3]
SOURCE = Path(sys.argv[1] if len(sys.argv) > 1 else ROOT / "build/Ginger-v2.blend").resolve()
OUT = ROOT / "memory/cat/accessory/rangefinder.glb"
# In the source the case was scaled .908 around (0, 200, -229) mm.
# Blender +Y corresponds to forward (-Z) in the engine.
CENTER = Vector((0, .229908, .199092))


def isolate(obj):
    # Keep whole connected components. The bottom of each braided cord
    # is also weighted to Bellows, so filtering individual vertices leaves
    # a severed loop of cord behind.
    edit = bmesh.new()
    edit.from_mesh(obj.data)
    weights = edit.verts.layers.deform.active
    bellows = obj.vertex_groups["Bellows"].index
    reject = [v for v in edit.verts if v[weights].get(bellows, 0.) < .999]
    for v in reject:
        v.tag = True
    for v in reject:
        for edge in v.link_edges:
            neighbor = edge.other_vert(v)
            if not neighbor.tag:
                neighbor.tag = True
                reject.append(neighbor)
    bmesh.ops.delete(edit, geom=reject, context="VERTS")
    for vertex in edit.verts:
        vertex.co = obj.matrix_world @ vertex.co - CENTER
    assert len(edit.faces) and max(v.co.length for v in edit.verts) < .045
    edit.to_mesh(obj.data)
    edit.free()
    obj.parent = None
    obj.matrix_world.identity()
    obj.modifiers.clear()
    obj.vertex_groups.clear()
    obj.data.update()
    print(obj.name, len(obj.data.vertices), "vertices")


if __name__ == "__main__":
    if SOURCE.suffix == ".blend":
        bpy.ops.wm.open_mainfile(filepath=str(SOURCE), load_ui=False, use_scripts=False)
    else:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(SOURCE))
    bpy.ops.object.select_all(action="DESELECT")
    for name in ("Leather", "Metal", "Cornea", "Shine"):
        obj = bpy.data.objects[name]
        isolate(obj)
        obj.select_set(True)
    OUT.parent.mkdir(exist_ok=True, parents=True)
    bpy.ops.export_scene.gltf(
        filepath=str(OUT), export_format="GLB", use_selection=True,
        export_animations=False, export_skins=False, export_vertex_color="ACTIVE",
        export_yup=True
    )
