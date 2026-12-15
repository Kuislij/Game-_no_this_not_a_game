"""Build the adult cast in Blender, from full HM08 topology and the MPFB rig.

Coordinates during construction: metres, Y up, Z forward, hips at the origin.
Run sources.py first. Pass 0 for Aurore or 1 to 4 for the two pairs.
"""
from pathlib import Path
from math import sin, cos, pi
import sys
import json
import numpy as np
import bpy
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
sys.path.insert(0,str(Path(__file__).resolve().parent))
from sources import MORPHS, SHAPES
from mh_mesh import BASE, PACK, ROOT, CACHE, sculpt, morph, asset

OUT = ROOT / 'memory/opera/prima'
WORK = ROOT / 'build/atelier'
CAST = int(sys.argv[-1]) if sys.argv[-1].isdigit() else 0
assert 0 <= CAST <= 4
HERO = CAST == 0
NEAR = CAST < 3
NAME = 'Aurore' if HERO else 'Corps%d' % CAST
def detail(a,b,c):
    return a if HERO else b if NEAR else c
def select(*v):
    return v[CAST]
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

for side,leg in ((1,"L"),(-1,"R")):
    ankle=J["foot."+leg]
    for k in J:
        if k.startswith("toe") and k.endswith("."+leg):
            # The toe joints are housed inside the straightened shoe last.
            for table in (J,T):
                x,y,z = table[k]-ankle
                table[k] = ankle + [.76*x,-.052-.72*z,.45*(y+.047)]
    T["foot."+leg]=ankle+[0.,-.078,.013]
names = list(rig)
def xyz(v):
    x,y,z=v
    return (x,-z,y)

data=bpy.data.armatures.new("MPFB Standard")
arm=bpy.data.objects.new(NAME,data)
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

SKIN, SATIN, SILK, HAIR, GOLD, EYE, TIGHTS, NET, TULLE, LACE, GILT, VELVET = range(12)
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
def surf(rows,c,w,kind,closed=True,flip=False):
    rows=A(rows)
    m,n=rows.shape[:2]
    base=np.arange(n*(m-1)).reshape(m-1,n)
    edge=np.roll(base,-1,axis=1)
    if not closed:
        base,edge=base[:,:-1],edge[:,:-1]
    f=np.stack([base,edge,edge+n,base+n],axis=-1).reshape(-1,4)
    if isinstance(w,str):w=rigid(w)
    w=np.broadcast_to(w,(m,n,len(names))).reshape(-1,len(names))
    c=np.broadcast_to(col(c),rows.shape).reshape(-1,3)
    v,u=np.meshgrid(np.linspace(0.,1.,m),np.linspace(0.,1.,n+1),indexing='ij')
    uv=np.stack([u,v],axis=2)
    uv=np.stack([uv[:-1,:-1],uv[:-1,1:],uv[1:,1:],uv[1:,:-1]],axis=2)
    if not closed: uv=uv[:,:-1]
    if flip:
        f=f[:,::-1]
        uv=uv[:,:,::-1]
    put(rows.reshape(-1,3),f,c,w,kind,uv)
def cord(path,r,c,w,kind=GOLD,n=None):
    if n is None:n=detail(5,4,3)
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
def pearl(center,r,c,w,kind=GOLD,n=None):
    if n is None:n=detail(8,6,5)
    a=np.arange(n)*TAU/n
    rows=[center+A(r)*np.c_[np.sin(a)*cos(t),np.full(n,sin(t)),np.cos(a)*cos(t)]
          for t in np.linspace(-1.54,1.54,detail(6,4,4))]
    surf(rows,c,w,kind)


# The mould, satin shell, sole and ribbons share this section through the last.
# Heights, half widths, instep offsets and half depths in mm relative to foot.*.
last=A([( -205,20,  0,13),(-202,23, 0,14.7),(-196,26, .8,16.3),
        (-181,30, 2.4,18.3),(-159,35, 6,20),(-141,38.5,10,21),
        (-123,38,14,22),(-109,36,17,22.5),(-92,34,19,25),
        (-78,32,17,31),(-65,31,11,38),(-55,30, 3,45),
        (-44,29, 1,47),(-34,28,-1,46),(-24,27,-.8,43),
        (-12,26, .2,39),(0,26, 0,36),(12,26,-1,35),(26,24,-2,34),
        (44,24,-2,34),(59,25,-3,34),(81,27,-5,35)])*.001
cut=-.765
TIP=A([0.,-.205,0.])
sides=((1,'L'),(-1,'R'))
def foot_shape(k,a,h,margin=0.):
    a,h=np.broadcast_arrays(a,h)
    width,d,depth=[np.interp(h,last[:,0],p) for p in last.T[1:]]
    s=1 if k=='L' else -1
    cx=s*(.003*smooth(.0,.075,h)-.0018*np.sin(np.clip(-h*15.3,0.,pi)))
    p=np.sin(a)
    q=np.cos(a)
    # The squared platform blends into the almond-shaped toe box.
    square=.29*(1.-smooth(-.2,-.12,h))
    return J['foot.'+k]+np.stack([cx+(width+margin)*np.sign(p)*abs(p)**(1.-square),
            h,d+(depth+margin)*np.sign(q)*abs(q)**(1.-.52*square)],axis=-1)
def foot_weights(k,h):
    t=smooth(-.035,.051,A(h))[...,None]
    return (1.-t)*rigid('foot.'+k)+t*rigid('lowerleg02.'+k)

# Apply the facial and body sculpts after measuring the common animation rig.
for key,values in SHAPES.items():
    raw+=morph(key.split('/')[-1])*values[CAST]
