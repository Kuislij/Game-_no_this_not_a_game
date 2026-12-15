"""Build the adult soloist in Blender, from full HM08 topology and the MPFB rig.

Coordinates during construction: metres, Y up, Z forward, hips at the origin.
Run sources.py first. This file creates a dressed rig and a small GLB for Godot.
"""
from pathlib import Path
import math
from math import sin, cos, pi
import sys
import json
import numpy as np
import bpy
from mathutils import Vector
from sources import MORPHS
from mh_mesh import BASE, PACK, ROOT, CACHE, sculpt, asset

OUT = ROOT / 'memory/opera/prima'
WORK = ROOT / 'build/prima'
for folder in (OUT, WORK):
    folder.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
rig = json.loads((CACHE/'rig.default.json').read_bytes())
skin = json.loads((CACHE/'weights.default.json').read_bytes())
if skin['license'] != 'CC0':
    raise ValueError('Unexpected skeleton license')
bones = list(rig)
A = np.asarray
TAU = 2*pi
raw = sculpt(**{key.split('/')[-1]:f for key,f in MORPHS.items()})
body_faces = BASE.f[BASE.groups['body']]
body_ids = np.unique(body_faces)
origin = (BASE.joint(raw,'l-upper-leg')+BASE.joint(raw,'r-upper-leg'))/2
scale = 1.715/np.ptp(raw[body_ids,1])

def smooth(a,b,u):
    x = np.clip((u-a)/(b-a),0.,1.)
    return x*x*(3.-2.*x)

def form(points):
    v = (A(points)-origin)*scale
    x,y,z = v.T
    # Longer line through the legs. Preserve eyelid, knuckle and foot shapes.
    x -= np.sign(x)*.019*smooth(.0,.13,np.abs(x))*(1.-smooth(.07,.485,y))
    y += .046*np.minimum(y,0.)
    return v

base = form(raw)
def marker(info):
    method = info['strategy']
    if method=='MEAN':
        return base[info['vertex_indices']].mean(axis=0)
    if method=='VERTEX':
        return base[info['vertex_index']]
    if method=='CUBE':
        return BASE.joint(base,info['cube_name'].removeprefix('joint-'))
    raise ValueError(method)

J = {k:marker(b['head']) for k,b in rig.items()}
T = {k:marker(b['tail']) for k,b in rig.items()}

def arch(points,ankle,s):
    # Pre-shape the ankle in the en-pointe bind pose. Preserve the actual
    # five toes and their bone chains under the closed toe box. This avoids
    # skin collapse from blending a 75-degree bend in a neutral flat foot.
    points=A(points)
    x,y,z=(points-ankle).T
    mid = smooth(-.021,.069,z)
    u = smooth(.11,.18,z)
    height = np.maximum(-.196,-.016+.574*y-.773*np.maximum(z,0.))
    depth = (.60-.28*u)*(y+.048)+.006+.011*np.sin(np.clip(z*16.,0.,pi))-.041*(1.-mid)
    width = (x-.012*s*(1.-u))*(.924-.298*u)
    v = np.stack((width,height,depth),axis=-1)+ankle
    k = np.maximum(1.-smooth(-.026,.028,y),smooth(.032,.096,z))
    k *= smooth(.045,.127,s*points[...,0])*(1.-smooth(.016,.038,y))
    return points+np.expand_dims(k,-1)*(v-points)

for side,leg in ((1,"L"),(-1,"R")):
    ankle=J["foot."+leg]
    base=arch(base,ankle,side)
    for k in J:
        if k.startswith("toe") and k.endswith("."+leg):
            J[k]=arch(J[k],ankle,side)
            T[k]=arch(T[k],ankle,side)
    T["foot."+leg]=ankle+[0.,-.078,.013]
names = list(rig)
def xyz(v):
    x,y,z=v
    return (x,-z,y)

