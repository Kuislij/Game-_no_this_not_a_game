"""Build the near stands in Blender 4.5 from HM08 and tailored winter outfits.

Input in build/arena/mh is fetched by mh_assets.py. Only clothing and head
geometry is brought to the scene. The remaining attachments are original.
"""
import bpy
import sys
import math
from math import sin,cos,pi,sqrt
from pathlib import Path
from functools import lru_cache
import numpy as np
from mathutils import Quaternion, Vector
sys.path.insert(0,str(Path(__file__).resolve().parent))
from mh_mesh import BASE, PACK, ROOT, CACHE, asset, sculpt

bpy.ops.wm.read_factory_settings(use_empty=True)
MATERIAL=bpy.data.materials.new('Dyed cloth and skin')
MATERIAL.use_nodes=True
tree=MATERIAL.node_tree
attr=tree.nodes.new('ShaderNodeVertexColor')
attr.layer_name='Pigment'
tree.links.new(attr.outputs['Color'],tree.nodes['Principled BSDF'].inputs['Base Color'])
tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.79
A=np.asarray
TAU=2*pi
V,F,C,M=[],[],[],[]
SKIN,HAIR,WOOL,COAT,DENIM,SHOE,METAL,EYES=range(8)
def col(c):return A(list(bytes.fromhex(c)))/255. if isinstance(c,str) else A(c)
def append(v,f,c,material):
    global V,F,C,M
    v,f=A(v),A(f)
    used,reverse=np.unique(f.ravel(),return_inverse=True)
    colors=col(c)
    F.extend((reverse.reshape(f.shape)+len(V)).tolist())
    V.extend(v[used].tolist())
    C.extend(np.broadcast_to(colors,v.shape)[used].tolist())
    M.extend([material]*len(used))
def save(name,id,origin=(0,0,0),orientation=None,scale=1.):
    mesh=bpy.data.meshes.new(name)
    vertices=A(V)[:,[0,2,1]]*[-1.,1.,1.]
    mesh.from_pydata(vertices.tolist(),[],F)
    mesh.polygons.foreach_set('use_smooth',np.ones(len(F),dtype=bool))
    colors=mesh.color_attributes.new(name='Pigment',type='BYTE_COLOR',domain='POINT')
    data=np.c_[np.clip(A(C),0,1),np.ones(len(V))].astype(np.float32)
    colors.data.foreach_set('color_srgb',data.ravel())
    mesh.color_attributes.active_color=colors
    uv=mesh.uv_layers.new(name='SurfaceGroup')
    ids=np.empty(len(mesh.loops),dtype=np.int32)
    mesh.loops.foreach_get('vertex_index',ids)
    uvs=np.c_[A(M)[ids]/8.,np.zeros(len(ids))].astype(np.float32)
    uv.data.foreach_set('uv',uvs.ravel())
    mesh.materials.append(MATERIAL)
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.scene.collection.objects.link(obj)
    x,y,z=origin
    obj.location=(id*1.35-x,z,y)
    obj.scale.z=scale
    if orientation is not None:
        obj.rotation_mode='QUATERNION'
        obj.rotation_quaternion=orientation
    V.clear(); F.clear(); C.clear(); M.clear()
    return obj
def surf(rows,colors,material):
    v=A(rows)
    m,n=v.shape[:2]
    base=np.arange((m-1)*n).reshape(m-1,n)
    edge=np.roll(base,-1,axis=1)
    f=np.stack([base,edge,edge+n,base+n],axis=-1).reshape(-1,4)
    colors=col(colors)
    append(v.reshape(-1,3),f,np.broadcast_to(colors,v.shape).reshape(-1,3),material)
def drop(p,r,c,mat=METAL,n=10,m=6):
    rows=[]
    for i in range(m+1):
        a=(i/m-.5)*pi
        ring=max(.001,cos(a))
        rows.append([A(p)+A(r)*[sin(t)*ring,sin(a),cos(t)*ring] for t in np.arange(n)*TAU/n])
    surf(rows,c,mat)
def tube(path,w,c,mat=COAT,n=6):
    path=A(path)
    widths=np.broadcast_to(w,(len(path),))
    points=[]
    for j,p in enumerate(path):
        axis=Vector(path[min(j+1,len(path)-1)]-path[max(j-1,0)]).normalized()
        if j==0:
            up=Vector((0,0,1)) if abs(axis[2])<.9 else Vector((1,0,0))
        side=axis.cross(up).normalized()
        up=side.cross(axis).normalized()
        points.append([p+widths[j]*(A(side)*sin(t)+A(up)*cos(t)) for t in np.arange(n)*TAU/n])
    surf(points,c,mat)
