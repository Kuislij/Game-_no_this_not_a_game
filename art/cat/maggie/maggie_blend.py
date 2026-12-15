"""blender --background --factory-startup --python maggie_blend.py -- Maggie.glb Maggie.blend
Optional editable inspection scene for the reduced CC BY 4.0 rig. The game uses
the deterministic GLB from maggie.py. Blender can rename bones on re-export.
"""
from pathlib import Path
import bpy,sys,math
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
folder=Path(__file__).parent
glb=Path(args[0]).resolve() if args else folder/'Maggie.glb'
out=Path(args[1]).resolve() if len(args)>1 else folder/'Maggie.blend'
out.parent.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.name='Maggie • Murshrut'
sc.render.fps=60
sc.frame_start=0
sc.frame_end=60
sc.unit_settings.system='METRIC'
sc.unit_settings.scale_length=1.0
bpy.ops.import_scene.gltf(filepath=str(glb),bone_heuristic='TEMPERANCE',import_pack_images=True)
arm=next(o for o in sc.objects if o.type=='ARMATURE')
assert len(arm.data.bones)==57
arm.data.display_type='STICK'
arm.show_in_front=False
arm.data.axes_position=.01
arm.name='Maggie'
arm.data.name='Maggie'
for bone in arm.data.bones:
    if 'lid.' in bone.name or 'eye.' in bone.name or 'ear.' in bone.name:
        group='Expression';color='THEME04'
    elif '.L' in bone.name:
        group='Legs • L';color='THEME03'
    elif '.R' in bone.name:
        group='Legs • R';color='THEME01'
    elif 'tail' in bone.name:
        group='Tail';color='THEME05'
    else: group='Spine and head';color='THEME02'
    (arm.data.collections.get(group) or arm.data.collections.new(group)).assign(bone)
    bone.color.palette=color
for p in arm.pose.bones:p.custom_shape=None
for ob in list(sc.objects):
    if ob.type=='MESH' and not ob.vertex_groups and ob.name.startswith('Icosphere'):
        bpy.data.objects.remove(ob,do_unlink=True)
for act in bpy.data.actions:
    act.use_fake_user=True
    assert abs(act.frame_range[1]-60)<.1
sc.frame_set(0)
sc.timeline_markers.new('Walk',frame=0)
sc.timeline_markers.new('Half',frame=30)
sc.timeline_markers.new('Loop',frame=60)
sc.world=bpy.data.worlds.new('Studio')
sc.world.color=(.17,.21,.27)
sc.render.engine='CYCLES'
sc.cycles.samples=16
sc.render.resolution_x=1440
sc.render.resolution_y=900
sc.render.resolution_percentage=100
studio=bpy.data.collections.new('Studio')
sc.collection.children.link(studio)
def add(kind,data,eye,aim):
    obj=bpy.data.objects.new(kind,data)
    studio.objects.link(obj)
    obj.location=eye
    obj.rotation_euler=(Vector(aim)-obj.location).to_track_quat('-Z','Y').to_euler()
    return obj
for key,at,power,size,rgb in [
        ('Window',(-1.,1.,1.),28,.87,(1.,.90,.75)),
        ('Rim',(.5,-1.,1.),22,.65,(.62,.76,1.)),
        ('Bounce',(1.2,.3,.2),11,.75,(.72,.83,1.))]:
    lamp=bpy.data.lights.new(key,'AREA')
    lamp.energy=power
    lamp.shape='DISK'
    lamp.size=size
    lamp.color=rgb
    add(key,lamp,at,(0.,0.,.20))
cam=bpy.data.cameras.new('Portrait');cam.lens=64.
sc.camera=add('Portrait',cam,(-1.32,1.32,.57),(0.,.065,.205))
studio.hide_viewport=True
arm['author']='ChamberSu1996'
arm['original']='https://sketchfab.com/3d-models/cat-named-maggie-7a078f6d97c748e3b19a042d71e2f012'
arm['license']='https://creativecommons.org/licenses/by/4.0/'
arm['changes']='Reduced 57-joint animation skeleton, eyes, whiskers, guard hairs and grounded in-place gait. One second, 60 fps.'
bpy.ops.object.select_all(action='DESELECT')
arm.select_set(True)
bpy.context.view_layer.objects.active=arm
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type!='VIEW_3D':continue
        view=area.spaces.active
        view.clip_start=.001
        view.clip_end=30.
        view.region_3d.view_distance=1.12
        view.region_3d.view_location=(0.,-.046,.16)
        view.region_3d.view_rotation=Vector((1.32,-1.32,-.35)).to_track_quat('-Z','Y')
        view.shading.color_type='TEXTURE'
        view.shading.show_specular_highlight=False
        view.overlay.show_extras=False
        view.overlay.show_relationship_lines=False
        view.overlay.show_bones=False
        view.overlay.show_floor=False
        view.overlay.show_axis_x=False
        view.overlay.show_axis_y=False
bpy.ops.file.pack_all()
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out),compress=True)
print('Saved',out,len(arm.data.bones),'bones')