data=bpy.data.armatures.new("MPFB Standard")
arm=bpy.data.objects.new("Aurore",data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active=arm
bpy.ops.object.mode_set(mode='EDIT')
for name in bones:
    b=data.edit_bones.new(name)
    b.head=xyz(J[name])
    b.tail=xyz(T[name])
    b.roll=rig[name]['roll']
for name in bones:
    parent=rig[name]['parent']
    if parent:
        data.edit_bones[name].parent=data.edit_bones[parent]
bpy.ops.object.mode_set(mode='OBJECT')
assert len(data.bones)==163
arm.data.display_type='STICK'

weights = np.zeros((len(base),len(names)),dtype=np.float32)
for name,rows in skin["weights"].items():
    if rows:
        k,v=A(rows).T
        weights[k.astype(int),names.index(name)]=v
assert weights[body_ids].sum(axis=1).min()>.99

# Darts and the lacing of the basque compress the underlying leotard.
x,y,z=base.T
front = smooth(.08,.14,z)*smooth(.21,.35,y)*(1.-smooth(.395,.475,y))
z -= .023*front*(1.-smooth(.117,.162,np.abs(x)))
SKIN, SATIN, SILK, HAIR, GOLD, EYE, TIGHTS, NET = range(8)
V,F,C,W,U,K=[],[],[],[],[],[]
def col(c):
    return A(list(bytes.fromhex(c)))/255. if isinstance(c,str) else A(c)
def norm(a):
    return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-10)
def rigid(name):
    w=np.zeros(len(names))
    w[names.index(name)]=1.
    return w

def put(v,f,c,w,kind,uv=None):
    v,f=A(v),A(f)
    used,indices=np.unique(f.ravel(),return_inverse=True)
    F.extend((indices.reshape(f.shape)+len(V)).tolist())
    V.extend(v[used])
    C.extend(np.broadcast_to(col(c),v.shape)[used])
    if isinstance(w,str):w=rigid(w)
    W.extend(np.broadcast_to(w,(len(v),len(names)))[used])
    K.extend(np.broadcast_to(kind,(len(v),))[used])
    if uv is None:
        uv=v[:,[0,1]][f]
    U.extend(A(uv).reshape(-1,2))
def surf(rows,c,w,kind):
    rows=A(rows)
    m,n=rows.shape[:2]
    base=np.arange(n*(m-1)).reshape(m-1,n)
    edge=np.roll(base,-1,axis=1)
    f=np.stack([base,edge,edge+n,base+n],axis=-1).reshape(-1,4)
    if isinstance(w,str):w=rigid(w)
    w=np.broadcast_to(w,(m,n,len(names))).reshape(-1,len(names))
    c=np.broadcast_to(col(c),rows.shape).reshape(-1,3)
    v,u=np.meshgrid(np.linspace(0.,1.,m),np.linspace(0.,1.,n+1),indexing='ij')
    uv=np.stack([u,v],axis=2)
    uv=np.stack([uv[:-1,:-1],uv[:-1,1:],uv[1:,1:],uv[1:,:-1]],axis=2)
    put(rows.reshape(-1,3),f,c,w,kind,uv)
def cord(path,r,c,w,kind=GOLD,n=5):
    path=A(path)
    radii=np.broadcast_to(r,(len(path),))
    tangents=norm(np.gradient(path,axis=0))
    extras=[]
    for i,axis in enumerate(tangents):
        if not i:up=np.eye(3)[np.argmin(abs(axis))]
        side=norm(np.cross(axis,up))
        up=norm(np.cross(side,axis))
        extras.append([p for p in (path[i]+radii[i]*(side*sin(t)+up*cos(t)) for t in np.arange(n)*TAU/n)])
    if not isinstance(w,str) and A(w).ndim==2:w=w[:,None,:]
    surf(extras,c,w,kind)
def pearl(center,r,c,w,kind=GOLD,n=8):
    a=np.arange(n)*TAU/n
    rows=[center+A(r)*np.c_[np.sin(a)*cos(t),np.full(n,sin(t)),np.cos(a)*cos(t)]
          for t in np.linspace(-1.54,1.54,6)]
    surf(rows,c,w,kind)
def attach(v,candidates):
    # Stay attached to moving shoulder blades and the curved spine.
    w=[]
    for a in v:
        ds=((base[candidates]-a)**2).sum(axis=1)
        near=np.argpartition(ds,4)[:4]
        w.append(np.average(weights[candidates[near]],axis=0,weights=1./(ds[near]+.000021)))
    return A(w)