@lru_cache(None)
def tex(name):
    model=asset(name)
    return model.dye(model.path.with_name(model.path.stem+'_diffuse.png'))
@lru_cache(None)
def skin_colors(key):
    return BASE.dye(next((PACK/'skins'/key).glob('*diffuse.png')))[:,:3]

PARKAS=['1d2534','6e4936','343f4c','303647','615d53','bd471a']
TRIMS=['de591c','2c2621','d2b988','a14c21','d8c2a0','1e2635']
FEMALE=[True,False,True,False,False,False]
WIDTH=[.893,1.05,.858,.991,1.067,1.]
HAIRCUT=['braid01','short04','bob02','short01','short04','short02']
HAIR_TONE=['6c3525','39251e','b8865d','221f22','716961','422925']
def head(i,v):
    female=FEMALE[i]
    age='middleage' if i in (1,4) else 'young'
    skin=skin_colors(age+'_caucasian_'+('female' if female else 'male')).copy()
    center=(BASE.joint(v,'l-eye')+BASE.joint(v,'r-eye'))*.5
    scale=A([.094*(1.025 if i in (1,5) else .99),.094,.094])
    def local(q):return (q-center)*scale+[0,.156,.101]
    body=local(v)
    if i==3: body[:,0]*=1.046
    # Keep the neck seam below the collar.
    faces=BASE.f[BASE.groups['body']]
    idx=faces[np.min(body[faces,1],axis=1)>-.017]
    x,y,z=body.T
    tone=[1.,.945,1.025,.892,.954,.924][i]
    skin=skin*tone
    if i in (1,3,5):
        stubble=np.clip((.118-y)*26.,0,.45)*np.clip((z-.024)*17.,0,1)
        stubble*=np.clip((abs(x)-.025)*105.+(.09-y)*108.,0,1)
        skin=skin*(1.-stubble[:,None]) + col(HAIR_TONE[i])*stubble[:,None]
    skin*=np.clip(.763+1.07*y,.69,.932)[:,None]
    append(body,idx,skin,SKIN)
    # Mesh eyes, visible iris and small reflected light.
    eyes=asset('eyes/low-poly/low-poly.obj')
    balls=local(eyes.fit(v))
    balls[:,2]-=.0011
    append(balls,eyes.f,'b89c82',EYES)
    for sign in (-1,1):
        points=balls[balls[:,0]*sign>0]
        pupil=(points.max(axis=0)+points.min(axis=0))*.5
        pupil[2]=points[:,2].max()
        pupil[1]+=.0002
        hue='68442b' if i%2 else '4e6766'
        drop(pupil,(.0058,.0058,.0016),hue,EYES,12,5)
        drop(pupil+[0,0,.0013],(.003,.003,.001),'171427',EYES,10,4)
        drop(pupil+[.001,.002,.0022],(.0009,.0009,.0008),'fff9d6',EYES,6,3)
    teeth=asset('teeth/teeth_base/teeth_base.obj')
    dental=local(teeth.fit(v))
    dental[:,2]-=.0011
    subset=teeth.f[(dental[teeth.f,2].min(axis=1)>.067)&(abs(dental[teeth.f,0]).max(axis=1)<.037)]
    append(dental,subset,'ac9781',SKIN)
    drop((0,.091,.087),(.031,.024,.021),'391a1c',SKIN,12,6)
    eyebrows='eyebrow006' if female else 'eyebrow001'
    brows=asset(f'eyebrows/{eyebrows}/{eyebrows}.obj')
    brow=local(brows.fit(v))
    brow[:,1]=brow[:,1]*.776+.04
    brow[:,2]+=.0013
    append(brow,brows.f,HAIR_TONE[i],HAIR)
    cut=HAIRCUT[i]
    key=f'hair/{cut}/{cut}.obj'
    source=asset(key)
    hair=local(source.fit(v))
    fall=np.maximum(.129-hair[:,1],0.)
    hair[:,2]-=fall*.34
    hair[:,0]+=fall*.28*sin(i+1)
    sample=tex(key)
    pigment=col(HAIR_TONE[i])*(.78+.51*sample[:,:3].mean(axis=1,keepdims=True))
    if i in (1,3):
        high=np.clip((hair[:,1]-.173)/.044,.0,1.)
        hair[:,0]*=1.-.18*high
        hair[:,2]*=1.-.324*high
        hair[:,1]-=.041*high
        hair[:,0]*=1.041
    pigment*=.935+.124*np.sin(71.*hair[:,1:2]+hair[:,0:1]*336.)
    append(hair,source.f,pigment,HAIR)
    if i in (1,3):
        beanie(i)
    if i==0:
        braid(i)
    if i==4:
        for sign in (-1,1):
            path=[(sign*.034+.025*cos(t),.155+.016*sin(t),.12-.007*sign*cos(t)) for t in np.linspace(0,TAU,33)]
            tube(path,.0017,'39291e',METAL)
            tube([(sign*.058,.16,.11),(sign*.076,.156,.074),(sign*.078,.153,.013)],.002,'41372d',METAL)
        tube([(-.009,.157,.125),(0,.159,.129),(.009,.157,.125)],.0019,'41372d',METAL)
    if female:
        for s in (-1,1):drop((s*.073,.116,.016),(.0032,.005,.0032),'d6aa69')
    save('Face'+str(i),i,(0,1.447,0))

