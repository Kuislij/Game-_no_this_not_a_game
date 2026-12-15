"""Adapt the CC0 HM08 rig, sports kit and head assets in Blender 4.5.
Run source.py once first. No dependencies outside Blender and art/stands.
Y points up in all modelling helpers. The player faces forward (+Z here, -Z in Godot).
"""
from pathlib import Path
import math
import json
import re
import sys
import bpy
import bmesh
import numpy as np
from mathutils import Vector
from mathutils.kdtree import KDTree

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'art/stands'))
from mh_mesh import BASE,CACHE,PACK,asset,sculpt

bpy.ops.wm.read_factory_settings(use_empty=True)
WORK=ROOT/'build/football'
WORK.mkdir(exist_ok=True,parents=True)
DEST=ROOT/'memory/arena/first'
DEST.mkdir(exist_ok=True,parents=True)
A=np.asarray
model=sculpt(**{
    'caucasian-male-young':1.,
    'universal-male-young-maxmuscle-averageweight':.776,
    'male-young-maxmuscle-averageweight-idealproportions':.516,
    'mouth-open':.178,
    'mouth-corner-puller':.555,
    'mouth-upward-retraction':.432,
    'eye-left-slit':.151,'eye-right-slit':.151,
    'eyebrows-left-up':.142,'eyebrows-right-up':.181,
})
skin_faces=BASE.f[BASE.groups['body']]
body_index=np.unique(skin_faces)
shoe=asset('clothes/shoes06/shoes06.obj')
raw_shoe=shoe.fit(model)
floor=raw_shoe[:,1].min()
sole_gap=.009
unit=1.778/(model[body_index,1].max()-floor)
def position(v):
    x,y,z=(v*unit).T
    y=y-floor*unit+sole_gap
    return np.c_[x,y,z]
def blender(v):
    return A(v)[...,[0,2,1]]*[1.,-1.,1.]

body=position(model)
raw=json.loads((CACHE/'rig.default.json').read_text())
weight_file=json.loads((CACHE/'weights.default.json').read_text())
assert weight_file['license']=='CC0'
bones=list(raw)
weights=np.zeros((len(body),len(raw)),dtype=np.float32)
for k,name in enumerate(bones):
    for i,w in weight_file['weights'].get(name,[]):weights[i,k]=max(0.,w)

def point(item):
    if item['strategy']=='VERTEX':return body[item['vertex_index']]
    if item['strategy']=='MEAN':return body[item['vertex_indices']].mean(axis=0)
    return body[np.unique(BASE.f[BASE.groups[item['cube_name']]])].mean(axis=0)

joints={k:point(v['head']) for k,v in raw.items()}
tails={k:point(v['tail']) for k,v in raw.items()}
armature=bpy.data.armatures.new('HM08')
rig=bpy.data.objects.new('Athlete',armature)
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig
rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
for k,b in raw.items():
    bone=armature.edit_bones.new(k)
    bone.head=blender(joints[k])
    bone.tail=blender(tails[k])
    bone.roll=b['roll']
    bone.use_deform=True
for k,b in raw.items():
    if b['parent']:
        armature.edit_bones[k].parent=armature.edit_bones[b['parent']]
bpy.ops.object.mode_set(mode='OBJECT')
assert len(armature.bones)==163
armature.display_type='STICK'

def fixed(name,n):
    w=np.zeros((n,len(bones)),np.float32)
    w[:,bones.index(name)]=1.
    return w

# Transfer the original weights for each outfit based on its MakeHuman
# fitting data. Clamp extrapolated weights and retain the strongest four.
def clothing_weights(source):
    text=source.path.with_suffix('.mhclo').read_text(encoding="utf-8").split('verts 0',1)[1]
    a=A([s.split() for s in text.strip().splitlines() if s.strip() and s.strip()[0].isdigit()][:len(source.v)],dtype=float)
    if a.shape[1]==1:return weights[a[:,0].astype(int)]
    return np.maximum(0.,np.sum(weights[a[:,:3].astype(int)]*a[:,3:6,None],axis=1))

tree=KDTree(len(body_index))
for idx in body_index:tree.insert(body[idx],int(idx))
tree.balance()
def nearest(p):
    rows=[]
    for q in p:
        matches=tree.find_n(q,5)
        score=A([1./(.0001+d*d) for co,idx,d in matches])
        rows.append(np.average(weights[[idx for co,idx,d in matches]],axis=0,weights=score))
    return A(rows)

