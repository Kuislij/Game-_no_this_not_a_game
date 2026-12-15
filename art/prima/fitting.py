"""Neutral turntable renders of dressed, imported runtime models.
blender -b --factory-startup -noaudio -t 3 -P art/prima/fitting.py -- Aurore front clay profile face back pointe jete
"""
from pathlib import Path
import math
import sys
import bpy
from mathutils import Vector

name, *checks = sys.argv[sys.argv.index('--')+1:]
ensemble=name=='Corps'
root=Path(__file__).resolve().parents[2]
work=root/'build/atelier'
work.mkdir(exist_ok=True,parents=True)
source=work/(name+'.glb')
if ensemble:name='Aurore'
if not source.exists():
    source=root/'memory/opera/prima'/(name+'.glb')
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.render.fps=60
bpy.ops.import_scene.gltf(filepath=str(source),import_pack_images=False)
rig=next(o for o in sc.objects if o.type=='ARMATURE')
if ensemble:
    name='Corps'
    for i,offset in enumerate((-1.15,1.15,-2.25,2.25),start=1):
        previous=set(sc.objects)
        bpy.ops.import_scene.gltf(filepath=str(source.with_name('Corps%d.glb'%i)),import_pack_images=False)
        arm=next(o for o in sc.objects if o.type=='ARMATURE' and o not in previous)
        arm.location.x=offset
        arm.data.pose_position='REST'
sc.render.engine='CYCLES'
sc.cycles.samples=4
sc.cycles.max_bounces=2
sc.cycles.use_denoising=True
sc.cycles.use_adaptive_sampling=True
sc.cycles.device='CPU'
sc.view_settings.view_transform='AgX'
sc.view_settings.look='AgX - Medium High Contrast'
sc.world=bpy.data.worlds.new('Studio slate')
sc.world.use_nodes=True
sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.105,.122,.151,1.)
sc.world.node_tree.nodes['Background'].inputs[1].default_value=.65
sc.render.resolution_percentage=100
sc.render.image_settings.file_format='PNG'
cam=bpy.data.cameras.new('Tailor')
sc.camera=bpy.data.objects.new('Tailor',cam)
cam.type='ORTHO'
sc.collection.objects.link(sc.camera)
for i,(p,c,w,size) in enumerate([((-2.5,-3.3,4.),(1.,.92,.88),330,2.1),((2.3,-1.7,1.9),(.8,.89,1.),118,2.9),((1.45,1.85,2.1),(.89,.94,1.),378,1.7)]):
    light=bpy.data.lights.new(str(i),'AREA')
    light.energy=w
    light.size=size
    light.color=c
    obj=bpy.data.objects.new(str(i),light)
    sc.collection.objects.link(obj)
    obj.location=p
    obj.rotation_euler=(-Vector(p)).to_track_quat('-Z','Y').to_euler()
clay=bpy.data.materials.new('matte neutral')
clay.use_nodes=True
clay.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.435,)*3+(1.,)
clay.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.72

# target, angle, elevation, long dimension, width, height, time (-1 for bind)
frames={
    'group':((.0,0.,-.073),0,8,5.83,2050,790,-1),
    'done':((.0,0.,.333),-6,9,2.34,1310,970,3.90),
    'reach':((.0,0.,.31),-5,6,1.94,1250,940,2.56),
    'wrist':((-.696,0.,.585),-8,20,.62,795,810,3.90),
    'front':((.0,0.,-.073),8,3,2.04,900,1170,-1),
    'profile':((.0,0.,-.073),83,0,2.04,760,1170,-1),
    'back':((.0,0.,-.073),163,10,2.04,900,1170,-1),
    'face':((0.,-.018,.718),12,3,.375,760,830,-1),
    'nape':((0.,-.018,.714),101,2,.365,760,830,-1),
    'bust':((0.,-.017,.426),20,4,.9,840,1000,-1),
    'pointe':((-.151,.0,-.87),-22,5,.44,750,920,-1),
    'side':((-.151,.0,-.87),-98,5,.44,750,920,-1),
    'tulle':((.0,0.,.04),36,23,1.23,1200,820,-1),
    'opening':((.0,0.,-.08),-9,8,2.23,1080,1100,.0),
    'plie':((.0,0.,-.08),-9,8,2.23,1080,1100,3.28),
    'jete':((.0,0.,.369),-9,8,2.36,1340,980,3.9),
    'hand':((.585,0.,.04),22,12,.43,780,800,-1),
}
for shot in checks:
    neutral=shot.startswith('clay')
    key=shot.removeprefix('clay') or 'front'
    target,yaw,alt,span,w,h,seconds=frames[key]
    rig.data.pose_position='REST' if seconds<0 else 'POSE'
    sc.frame_set(round(60*max(0,seconds)))
    sc.view_layers[0].material_override=clay if neutral else None
    a,b=math.radians(yaw),math.radians(alt)
    offset=Vector((math.sin(a)*math.cos(b),-math.cos(a)*math.cos(b),math.sin(b)))
    sc.camera.location=Vector(target)+offset*4
    sc.camera.rotation_euler=(-offset).to_track_quat('-Z','Y').to_euler()
    cam.ortho_scale=span
    sc.render.resolution_x=w
    sc.render.resolution_y=h
    sc.render.filepath=str(work/(name+'-'+shot+'.png'))
    bpy.ops.render.render(write_still=True)
