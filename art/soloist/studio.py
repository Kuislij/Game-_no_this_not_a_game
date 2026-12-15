"""Parametric stock and sheets in metres, Y-up. Blender 4.5 in background mode."""
from collections import defaultdict
from pathlib import Path
import math
import sys
import bpy
import bmesh
import numpy as np
from math import sin,cos,pi,tau,sqrt
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HOME=Path(__file__).resolve().parents[2]
DEST=HOME/'memory/winter/soloist'
WORK=HOME/'build/soloist'
WORK.mkdir(exist_ok=True,parents=True)
DEST.mkdir(exist_ok=True,parents=True)
A=np.asarray
X,Y,Z=np.eye(3)
O=X*0
def unit(v):
    return A(v)/np.maximum(1.e-11,np.linalg.norm(v,axis=-1,keepdims=True))

def lerp(a,b,t):
    return A(a)+(A(b)-a)*t

def rot(d,a):
    x,y,z=d=unit(d)
    return np.eye(3)*cos(a)+np.outer(d,d)*(1-cos(a))+A([[0,-z,y],[z,0,-x],[-y,x,0]])*sin(a)

def steps(n):
    return np.linspace(0,1,n+1)

def angles(n):
    return np.arange(n)*tau/n

def spline(p,k=3,loop=False):
    p=A(p)
    if k==1:return p
    if loop:p=np.vstack((p[-1:],p,p[:2]))
    else:p=np.vstack((p[:1],p,p[-1:]))
    a,b,c,d=[p[i:len(p)-3+i,None,:] for i in range(4)]
    t=np.arange(k)[None,:,None]/k
    v=b+.5*t*((c-a)+t*((2*a-5*b+4*c-d)+t*(3*(b-c)+d-a)))
    v=v.reshape(-1,p.shape[-1])
    return v if loop else np.vstack((v,p[-1:]))

def rim(a):
    return X*sin(a)+Z*cos(a)

def ortho(d):
    return unit(np.cross(d,np.eye(3)[np.argmin(abs(d))]))

def xyz(p):
    x,y,z=p
    return (x,-z,y)

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bank.clear()

bank=defaultdict(lambda:[[],[],[]])

def add(m,p,faces,smooth=True):
    v,f,s=bank[m]
    start=len(v)
    v.extend(p)
    if isinstance(faces,np.ndarray):
        f.extend((faces+start).tolist())
    else:
        f.extend([[j+start for j in row] for row in faces])
    s.extend([smooth]*len(faces))

def surface(m,p,closed=True,cap=False,loop=False,reverse=False,smooth=True):
    p=A(p)
    h,w=p.shape[:2]
    base=np.arange(h*w).reshape(h,w)
    r=np.roll(base,-1,axis=1)
    f=np.stack([base,r,np.roll(r,-1,axis=0),np.roll(base,-1,axis=0)],axis=-1)
    if not closed:f=f[:,:-1]
    if not loop:f=f[:-1]
    f=f.reshape((-1,4))
    if reverse:f=f[:,::-1]
    if cap:
        f=f.tolist()
        f.extend([q.tolist() for q in (base[0,::-1],base[-1])])
    add(m,p.reshape((-1,3)),f,smooth)

def rail(m,path,r,n=8,k=1,axis=None,depth=None,twist=0,loop=False,square=False):
    p=A(path)
    d=np.broadcast_to(r,(len(p),))
    h=d if depth is None else np.broadcast_to(depth,d.shape)
    pts=spline(np.column_stack((p,d,h)),k,loop)
    path=pts[:,:3]
    if loop:direction=unit(np.roll(path,-1,axis=0)-np.roll(path,1,axis=0))
    else:direction=unit(np.gradient(path,axis=0))
    if axis is None:axis=ortho(direction[0])
    if A(axis).ndim==2:
        seed=axis
    else:
        seed=[]
        for a in direction:
            axis=unit(axis-a*(axis@a))
            seed.append(axis)
    v=unit(np.cross(direction,seed))
    u=np.cross(v,direction)
    if square:
        edge=A([[.84,1],[-.84,1],[-1,.70],[-1,-.70],[-.84,-1],[.84,-1],[1,-.70],[1,.70]])
        C,S=edge.T
    else:C,S=np.cos(angles(n)),np.sin(angles(n))
    if np.any(twist):
        angle=A(twist)
        if angle.ndim==0:angle=steps(len(path)-1)*angle
        c,s=np.cos(angle)[:,None],np.sin(angle)[:,None]
        u,v=u*c+v*s,v*c-u*s
    rows=path[:,None,:]+(u*pts[:,3,None])[:,None,:]*C[None,:,None]+(v*pts[:,4,None])[:,None,:]*S[None,:,None]
    surface(m,rows,cap=not loop,loop=loop)
    return rows