def mat(name,color,path=None,width=512,alpha=False):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    nodes=m.node_tree.nodes
    bs=nodes['Principled BSDF']
    bs.inputs['Base Color'].default_value=(*color,1.)
    bs.inputs['Roughness'].default_value=.711
    if path:
        image=bpy.data.images.load(str(path))
        scale=min(1.,width/image.size[0])
        if scale<1.:image.scale(int(image.size[0]*scale),int(image.size[1]*scale))
        file=WORK/(name+('.png' if alpha else '.jpg'))
        image.filepath_raw=str(file)
        image.file_format='PNG' if alpha else 'JPEG'
        image.save()
        # Load the encoded file again before packing so the blend and GLB
        # use exactly the same texture data.
        bpy.data.images.remove(image)
        image=bpy.data.images.load(str(file))
        image.pack()
        tex=nodes.new('ShaderNodeTexImage')
        tex.image=image
        m.node_tree.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
        if alpha:
            m.node_tree.links.new(tex.outputs['Alpha'],bs.inputs['Alpha'])
            m.surface_render_method='DITHERED'
    return m

warm=mat('AthleteSkin',(1.,1.,1.),PACK/'skins/young_caucasian_male/young_lightskinned_male_diffuse.png',1536)
shirt=mat('HomeShirt',(.802,.135,.015))
shorts=mat('HomeShorts',(.021,.022,.028))
socks=mat('HomeSocks',(.681,.105,.012))
boots=mat('Boots',(.017,.015,.013),PACK/'clothes/shoes06/shoes06_diffuse.png',512)
studs=mat('Sole',(.026,.023,.021))
hair=mat('CroppedHair',(.038,.021,.014),PACK/'hair/short01/short01_diffuse.png',512,True)
brow=mat('Eyebrows',(.08,.063,.045),PACK/'eyebrows/eyebrow001/eyebrow001.png',256,True)
lash=mat('Lashes',(.08,.063,.045),PACK/'eyelashes/eyelashes01/eyelashes01.png',256,True)
eyes=mat('BrownEyes',(.4,.2,.1),PACK/'eyes/materials/brown_eye.png',512)
enamel=mat('Teeth',(.752,.68,.604))
inside=mat('Mouth',(.027,.006,.003))
parts=[]

def mesh(name,points,faces,uvs,weight,material,cut=None,refine=0):
    """Build a weighted Blender surface with original UVs plus meter-space UV2."""
    ids,remap=np.unique(A(faces).ravel(),return_inverse=True)
    faces=remap.reshape(A(faces).shape)
    points=points[ids]
    w=weight[ids].copy()
    empty=w.sum(axis=1)<.00001
    if empty.any():w[empty]=nearest(points[empty])
    w[w<.0002]=0
    top=np.argsort(w,axis=1)[:,-4:]
    w4=np.take_along_axis(w,top,axis=1)
    w4/=np.maximum(.00001,w4.sum(axis=1,keepdims=True))
    data=bpy.data.meshes.new(name)
    data.from_pydata(blender(points).tolist(),[],faces.tolist())
    data.materials.append(material)
    data.update()
    data.polygons.foreach_set('use_smooth',np.ones(len(faces),dtype=bool))
    primary=data.uv_layers.new(name='Base')
    primary.data.foreach_set('uv',np.asarray(uvs,dtype=np.float32).ravel())
    uv2=data.uv_layers.new(name='Tailoring')
    uv2.data.foreach_set('uv',np.asarray(points[faces,:2],dtype=np.float32).ravel())
    colors=data.color_attributes.new(name='Profile',type='FLOAT_COLOR',domain='POINT')
    data.color_attributes.active_color=colors
    shade=np.c_[points[:,2]+.5,points[:,1]*.45,points[:,0]*.5+.5,np.ones(len(ids))]
    colors.data.foreach_set('color',shade.astype(np.float32).ravel())
    obj=bpy.data.objects.new(name,data)
    bpy.context.scene.collection.objects.link(obj)
    for k in np.unique(top[w4>.0]):
        g=obj.vertex_groups.new(name=bones[k])
        rows,cols=np.where((top==k)&(w4>.0))
        for i,j in zip(rows,cols):g.add([int(i)],float(w4[i,j]),'REPLACE')
    if cut:
        bm=bmesh.new()
        bm.from_mesh(data)
        bmesh.ops.bisect_plane(bm,geom=list(bm.verts)+list(bm.edges)+list(bm.faces),
            plane_co=(0.,0.,abs(cut)),plane_no=(0.,0.,1.),clear_inner=cut>0,clear_outer=cut<0)
        bm.to_mesh(data)
        bm.free()
        data.update()
    if refine:
        sub=obj.modifiers.new('Tailored seams','SUBSURF')
        sub.levels=refine
        sub.render_levels=refine
        bpy.context.view_layer.objects.active=obj
        bpy.ops.object.modifier_apply(modifier=sub.name)
    parts.append(obj)
    return obj

def component(source,indices,w,material,q=None,**kwargs):
    if q is None:q=position(source.fit(model))
    if type(w) is str:w=fixed(w,len(q))
    return mesh(material.name,q,source.f[indices],source.uv[source.ft[indices]],w,material,**kwargs)