def braid(i):
    # Three plaits cascade over the rear of the hood.
    def place(t,a):
        r=.014-.005*t
        return [.058+.049*sin(3.21*t)+r*cos(31*t+a),.181-.353*t,-.097-.151*min(1.,t*2.9)+r*sin(31*t+a)]
    for j in range(3):
        curve=[place(t,j*TAU/3.) for t in np.linspace(0,1,71)]
        tube(curve,np.linspace(.018,.009,71),col('693323')*(.85+j*.174),HAIR,9)
    tip=A(place(1.,1.))
    drop(tip,(.022,.013,.022),'cd6f37',WOOL)
    for j in range(8):
        tube([tip,tip+[.008*cos(j),-.035,.008*sin(j)],tip+[.019*cos(j),-.065,.019*sin(j)]],[.007,.009,.001],col('623828')*(.9+.15*sin(j)),HAIR)
def beanie(i):
    rows,colors=[],[]
    ink=col(PARKAS[i]) if i==1 else col('c64e17')
    for j,(y,w,z) in enumerate([(.174,.089,.111),(.178,.098,.12),(.188,.099,.12),(.197,.099,.121),(.2,.099,.121),(.207,.099,.12),(.214,.1,.12),(.22,.094,.116),(.233,.097,.115),(.264,.085,.097),(.286,.061,.071),(.3,.036,.044),(.305,.004,.004)]):
        row=[]
        for t in np.arange(48)*TAU/48:
            m=y+.013*cos(t)+.003*cos(t*3+i)
            row.append([w*sin(t)*1.045,m-.009,z*cos(t)*1.037+.007-.064*(y-.174)])
        rows.append(row)
        colors.append([col('272833') if j in (3,4) else col('d6bb93') if j==5 else ink])
    surf(rows,colors,WOOL)