def body():
    # The opaque base costume follows the entire continuous body. The separate
    # bodice, piping, tulle and satin shoes never expose the body underneath.
    paint = BASE.dye(PACK/'skins/young_caucasian_female/young_lightskinned_female_diffuse.png')[:,:3]
    x,y,z=base.T
    face = y>.616
    lipstick = np.exp(-((y-.667)/.011)**2-(x/.019)**4)*smooth(.102,.125,z)
    paint = paint*np.array([1.045,.957,.916])
    paint = paint*(1.-.56*lipstick[:,None])+col("9d302e")*.56*lipstick[:,None]
    paint[face]*=.928
    paint[y<.065]=col("e2beaf")
    upper = (y<.381)&(y>=.065)&(np.abs(x)<.156)
    paint[upper]=col("dcb371")
    cloth=np.where(y<.065,TIGHTS,np.where(upper,SATIN,SKIN))
    # Keep one material group per triangle at the edge of the leotard.
    centers=base[body_faces].mean(axis=1)
    for k in (SKIN,SATIN,TIGHTS):
        kinds=cloth[body_faces].max(axis=1)
        take=kinds==k
        c=paint.copy()
        if k==SATIN:c[:]=col("e8c599")
        if k==TIGHTS:c[:]=col("dbb9b1")
        put(base,body_faces[take],c,weights,k,BASE.uv[BASE.ft[BASE.groups['body']][take]])

def face():
    # Fitted MakeHuman eyes with a painted limbal edge and corneal catchlights.
    obj=asset('eyes/low-poly/low-poly.obj')
    eyes=form(obj.fit(raw))
    put(eyes,obj.f,'e3d3cc','head',EYE,obj.uv[obj.ft])
    for s,k in ((1,'L'),(-1,'R')):
        p=J["eye."+k]+[.0009,.0015,.01635]
        pearl(p,[.0060,.0063,.00116],"382926","eye."+k,EYE,14)
        pearl(p+[.0007,.0006,.00114],[.00382,.0042,.00065],"14101a","eye."+k,EYE,12)
        pearl(p+[.0023,.0021,.00166],[.00128,.00119,.00052],"fff6e3","eye."+k,EYE)
        arc = []
        eye = J["eye."+k]
        for j in np.linspace(0,1,16):
            p = eye+[(j-.5)*.032*s,.00035+.00635*sin(pi*j)+j*.00146,.0174-.0163*(j-.426)**2]
            arc.append(p)
        cord(arc,.00098,'38212a','head',HAIR)
    obj=asset('eyebrows/eyebrow001/eyebrow001.obj')
    brow=form(obj.fit(raw))
    brow[:,1]=.742+.61*(brow[:,1]-.742)
    brow[:,2]+=.0009
    put(brow,obj.f,'885c48','head',HAIR,obj.uv[obj.ft])
    for s in (-1,1):
        p=np.array([.078*s,.691,.029])
        pearl(p,[.004,.005,.005],'ffe1ae','head')
        pearl(p+[.001*s,-.011,0],[.0034,.0076,.0034],'f7ede9','head',SATIN)

