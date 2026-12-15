"""Second and third tiers only. Render the existing winter wardrobe once in Cycles.
Run: blender -b --factory-startup --threads 4 --python-exit-code 1 --python art/stands/fan_bake.py
The 8x8 cells correspond to stands.gdshader. No match or club image inputs.
"""
from pathlib import Path
import math
from math import sin, cos, pi
from random import Random
import bpy
import numpy as np
from mathutils import Vector, Quaternion, Euler, Matrix

ROOT = Path(__file__).resolve().parents[2]
ARENA = ROOT/'memory'/'arena'
OUT = ARENA/'bleachers'/'terraces.png'
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
objects = sc.collection.objects
for path in ('gallery.glb','bleachers/tailor.glb'):
    bpy.ops.import_scene.gltf(filepath=str(ARENA/path))
models = {o.name:o.data for o in sc.objects if o.type=='MESH'}
for obj in list(sc.objects): bpy.data.objects.remove(obj,do_unlink=True)

def mat(name, rgb=None):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    nodes=m.node_tree.nodes
    bs=nodes['Principled BSDF']
    bs.inputs['Roughness'].default_value=.83
    bs.inputs['Specular IOR Level'].default_value=.15
    if rgb is None:
        attr=nodes.new('ShaderNodeVertexColor')
        m.node_tree.links.new(attr.outputs['Color'],bs.inputs['Base Color'])
    else:
        bs.inputs['Base Color'].default_value=(*rgb,1.)
    return m

pigment=mat('Pigment')
threads=[mat('Coal',(.018,.021,.028)), mat('Flame',(.97,.157,.01)), mat('Cream',(.79,.705,.57))]
for mesh in set(models.values()):
    mesh.materials.clear()
    mesh.materials.append(pigment)

def rgba(s):
    return np.array(list(bytes.fromhex(s)))/255.
PALETTES=['1c2535','36404c','7e301c','353747','f45f1e','ff741d','e6480d','e0d4c3']
PARKAS=['1d2534','6e4936','343f4c','303647','615d53','bd471a']
cache={}
def coat(part, style, column):
    key=(part,style,column)
    if key in cache: return cache[key]
    mesh=models[part+str(style)].copy()
    pigment=mesh.color_attributes.active_color
    c=np.empty((len(pigment.data),4),dtype=np.float32)
    pigment.data.foreach_get('color_srgb',c.ravel())
    source=rgba(PARKAS[style])
    scale=(c[:,:3]@source)/(source@source)
    mask=np.linalg.norm(c[:,:3]-scale[:,None]*source,axis=1)<.038
    mask &= (scale > .5)&(scale<1.46)
    c[mask,:3]=np.clip(rgba(PALETTES[column])*scale[mask,None],0.,1.)
    pigment.data.foreach_set('color_srgb',c.ravel())
    cache[key]=mesh
    return mesh

def piece(mesh, pose, loc=(0,0,0), rot=Quaternion(), scale=(1,1,1)):
    if isinstance(mesh,str): mesh=models[mesh]
    o=bpy.data.objects.new(mesh.name,mesh)
    objects.link(o)
    o.matrix_world=pose@Matrix.LocRotScale(Vector(loc),rot,Vector(scale))
    return o

def segment(mesh, pose, a,b):
    d=b-a
    piece(mesh,pose,a,Vector((0,0,1)).rotation_difference(d),(1,1,d.length))