base=form(raw)
def sculpt_cast():
    x,y,z=base.T
    ax=abs(x)
    # Lengthen the line through the neck. Preserve the clavicular notch and
    # shape the paired ridges descending towards the shoulders.
    notch=smooth(.03,.066,z)*np.exp(-((y-.493-.028*smooth(.0,.13,ax))/.014)**2)
    z+=notch*(.0037*smooth(.012,.036,ax)-.0012)*(1.-smooth(.112,.155,ax))
    z+=.0015*np.exp(-((y-.515-.077*smooth(.009,.051,ax))/.024)**2)*smooth(.02,.049,z)
    compression=smooth(.068,.14,z)*smooth(.25,.36,y)*(1.-smooth(.394,.479,y))
    z-=.017*compression*(1.-smooth(.118,.152,ax))
    # Tendon and jaw planes, a slight tilt to the corners of the eyes.
    x*=1.-.021*np.exp(-((y-.592)/.067)**2)*(1.-smooth(.035,.078,ax))
    y+=.0015*smooth(.03,.047,ax)*np.exp(-((y-.728)/.022)**2)*smooth(.076,.097,z)
    for s,k in sides:
        knee=J['lowerleg01.'+k]
        ankle=J['foot.'+k]
        m=(s*x>.0)&(y<.04)
        cx=np.interp(y,[ankle[1],knee[1],-.145,0.],[ankle[0],knee[0],s*.091,s*.0849])
        cz=np.interp(y,[ankle[1],-.6,knee[1],-.145,0.],[ankle[2],.013,knee[2],.039,0.])
        bulk=select(-.018,.017,-.052,-.014,.042)
        mass=(1.-smooth(-.115,.0,y))*smooth(-.748,-.691,y)
        tone=mass*(bulk-.058*np.exp(-((y+.22)/.154)**2))
        x[m]+=(x-cx)[m]*tone[m]
        z[m]+=(z-cz)[m]*(tone[m]+.022*np.exp(-((y[m]+.605)/.1)**2))
        # Taper the lower arm but preserve the breadth of elbow and wrist.
        p,q=J['lowerarm01.'+k],J['wrist.'+k]
        d=norm(q-p)
        radius=base-p-((base-p)@d)[:,None]*d
        factor=smooth(.305,.356,s*x)*(1.-smooth(.404,.458,s*x))
        base[:]-=radius*(factor*(.055-bulk))[:,None]
        # MPFB distributes some shin vertices down to the toes. Confine
        # foot influence to the ankle, with a matching row on the shoe.
        ids=np.where((s*x>.0)&(y<-.655))[0]
        u=smooth(-.731,-.659,y[ids])[:,None]
        weights[ids]=u*weights[ids]+(1.-u)*rigid('lowerleg02.'+k)
        # Keep the patella in the plane of the knee. Patch overly long tails
        # from pelvis to mid-thigh, otherwise the hip flattens at full turnout.
        m=(s*x>.013)&(y<-.062)&(y>-.56)
        u=smooth(.06,.206,-y)*(1.-smooth(.485,.561,-y))
        t=smooth(.362,.474,-y+.009*smooth(.027,.087,z))
        ideal=(1.-t[m,None])*rigid('upperleg02.'+k)+t[m,None]*rigid('lowerleg01.'+k)
        alpha=.65*u[m,None]
        weights[m]=alpha*ideal+(1.-alpha)*weights[m]
sculpt_cast()

def bind_shoulders():
    # Several MPFB helper bones copy the exact parent transform throughout
    # Snowbound. Combine their weights before imposing the four-slot limit.
    # Otherwise a tiny difference in the fourth weight can drop the upper arm
    # entirely on alternate vertices of the same strap or shoulder loop.
    x,y,z=base.T
    for s,k in sides:
        mask=(y>.27)&(y<.615)&(x*s>=0.)&(x*s<.256)
        sample=weights[mask].copy()
        h=y[mask]
        a=x[mask]*s
        def pull(*keys):
            return sample[:,[names.index(key) for key in keys]].sum(axis=1)
        arm_key='upperarm01.'+k
        collar_key='clavicle.'+k
        arm=pull(arm_key,'upperarm02.'+k)
        arm*=.345+.655*smooth(.074,.196,a)
        collar=pull(collar_key,'shoulder01.'+k)
        collar+=.64*(pull(arm_key,'upperarm02.'+k)-arm)
        # Keep the collar and deltoid contributions continuous through the
        # whole shoulder cap, releasing into the neck and rib cage.
        arm*=1.-smooth(.535,.594,h)
        collar*=1.-smooth(.553,.615,h)
        remain=np.maximum(.0,1.-arm-collar)
        neck=smooth(.476,.573,h)*(1.-smooth(.032,.118,a))
        thorax=1.-smooth(.341,.472,h)
        high=smooth(.537,.608,h)
        clean=(arm[:,None]*rigid(arm_key)+collar[:,None]*rigid(collar_key)
               +(remain*thorax)[:,None]*rigid('spine02')
               +(remain*(1.-thorax)*(1.-neck))[:,None]*rigid('spine01')
               +(remain*neck*(1.-high))[:,None]*rigid('neck01')
               +(remain*neck*high)[:,None]*rigid('neck02'))
        mixin=smooth(.294,.384,h)*(1.-smooth(.56,.611,h))*(1.-smooth(.221,.256,a))
        weights[mask]=sample+(clean-sample)*mixin[:,None]

bind_shoulders()
body_tree=BVHTree.FromPolygons(base.tolist(),body_faces.tolist(),all_triangles=False)
def ray(pt,d):
    hit,normal,i,dist=body_tree.ray_cast(pt,d)
    if hit is None:raise ValueError((pt,d))
    return A(hit)
def attach(points):
    # Interpolate the painted skin weights on each triangle in local space.
    out=[]
    for p in A(points).reshape(-1,3):
        hit,normal,idx,dist=body_tree.find_nearest(p)
        ids=body_faces[idx]
        q=A(hit)
        best=None
        for tri in (ids[[0,1,2]],ids[[0,2,3]]):
            a,b,c=base[tri]
            coeff=np.linalg.lstsq(np.stack([b-a,c-a],axis=-1),q-a,rcond=None)[0]
            bc=np.maximum(A([1.-sum(coeff),*coeff]),0.)
            bc/=max(bc.sum(),1.e-10)
            error=np.linalg.norm(q-bc@base[tri])
            if best is None or error<best[0]:best=(error,bc@weights[tri])
        out.append(best[1])
    return A(out).reshape((*A(points).shape[:-1],len(names)))