def hair():
    # The hairline follows the actual cranium and the temples.
    a=np.arange(80)*TAU/80
    rows=[]
    tones=[]
    for t in np.linspace(0.,1.,17):
        angle = .028+.537*np.cos(a)-.096*np.cos(2.*a)
        angle += .056*np.cos(5*a+.07)*np.maximum(0.,np.cos(a))**4
        theta = angle*(1.-t)+1.548*t
        height = np.sin(theta)
        wave = np.sin(33.*a+2.357*t)*.00129
        x=(.092+wave)*np.sin(a)*np.cos(theta)
        z=.0321+(.117+wave)*np.cos(a)*np.cos(theta)
        y=.7227+.1262*height+.5*wave
        rows.append(np.c_[x,y,z])
        tones.append(col("412726")*(.907+.14*np.sin(a*21.+3.28*t)+.12*np.sin(a*34.))[:,None])
    surf(rows,A(tones),'head',HAIR)
    # Fine flyaways swept back from the temples to soften the contour.
    rows=A(rows)
    for j in range(80):
        a=[]
        for i in range(9):
            pt=rows[i,(j+round(i*.5*sin(j*.7)))%80].copy()
            pt+=norm(pt-[0.,.728,.027])*(.00091+.0006*cos(6.*j))
            if i==0:
                pt[1]-=.002+.003*(1.+sin(j*.51))
            a.append(pt)
        cord(a,np.linspace(.00062,.0011,len(a)),col("683727")*(.76+.18*sin(17*j)),'head',HAIR,4)
    # Braided coil fastened at the crown, with a comb of golden leaves.
    for j in range(10):
        strand=[]
        for t in np.linspace(0,TAU,33):
            roll=j*TAU/10.+1.0*t
            radius=.0354+.017*sin(roll)
            strand.append([radius*cos(t),.823+radius*sin(t),-.038-.024*cos(roll)])
        cord(strand,.0098,col("432529")*(.76+.054*j),'head',HAIR,7)
    diadem=[]
    for t in np.linspace(-1.31,1.31,38):
        v=A([.078*sin(t),.781-.015*abs(t),.036+.104*cos(t)])
        diadem.append(v)
    cord(diadem,.0021,"bb8436","head")
    for j in range(1,len(diadem),3):
        v=diadem[j]
        h=.009+.019*(1.-abs(v[0])/.082)
        pearl(v+[.0,h*.48,-.002],[.0044,h*.58,.0048],"ffde99","head")
        pearl(v+[.0,h,-.002],[.0035,.0044,.0032],"fff8e3","head",EYE)

def bodice():
    # Ivory basque, eight princess seams, embroidered neckline and straps.
    a=np.arange(64)*TAU/64
    sx,cz=np.sin(a),np.cos(a)
    ready=np.flatnonzero((base[:,1]>.075)&(base[:,1]<.536)&(abs(base[:,0])<.155))
    profiles=[(.026,.161,.119,.003),(.079,.154,.115,.014),
              (.123,.142,.104,.026),(.168,.129,.094,.035),
              (.207,.118,.089,.043),(.251,.116,.094,.045),
              (.286,.123,.095,.044),(.318,.132,.105,.041),
              (.351,.143,.122,.037),(.373,.148,.125,.034),
              (.398,.148,.122,.032),(.429,.146,.116,.028)]
    panel,colors,groups=[],[],[]
    for y,rx,rz,z in profiles:
        chest=smooth(.283,.383,y)
        crown=chest*(.014*np.cos(5.*a-pi)*np.maximum(0.,cz)**4-.024*(1.-cz))
        hem = (1.-smooth(.03,.143,y))*(-.026*cz**6+.012*sx*sx)
        ripple=.0022*np.sin(a*16.)**2
        x=(rx+ripple)*sx
        v=y+crown+hem
        d=z+rz*cz+ripple*cz+.012*chest*np.maximum(0.,np.cos(a))**3
        row=np.c_[x,v,d]
        panel.append(row)
        colors.append(col("f5debb")*(.91+.056*np.cos(8*a)+.035*np.cos(16*a))[:,None])
        level = smooth(.063,.216,y)
        groups.append(np.tile(rigid('root')*(1.-level)+rigid('spine02')*level,(len(row),1)))
    panel,groups=A(panel),A(groups)
    surf(panel,A(colors),groups,SATIN)
    # Follow the same weighted seams, so trim stays fitted in deep plié.
    outer=panel+np.c_[sx,np.zeros(64),cz][None]*.002
    for i in [3,8,13,19,24,29,35,40,45,51,56,61]:
        cord(outer[:,i],.00151,'c68a41',groups[:,i])
    for j in (0,-1):
        ids=np.arange(65)%64
        cord(outer[j,ids],.00324,'ce9138',groups[j,ids],GOLD,6)
    for i in np.arange(-12,13,2):
        pearl(outer[-1,i]+[0,-.008,.004],[.0036,.0038,.0038],"ffedd4",groups[-1,i])
    for s,k in ((1,'L'),(-1,'R')):
        for i in range(4):
            idx=s*(5+i)
            path=A([outer[-1,idx],[s*(.078+.009*i),.478,.098],
                     [s*(.091+.009*i),.525,.052],[s*(.09+.009*i),.535,.002],
                     [s*(.085+.011*i),.523,-.047],[s*(.079+.012*i),.471,-.084],outer[-1,32-idx]])
            cord(path,.0051,'f5dcad' if i in (1,2) else 'b4762e','spine02',SATIN,6)
        # Pleated cap sleeve, fitted around the rest-pose arm axis.
        shoulder=J['upperarm01.'+k]
        axis=norm(J['lowerarm01.'+k]-shoulder)
        u=norm(np.cross(axis,[.0,.0,1.]))
        h=norm(np.cross(u,axis))
        rings=[]
        for t,r in [(0.,.042),(.009,.057),(.023,.061),(.056,.059),(.07,.053),(.078,.047)]:
            rings.append([shoulder+axis*t+(u*sin(th)+h*cos(th))*(r+.005*cos(12.*th))
                          for th in np.arange(48)*TAU/48])
        surf(rings,"f0d7b8","upperarm01."+k,SILK)
        cord([*rings[-1],rings[-1][0]],.0027,'bc7334',"upperarm01."+k)
    for i in range(4):
        z=outer[-1-i,0]+[0,-.007,.004]
        pearl(z,[.0045,.007,.0045],"b77f36",groups[-1-i,0])