kit=asset('clothes/male_casualsuit04/male_casualsuit04.obj')
def delete_list(source):
    data=source.path.with_suffix('.mhclo').read_text('utf8').split('delete_verts')[-1]
    keep=np.zeros(len(body),dtype=bool)
    for pair in re.finditer(r'(\d+)(?:\s+-\s+(\d+))?',data):
        a,b=pair.groups()
        keep[int(a):int(b or a)+1]=True
    return keep

# Preserve elbows, knees, neck, hips under the hem, and complete wrists and
# fingers. Only covered deltoids, chest, groin and feet are culled for export.
x,y,z=body.T
hide=(delete_list(kit)&(y>.641)) | (delete_list(shoe)&(y<.113))
hide|=((y>.706)&(y<1.339)&(abs(x)<.20))
hide|=((y<1.418)&(y>1.24)&(abs(x)<.167))
hide|=(y<.078)
visible=~hide[skin_faces].all(axis=1)
skin=body.copy()
for side,suffix in [(1,'.L'),(-1,'.R')]:
    shoulder=joints['upperarm01'+suffix]
    axis=joints['lowerarm01'+suffix]-shoulder
    axis/=np.linalg.norm(axis)
    along=(skin-shoulder)@axis
    nearest_axis=shoulder+along[:,None]*axis
    radial=skin-nearest_axis
    inside=(side*skin[:,0]>.171)&(np.linalg.norm(radial,axis=1)<.152)&(along<.187)
    # The torso under the raised sleeve stays within the woven cuff.
    q=along[inside]
    compression=.31*(1.-np.clip((q-.092)/.086,0.,1.))
    skin[inside]-=radial[inside]*compression[:,None]
component(BASE,BASE.groups['body'][visible],weights,warm,skin)
for key,material in [('eyes/low-poly/low-poly.obj',eyes),('eyebrows/eyebrow001/eyebrow001.obj',brow),
                     ('eyelashes/eyelashes01/eyelashes01.obj',lash),('hair/short01/short01.obj',hair),
                     ('teeth/teeth_base/teeth_base.obj',enamel)]:
    piece=asset(key)
    q=position(piece.fit(model))
    idx=np.ones(len(piece.f),dtype=bool)
    if material==eyes:q[:,2]-=.0011
    if material==brow:q[:,2]+=.0006
    if material==enamel:
        q[:,2]-=.0023
        idx=(q[piece.f,2].min(axis=1)>.067)&(abs(q[piece.f,0]).max(axis=1)<.038)
    component(piece,idx,'head',material,q)

# Recut the A-pose trousers as match shorts and ease the jersey around the
# deltoids. The garment and both sleeves share the stock shoulder skinning.
p=position(kit.fit(model))
x,y,z=p.T
join=kit.f.max(axis=1)<810
chest=np.clip((y-1.)/.27,0.,1.)
shirt_part=y>.966
x[:810]*=1.044
x[:810]*=1.+.069*np.clip((1.143-y[:810])/.122,0,1)
z[:810]=.022+(z[:810]-.022)*(1.087+.162*np.clip((1.143-y[:810])/.122,0,1))
# Bias lower folds towards the waist and the two side seams.
drape=np.clip((1.301-y[:810])/.289,0,1)
z[:810]+=.0064*np.sin(y[:810]*95+x[:810]*7+np.cos(x[:810]*25))*drape
y[:810]-=drape*.021
x[:810]+=.0034*np.cos(y[:810]*61+z[:810]*34)*drape
z[:810]+=.004*np.sin(x[:810]*85.+y[:810]*20.)+.0032*np.sin(71.*y[:810]+20.*x[:810])
# Extend each short sleeve along the shoulder axis without widening the neck.
d=np.clip((abs(x[:810])-.209)/.091,0,1)
x[:810]+=np.sign(x[:810])*d*.023
y[:810]-=.033*d
x[810:]*=1.064
z[810:]=.012+(z[810:]-.012)*1.126
kw=clothing_weights(kit)
kw[:810]=kw[:810]*.57+nearest(p[:810])*.43
tris=kit.f[join]
nbr=np.stack((np.roll(tris,1,axis=1),np.roll(tris,-1,axis=1)),axis=2)
for _ in range(3):
    accum=np.zeros_like(kw)
    count=np.zeros(len(kw))
    np.add.at(accum,tris,kw[nbr].sum(axis=2))
    np.add.at(count,tris,2.)
    strength=np.clip((y[:810]-1.29)*7,0.,.233)[:,None]
    kw[:810]=(1.-strength)*kw[:810]+strength*accum[:810]/np.maximum(1.,count[:810,None])
component(kit,join,kw,shirt,p,refine=1)
component(kit,~join,kw,shorts,p,cut=.616,refine=1)