def trousers(i,v):
    shoe=['shoes05','shoes01','shoes04','shoes05','shoes01','shoes04'][i]
    s_key='clothes/'+shoe+'/'+shoe+'.obj'
    sk=asset(s_key)
    footwear=sk.fit(v)
    ankle=BASE.joint(v,'l-ankle')
    floor=footwear[:,1].min()
    step=[.043,-.055,.019,.058,-.017,.084][i]
    foot_x=[.095,.135,.099,.149,.124,.091][i]
    def pose(p):
        x,y,z=p.T*.1
        height=y-floor*.1
        bend=np.clip((.76-height)/.69,0,1)
        bend=bend*bend*(3.-2.*bend)
        shift=(foot_x-.10*ankle[0])*bend
        sx=np.sign(x)
        x=x+sx*shift
        z=z-.10*ankle[2]*bend+sx*step*bend+.035*np.sin(np.clip(height/.87,0.,1.)*pi)
        return np.c_[x,height,z]
    denim_key='clothes/male_casualsuit02/male_casualsuit02.obj'
    jeans=asset(denim_key)
    xyz=pose(jeans.fit(v))
    x,y,z=xyz.T
    hem=[.68,.735,.613,.785,.682,.744][i]
    waist=np.clip((y-hem+.17)/.181,0.,1.)
    z*=1.-.392*waist
    z-=.028*waist
    x*=1.-.264*waist
    x+=.005*np.sin(71*y+26*z)*np.minimum(.78,np.maximum(0,(.59-y)*3.))
    z+=.007*np.sin(79*y+38*x)*np.exp(-45*(y-.363)**2)
    palette=['374258','313a4b','283348','574837','4c545d','262d3b']
    textile=tex(denim_key)[:,:3].mean(axis=1,keepdims=True)
    colors=col(palette[i])*(.414+1.81*textile)
    crease=(.97+.08*np.sin(63.*y+13.*x+z*28.))*np.clip(1.-(y-.51)*1.3,.42,1.)
    append(xyz,jeans.f[(jeans.f<886).all(axis=1)],colors*crease[:,None],DENIM)
    feet=pose(footwear)
    colors=tex(s_key)[:,:3].copy()
    colors[feet[:,1]>.117]=col('26242c')
    colors*=.756 if shoe=='shoes05' else .874
    append(feet,sk.f,colors,SHOE)
    # Highlight the stitched leather strip and contrasting laces.
    for sign in (-1,1):
        p=feet[(feet[:,0]*sign>0.) & (feet[:,1]<.108)]
        side=p[:,0].mean()
        z0=step*sign
        eyelets=[]
        for j in range(5):
            z=z0+.107-.011*j
            q=p[np.abs(p[:,2]-z)<.012]
            if not len(q):continue
            y=q[:,1].max()-.0007
            cx=.5*(q[:,0].min()+q[:,0].max())
            eyelets.append(np.array([[cx-.023,y,z],[cx+.023,y,z]]))
        for a,b in zip(eyelets,eyelets[1:]):
            for k in (0,1):
                tube([a[k],(a[k]+b[1-k])*.5+[0,.002,.0],b[1-k]],.0022,'766355' if i%2 else '4f443f',WOOL,5)
    save('Legs'+str(i),i)

def profile(points,y):
    runs=A(points)
    return np.array([np.interp(y,runs[:,0],col) for col in runs.T[1:]])