def body():
    paint=BASE.dye(PACK/'skins/young_caucasian_female/young_lightskinned_female_diffuse.png')[:,:3]
    x,y,z=base.T
    ax=abs(x)
    paint*=select([1.019,.959,.933],[.944,.869,.803],[1.04,1.,.963],
                  [.989,.935,.927],[.85,.727,.662])
    def tint(color,strength):
        u=strength[:,None]
        paint[:]=(1.-u)*paint+u*col(color)
    # Rouge on the cheeks, brushed shadow over the mobile lid, carmine lip.
    tint('d35858',.31*np.exp(-((y-.701)/.018)**2-((ax-.046)/.021)**2)*smooth(.063,.107,z))
    tint('5e3640',.46*np.exp(-((y-.734)/.005)**2-((ax-.035)/.015)**2)*smooth(.075,.106,z))
    tint('e4ac74',.18*np.exp(-((y-.739)/.003)**2-((ax-.036)/.014)**2)*smooth(.075,.106,z))
    lip=np.exp(-((y-.662-.0024*smooth(.002,.016,ax))/.0088)**4-(x/.021)**6)
    tint(select('9e1630','9f2539','ae3f3c','ae1b2b','972232'),.82*lip*smooth(.109,.13,z))
    centers=base[body_faces].mean(axis=1)
    sx,h,d=centers.T
    visible=(base[body_faces,1].min(axis=1)>cut)&(h<.801)
    # Keep the exposed décolleté and shoulder blades only. Under the opaque
    # basque and closed toe boxes there is no second shell to break through.
    hidden=(h>.084)&(h<.286)&(abs(sx)<.153)
    hidden|=(h>.29)&(h<.390)&(d>.057)&(abs(sx)<.129)
    visible&=~hidden
    uv=BASE.uv[BASE.ft[BASE.groups['body']]]
    # Fingers are at waistband level in the A-pose. A height cut alone
    # would put the thumb under the hosiery shader.
    legs=(h<.132)&(abs(sx)<.25)
    # Under the upper facing the body must retreat from the seam, especially
    # for the simpler triangulation on the outside pair. The shoulder stays
    # continuous and its actual shape is still used for drafting and binding.
    dressed=base.copy()
    theta=np.arctan2(x,(z-.027)/.757)
    c=np.cos(theta)
    neck=.394+.025*c+.027*np.sin(theta*2.7)**2*np.maximum(c,.0)**2
    neck-=.013*np.maximum(c,.0)**15+.044*np.maximum(-c,.0)**8
    neck+=select(.0,.003,.006,-.013,.002)*np.sin(theta*3.)**2
    pressure=smooth(-.004,.021,neck-y)*smooth(.285,.327,y)*(1.-smooth(.134,.163,ax))
    dressed[:,0]-=.013*pressure*np.sin(theta)
    dressed[:,2]-=.015*pressure*c
    # Remove tiny colour discontinuities from UV islands on the neck and hands.
    warm=paint[(y>.451)&(y<.56)&(ax<.148)].mean(axis=0)
    blend=(1.-smooth(.592,.647,y))*(.45+.22*smooth(.28,.42,ax))
    paint=mix(paint,warm,blend[:,None])
    for k in (SKIN,TIGHTS):
        take=visible&(legs if k==TIGHTS else ~legs)
        if k==TIGHTS:
            color=col('f7dad3')*(.86+.113*smooth(.085,.317,-y))[:,None]
        else:
            color=paint
        put(dressed,body_faces[take],color,weights,k,uv[take])
    # Bridge the actual 20-point section of the HM08 shin to the instep.
    for s,k in sides:
        p=base[body_faces,1]
        ring=body_faces[(p.min(axis=1)<cut)&(p.max(axis=1)>cut)&(sx*s>.05)]
        ids=np.unique(ring[base[ring,1]>cut])
        assert len(ids)==20
        center=J['foot.'+k]
        a=np.arctan2((base[ids,0]-center[0]-s*.003)/.027,
                     (base[ids,2]-center[2]+.005)/.035)
        order=np.argsort(a)
        a=a[order]
        rows=[base[ids[order]]]
        ws=[weights[ids[order]]]
        for i,h in enumerate(last[::-1,0]):
            if h>.070 or h<-.159:continue
            u=a+smooth(.061,.0,h)*(np.arange(len(a))*TAU/len(a)+a[0]-a)
            rows.append(foot_shape(k,u,h))
            ws.append(np.broadcast_to(foot_weights(k,h),ws[0].shape))
        surf(A(rows)[:,::-1],col('f7dad3')*.973,A(ws)[:,::-1],TIGHTS)


# Shared winter motif. The principal wears champagne brocade and dark petrol
# enamel. The two pairs use glacier blue and mauve in opposite values.
ivory=select('fff1dc','def0ff','efebff','e4ddfa','dfedff')
panel=select('e9bc7a','7798c4','9f91c6','67578e','6683a4')
ink=select('237182','294779','594172','584164','2c4a60')
metal=select('d59948','c3cfdc','cfb490','cfb594','c7d7e8')
crystal='fffbef'
hair_dye=col(select('462823','271e25','915737','64382d','312123'))
def mix(a,b,x):
    return A(a)*(1.-x)+A(b)*x
def leaf(begin,end,right,width,color,w,kind=GOLD,rise=.003):
    # Ridged, pressed leaves, also used for the feather tips in the hair.
    d=A(end)-begin
    right=norm(right)
    normal=norm(np.cross(d,right))
    if np.dot(normal,A(begin)*[1.,0.,1.])<0. and kind!=GILT:
        right=-right
        normal=-normal
    rows=[]
    for t in (0.,.26,.62,1.):
        center=begin+d*t
        half=width*(.022+sin(pi*t)**.66)
        rows.append([center-right*half,center+normal*rise*sin(pi*t),center+right*half])
    surf(rows,color,w,kind,closed=False,flip=True)
def gemstone(p,r,color,w,kind=GOLD):
    # Octahedral glass drops with a chamfered girdle.
    a=np.arange(6)*TAU/6
    rows=[p+A(r)*np.c_[s*np.sin(a),np.full(6,y),s*np.cos(a)]
          for y,s in ((-1.,.026),(-.32,.90),(.02,1.),(1.,.015))]
    surf(rows,color,w,kind)
def closed_edge(row):
    return np.concatenate((row,row[:1]))


def face():
    obj=asset('eyes/low-poly/low-poly.obj')
    eyes=form(obj.fit(raw))
    put(eyes,obj.f,'f1dfd7','head',EYE,obj.uv[obj.ft])
    for s,k in sides:
        # Iris discs are curved over the existing sclera. Their centres sit
        # under the upper lid, instead of staring straight out of the socket.
        p=J["eye."+k]+[.00007,.00063,.0162]
        eye='eye.'+k
        color=select('507065','78452f','5f796e','544444','71412a')
        pearl(p,[.00563,.00585,.00115],"281b20",eye,EYE,detail(14,9,7))
        if HERO:pearl(p+[0,0,.00048],[.00468,.00489,.00103],color,eye,EYE,12)
        pearl(p+[0,.0005,.00123],[.00283,.00313,.00054],"170f16",eye,EYE)
        pearl(p+[.00166,.00148,.00188],[.00107,.00113,.00046],'fffdf8',eye,EYE)
        # Find the physical rims of the eyelids on this face. Fit the sweeping
        # stage eyeliner to the actual curve, tapering into separate lash fans.
        lid=[]
        for x in np.linspace(.018,.047,detail(23,13,9)):
            lo,hi=.721,.735
            ys=np.linspace(lo,hi,36)
            mask=[ray((s*x,y,.162),(0,0,-1))[2]<.102 for y in ys]
            if any(mask):
                y=ys[np.flatnonzero(mask)[-1]]+.00075
                v=ray((s*x,y,.162),(0,0,-1))
                lid.append(v+[0.,-.00018,.00031])
        if len(lid)>2:
            end=lid[-1]
            for t in (.33,.66,1.):
                x=end[0]+s*t*.0064
                y=end[1]+.0035*t*t
                lid.append(ray((x,y,.17),(0,0,-1))+[0.,0.,.00058])
            lid=A(lid)
            t=np.linspace(0,1,len(lid))
            r=.00019+.00109*np.sin(pi*t)**.83
            cord(lid,r,'29171c','head',HAIR)
            if HERO:
                for q in lid[4:-3:2]:
                    leaf(q,q+[s*.0027,.00166,.0021],[s,0.,0.],.0004,
                         '211621','head',HAIR,rise=.00026)
        rows=[]
        for t in np.linspace(0.,1.,detail(23,12,8)):
            x=s*(.0128+.045*t)
            y=.7437+.0043*sin(t*pi)-.0024*t+.0013*s
            h=.00285*(.04+smooth(-.02,.08,t))*(1.-smooth(.18,1.12,t))
            line=[ray((x,y+h*j,.197),(0,0,-1))+[.0,.0,.00062] for j in (-1.,0.,1.)]
            line[1][2]+=.00048
            rows.append(line)
        surf(rows,hair_dye*.81,'head',HAIR,closed=False,flip=s>0)
        # Stud and suspended faceted drop through the actual lobe.
        p=ray((s*.075,.692,.08),(0.,0.,-1.))+[0.,0.,.001]
        pearl(p,[.0043,.0044,.0037],metal,'head')
        if HERO:
            cord([p,p+[.002*s,-.011,.002]],.0012,metal,'head')
            gemstone(p+[.0018*s,-.0127,.0025],[.004,.0084,.0038],crystal,'head',EYE)