shoes=position(raw_shoe)
sp=shoes[:,0]>0
shoe_w=fixed('foot.L',len(shoes))
shoe_w[~sp]=fixed('foot.R',int((~sp).sum()))
component(shoe,shoe.f.max(axis=1)<1306,shoe_w,boots,shoes)
# Follow the fitted vamp with actual thread rather than drawing a flat bow.
from mathutils.bvhtree import BVHTree
vamp=BVHTree.FromPolygons(shoes.tolist(),shoe.f[shoe.f.max(axis=1)<1306].tolist(),all_triangles=False)
cord=mat('BootLaces',(.421,.364,.291))
def braid(points,bone,r=.0018):
    points=A(points)
    verts=[];faces=[]
    for i,pt in enumerate(points):
        tangent=Vector(points[min(i+1,len(points)-1)]-points[max(0,i-1)]).normalized()
        across=Vector((0.,1.,0.)).cross(tangent).normalized()
        up=tangent.cross(across)
        for k in range(6):
            a=k*math.pi/3.
            verts.append(pt+r*(math.sin(a)*A(across)+math.cos(a)*A(up)))
            if i:
                v=(i-1)*6+k
                u=(i-1)*6+(k+1)%6
                faces.append([v,u,u+6,v+6])
    mesh('Laces',A(verts),A(faces),np.zeros((len(faces),4,2)),fixed(bone,len(verts)),cord)
for side,suffix in [(1,'.L'),(-1,'.R')]:
    foot=joints['foot'+suffix]
    for i in range(5):
        for d in (-1,1):
            path=[]
            for t in np.linspace(0,1,7):
                x=foot[0]+d*(t-.5)*.043
                z=.130-(i+t)*.0123
                hit=vamp.ray_cast((x,.214,z),(0.,-1.,0.))[0]
                if hit:
                    path.append(A(hit)+[0.,.0009+(.0015+.001*d)*math.sin(t*math.pi),0.])
            if len(path)>2:braid(path,'foot'+suffix)

# Cuffed stockings use the anatomical lower-leg geometry, with extra
# thickness above the shin guards and a folded ribbed band at the knee.
sock=body.copy()
for side,suffix in [(1,'.L'),(-1,'.R')]:
    start=joints['foot'+suffix]
    end=joints['lowerleg01'+suffix]
    q=(body[:,0]*side>.04)&(body[:,1]<.513)
    u=np.clip((body[q,1]-start[1])/(end[1]-start[1]),0.,1.)
    axis=(1.-u[:,None])*start+u[:,None]*end
    sock[q,0]=axis[:,0]+(body[q,0]-axis[:,0])*1.107
    sock[q,2]=axis[:,2]+(body[q,2]-axis[:,2])*1.079+.006*np.sin(u*np.pi)
sock_y=body[skin_faces,1].mean(axis=1)
component(BASE,BASE.groups['body'][(sock_y>.089)&(sock_y<.49)],weights,socks,sock,cut=-.459,refine=1)
for side,suffix in [(1,'.L'),(-1,'.R')]:
    foot=joints['foot'+suffix]
    for x,z in [(-.024,-.034),(.024,-.034),(-.027,.007),(.027,.007),
                (-.034,.112),(.034,.112),(-.034,.146),(.034,.146),(-.023,.18),(.023,.18)]:
        points=[]
        faces=[]
        for j,(radius,h) in enumerate(((.0001,0.),(.0056,.0001),(.008,.015),(.0087,.024))):
            for i in range(8):
                a=i*np.pi/4.
                points.append([foot[0]+x+radius*np.sin(a),h,z+radius*np.cos(a)])
                if j:
                    ix=(j-1)*8+i
                    iy=(j-1)*8+(i+1)%8
                    faces.append([ix,iy,iy+8,ix+8])
        mesh('Stud',A(points),A(faces),np.zeros((len(faces),4,2)),fixed('foot'+suffix,len(points)),studs)
# Bind all surfaces to one armature. glTF exports one primitive per material.
bpy.ops.object.select_all(action='DESELECT')
for part in parts:part.select_set(True)
bpy.context.view_layer.objects.active=parts[0]
bpy.ops.object.join()
player=parts[0]
player.name='Captain'
player.data.name='Stadium kit'
player.parent=rig
mod=player.modifiers.new('HM08','ARMATURE')
mod.object=rig
mod.use_vertex_groups=True
rig.select_set(True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(WORK/'captain.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(DEST/'captain.glb'),export_format='GLB',export_animations=False,
    export_vertex_color='ACTIVE',export_skins=True,export_yup=True,export_all_influences=False,export_texcoords=True,
    export_normals=True,export_materials='EXPORT',export_def_bones=False,export_image_format='AUTO')
print('CAPTAIN',len(player.data.vertices),'vertices',len(armature.bones),'bones')