def ring(m,at,a,b,r,n=32,sec=6):
    rail(m,[at+a*cos(g)+b*sin(g) for g in angles(n)],r,n=sec,loop=True,axis=unit(np.cross(a,b)))

def jewel(m,p,u,v,w,n=12,h=7):
    section=A([u*cos(a)+v*sin(a) for a in angles(n)])
    surface(m,[p+w*sin(t)+section*cos(t) for t in np.linspace(-1.51,1.51,h)],cap=True)

def lathe(m,rows,n=48,at=O,d=Y,loop=False,smooth=True):
    u=ortho(d)
    v=np.cross(d,u)
    yz=A([u*cos(a)+v*sin(a) for a in angles(n)])
    surface(m,[at+h*d+r*yz for h,r in rows],cap=not loop,loop=loop,smooth=smooth)

def stud(m,p,r,d=Y):
    lathe(m,[(-.33*r,r*.83),(0,r),(r*.34,r*.96),(r*.72,.57*r),(r*.84,.20*r)],10,A(p),unit(d))

def flush():
    result=[]
    for name,(vertices,faces,sm) in bank.items():
        data=bpy.data.meshes.new(name)
        data.from_pydata([xyz(v) for v in vertices],[],faces)
        data.polygons.foreach_set('use_smooth',sm)
        data.validate(verbose=False)
        data.update()
        bm=bmesh.new()
        bm.from_mesh(data)
        bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
        bm.to_mesh(data)
        bm.free()
        obj=bpy.data.objects.new(name,data)
        bpy.context.collection.objects.link(obj)
        result.append(obj)
    bank.clear()
    return result

def simplify(obj,budget):
    bpy.context.view_layer.objects.active=obj
    mod=obj.modifiers.new("Retain silhouette","DECIMATE")
    mod.ratio=min(1.,budget/sum(len(p.vertices)-2 for p in obj.data.polygons))
    mod.use_collapse_triangulate=True
    bpy.ops.object.modifier_apply(modifier=mod.name)

def export(name):
    bpy.ops.object.select_all(action='DESELECT')
    total=0
    for ob in bpy.context.scene.objects:
        if ob.type=='MESH':
            ob.select_set(True)
            count=sum(len(p.vertices)-2 for p in ob.data.polygons)
            print(ob.name, count,'triangles',flush=True)
            total+=count
    print(name, total,'triangles',flush=True)
    bpy.ops.export_scene.gltf(filepath=str(DEST/(name+'.glb')),export_format='GLB',use_selection=True,
        export_animations=False,export_texcoords=False,export_normals=True,export_yup=True,export_materials='NONE')

def grey():
    scene=bpy.context.scene
    bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.004))
    scene.render.engine='CYCLES'
    scene.cycles.device='CPU'
    scene.cycles.samples=6
    scene.cycles.max_bounces=2
    scene.cycles.use_denoising=True
    scene.view_settings.view_transform="AgX"
    scene.view_settings.look="AgX - Medium High Contrast"
    grey=bpy.data.materials.new('Plaster')
    grey.use_nodes=True
    shader=grey.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value=(.33,.33,.33,1)
    shader.inputs['Roughness'].default_value=.48
    for obj in list(scene.objects):
        if obj.type=='MESH':
            obj.data.materials.clear()
            obj.data.materials.append(grey)
    scene.world=bpy.data.worlds.new("Sky")
    scene.world.color=(.52,.52,.52)
    for position,power,size in [((-3.1,3.8,2.1),410,2.4),((1.8,3.1,-2.),560,1.8),((2.3,1.6,3),120,2)]:
        light=bpy.data.lights.new('Softbox','AREA')
        light.energy=power
        light.size=size
        ob=bpy.data.objects.new("Light",light)
        bpy.context.collection.objects.link(ob)
        ob.location=xyz(position)
        ob.rotation_euler=(Vector((0,0,.9))-ob.location).to_track_quat('-Z','Y').to_euler()
    data=bpy.data.cameras.new("Study")
    scene.camera=bpy.data.objects.new("Camera",data)
    bpy.context.collection.objects.link(scene.camera)

def shot(name,from_,to,width,pixels=(790,940),samples=6):
    scene=bpy.context.scene
    scene.render.resolution_x,scene.render.resolution_y=pixels
    scene.render.resolution_percentage=100
    scene.cycles.samples=samples
    cam=scene.camera
    cam.data.lens=36*np.linalg.norm(A(from_)-to)/width
    cam.location=xyz(from_)
    cam.rotation_euler=(Vector(xyz(to))-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath=str(WORK/(name+".png"))
    bpy.ops.render.render(write_still=True)