def hair():
    # Project onto the real cranium. Profile values are elevation angles from
    # centre, dipping behind the ear. The front part runs into a swept chignon.
    angles=[0.,.14,.28,.45,.69,.88,1.03,1.125,1.18,1.235,1.301,1.379,1.47,1.58,1.71,1.95,2.4,pi]
    elev=[.431,.454,.48,.479,.445,.388,.297,.174,.098,.049,.112,.181,.228,.214,.118,-.52,-.72,-.78]
    center=A([0.,.732,.022])
    count=detail(120,48,36)
    heights=detail(18,10,7)
    a=np.arange(count)*TAU/count
    bias=select(-.22,.31,-.34,.0,.27)
    n=select(21,15,12,16,10)
    def scalp(a,t):
        ag=a+.32*sin(a-bias)*(1.-cos(1.47*t))
        h=np.interp(abs((a+pi)%TAU-pi),angles,elev)+.031*sin(4*a+CAST)
        theta=h*(1.-t)+1.571*t
        d=norm([.079*sin(ag)*cos(theta),.112*sin(theta),.103*cos(ag)*cos(theta)])
        p=ray(center,d)
        v=.00144+.0034*smooth(.0,.16,t)+.0078*sin(pi*t)**.66+.0011*sin(4*a+t*3.)
        v+=.0023*cos(n*a+.8*sin(3*a)-t*3)*sin(pi*t)
        v+=.007*np.exp(-((a%TAU-1.09)/1.01)**2)*sin(2.84*t)
        v=mix(v,.008,smooth(.77,1.,t))
        return p+d*v
    cap=A([[scalp(angle,t) for angle in a] for t in np.linspace(0.,1.,heights)])
    tones=[]
    for t in np.linspace(0.,1.,heights):
        pattern=.916+.133*np.cos(n*a+.8*np.sin(3*a)-t*3)+.111*np.sin(2*n*a+t*4.)
        tones.append(hair_dye*pattern[:,None])
    surf(cap,A(tones),'head',HAIR)
    surf([cap[0]-.007*norm(cap[0]-center),cap[0]],hair_dye*.72,'head',HAIR)
    # Broad lifted locks and fine striations combed from the hairline, with a
    # change of direction through the part. Each section tapers into the bun.
    locks=detail(56,15,10)
    for i,angle in enumerate(np.arange(locks)*TAU/locks):
        sections=[]
        for t in np.linspace(0.,.97,detail(16,9,7)):
            across=[]
            for j in [-1,0,1]:
                phase=angle+j*(.046 if HERO else .111)*(.044+sin(pi*t)**.44)+.064*sin(5*t+i*.51)+.21*t
                p=scalp(phase,t)
                vol=(.0006+.0025*(1.-abs(j)))*(.21+sin(pi*t)**.4)
                p+=norm(p-center)*vol
                if t==.0:p[1]-=.0025+.0017*cos(2*i+phase)
                across.append(p)
            sections.append(across)
        tint=hair_dye*(1.025+.229*sin(i*7.45))
        surf(sections,tint,'head',HAIR,closed=False)
        if HERO and .94<abs((angle+pi)%TAU-pi)<1.55:
            curl=scalp(angle,.025)
            s=np.sign(curl[0])
            axis=norm(curl-center)
            lock=[curl+axis*.001,curl+[.002*s,-.004,.0012],curl+[.003*s,-.007,.001],
                  curl+[.002*s,-.012-.007*sin(i*.771),-.002]]
            cord(lock,[.001,.0012,.00078,.00014],tint,'head',HAIR,4)
        if HERO and i%2==0:
            strand=A(sections)[:,1,:]
            crest=strand+norm(strand-center)*.0004
            cord(crest,.00021+.00043*np.sin(np.linspace(.0,pi,len(strand))),
                 tint*1.12,'head',HAIR,3)
    bun=A([select(.0,.0,-.013,.028,.0),select(.818,.72,.759,.77,.827),
           select(-.047,-.077,-.078,-.074,-.04)])
    size=select(.058,.048,.048,.054,.043)
    pearl(bun,A([.99,1.,.78])*size,hair_dye*.9,'head',HAIR,detail(20,12,9))
    for j in range(detail(7,4,3)):
        strand=[]
        for t in np.linspace(0,TAU,detail(36,15,12)):
            roll=j*TAU/detail(7,4,3)+1.*t
            radius=size*(.81+.189*sin(roll+.13*sin(t*9)))
            strand.append(bun+[radius*cos(t),radius*sin(t),-size*(.15+.52*cos(roll))])
        cord(strand,size*.13,hair_dye*(.82+.062*j),'head',HAIR,detail(6,4,3))
    # A linked coronet in the principal's hair, shorter combs for the pairs.
    sweep=select(1.12,.91,.74,.92,.79)
    offset=select(.0,.26,-.37,.4,-.23)
    def crown(a,h):
        p=scalp(a,.057)
        return p+norm(p-center)*(.0035+.13*h)+A([0.,h,-.42*h])
    crown_line=A([crown(u+offset,.0) for u in np.linspace(-sweep,sweep,detail(54,24,18))])
    cord(crown_line,.00277 if HERO else .00206,metal,'head')
    for j in range(-detail(5,3,2),detail(5,3,2)+1):
        angle=offset+sweep*j/detail(6,4,3)
        p=crown(angle,.0)
        h=select(.037,.024,.016,.027,.02)*(1.-.103*abs(j))
        q=crown(angle,h)
        right=norm(crown(angle+.04,.0)-crown(angle-.04,.0))
        if HERO:
            gemstone(mix(p,q,.425)+norm(q-center)*.0032,
                     [.0028,.007,.0027],'fffaee','head',EYE)
        else:
            leaf(p,q,right,.0055,metal,'head')
        if HERO:
            arch=A([mix(p,q,t)+right*(.0079*sin(t*TAU/2.)) for t in np.linspace(.0,1.,7)])
            cord(arch,.00145,metal,'head')
            cord(arch-2*(arch-mix(p,q,np.linspace(.0,1.,7)[:,None])),.00145,metal,'head')
        gemstone(q,[.0036,.0048,.0032],crystal,'head',EYE)
    if HERO:
        field=A([crown(u,.006+.0017*cos(11*u)) for u in np.linspace(-1.,1.,51)])
        cord(field,.00113,'fff3cc','head')
    center_jewel=crown(offset,.014)+[.0,.0,.0036]
    gemstone(center_jewel,[.0065,.011,.0046],ink,'head',EYE)
    side=1 if CAST in (0,2,3) else -1
    for j in range(detail(7,4,3)):
        p=scalp(side*1.48,.086)+[.003*side,.0,.0]
        u=j*.23-.37
        q=p+[side*.009,.053*cos(u),-.063*sin(u)]
        leaf(p,q,[0.,-sin(u),-cos(u)],.0078,ivory,'head',SILK)