def skirt():
    # Three tiers of knife pleats. Soft scallops, seed pearls, double ribbon edging.
    # Layer bias is baked in the authored folds, secondary spring motion in UV2.y.
    for layer,n,radius,base_height in [(0,132,.433,.039),(1,168,.483,.068),(2,216,.542,.10)]:
        a=np.arange(n)*TAU/n
        g=TAU*(.132*layer)
        weave = np.sin((21+3*layer)*a+g)
        ruffle=weave*.72+np.cos((44+5*layer)*a-g)*.19+np.sin(5.*a-g)*.21
        rings=[];colors=[]
        for t in (0.,.09,.21,.37,.56,.73,.83,.88,.918,.941,.957,.973,1.):
            r=.139+(radius-.139)*t
            radii=r+t*(.012*ruffle+.008*np.sin(7.*a))
            y=base_height-.049*t**1.25+.022*np.sin(t*pi)+(.003+.017*t)*ruffle
            z=(radii-.027+.023*t)*np.cos(a)
            x=radii*np.sin(a)
            rings.append(np.c_[x,y,z])
            pigment="be895c" if layer==0 else "e5b996" if layer==1 else "ffe8cf"
            if .87<t<.943:pigment="d2a062" if layer<2 else "c5883b"
            if t>.968:pigment="fbdbab"
            colors.append(col(pigment)*((.837+.102*weave+.021*np.sin(a*50+g))*(1. if layer==2 else .8))[:,None])
        surf(rings,A(colors),'root',NET)
        for j in (10,12):
            cord([*rings[j],rings[j][0]],.00226 if layer==2 else .00145,
                 "ffe6c0" if j==12 else "ba7334",'root',NET,4)
        if layer==2:
            for i in range(0,n,8):
                pearl(rings[6][i]+[0,.003,0],.0042,'ffe8ba','root',NET,6)
    for i in range(16):
        t=i*TAU/16
        pt=A([.153*sin(t),.11,.13*cos(t)+.019])
        pearl(pt,[.007,.011,.007],'c7944e','root',NET,7)