def shell(i):
    w=WIDTH[i]
    female=FEMALE[i]
    ink=col(PARKAS[i])
    trim=col(TRIMS[i])
    trim2=col('202129')
    bottom=[.68,.735,.613,.785,.682,.744][i]
    coat=[(bottom,.201,.137,-.011),(.804,.214,.153,-.014),(.858,.212,.158,-.016),
          (.944,.204,.149,-.009),(1.05,.178 if female else .195,.143,.0),
          (1.145,.179 if female else .196,.145,.004),(1.258,.201,.161,.011),
          (1.346,.222,.155,.014),(1.407,.228,.126,.008),(1.451,.165,.112,.006),(1.478,.083,.073,.0)]
    def cut(t,y):
        rx,rz,d=profile(coat,y)
        fold=.0042*sin(12*t+i+y*9)+.0032*cos(7*t+27*y+i)+.003*sin(5*t+y*47)
        slack=.0035*sin(t*4.54+47*y+i)
        quilt=.0
        if i in (0,3,4):
            quilt=.005*cos(58.*(y+.041*abs(sin(t))+.014*cos(4*t+i)))
        f=quilt+fold+slack
        lean=.008*sin(y*6+i)
        return np.array([(rx+f)*sin(t)*w+lean,y+.011*sin(3*t+y*18+i),d+(rz+f)*cos(t)])
    rows=[];colors=[]
    for y in np.linspace(bottom,1.478,54):
        line=[];dye=[]
        for t in np.arange(36)*TAU/36:
            p=cut(t,y)
            line.append(p)
            shade=(.89+.065*cos(t*3+i)+.075*sin(y*27+3*t)+.06*cos(y*36-7*t))
            color=ink
            if (i==5 and y>1.31) or (i==1 and y>1.32):
                color=ink*.74
                shade*=1.08
            elif (i==0 and 1.228<y<1.269):
                color=trim
            elif i==3 and y<.841:
                color=trim2
            dye.append(color*shade)
        rows.append(line);colors.append(dye)
    surf(rows,colors,COAT)
    for y in (bottom+.017,1.338):
        tube([cut(t,y)+[0,0,.001] for t in np.linspace(0,TAU,82)],.0024,ink*.56,COAT,5)
    # Sew front zip, double pockets, zipper pulls and shoulder seams along the shell.
    zipline=[cut(.0,y)+[0,0,.0025] for y in np.linspace(bottom+.008,1.443,62)]
    tube(zipline,.0067,trim2)
    tube(A(zipline)+[0,0,.0049],.0024,col('83776a'),METAL)
    for s in (-1,1):
        points=[cut(s*(.427+.343*t),.868+.159*t)+[s*.003,0,.003] for t in np.linspace(0,1,16)]
        tube(points,.0099,ink*.48)
        tube(A(points)+[s*.002,0,.008],.0042,trim2)
        q=points[-1]
        drop(q+[0,0,.009],(.008,.01,.004),'988679')
        tube([q+[0,0,.011],q+[s*.009,-.043,.013]],.0033,trim2)
        seam=[cut(s*(1.112-.033*cos(t*7)),.849+.503*t) for t in np.linspace(0,1,24)]
        tube(seam,.0027,ink*.48)
        if i in (1,3,5):
            line=[cut(s*(.156+.581*t),1.296-.042*t)+[s*.003,0,.004] for t in np.linspace(0,1,13)]
            tube(line,.0062,ink*.56)
            tube(A(line)+[.002*s,0,.004],.0032,trim*.63)
    # Hood folded onto the back and a detachable ribbed collar.
    if i in (0,2,3,5):
        h=[(1.158,.032,.011,-.146),(1.184,.079,.023,-.163),(1.227,.133,.035,-.173),
           (1.276,.163,.048,-.174),(1.345,.182,.057,-.159),(1.401,.186,.06,-.136),
           (1.461,.149,.041,-.131),(1.492,.12,.038,-.116),(1.49,.112,.024,-.1)]
        rows=[]; colors=[]
        for y,rx,rz,d in h:
            row=[]; dye=[]
            for t in np.arange(32)*TAU/32:
                row.append([w*rx*sin(t),y+.015*sin(2*t+i),d+(rz+.007*sin(6*t+y*14))*cos(t)])
                dye.append((ink if i!=5 else trim)*(.846+.081*cos(4*t+i)))
            rows.append(row);colors.append(dye)
        surf(rows,colors,COAT)
        tube([A(q[16])-[0.,0.,.003] for q in rows],.0035,trim2)
        tube(rows[-2]+[rows[-2][0]],.006,ink*.48)
    rows=[]; colors=[]
    band=col('d35519')
    for j in range(19):
        t=j/18.
        row=[]
        for a in np.arange(32)*TAU/32:
            r=.086+.062*sin(t*pi)**.61+.022*(1.-t)+.005*cos(7*t*pi+2*a)+.007*sin(2*a+i)
            depth=.098+.075*sin(t*pi)**.53+.019*(1.-t)+.006*cos(7*t*pi+2*a)
            row.append([r*sin(a),1.378+t*.116+.009*sin(2*a+i+t*4)-.012*max(0.,cos(a)),depth*cos(a)+.002])
        rows.append(row)
        colors.append([band if (j+2*i)%11<4 else trim2])
    surf(rows,colors,WOOL)
    tube(rows[-1]+[rows[-1][0]],.006,trim2,WOOL)
    if i in (0,1,3,4):
        for s in (-1,1):
            rows=[]; colors=[]
            for j in range(30):
                t=j/29.
                x=.061*s+.014*sin(t*4+i)
                y=1.046+t*.361+.049*s*(1.-t)
                z=.169+.022*sin(t*5+i)+.01*cos(t*4.)
                rows.append([[x+.045*sin(a),y,z+.007*cos(a)+.008*sin(3*a+9*t)] for a in np.arange(16)*TAU/16])
                colors.append([band if j%9<4 else trim2])
            surf(rows,colors,WOOL)
            for x,y,z in rows[0][:9]:
                tube([(x,y,z),(x+.007*s,y-.035,z+.004)],.0028,band,WOOL,5)
    save('Coat'+str(i),i)