def banner(pose, height, tilt, direction):
    v=[]; f=[]; dyes=[]
    for i in range(81):
        x=(i/80.-.5)*.838
        distance=abs(x)
        grip=math.exp(-((distance-.291)/.045)**2)
        for t in range(7):
            y=(t/6.-.5)*.146*(1.-.53*grip)
            v.append((x,.173+.023*cos(x*27)+.007*sin(t*3+x*11),
                      height+y+tilt*x-.041*cos(x*5.)-.64*max(0.,distance-.31)))
            if t==6 or i==80: continue
            b=i*7+t
            f.append((b,b+1,b+8,b+7))
            c=(i//4+direction)%2 if distance>.21 else (1 if t in (0,5) else 0)
            if distance<=.21 and i%3!=0 and 1<t<4: c=2
            dyes.append(c)
    mesh=bpy.data.meshes.new('Ribbed scarf')
    mesh.from_pydata(v,[],f)
    for m in threads: mesh.materials.append(m)
    for face,mid in zip(mesh.polygons,dyes): face.material_index=mid
    piece(mesh,pose)

rng=Random(209)
rand=rng.uniform
for row in range(8):
    for col in range(8):
        style=(col+3*row+rng.randint(-1,1))%6
        head=(style+rng.randrange(6))%6
        origin=Vector(((3.5-col)*1.12,0,(3-row)*2.24+.076))
        roll=rand(-.021,.021)
        turn=rand(-.36,.36)
        if row in (2,3,4,6,7): turn*=.33
        pose=Matrix.LocRotScale(origin,Euler((0.,roll,turn)),Vector((1.,1.,1.)))
        piece('Legs'+str(style),pose)
        piece(coat('Coat',style,col),pose)
        piece('Face'+str(head),pose,(0,0,1.455),Euler((rand(-.09,.204),rand(-.135,.135),rand(-.38,.38))))
        tilt=rand(-.127,.127)
        lift=rand(1.86,1.977)
        side=1 if col%2 else -1
        if row in (3,7):
            if row==7: lift-=.651
            banner(pose,lift,tilt,col)
        for s in (-1,1):
            shoulder=Vector((s*.19,0.,1.391))
            # Pose at the wrist. The coat is draped from the shoulder to that target.
            a=rand(.0,.032)
            if row in (3,7):
                hand='Grasp'
                wrist=Vector((s*.291,.176,lift+s*.291*tilt-.067))
            elif row==0 or (row==2 and side!=s):
                hand='Fist'
                wrist=Vector((s*(.074+a),.211,1.069+a*3))
            elif row in (1,5):
                hand='Applause'
                wrist=Vector((s*(.053+a),.412,(1.365 if row==1 else 1.611)+a))
            else:
                hand='Fist' if row==2 or row==4 else 'Salute'
                wrist=Vector((s*(.207+a*2.35),.134+a,1.76+rand(-.035,.166)))
            d=wrist-shoulder
            e=d.normalized()
            pole=Vector((.327*s,-.352,-.932))
            elbow=shoulder+d*.516+(pole-e*pole.dot(e)).normalized()*math.sqrt(max(.003,.302**2-.25*d.length_squared))
            segment(coat('Arm',style,col),pose,shoulder,elbow)
            segment(coat('Cuff',style,col),pose,elbow,wrist)
            rot=Vector((0,0,1)).rotation_difference((wrist-elbow).normalized())
            if hand=='Grasp': rot=Euler((0.,-.13*s,0.))
            elif hand=='Applause': rot=Euler((-.54,-.27*s,1.58*s))
            piece(hand,pose,wrist,rot,(s,1.,1.))

cam=bpy.data.cameras.new('Orthographic')
cam.type='ORTHO'
cam.ortho_scale=2.24*8.
sc.camera=bpy.data.objects.new('Camera',cam)
objects.link(sc.camera)
sc.camera.location=(0,23,0)
sc.camera.rotation_euler=(pi*.5,0,pi)
def sun(vector, energy, color):
    data=bpy.data.lights.new('Bowl',type='SUN')
    data.energy=energy
    data.angle=.38
    data.color=color
    obj=bpy.data.objects.new('Lamp',data)
    objects.link(obj)
    obj.rotation_euler=Vector(vector).to_track_quat('Z','Y').to_euler()
sun((.58,1.,.774),2.02,(1.,.86,.728))
sun((-.96,-.41,.63),2.74,(.53,.73,1.))
sc.world=bpy.data.worlds.new('Night sky')
sc.world.color=(.329,.38,.54)
sc.render.engine='CYCLES'
sc.cycles.samples=12
sc.cycles.max_bounces=1
sc.cycles.use_denoising=False
sc.render.film_transparent=True
sc.render.resolution_x=1024
sc.render.resolution_y=2048
sc.render.resolution_percentage=100
sc.view_settings.view_transform='Standard'
sc.render.image_settings.file_format='PNG'
sc.render.image_settings.color_mode='RGBA'
sc.render.filepath=str(OUT)
bpy.ops.render.render(write_still=True)