# Satin shoes are built over the actual foot and retain the foot's skinning
# across the heel. The final row of each last is a flat, rounded platform.
TIP=A([.0,-.205,0.])
def shoes():
    for s,leg in ((1,'L'),(-1,'R')):
        key='foot.'+leg
        ankle=J[key]
        a=np.arange(36)*TAU/36
        shell=[]
        weights=[]
        candidates=np.flatnonzero((base[:,1]<ankle[1]+.125)&(s*base[:,0]>.065))
        # Depth, width and taper of the satin last along the extended foot.
        for y,rx,depth,rz,dip in [(-.022,.032,-.006,.032,.064),(-.029,.034,-.006,.034,.064),
                                    (-.054,.035,-.007,.035,.045),(-.086,.038,-.004,.034,.026),
                                    (-.111,.044,.002,.031,.009),(-.129,.045,.009,.026,0.),
                                    (-.149,.043,.009,.024,0.),(-.173,.037,.006,.022,0.),
                                    (-.191,.031,.003,.018,0.),(-.203,.024,0.,.016,0.),
                                    (-.205,.022,0.,.015,0.),(-.205,.001,0.,.001,0.)]:
            u=-np.sin(a)*rx
            facing=np.cos(a)
            verts=ankle+np.c_[u,y-dip*(.5+.5*facing),depth+facing*rz]
            shell.append(verts)
            weights.append(attach(verts,candidates) if y>-.08 else np.tile(rigid(key),(len(a),1)))
        surf(shell,"e5b6b2",A(weights),SATIN)
        cord([*shell[-3],shell[-3][0]],.00108,"c57d64",key,SATIN,5)
        cord([*shell[0],shell[0][0]],.00184,"ffd3c3",np.vstack([weights[0],weights[0][0]]),SATIN,5)
        for side in (-1,1):
            t=np.linspace(0,1,29)
            turn=side*(4.44*t+.19)
            width=.033-.003*t
            verts=ankle+np.c_[.01*s+width*np.sin(turn),-.059+.117*t,.033*np.cos(turn)+.003]
            cord(verts,.00404,"dfa592",attach(verts,candidates),SATIN,6)
        for t in (.027,.044):
            a=np.linspace(0,TAU,25)
            pts=ankle+np.c_[s*.006+.032*np.sin(a),np.full(len(a),t),.037*np.cos(a)]
            cord(pts,.0046,'f4caba',attach(pts,candidates),SATIN,5)

body()
face()
hair()
bodice()
skirt()
shoes()

mesh=bpy.data.meshes.new("AuroreCostume")
mesh.from_pydata([xyz(v) for v in V],[],F)
mesh.polygons.foreach_set('use_smooth',np.ones(len(F),dtype=bool))
ink=mesh.color_attributes.new(name='Dye',type='BYTE_COLOR',domain='POINT')
ink.data.foreach_set('color_srgb',np.c_[np.clip(A(C),.001,1.),np.ones(len(V))].astype(np.float32).ravel())
mesh.color_attributes.active_color=ink
ids=np.empty(len(mesh.loops),dtype=np.int32)
mesh.loops.foreach_get('vertex_index',ids)
tex=mesh.uv_layers.new(name='Dress patterns')
tex.data.foreach_set('uv',np.float32(U).ravel())
uv2=mesh.uv_layers.new(name='Fabric')
radius=np.linalg.norm(A(V)[:,[0,2]],axis=1)
uv2.data.foreach_set('uv',np.c_[A(K)[ids]/8.,1.-radius[ids]].astype(np.float32).ravel())
material=bpy.data.materials.new('Snow and champagne')
material.use_nodes=True
tree=material.node_tree
attr=tree.nodes.new('ShaderNodeVertexColor')
attr.layer_name='Dye'
tree.links.new(attr.outputs['Color'],tree.nodes['Principled BSDF'].inputs['Base Color'])
tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.59
mesh.materials.append(material)
mesh.update()
obj=bpy.data.objects.new(mesh.name,mesh)
bpy.context.scene.collection.objects.link(obj)
obj.parent=arm
obj.modifiers.new(name='Standard skeleton',type='ARMATURE').object=arm

# Keep the four strongest influences in the runtime mesh, renormalized after
# pruning. Retain the full default rig, including fingers and facial joints.
w=A(W)
ws=np.argpartition(w,-4,axis=1)[:,-4:]
keep=np.zeros(w.shape)
r=np.arange(len(w))
for j in range(4):keep[r,ws[:,j]]=w[r,ws[:,j]]
assert keep.sum(axis=1).min()>.001
keep/=keep.sum(axis=1)[:,None]
for j,name in enumerate(names):
    group=obj.vertex_groups.new(name=name)
    s=np.round(keep[:,j]*512).astype(int)
    for k in np.unique(s):
        if k:group.add(np.flatnonzero(s==k).tolist(),k/512.,'REPLACE')