def arm(i,forearm):
    ink=col(PARKAS[i])
    trim=col(TRIMS[i])
    rows=[];colors=[]
    for j in range(32):
        u=j/31.
        y=u*1.223-.114 if forearm else u*1.366-.245
        r=(.079-.026*u if forearm else .092-.02*u)*(.818+.182*WIDTH[i])
        if not forearm and j<6:r*=sqrt(max(.02,1.-((6.-j)/6.)**2))
        if forearm and j<3:r*=sqrt(max(.023,1.-((3.-j)/3.)**2))
        if j>29:r*=(.87 if j==30 else .42)
        row=[];dye=[]
        for a in np.arange(22)*TAU/22:
            fold=.0026*sin(38*u+2*a+i)+.0023*cos(9*a+8*u+i)
            fold+=.0044*sin(56*u-3*a)*(.5+.5*cos(u*pi*2))
            if i in (0,3,4):fold+=.004*sin(21*u+a)
            row.append([(r+fold)*sin(a),y,(r+fold)*cos(a)])
            color=ink
            if forearm and u>.833:color=col('1e222b')
            if not forearm:
                if i==5 and u<.42: color=trim
                if i in (0,3,5) and (.41<u<.46 or .49<u<.53):color=trim
            dye.append(color*(.936+fold*9+.052*cos(7*a+4*y)))
        rows.append(row);colors.append(dye)
    surf(rows,colors,COAT)
    tube([row[2] for row in rows],.0024,ink*.693)
    pos=(.216,1.399,0) if not forearm else (.285,1.108,.06)
    q=Quaternion((1,0,0),2.924 if not forearm else 2.67)
    obj=save(('Cuff' if forearm else 'Arm')+str(i),i,pos,q,.30)
    twin=obj.copy()
    bpy.context.scene.collection.objects.link(twin)
    twin.location.x+=2.*pos[0]

def hand(i,grip):
    color=col(['48352b','1d2332','705949','202430','3a2f28','211f25'][i])
    rows=[];dye=[]
    for y,x,z,d in [(-.019,.038,.03,-.013),(-.008,.041,.035,-.013),(.004,.043,.033,-.014),
                     (.013,.041,.032,-.017),(.03,.036,.023,-.026),(.051,.043,.021,-.031),
                     (.068,.046,.019,-.032),(.081,.042,.016,-.031),(.084,.003,.003,-.03)]:
        rows.append([[x*sin(a),y,d+z*cos(a)] for a in np.arange(18)*TAU/18])
        dye.append([col(TRIMS[i]) if -.001<y<.009 else color])
    surf(rows,dye,WOOL)
    for j in range(4):
        x=(j-1.5)*.0219
        length=[.056,.073,.079,.066][j]
        path=[(x,.062,-.031),(x,.076,-.032)]
        if grip:
            path.extend([(x,.088,-.024),(x,.093,-.012),(x,.093,.003),(x,.086,.016),
                         (x,.073,.022),(x,.062,.025),(x,.057,.024)])
        else:
            path.extend([(x*(1+t*.423),.076+length*t,-.032+.046*t*t) for t in np.linspace(.1,1.,7)])
        tube(path,[.01,.0124,.0124,.011,.0107,.0107,.01,.0098,.006],color*(.89+j*.048),WOOL,8)
        drop(path[-1],(.0084,.0084,.0076),color,WOOL,7,4)
        tube([(x*.8,.029,-.045),(x,.05,-.052),(x,.078,-.044)],.0014,color*1.37,WOOL,5)
    thumb=[(.019,.011,-.013),(.038,.022,-.011),(.047,.036,.005),(.045,.054,.021),(.038,.062,.027)]
    tube(thumb,[.016,.018,.014,.013,.011],color,WOOL,10)
    drop(thumb[-1],(.011,.013,.012),color,WOOL,8,4)
    q=Quaternion((1,0,0),2.67)
    save(('Grip' if grip else 'Palm')+str(i),i,(.28,.826,.201),q)

for i in range(6):
    human=sculpt(**{
        'caucasian-female-young':.92 if FEMALE[i] else 0.,
        'caucasian-male-young':[0,.47,0,.465,.26,.99][i],
        'caucasian-male-old':[0,.49,0,.46,.705,0][i],
        'mouth-open':[.153,.016,.047,.298,.012,.099][i],
        'mouth-corner-puller':.575+.23*cos(i),
        'mouth-upward-retraction':.264,
        'eyebrows-left-up':.114,'eyebrows-right-up':.122,
        'eye-left-slit':.125,'eye-right-slit':.125,
        'eye-left-closure':.052,'eye-right-closure':.052
    })
    head(i,human)
    trousers(i,human)
    shell(i)
    arm(i,False)
    arm(i,True)
    hand(i,False)
    hand(i,True)
from seating import create as chairs
chairs(surf,tube,drop,col,save)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(CACHE.parent/'gallery.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(ROOT/'memory/arena/gallery.glb'),export_format='GLB',export_animations=False,
    export_vertex_color='ACTIVE',export_skins=False,export_yup=True)