def basque_weights(rows):
    # The lower edge follows the pelvis, not the top of the thighs. The
    # ribbon and its piping retain the same weights across the waist twist.
    w=attach(rows)
    pinned=(1.-smooth(.117,.223,A(rows)[...,1]))[...,None]
    return mix(w,rigid('root'),pinned)

def bodice():
    # Pattern drafted against the actual rib cage. The upper seam is a high
    # heart in front, dropping to a V over the lower shoulder blades.
    n=detail(96,60,48)
    angles=np.arange(n)*TAU/n
    levels=detail(24,14,11)
    def pattern(a,t,lift=.0):
        c,s=cos(a),sin(a)
        front=max(c,0.)
        top=.394+.025*c+.027*sin(a*2.7)**2*front**2-.013*front**15
        top-=.044*max(-c,0.)**8
        top+=select(.0,.003,.006,-.013,.002)*sin(a*3.)**2
        y=mix(.079-.026*front**6+.009*s*s,top,t)
        center=[0.,y,.027]
        d=norm([s,.0,.757*c])
        p=ray(center,d)
        # Bridge the central seam and darts across the chest. Let the
        # champagne facing sit proud of the side gores and their piping.
        bridge=.026*front**10*np.exp(-((y-.37)/.052)**2)
        ripple=.0015*cos(12.*a+.5*sin(pi*t))**3
        pull=.0016*sin(a*5.+y*341.)*sin(pi*t)**2*abs(s)**3
        basque=.007*(1.-smooth(.04,.34,t))
        return p+d*(.0055+detail(0.,.003,.004)+bridge+ripple+pull+basque+lift)
    net=A([[pattern(a,t) for a in angles] for t in np.linspace(.0,1.,levels)])
    # Smooth slight discontinuities crossing the anatomical topology.
    for _ in range(detail(3,2,1)):
        net=.53*net+.235*(np.roll(net,1,1)+np.roll(net,-1,1))
    net[-1,:,1]=.5*(net[-1,:,1]+np.roll(net[-1,:,1][::-1],1))
    w=basque_weights(net)
    pal=[]
    for t in np.linspace(0.,1.,levels):
        a=angles
        satin=(.5-.5*np.cos(8*a))**1.25
        dark=.19+.36*np.cos(a)**6+.12*satin
        ridge=1.+.042*np.cos(16*a)+.038*np.sin(23*a+3*t)*sin(pi*t)
        dye=mix(col(panel),col(ivory),dark[:,None])
        facing=np.minimum(.97,.16+.83*smooth(.37,.95,t)*np.cos(a)**2)
        dye=mix(dye,col(ivory),facing[:,None])
        band=1.-smooth(.03,.113,t)
        dye=mix(dye,col(ink),.66*band)
        pal.append(dye*ridge[:,None])
    surf(net,A(pal),w,SATIN)
    # The neckline has a rolled facing, bevel and gold cord. It is pulled
    # back into the skin, preventing a visible open rim from above.
    normal=norm(net-A([.0,.0,.027]))
    normal[:,:,1]=.0
    normal=norm(normal)
    lip=[net[-1],net[-1]+[.0,.0021,.0]-normal[-1]*.002,net[-1]-normal[-1]*.009]
    surf(lip,ivory,w[-1],SILK)
    for r in (0,-1):
        cord(closed_edge(net[r]),.0028 if r<0 else .0021,metal,closed_edge(w[r]))
    for j in ([-5,-4,-3,-2,-1,1,2,3,4,5] if HERO else [-4,-1,1,4]):
        ix=round(n*j/12)
        seam=net[:,ix]+normal[:,ix]*.0017
        cord(seam,.00174 if abs(j)==1 else .0012,metal,w[:,ix])
        if HERO and abs(j) in (1,5):
            seam=seam+norm(net[:,ix+1]-net[:,ix-1])*(.004*np.sign(j))
            cord(seam,.0011,ivory,w[:,ix],SILK,4)
    for sign,k in sides:
        # Silk straps projected over the clavicles. Both the silk and its
        # piping carry the same shoulder and clavicle weights as the skin.
        half=select(.008,.012,.008,.01,.009)
        width=detail(5,3,3)
        rows=[]
        for a in np.linspace(-.45,3.98,detail(41,25,20)):
            h=.106+.014*sin(a)-.011*max(-cos(a),.0)
            d=norm([.0,sin(a),cos(a)])
            row=[]
            for j in np.linspace(-1.,1.,width):
                p=ray([sign*(h+half*j),.454,.006],d)
                stand=detail(.0022,.0038,.0048)+.0018*max(.0,sin(a))
                row.append(p+d*(stand+.0014*(1-j*j)))
            rows.append(row)
        rows=A(rows)
        sw=attach(rows)
        surf(rows,ivory,sw,SILK,closed=False,flip=sign<0)
        if NEAR:
            for j in (0,-1):cord(rows[:,j],.00129,metal,sw[:,j],GOLD,4)
        # Each front applique follows a measured line on the corset. A row
        # of pressed leaves grows out of the curved stems, like hoarfrost.
        def ornament(u):
            return pattern(sign*(.016+.692*u**1.52),.61+.369*u,.0067)
        stem=A([ornament(u) for u in np.linspace(.0,1.,detail(25,11,8))])
        cord(stem,.00245 if HERO else .003,metal,attach(stem))
        for j in range(detail(6,3,2)):
            u=.076+j*.76/detail(6,3,2)
            p=ornament(u)
            end=ornament(u+.126)
            side=sign*(1. if j%2 else -1.)
            q=end+[side*.019,-.009,.002]
            direction=norm(np.cross(q-p,[.0,.0,1.]))
            wt=attach([p,mix(p,q,.26),mix(p,q,.62),q])[:,None,:]
            leaf(p,q,direction,.0064,ivory if j%2 else metal,wt)
            if HERO:
                gemstone(p+[0.,0.,.004],[.0036,.005,.0032],crystal,wt[0,0],EYE)
        if HERO:
            path=A([pattern(sign*(.59+.42*sin(t*pi/2.)),.068+.845*t,.0036)
                    for t in np.linspace(0.,1.,26)])
            cord(path,.0017,ivory,basque_weights(path),SILK)
            # Fine lacing on the lower back follows the spinal curve.
            for j in range(9):
                a=.21-.006*j
                path=A([pattern(pi+sign*a*(2*t-1),.33+.061*j+.064*t,.0043)
                        for t in np.linspace(.0,1.,6)])
                cord(path,.00153,ivory,attach(path),SILK,4)
        if CAST in (1,4):
            shoulder=J['upperarm01.'+k]
            d=norm(J['lowerarm01.'+k]-shoulder)
            u=norm(np.cross(d,[0.,0.,1.]))
            v=norm(np.cross(u,d))
            ruffle=[]
            for t,rad in [(.031,.045),(.036,.053),(.046,.054),(.061,.061),
                          (.075,.066),(.084,.065),(.094,.067)]:
                ring=[]
                for a in np.arange(32)*TAU/32:
                    radial=u*sin(a)+v*cos(a)
                    gathers=.0053*cos(7.*a+t*24.)+.002*sin(4*a)
                    height=t+.0068*sin(a*7.+.77)*smooth(.046,.087,t)
                    ring.append(shoulder+d*height+radial*(rad+gathers))
                ruffle.append(ring)
            surf(ruffle,ivory,'upperarm01.'+k,SILK)
            cord(closed_edge(ruffle[1]),.0031,panel,'upperarm01.'+k)
            cord(closed_edge(ruffle[-1]),.00186,metal,'upperarm01.'+k)
    center=pattern(0.,.846,.007)
    for pos,h,r in [(center,.023,.013),(center+[.0,-.031,.0],.014,.007)]:
        wt=attach([pos])[0]
        gemstone(pos,[r+.002,h+.002,.0057],metal,wt)
        gemstone(pos+[.0,.0,.004],[r*.75,h*.78,.0055],ink,wt,EYE)
    if HERO:
        # The necklace is a separate curved wire with set pearls and a pendant.
        necklace=[]
        for a in np.linspace(-pi,pi,75):
            y=.576-.084*max(.0,cos(a))**2.2
            d=norm([sin(a),0.,cos(a)])
            p=ray([0.,y,-.007],d)
            necklace.append(p+norm([sin(a),.83,cos(a)])*(.00308+.00145*max(0.,cos(a))))
        necklace=A(necklace)
        necklace=.5*necklace+.25*(np.roll(necklace,1,axis=0)+np.roll(necklace,-1,axis=0))
        wt=attach(necklace)
        cord(necklace,.00183,metal,wt)
        for j in range(25,50,2):
            pearl(necklace[j],.00363,crystal,wt[j],EYE,6)
        drop=necklace[len(necklace)//2]+[.0,-.008,.008]
        gemstone(drop,[.0056,.0102,.0052],ink,attach([drop])[0],EYE)


def skirt():
    # The short supporting petticoats are cut from progressively wider strips.
    # A full fine-mesh flounce, second gauze and a shorter scalloped tablier
    # cover the hoops. Separate bias, gathering, cut and fall on every layer.
    size=select(1.,.945,.969,.903,.921)
    fall=select(.0,.051,.035,.063,.041)
    layers=[
        # sections, rings, radius, waist height, drop, pleat count, surface
        (detail(126,60,48),detail(7,4,4),.349,.037,.124,28,NET),
        (detail(160,84,64),detail(8,5,4),.434,.059,.127,30,NET),
        (detail(224,108,88),detail(11,7,5),.484,.084,.144,37,NET),
        (detail(200,96,72),detail(8,5,4),.514,.088,.149,27,TULLE),
        (detail(248,108,88),detail(10,6,5),.547,.098,.137,32,TULLE),
        (detail(192,96,72),detail(11,6,5),.426,.121,.078,19,LACE)]
    if not HERO:layers[0]=None
    if not NEAR:layers[3]=None
    for layer,spec in enumerate(layers):
        if not spec:continue
        n,m,width,start,drop,pleat,kind=spec
        a=np.arange(n)*TAU/n
        phase=layer*1.719+.842*CAST
        u=np.sin(a)
        v=np.cos(a)
        folds=pleat if HERO else round(pleat*.61)
        rows=[]
        dyes=[]
        for t in np.linspace(.0,1.,m):
            wave=folds*a+phase+t*(1.15+.62*np.sin(a*4+phase))
            wave+=.77*np.sin(7*a+.45*layer)+.46*np.cos(11*a-phase)
            flutes=.66*np.sin(wave)+.31*np.sin(2*wave+.54)+.13*np.cos(3*wave)
            flutes+=.31*np.sin(9*a+phase)+.19*np.sin(16*a+phase)
            crest=.009*np.sin(4*a+.071*phase)+.011*np.cos(7*a+1.23)
            lip=np.sin(5*a+phase)*.008+np.sin(9*a+.61*phase)*.007
            # A row of alternating points and shallow swags on the tablier.
            petals=.5+.5*np.cos((16 if HERO else 8)*a)
            edge=.062*petals*t**2 if layer==5 else .0
            bias=a+.048*t*np.sin(a*3+phase)+.018*t*np.sin(7*a)
            radius=width*size+lip+.012*flutes-edge
            x=mix(.128*u,radius*np.sin(bias),t)
            z=mix(.102*v+.017,(radius-.021)*np.cos(bias),t)
            gather=.014*flutes*(.24+.96*t)
            if layer==5:gather*=.53
            y=start+.029*sin(pi*t)-drop*t**1.25-fall*t**1.62
            y+=gather+t*crest+.003*np.sin(wave*2+t*3.)
            if layer==5:y+=edge*.29+.008*t+.023*(fall/.06)*t
            rows.append(np.c_[x,y,z])
            color=[mix(col(panel),col(ivory),.31),mix(col(panel),col(ivory),.53),
                   mix(col(panel),col(ivory),.78),col(ivory),col(crystal),col(ivory)][layer]
            if layer==5:
                color=mix(col(panel),col(ivory),(.12+.73*petals)[:,None])
            if layer==2:
                color=mix(color,col(panel),.32*smooth(.73,1.,t))
            light=.81+.178*smooth(.036,.83,t)+.068*flutes+.076*np.sin(wave)
            if layer<2:light*=.92
            dyes.append(color*light[:,None])
        rows=A(rows)
        # Rows grow radially outwards. Reverse the circumferential winding
        # so the visible upper surface is front-facing, even in a clay pass.
        surf(rows,A(dyes),'root',kind,flip=True)
        if layer==5:
            cord(closed_edge(rows[-1]),.0028 if HERO else .00213,metal,'root',GILT,4)
            if HERO:
                cord(closed_edge(rows[-2]),.00186,ivory,'root',LACE,4)
            # Raised rays, hanging dew drops and gem settings on the petals.
            step=n//(16 if HERO else 8)
            for i in range(step//2,n,step):
                path=rows[1:,i]+[.0,.0036,.0]
                cord(path,.0017 if HERO else .002,metal,'root',GILT,3)
                p=path[-2]
                if HERO:
                    side=norm(rows[-2,i+1]-rows[-2,i-1])
                    leaf(path[-4],path[-1],side,.0147,metal,'root',GILT)
                    gemstone(p+[.0,.0056,.0],[.0053,.005,.0064],ink,'root',LACE)
                else:
                    gemstone(p,[.006,.005,.006],crystal,'root',GILT)
        if layer==2 and NEAR:
            # Fine rolled hem sewn into the stiffer supporting layer.
            cord(closed_edge(rows[-1]),.00197,ivory,'root',NET,3)
    # Curved waistband with a small floral centre over the front seam.
    n=detail(72,40,28)
    a=np.arange(n)*TAU/n
    rows=[]
    for h in np.linspace(.0,1.,detail(6,4,3)):
        y=.127+.027*h-.009*np.cos(a)**6
        row=[ray([.0,v,.021],[sin(t),.0,.84*cos(t)]) for t,v in zip(a,y)]
        rows.append(row+np.c_[np.sin(a),a*0.,np.cos(a)]*(detail(.0145,.017,.018)+.003*sin(pi*h)))
    ww=basque_weights(rows)
    surf(rows,ink if HERO else panel,ww,VELVET)
    for i in (0,-1):
        cord(closed_edge(rows[i]),.00237,metal,closed_edge(ww[i]),GOLD)
    p=rows[len(rows)//2][0]+[.0,.0,.003]
    for i in range(detail(10,6,4)):
        t=i*TAU/detail(10,6,4)
        q=p+A([.033*cos(t),.021*sin(t),.002])
        leaf(p,q,[-sin(t),cos(t),.0],.0067,metal,ww[len(rows)//2,0])
    gemstone(p+[0.,0.,.006],[.0084,.0108,.0056],crystal,ww[len(rows)//2,0],EYE)


def shoes():
    for s,k in sides:
        key='foot.'+k
        n=detail(40,22,18)
        a=-np.arange(n)*TAU/n
        threshold=-.009-.11*(.5+.5*np.cos(a))**.81
        threshold+=.005*np.sin(a)**2-.002*np.cos(a*2)
        # Cut the satin along a deep U. The toe box has a distinct thin
        # platform and sharply tucked pleats where the satin folds under.
        shell=[]
        groups=[]
        colors=[]
        for i,t in enumerate(np.linspace(0.,1.,detail(23,13,10))):
            h=mix(threshold,-.2034,t)
            creases=.00074*np.cos(a*7.+t*11.)*sin(t*pi)+.00108*np.cos(a*14.)*t**7
            margin=.00286+.00141*(1.-smooth(.0,.132,t))+creases
            shell.append(foot_shape(k,a,h,margin))
            groups.append(foot_weights(k,h))
            tint=1.+.055*np.cos(14*a)*t**7-.066*(1.-smooth(.0,.137,t))
            colors.append(col("f3beb1")*tint[:,None])
        for h,m in [(-.205,.001),(-.205,-.002)]:
            shell.append(foot_shape(k,a,h,m))
            groups.append(groups[-1])
            colors.append(col('d79e8a')*np.ones((n,3)))
        shell.append(J[key]+TIP+(shell[-1]-J[key]-TIP)*.0004)
        groups.append(groups[-1])
        colors.append(colors[-1])
        surf(shell,A(colors),A(groups),SATIN)
        cord(closed_edge(shell[0]),.00218,'ffded0',closed_edge(groups[0]),SATIN)
        if HERO:
            cord(closed_edge(shell[-4]),.00103,'c48372',key,SILK)
            # The brushed split sole sits under the arch, tapering at the waist.
            sole=[]
            for h in np.linspace(-.044,-.198,26):
                l=np.interp(h,[-.198,-.178,-.136,-.092,-.069,-.051,-.044],
                            [.19,.61,.72,.34,.49,.59,.077])
                sole.append(foot_shape(k,pi+np.linspace(.0-l,l,9),h,.0051))
            surf(sole,'c89878',key,VELVET,closed=False,flip=True)
            for i in (0,-1):cord(A(sole)[:,i],.00113,'ae785e',key,VELVET,4)
        # Broad satin ribbon, tucked behind the Achilles tendon. The two
        # passes have a small separation where they cross the instep.
        for side in (-1,1):
            t=np.linspace(.0,1.,detail(42,25,17))
            theta=side*(1.75-5.22*t)
            path=[]
            sw=[]
            for j in np.linspace(-1.,1.,detail(5,3,2)):
                h=-.078+.119*(1.-(1.-t)**1.92)+j*.0082
                angle=theta+side*j*.129*(1.-t)
                edge=(1.-j*j)*.00064
                height=(.00298+.00124*side+edge)*smooth(.004,.107,t)
                path.append(foot_shape(k,angle,h,height))
                sw.append(foot_weights(k,h))
            path=A(path).transpose(1,0,2)
            sw=A(sw).transpose(1,0,2)
            surf(path,'e7a08a' if side<0 else 'fcc6b2',sw,SATIN,closed=False,flip=side<0)
            if HERO:
                for j in (0,-1):cord(path[:,j],.00061,'ffdbc8',sw[:,j],SILK,3)
        cuffs=[]
        sw=[]
        angles=np.arange(detail(32,18,14))*TAU/detail(32,18,14)
        for t in (0.,.11,.48,.89,1.):
            h=.034+.017*t+.002*np.cos(angles)
            cuffs.append(foot_shape(k,angles,h,.00265+.00131*sin(pi*t)))
            sw.append(foot_weights(k,h))
        surf(cuffs,'f8c7b2',A(sw),SATIN)
        if HERO:
            # Tiny drawstring bow in the centre of the vamp.
            p=shell[0][0]+[.0,.0,.0036]
            for j in (-1,1):
                arc=np.linspace(0.,TAU,15)
                cord(p+np.c_[.008*j*(1.-np.cos(arc)),.004*np.sin(arc),.001*np.sin(2*arc)],
                     .00118,'fff0da',key,SILK,4)
            pearl(p,.00316,'edb19c',key,SATIN)


def material(name,alpha=1.):
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    tree=mat.node_tree
    attr=tree.nodes.new('ShaderNodeVertexColor')
    attr.layer_name='Dye'
    bsdf=tree.nodes['Principled BSDF']
    tree.links.new(attr.outputs['Color'],bsdf.inputs['Base Color'])
    bsdf.inputs['Roughness'].default_value=.59
    bsdf.inputs['Alpha'].default_value=alpha
    return mat
opaque=material('Filigree and brocade')
gauze=material('Veil',.415)

def assemble(base_pass):
    mesh=bpy.data.meshes.new(NAME+('Body' if base_pass else 'Costume'))
    mesh.from_pydata([xyz(v) for v in V],[],F)
    mesh.polygons.foreach_set('use_smooth',np.ones(len(F),dtype=bool))
    ink=mesh.color_attributes.new(name='Dye',type='BYTE_COLOR',domain='POINT')
    rgba=np.c_[np.clip(A(C),.001,1.),np.ones(len(V))]
    ink.data.foreach_set('color_srgb',rgba.astype(np.float32).ravel())
    mesh.color_attributes.active_color=ink
    ids=np.empty(len(mesh.loops),dtype=np.int32)
    mesh.loops.foreach_get('vertex_index',ids)
    tex=mesh.uv_layers.new(name='Dress patterns')
    tex.data.foreach_set('uv',np.float32(U).ravel())
    uv2=mesh.uv_layers.new(name='Fabric')
    radius=np.linalg.norm(A(V)[:,[0,2]],axis=1)
    uv2.data.foreach_set('uv',np.c_[A(K)[ids]/16.,1.-radius[ids]].astype(np.float32).ravel())
    mesh.materials.append(opaque)
    if not base_pass:
        mesh.materials.append(gauze)
        mesh.polygons.foreach_set('material_index',(A(K)[A(F)[:,0]]==TULLE).astype(np.int32))
    mesh.update()
    obj=bpy.data.objects.new(mesh.name,mesh)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    w=A(W,dtype=np.float32)
    assert w.sum(axis=1).min()>.001
    w/=w.sum(axis=1)[:,None]
    for j,key in enumerate(names):
        group=obj.vertex_groups.new(name=key)
        influences=np.round(w[:,j]*512).astype(int)
        for k in np.unique(influences):
            if k:group.add(np.flatnonzero(influences==k).tolist(),k/512.,'REPLACE')
    for buf in (V,F,C,W,U,K):buf.clear()
    if base_pass:
        # Weld the new instep into the shin. Subdivision rounds the limb
        # silhouette before reducing low-curvature patches for the real-time LOD.
        bpy.ops.object.mode_set(mode='EDIT')
        bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.mesh.remove_doubles(threshold=.000008)
        bpy.ops.object.mode_set(mode='OBJECT')
        if HERO:
            subdiv=obj.modifiers.new('Anatomy','SUBSURF')
            subdiv.levels=1
            subdiv.uv_smooth='PRESERVE_BOUNDARIES'
            bpy.ops.object.modifier_apply(modifier=subdiv.name)
        target=detail(36200,13200,9100)
        reduce=obj.modifiers.new('Stage distance','DECIMATE')
        reduce.ratio=min(1.,target/sum(len(p.vertices)-2 for p in mesh.polygons))
        if HERO:
            # Preserve the interpolation density around moving shoulder,
            # elbow, neck and wrist, as their outlines are seen against ice.
            mask=obj.vertex_groups.new(name='Transition loops')
            ids=[p.index for p in mesh.vertices if .133<p.co.z<.636]
            mask.add(list(range(len(mesh.vertices))),1.,'REPLACE')
            mask.add(ids,.334,'REPLACE')
            reduce.vertex_group=mask.name
            reduce.vertex_group_factor=.048
        bpy.ops.object.modifier_apply(modifier=reduce.name)
        if HERO: obj.vertex_groups.remove(obj.vertex_groups['Transition loops'])
        obj.select_set(False)
    return obj

bpy.ops.object.select_all(action='DESELECT')
body()
figure=assemble(True)
face()
hair()
bodice()
skirt()
shoes()
obj=assemble(False)
figure.select_set(True)
bpy.ops.object.join()
bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL',limit=4)
bpy.ops.object.vertex_group_normalize_all(lock_active=False)
obj.parent=arm
obj.modifiers.new(name='Standard skeleton',type='ARMATURE').object=arm
mesh=obj.data
print(NAME,len(mesh.vertices),'vertices',sum(len(p.vertices)-2 for p in mesh.polygons),
      'triangles',len(arm.data.bones),'bones')
# Author the turns, plié and grand jeté on the actual 163-bone skeleton.
# Directions refer to whole segments rather than guessed joint lengths.
def rot(axis,angle):
    return A(Matrix.Rotation(float(angle),3,axis))
def X(a):return rot('X',a)
def Y(a):return rot('Y',a)
def Z(a):return rot('Z',a)
def align(a,b):
    return A(Vector(a).rotation_difference(Vector(b)).to_matrix())
dance_file=ROOT/'art/prima/dance.py'
exec(compile(dance_file.read_text(encoding='utf-8-sig'),str(dance_file),'exec'),globals())

# Write only the joints that turn. All other joints inherit their parent's
# rotation and continue to deform through the original skin weights.
G=A([[1,0,0],[0,0,-1],[0,1,0]])
rest={b.name:A(b.matrix_local.to_3x3()) for b in arm.data.bones}
previous={}
scene=bpy.context.scene
scene.render.fps=60
# glTF retains absolute timestamps. 234 intervals at 60 fps give exactly 3.9 s.
scene.frame_start=0
scene.frame_end=234
for frame_no in range(0,235,2):
    ds=pose(frame_no/60.)  # noqa: F821 - the loaded action supplies pose()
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
scene.frame_set(234)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(WORK/(NAME+'.blend')),compress=True)
bpy.ops.export_scene.gltf(filepath=str(OUT/(NAME+'.glb')),export_format='GLB',export_animations=True,
    export_animation_mode='ACTIONS',export_frame_step=2,export_force_sampling=True,
    export_vertex_color='ACTIVE',export_skins=True,export_yup=True)
ref=J['foot.R']+TIP
if HERO:
    (OUT/'pointe.gd').write_text('extends RefCounted\n# Rest-space centre of the right satin toe platform, in metres.\nconst TIP := Vector3(%.9f,%.9f,%.9f)\n'%tuple(ref),encoding='utf-8')