print("Dancer",len(V),"vertices",len(F),"quads",len(arm.data.bones),"bones")

# Author the turns, plié and grand jeté on the actual 163-bone skeleton.
# Directions refer to whole segments rather than guessed joint lengths.
from mathutils import Matrix,Quaternion
def rot(axis,angle):
    return A(Matrix.Rotation(float(angle),3,axis))
def X(a):return rot('X',a)
def Y(a):return rot('Y',a)
def Z(a):return rot('Z',a)
def align(a,b):
    return A(Vector(a).rotation_difference(Vector(b)).to_matrix())
def frame(d,f):
    u=norm(d)
    l=norm(np.cross(u,f))
    return np.stack((l,u,np.cross(l,u)),axis=1)
def point(src,dst,a,b):
    return frame(dst,b)@frame(src,a).T
def mix(a,b,x):return A(a)*(1.-x)+A(b)*x
def arc(a,b,x):return norm(mix(a,b,x))
def pose(t):
    # Positive yaw turns towards the traveller's left on the stage.
    def f(a,b):return float(smooth(a,b,t))
    turn = f(.26,1.97)
    fold = f(.08,.635)*(1.-f(1.53,2.095))
    rise = f(1.8,2.82)
    reach = f(2.22,2.84)*(1.-f(2.87,3.37))
    drive = f(3.21,3.56)
    plie = f(2.88,3.28)*(1.-f(3.28,3.54))
    air = f(3.51,3.9)
    chasse = f(3.19,3.87)
    yaw = TAU*turn+.174+.091*rise+.972*chasse
    chest = yaw-.71*air-.13*fold
    sway = sin(t*3.22)
    pelvis=Y(yaw)
    line=Y(chest)@Z(-.065*sway-.092*chasse)@X(.083*plie-.137*air)
    deltas={'root':pelvis,
            'spine04':Y(yaw-.33*air-.05*fold)@X(.044*plie-.061*air),
            'spine02':line}
    # Spot the house, let the head complete the turn in advance of the chest.
    spot = -.93*sin(TAU*turn)*fold
    deltas['neck01']=line@Y(.45*spot+.131*air)@X(-.091*rise)
    deltas['head']=Y(chest+spot+.271*air-.174*reach)@X(-.087-.179*rise+.165*plie)@Z(.071*sway-.063*air)
    for leg,s in (('L',1),('R',-1)):
        lead=s>0
        # The supporting knee tracks over the toe. For the withdrawn foot,
        # counter-rotate the shin to reach retiré rather than shortening the leg.
        if lead:
            u=arc([.61,-.77,.16],[.976,-.14,.20],fold)
            u=arc(u,[.991,-.07,.145],reach)
            u=arc(u,[.62,-.484,.693],plie)
            v=arc([.17,-.87,-.47],[-.791,-.60,-.04],fold)
            v=arc(v,[.978,-.106,.12],reach)
            v=arc(v,[-.39,-.66,-.56],plie)
            fan=arc(u,[.61,-.415,.832],drive)
            shin=arc(v,[.614,-.723,.245],drive)
            fan=arc(fan,[.493,.043,.871],air)
            shin=arc(shin,[.493,-.004,.871],air)
            tip=arc(shin,[-.48,-.88,-.083],fold)
            tip=arc(tip,[.456,.01,.903],air)
            turnout=arc([.89,.02,.59],[.04,1.,-.01],chasse)
        else:
            fan=arc([.089,-1.,-.018],[-.5,-.681,.55],plie)
            shin=arc([.136,-1.,-.016],[.484,-.686,-.55],plie)
            fan=arc(fan,[-.204,-.953,-.15],drive)
            shin=arc(shin,[-.19,-.962,-.166],drive)
            fan=arc(fan,[-.493,-.183,-.869],air)
            shin=arc(shin,[-.486,-.143,-.878],air)
            tip=arc([0.,-1.,0.],[-.218,-.956,-.157],drive)
            tip=arc(tip,[-.466,-.15,-.907],air)
            turnout=arc([-.731,.0,.605],[-.837,-.58,.40],chasse)
        a,b,c=['%s.%s'%(name,leg) for name in ('upperleg01','lowerleg01','foot')]
        deltas[a]=pelvis@point(J[b]-J[a],fan,[0.,0.,1.],turnout)
        deltas[b]=pelvis@point(J[c]-J[b],shin,[0.,0.,1.],turnout)
        deltas[c]=pelvis@point(TIP,tip,[0.,0.,1.],turnout)
        # Port de bras unfolds in a ripple, wrist following the elbow.
        wave=sin(t*3.05+.71*s)
        upper=norm([s,-.29+wave*.52,.24])
        lower=norm([s,-.34+wave*.54,.47])
        upper=arc(upper,[.49*s,-.62,.65],fold)
        lower=arc(lower,[-.74*s,.14,.67],fold)
        upper=arc(upper,[.91*s,.051,.23],reach)
        lower=arc(lower,[.91*s,-.13,.37],reach)
        upper=arc(upper,[s*.49,-.56,.723],plie)
        lower=arc(lower,[-s*.46,-.23,.863],plie)
        upper=arc(upper,[.647,.724,.162] if lead else [-.886,.436,-.199],f(3.21,3.8))
        lower=arc(lower,[.534,.83,.225] if lead else [-.804,.301,-.417],f(3.29,3.85))
        hand=norm(lower+[-.008,-.15+.09*wave,-.036])
        hand=arc(hand,[.672,.583,.203] if lead else [-.77,.035,-.442],f(3.4,3.9))
        a,b,c=['%s.%s'%(name,leg) for name in ('upperarm01','lowerarm01','wrist')]
        deltas[a]=line@align(J[b]-J[a],upper)
        deltas[b]=line@align(J[c]-J[b],lower)
        finger='finger3-1.'+leg
        deltas[c]=line@align(J[finger]-J[c],hand)
        # Each finger flexes separately. A slight lift of the index and little
        # finger breaks the plane of the hand without breaking the wrist.
        D=norm(J[finger]-J[c])
        B=norm(J['finger2-1.'+leg]-J['finger5-1.'+leg])
        P=s*norm(np.cross(D,B))
        for n in range(1,6):
            spread=[.125,.037,.0,-.041,-.09][n-1]
            curl=[.109,-.065,.104,.116,.017][n-1]
            for j in (1,2,3):
                k='finger%d-%d.%s'%(n,j,leg)
                goal=D+spread*B+P*(curl*(.30+.24*j)+.083*j)
                deltas[k]=deltas[c]@align(T[k]-J[k],goal)
    return deltas

