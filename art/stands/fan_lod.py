"""Mid-row parts from the in-game gallery, in the same rest frames for IK.
Run: blender -b --factory-startup --threads 4 --python-exit-code 1 --python art/stands/fan_lod.py
"""
from pathlib import Path
import bpy

bpy.ops.wm.read_factory_settings(use_empty=True)
ARENA = Path(__file__).resolve().parents[2]/'memory'/'arena'
bpy.ops.import_scene.gltf(filepath=str(ARENA/'gallery.glb'))
budget = {'Face':1750,'Coat':1060,'Legs':670,'Arm':213,'Cuff':218,'Palm':160,'Grip':160}
for obj in list(bpy.context.scene.objects):
    category=obj.name[:-1]
    if obj.type!='MESH' or category not in budget:
        bpy.data.objects.remove(obj,do_unlink=True)
        continue
    # The upper and lower sleeves are instanced twice. Keep exactly one local copy.
    obj.data=obj.data.copy()
    bpy.context.view_layer.objects.active=obj
    mod=obj.modifiers.new('Terrace silhouette','DECIMATE')
    mod.ratio=budget[category]/len(obj.data.loop_triangles)
    mod.use_collapse_triangulate=True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    print(obj.name,len(obj.data.loop_triangles))
bpy.ops.export_scene.gltf(filepath=str(ARENA/'bleachers'/'second.glb'),
    export_format='GLB',export_animations=False,export_vertex_color='ACTIVE',
    export_skins=False,export_yup=True,export_materials='EXPORT')