# Write only the joints that turn. All other joints inherit their parent's
# rotation and continue to deform through the original skin weights.
G=A([[1,0,0],[0,0,-1],[0,1,0]])
rest={b.name:A(b.matrix_local.to_3x3()) for b in arm.data.bones}
previous={}
scene=bpy.context.scene
scene.render.fps=60
scene.frame_start=1
scene.frame_end=235
for frame_no in range(1,236,2):
    ds=pose((frame_no-1)/60.)
    for k,d in ds.items():
        parent=rig[k]['parent']
        while parent and parent not in ds:parent=rig[parent]['parent']
        relative = ds[parent].T@d if parent else d
        q=Matrix(rest[k].T@G@relative@G.T@rest[k]).to_quaternion()
        if k in previous and previous[k].dot(q)<0.:q.negate()
        previous[k]=q
        b=arm.pose.bones[k]
        b.rotation_mode='QUATERNION'
        b.rotation_quaternion=q
        b.keyframe_insert('rotation_quaternion',frame=frame_no,group=k)
arm.animation_data.action.name='Snowbound'
scene.frame_set(235)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(WORK/'Aurore.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(OUT/'Aurore.glb'),export_format='GLB',export_animations=True,
    export_animation_mode='ACTIONS',export_frame_step=2,export_force_sampling=True,
    export_vertex_color='ACTIVE',export_skins=True,export_yup=True)
ref=J['foot.R']+TIP
(OUT/'pointe.gd').write_text('extends RefCounted\n# Rest-space centre of the right satin toe platform, in metres.\nconst TIP := Vector3(%.9f,%.9f,%.9f)\n'%tuple(ref),encoding='utf-8')
