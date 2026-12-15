"""Create the Opera forecourt ensemble in Blender 4.5.
Source geometry for facial features and hair comes from MakeHuman CC0.
Meshes use Y up and +Z forward while constructing. Export reverses X and Z.
Run art/stands/mh_assets.py once to cache the reference geometry.
"""
import bpy
import sys
import math
from math import sin,cos,pi
from pathlib import Path
from functools import lru_cache
import numpy as np
from mathutils import Vector
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"stands"))
sys.path.insert(0,str(Path(__file__).resolve().parent))
from mh_mesh import BASE, PACK, ROOT, asset, sculpt

if __name__=='__main__':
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
V,F,C,M,W=[],[],[],[],[]
zone="Body"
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
    W.extend([zone]*len(used))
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


# Outer garments follow the visual palette of the winter avenue.
PARKAS=['884138','2e3942','c7a582','495c50','695345','38536b']
TRIMS=['e4cba2','995647','673c40','cbab8d','656f76','c4897d']
FEMALE=[True,False,True,False,False,True]
WIDTH=[.86,1.055,.905,.99,1.064,.934]
HAIRCUT=['braid01','short04','bob02','short01','short04','ponytail01']
HAIR_TONE=['49312b','3c2a22','b8865d','221f22','716961','60331e']
def head(i,v,hat=None):
    female=FEMALE[i]
    age='middleage' if i in (1,4) else 'young'
    skin=skin_colors(age+'_caucasian_'+('female' if female else 'male')).copy()
    center=(BASE.joint(v,'l-eye')+BASE.joint(v,'r-eye'))*.5
    scale=A([.094*(1.025 if i in (1,5) else .99),.094,.094])
    def local(q):return (q-center)*scale+[0,.156,.101]
    body=local(v)
    body[:,0]*=[.95,1.04,1.026,.96,1.08,1.][i]
    if i==3: body[:,0]*=1.046
    # Keep the neck seam below the collar.
    faces=BASE.f[BASE.groups['body']]
    idx=faces[np.min(body[faces,1],axis=1)>-.017]
    x,y,z=body.T
    tone=[1.,.945,1.025,.892,.954,.924][i]
    skin=skin*tone
    if not female:
        stubble=np.clip((.118-y)*26.,0,.45)*np.clip((z-.024)*17.,0,1)
        stubble*=np.clip((abs(x)-.025)*105.+(.09-y)*108.,0,1)
        skin=skin*(1.-stubble[:,None]) + col(HAIR_TONE[i])*stubble[:,None]
    skin*=np.clip(.763+1.07*y,.69,.932)[:,None]
    cold=np.clip(1.-((abs(x)-.042)/.028)**2-((y-.131)/.026)**2,0.,1.)*np.clip((z-.024)*15,0.,1.)
    skin*=1.+cold[:,None]*A([.14,-.12,-.07])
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
    if i in (0,1,3,5):
        high=np.clip((hair[:,1]-.173)/.044,.0,1.)
        hair[:,0]*=1.-.18*high
        hair[:,2]*=1.-.324*high
        hair[:,1]-=.041*high
        hair[:,0]*=1.041
    pigment*=.935+.124*np.sin(71.*hair[:,1:2]+hair[:,0:1]*336.)
    if i==2:
        hair[:,1]-=.021*np.clip((hair[:,1]-.164)/.073,0.,1.)
        fringe=(1.-np.clip((np.abs(hair[:,0])-.022)/.042,0,1))*np.clip((hair[:,2]-.056)/.042,0,1)
        hair[:,1]+=.062*fringe
        hair[:,0]*=1.+.22*fringe
    if i==0:
        # A continuous low plait is modeled with each hat.
        use=source.f[hair[source.f,1].min(axis=1)>.086]
        append(hair,use,pigment,HAIR)
    else:
        append(hair,source.f,pigment,HAIR)
    if hat:
        hat()
    else:
        if i in (0,1,3,5):
            winter_hat(i)
        if i==0:
            braid(i)
        if i==2:beret(i)
    if i==4:
        for sign in (-1,1):
            path=[(sign*.034+.025*cos(t),.155+.016*sin(t),.12-.007*sign*cos(t)) for t in np.linspace(0,TAU,33)]
            tube(path,.0017,'39291e',METAL)
            tube([(sign*.058,.16,.11),(sign*.076,.156,.074),(sign*.078,.153,.013)],.002,'41372d',METAL)
        tube([(-.009,.157,.125),(0,.159,.129),(.009,.157,.125)],.0019,'41372d',METAL)
    if female:
        for s in (-1,1):drop((s*.073,.116,.016),(.0032,.005,.0032),'d6aa69')


def braid(i):
    global zone
    zone='Plait'
    # Keep the twist close to the scarf. The loose end is held at the chest.
    def place(t,a):
        r=.0125-.006*t
        z=-.077-.125*(1.-math.exp(-6.*t))+.021*t**3
        return [.045+.038*sin(2.94*t)+r*cos(31*t+a),.169-.353*t,z+r*sin(31*t+a)]
    for j in range(3):
        curve=[place(t,j*TAU/3.) for t in np.linspace(0,1,45)]
        tube(curve,np.linspace(.015,.008,45),col(HAIR_TONE[i])*(.85+j*.174),HAIR,7)
    tip=A(place(1.,1.))
    drop(tip,(.017,.009,.017),'cd6f37',WOOL)
    for j in range(8):
        tube([tip,tip+[.008*cos(j),-.028,.008*sin(j)],tip+[.019*cos(j),-.052,.019*sin(j)]],[.007,.009,.001],col(HAIR_TONE[i])*(1.12+.15*sin(j)),HAIR)
    zone='Head'
def profile(points,y):
    runs=A(points)
    return np.array([np.interp(y,runs[:,0],col) for col in runs.T[1:]])
def ring(center,rx,rz,r,ink,kind=COAT,N=32):
    tube([A(center)+[rx*sin(a),0,rz*cos(a)] for a in np.linspace(0,TAU,N+1)],r,ink,kind)
def section(points,color,mat=COAT,n=20):
    rows=[[[x+w*sin(a),y,z+d*cos(a)] for a in np.arange(n)*TAU/n] for x,y,z,w,d in points]
    surf(rows,color,mat)
def winter_hat(i):
    # Different silhouettes for the ribbed pillbox, watch cap and pompom.
    ink=col(['431e28','273036','944c41','706456','372f2b','d3c7b1'][i])
    tall=.018 if i==3 else .009 if i==5 else 0
    rows=[];colors=[]
    for y,rx,rz in [(.159,.091,.114),(.166,.101,.121),(.178,.102,.123),(.194,.103,.124),(.201,.101,.123),(.205,.095,.115),(.219,.096,.116),(.252,.09,.103),(.275,.077,.081),(.296,.043,.05),(.301,.005,.006)]:
        row=[]
        for a in np.arange(64)*TAU/64:
            h=max(.0,(y-.201)*10.)
            slack=.0015*sin(29*a)+.0023*cos(4*a+i+h*4)
            row.append([(rx+slack)*sin(a)+.008*h*sin(i),y+.031*cos(a)+.005*sin(a*2+i)+tall*h,(rz+slack)*cos(a)+.007-.047*h])
        rows.append(row);colors.append([ink*(1.15 if y<.202 else .91)])
    surf(rows,colors,WOOL)
    if i==5:
        drop((-.018,.319,-.052),(.042,.044,.042),ink*1.08,WOOL,21,13)
    for row in [rows[1],rows[4]]:
        tube(row+[row[0]],.0019,ink*.7,WOOL,5)
    if i in (0,1,3):
        q=rows[2][8]
        drop(q,(.012,.011,.009),'927042',SHOE,10,5)
        drop(A(q)+[.007,0,.005],(.005,.005,.005),'665036')
def beret(i):
    rows=[]
    for y,rx,rz,lean in [(.194,.094,.116,0),(.201,.106,.133,0),(.218,.127,.144,.014),(.238,.14,.151,.02),(.253,.135,.148,.029),(.265,.121,.137,.03),(.277,.073,.109,.024),(.284,.027,.039,.013),(.283,.003,.003,0)]:
        rows.append([[rx*sin(t)+lean,y-.028*sin(t)+.019*cos(t)+.004*sin(3*t),rz*cos(t)-.004] for t in np.arange(40)*TAU/40])
    surf(rows,'713638',WOOL)
    tube(rows[1]+[rows[1][0]],.006,'542526',WOOL)
    drop((.023,.289,-.003),(.008,.015,.008),'542526',WOOL)
def shoe(i,s):
    # Shared lasts for the moving pairs; the upper and welt are kept, but
    # only a few construction lines survive at the queue's viewing distance.
    import shoes
    global zone
    zone='Foot'+('L' if s>0 else 'R')
    visitor=(37,39,42,48,47,44)[i]
    boot=shoes.Boot(sys.modules[__name__],visitor,s)
    boot.hide=col(['693025','503124','432835','824b2c','382324','90705b'][i])
    boot.bottom(everyday=True)
    boot.upper()
    boot.stalk(15.65,1.5,boot.rim-.2,boot.trim)
    boot.stalk(16.35,1.5,boot.rim-.2,boot.trim)
    if i in (0,2):
        boot.strap(boot.rim-1.6,1.85)
        boot.stalk(9.,.1,boot.rim-.1,boot.trim*1.23)
    else:
        boot.toe_cap(137.)
        boot.backstay(10.47,boot.trim)
        if i==5:
            boot.band(boot.rim-2.67,boot.rim-.2,col('ceb489'),5.1,WOOL)
        for t in (5.64,6.83,8.52,10.48):
            for sign in (-1,1):
                line=[boot.q(t+1.13*u,(1.-2.*u)*2.21*sign,4.87+sin(pi*u)*(1.+sign))
                      for u in np.linspace(0,1,6)]
                boot.line(line,2.1,boot.thread if i in (3,5) else boot.hide*1.29,WOOL,4)
        if i==3:
            boot.band(3.2,3.54,boot.trim,1.74)
            boot.stay()

def trousers(i,s):
    global zone
    zone='Leg'+('L' if s>0 else 'R')
    ink=col(['342933','252c34','333139','3b465b','413a3b','3b4053'][i])
    cuff=[.19,.112,.292,.129,.114,.168][i]
    rows=[];shades=[]
    for y in np.linspace(cuff,.973,48):
        w,d=profile([(.09,.077,.081),(.16,.069,.077),(.3,.058,.068),(.42,.062,.073),(.505,.066,.079),(.625,.074,.082),(.818,.094,.106),(.928,.105,.119),(.973,.083,.101)],y)
        if i in (0,2,5):
            w*=.84;d*=.822
            cuff_height=[.238,.148,.345,.185,.154,.205][i]
            tighten=.674+.326*smooth(cuff_height-.024,cuff_height+.074,y)
            w*=tighten;d*=tighten
        blend=np.clip((y-.701)/.159,0.,1.)
        # Leave space for the lining when the padded jacket flexes.
        seat=smooth(.716,.869,y)
        w*=1.-.136*seat
        d*=1.-.169*seat
        row=[];pig=[]
        for a in np.arange(20)*TAU/20:
            wave=.00194*sin(21*y+7*a+i)+.0023*cos(6*y+4*a)
            knee=y-.471+.008*s
            crease=knee+.024*s*sin(a)+.008*cos(a)
            wave+=.0046*sin(82*crease+.74*s)*math.exp(-201.*knee*knee)*(.72-.56*cos(a))
            wave+=.0051*math.exp(-264.*knee*knee)*max(0.,cos(a))**4
            fold=y-cuff-.083
            if i in (0,2,5):fold=y-cuff_height-.079
            wave+=.0047*sin(79*fold+2.55*cos(a)+1.4*s)*math.exp(-217*fold*fold)
            center=s*(.098-.013*blend)
            z=.018*math.exp(-22*(y-.492)**2)-.012*blend
            row.append([center+(w+wave)*sin(a),y+.003*cos(a*3+9*y)+.011*cos(a)*math.exp(-14*(y-cuff)),z+(d+wave)*cos(a)])
            pigment=(.91+wave*10.4-.047*cos(a*2)+.052*sin(a*5+y*13))
            pig.append(ink*pigment)
        rows.append(row);shades.append(pig)
    surf(rows,shades,DENIM)
    tube([row[5 if s>0 else 15] for row in rows],.0018,ink*.72,DENIM,4)
    if i not in (0,2,5):
        tube(rows[0]+[rows[0][0]],.0026,ink*.66,DENIM,5)
        edge=A(rows[0])
        inner=(edge-[s*.098,0,0])*[.91,1.,.91]+[s*.098,0,0]
        surf([edge,inner,inner+[0,.015,0]],ink*.49,DENIM)
def coat(i):
    global zone
    zone='Coat'
    w=WIDTH[i]
    female=FEMALE[i]
    ink=col(PARKAS[i]);trim=col(TRIMS[i])
    bottom=[.538,.721,.51,.788,.59,.664][i]
    shape=[(bottom,.253 if i in (0,2,4) else .224,.185 if i in (0,2,4) else .158,-.006),(.826,.23 if i in (0,2,4) else .22,.16,-.009),(.943,.204,.149,-.009),
           (1.053,.168 if female else .195,.143,.0),(1.143,.179 if female else .196,.145,.004),
           (1.258,.187,.161,.011),(1.346,.202,.155,.014),(1.407,.204,.126,.008),
           (1.454,.162,.109,.006),(1.478,.083,.073,.0)]
    def cut(t,y,bias=.0):
        rx,rz,d=profile(shape,y)
        fold=.0038*sin(12*t+i+y*9)+.0031*cos(7*t+27*y+i)+.0023*sin(5*t+y*47)
        pleat=max(0.,(.943-y)*1.69)*sin(11*t+sin(7*y+i))*.013
        if i in (3,5):fold+=.009*cos(57.*(y+.041*abs(sin(t))+.014*cos(4*t+i)))
        fold+=.0052*cos(y*56+3*t+i)*math.exp(-104*(y-1.026)**2)
        if i==3:
            rz+=.004+.013*smooth(1.026,.851,y)
        f=fold+pleat+bias
        return np.array([(rx+f)*sin(t)*w,y+.006*sin(3*t+y*18+i),d+(rz+f)*cos(t)])
    rows=[];colors=[]
    for y in np.linspace(bottom,1.478,54):
        line=[];dye=[]
        for t in np.arange(36)*TAU/36:
            p=cut(t,y);line.append(p)
            shade=(.935+.047*cos(t*3+i)+.039*sin(y*27+3*t)+.042*cos(y*36-7*t))
            if i in (3,5):shade*=.911+.077*cos(57.*(y+.041*abs(sin(t))+.014*cos(4*t+i)))
            dye.append(ink*shade)
        rows.append(line);colors.append(dye)
    surf(rows,colors,COAT)
    hem=[cut(t,bottom+.003) for t in np.linspace(0,TAU,55)]
    tube(hem,.004,ink*.6)
    surf([rows[0],A(rows[0])*[.88,1,.88],A(rows[0])*[.88,1.12,.88]],ink*.49,COAT)
    for s in (-1,1):
        pocket=[cut(s*(.446+.346*t),.834+.151*t,.008) for t in np.linspace(0,1,16)]
        tube(pocket,.011,ink*.5)
        tube(A(pocket)+[s*.002,0,.005],.0078,ink*1.04)
        seam=[cut(s*1.206,y,.002) for y in np.linspace(bottom+.008,1.376,27)]
        tube(seam,.0027,ink*.625,COAT,4)
        if i in (0,1,2,4): # turned lapel
            rows=[]
            for y,inner,outer in [(1.074,.016,.027),(1.224,.043,.363),(1.307,.09,.612),(1.338,.111,.466),(1.359,.14,.654),(1.422,.24,.658),(1.447,.338,.521)]:
                rows.append([cut(s*(inner+(outer-inner)*.5*(1+sin(a))),y,.014+.008*cos(a)) for a in np.arange(16)*TAU/16])
            surf(rows,ink*(1.12 if i!=4 else .61),COAT)
            tube([q[4] for q in rows],.003,ink*.57)
    for y in ([.722,.821,.92,1.019,1.118,1.217] if i in (0,2,4) else [.858,.994,1.129,1.264]):
        for t in ([-.258,.258] if i in (2,4) else [.03]):
            p=cut(t,y,.015)
            drop(p,(.015,.015,.006),ink*.41,SHOE,14)
            drop(p+[0,0,.005],(.009,.009,.003),'826645' if i in (0,2) else ink*.6,METAL)
    line=[cut(-.065 if i in (0,2,4) else 0,y,.003) for y in np.linspace(bottom+.005,1.433,71)]
    tube(line,.004 if i in (0,2,4) else .008,ink*.48)
    if i in (1,3,5):tube(A(line)+[.0,.0,.008],.0024,'958269',METAL)
    if i in (0,2):
        paths=[]
        for y in [1.01,1.05]:
            paths.append([cut(a,y,.013) for a in np.arange(48)*TAU/48])
        surf(paths,ink*.817,COAT)
        for q in paths:tube(q+[q[0]],.0021,ink*.561)
        p=cut(-.102,1.03,.024)
        tube([p+v for v in A([[-.034,-.021,0],[.033,-.021,0],[.033,.021,0],[-.034,.021,0],[-.034,-.021,0]])],.0042,'927545',METAL)
    if i in (3,5):
        h=[(1.158,.032,.011,-.146),(1.184,.079,.023,-.163),(1.227,.133,.035,-.173),
           (1.276,.163,.048,-.174),(1.345,.182,.057,-.159),(1.401,.186,.06,-.136),
           (1.46,.149,.041,-.131),(1.492,.12,.038,-.116),(1.49,.112,.024,-.1)]
        rows=[[[w*rx*sin(t),y+.015*sin(2*t+i),d+(rz+.007*sin(6*t+y*14))*cos(t)] for t in np.arange(32)*TAU/32] for y,rx,rz,d in h]
        surf(rows,ink*.96,COAT)
        tube(rows[-2]+[rows[-2][0]],.006,ink*.53)
    # Rolled muffler, different widths and stitch rhythms, with short twisted ends.
    rows=[];colors=[]
    for j in range(19):
        t=j/18.
        row=[]
        for a in np.arange(32)*TAU/32:
            r=.083+.06*sin(t*pi)**.61+.022*(1.-t)+.005*cos(7*t*pi+2*a)+.007*sin(2*a+i)
            depth=.086+.08*sin(t*pi)**.53+.019*(1.-t)+.006*cos(7*t*pi+2*a)
            row.append([r*sin(a),1.378+t*.133+.012*sin(2*a+i+t*4)-.012*max(0.,cos(a)),depth*cos(a)+.002])
        rows.append(row);colors.append([trim*(.82+.13*cos(t*18+i))])
    surf(rows,colors,WOOL)
    tube(rows[-1]+[rows[-1][0]],.006,trim*.73,WOOL)
    if i in (0,1,4,5):
        for s in (-1,1):
            rows=[]; colors=[]
            for j in range(24):
                t=j/23.;a=s*(.45-.175*t)+.116*sin(i+t*3.)
                y=.984+.451*t+.052*s*(1.-t)
                p=cut(a,y,.069+.007*cos(t*5.+i))
                p[0]*=.925
                p[2]=.199+.012*sin(t*4.44+i)+.018*sin(t*3.)
                # The last folds disappear inside the cowl, above the coat lapels.
                tip=smooth(.854,1.,t)
                p[0]*=1.-.49*tip
                p[2]*=1.-.45*tip
                rows.append([p+[.044*sin(v),.008*sin(v*2),.009*cos(v)+.012*sin(3*v+6*t)] for v in np.arange(16)*TAU/16])
                colors.append([trim*(.66 if j in [1,3] else .92)])
            surf(rows,colors,WOOL)
            for x,y,z in rows[0][4:13]:
                tube([(x,y,z),(x+.007*s,y-.035,z+.004)],.0024,trim,WOOL,4)
    if i in (0,2,3,5):bag(i,cut)
def bag(i,cut):
    global zone
    ink=col(['473126','222222','623730','3b2921','424241','532d28'][i])
    # Shoulder strap crossing the breast and back.
    zone='Coat'
    strap=A([(.24,.899,.079),(.208,.977,.12),(.165,1.058,.15),(.135,1.154,.196),(.074,1.242,.174),(-.038,1.327,.184),(-.123,1.423,.099),(-.133,1.449,.012),(-.138,1.436,-.139),(-.046,1.343,-.253),(.043,1.261,-.229),(.108,1.143,-.163),(.189,.996,-.128),(.234,.906,-.074)])
    if i in (0,5):
        strap[2]=(.166,1.058,.1)
        strap[3]=(.108,1.154,.143)
        strap[4]=(.018,1.242,.156)
        strap[5]=(-.028,1.327,.164)
    if i==2:
        strap[3]=(.134,1.154,.187)
        strap[4]=(.071,1.242,.208)
        strap[5]=(-.053,1.327,.211)
        strap[6]=(-.128,1.408,.128)
    # Lay the strap over the back and shoulder (under the hood), then
    # follow the lapel instead of crossing open air over the waist.
    strap[7]=(-.126,1.441,.012)
    strap[8]=(-.128,1.407,-.094)
    strap[9]=(-.046,1.338,-.154)
    strap[10]=(.043,1.26,-.161)
    strap[11]=(.108,1.143,-.126)
    strap[12]=(.189,.996,-.066)
    strap[13]=(.229,.891,-.089)
    paths=[]
    for j in range(len(strap)-1):
        for t in (0.,.25,.5,.75):
            x,y,z=strap[j]*(1.-t)+strap[j+1]*t
            if 1<=j<6 or 8<=j<12:
                radius=cut(pi*.5,y)[0]
                a=math.asin(max(-1.,min(1.,x/radius)))
                front=j<6
                seam=.016 if front and 1.17<y<1.416 else .009
                pos=cut(a if front else pi-a,y,seam)
                z=pos[2]
            paths.append([x,y,z])
    strap=A(paths+[strap[-1]])
    tube(strap,.011,ink,SHOE,8)
    tube(strap+[.007,.003,0],.003,ink*1.51,SHOE)
    zone='Bag'
    section([(.227,.668,.015,.041,.096),(.229,.681,.015,.053,.133),(.226,.845,.018,.052,.153),(.229,.891,.018,.047,.142),(.227,.905,.018,.016,.129),(.226,.902,.018,.003,.121)],ink,SHOE,20)
    section([(.26,.776,.017,.024,.105),(.261,.795,.017,.024,.126),(.247,.868,.017,.032,.136),(.236,.91,.017,.03,.127)],ink*1.174,SHOE,22)
    # Piping, turned pocket flap and a clasp over a narrow strap.
    ring((.229,.683,.015),.053,.133,.0034,ink*1.36,SHOE,24)
    for y,width,c in ((.779,.0037,.78),(.785,.0012,1.66)):
        tube([(.261+.025*sin(a),y-.006*sin(a),.017+.115*cos(a)) for a in np.linspace(0,pi,19)],width,ink*c,SHOE,5)
    for a in (.22,.61,2.52,2.92):
        tube([(.227+.053*sin(a),.684,.015+.132*cos(a)),(.228+.054*sin(a),.739,.016+.142*cos(a)),(.226+.053*sin(a),.844,.018+.154*cos(a))],.0023,ink*1.56,SHOE,5)
    clasp=A([(.281,.740,.018),(.288,.777,.018),(.287,.806,.018),(.278,.86,.018),(.269,.89,.018)])
    tube(clasp,.013,ink*.86,SHOE,8)
    for side in (-1,1):
        tube(clasp+[.008,0,side*.008],.0016,ink*1.57,SHOE,4)
    drop((.301,.788,.018),(.007,.017,.017),'bd9766',METAL,n=16)
    tube([(.306,.788+.012*sin(t),.018+.012*cos(t)) for t in np.linspace(0,TAU,21)],.0019,'7b5947',METAL,5)
    drop((.308,.788,.018),(.004,.006,.006),'dab077',METAL)
    for z in (-.11,.146):
        drop((.244,.881,z),(.011,.013,.011),'a58b60',METAL)
def arm(i,s):
    global zone
    tag='L' if s>0 else 'R'
    zone='Arm'+tag
    ink=col(PARKAS[i]);dark=ink*.68
    rows=[];colors=[]
    for t in np.linspace(0.,1.,44):
        y=1.428-.618*t
        cx=s*(.16+.124*min(1.,t*1.4)-.014*t)
        cz=.079*t
        r=np.interp(t,[0,.035,.111,.32,.49,.59,.81,.97,1],[.014,.054,.084,.077,.07,.068,.059,.059,.056])*(.924 if FEMALE[i] else 1.)
        row=[];pig=[]
        for a in np.arange(21)*TAU/21:
            fold=.0031*sin(43*t+2*a+i)+.0023*cos(9*a+8*t+i)
            fold+=.0041*sin(65*t-3*a)*(.5+.5*cos(t*pi*4))
            if i in (3,5):fold+=.004*sin(31*t+a)
            row.append([cx+(r+fold)*sin(a),y,cz+(r+fold)*cos(a)])
            pig.append((ink if t<.952 else dark)*(.959+fold*9+.044*cos(7*a+4*y)))
        rows.append(row);colors.append(pig)
    surf(rows,colors,COAT)
    tube([row[5 if s>0 else 16] for row in rows],.0024,ink*.67)
    ring((s*.27,.848,.075),.061,.062,.0031,dark)
    ring((s*.27,.813,.078),.06,.062,.0036,ink*1.16)
    drop((s*.329,.832,.083),(.005,.011,.011),'544035')
    zone='Palm'+tag
    glove=col(['59303b','3e2e27','542c38','25242b','382b25','ccaf96'][i])
    section([(s*.27,.715,.091,.0001,.0001),(s*.27,.72,.091,.023,.03),(s*.27,.742,.087,.032,.045),(s*.27,.781,.081,.037,.049),(s*.27,.812,.079,.032,.039),(s*.27,.835,.078,.042,.044),(s*.27,.87,.076,.044,.042)],glove,WOOL,16)
    thumb=[(s*.263,.794,.103),(s*.252,.785,.128),(s*.244,.766,.135),(s*.24,.751,.12)]
    tube(thumb,[.016,.02,.018,.011],glove,WOOL,10)
    drop(thumb[-1],(.013,.014,.013),glove,WOOL)
    for y in (.806,.812,.818):ring((s*.27,y,.08),.039,.044,.0021,glove*1.32,WOOL,18)
    tube([(s*.3,.79,.112),(s*.298,.747,.119),(s*.278,.723,.112),(s*.276,.718,.085),(s*.289,.742,.047),(s*.291,.776,.047)],.0019,glove*1.28,WOOL,5)
def smooth(lo,hi,t):
    v=np.clip((t-lo)/(hi-lo),0.,1.)
    return v*v*(3.-2.*v)
def export_person(index,look=None):
    bones={'Hips':((0,.93,0),None),'Chest':((0,1.046,0),'Hips'),'Head':((0,1.46,0),'Chest'),'Bag':((.227,.9,.03),'Chest')}
    for s,k in ((1,'L'),(-1,'R')):
        bones.update({'Thigh'+k:((s*.098,.904,0),'Hips'),'Calf'+k:((s*.098,.483,.019),'Thigh'+k),
            'Foot'+k:((s*.098,.09,0),'Calf'+k),'Upper'+k:((s*.205,1.399,0),'Chest'),
            'Lower'+k:((s*.255,1.1,.041),'Upper'+k),'Palm'+k:((s*.27,.817,.079),'Lower'+k)})
    if look:
        bones.update({'Scarf':((0,1.396,.146),'Chest'),'Skirt':((0,.932,0),'Hips')})
        if look.guest in (42,48,54,69):
            bones['Fringe']=((0,1.246,.212),'Scarf')
        if look.guest==42:
            bones['Plait']=((.056,1.555,-.143),'Head')
    order=list(bones)
    allv=A(V)
    attr=A(M)
    mask=A(W)
    face=(mask=='Head')|(mask=='Plait')
    allv[face,1]+=1.46
    x,y,z=allv.T
    weights=np.zeros([len(M),len(order)])
    def influence(bone,weight,zone):
        weights[:,order.index(bone)]+=weight*(mask==zone)
    influence('Head',1,'Head')
    influence('Bag',1,'Bag')
    if 'Fringe' in bones:
        tip=smooth(1.324,1.167,y)
        influence('Scarf',1.-tip,'Scarf')
        influence('Fringe',tip,'Scarf')
    if 'Plait' in bones:
        braid=smooth(1.596,1.486,y)
        influence('Head',1.-braid,'Plait')
        influence('Plait',braid,'Plait')
    elif index==0:
        braid=smooth(1.606,1.386,y)
        influence('Head',1.-braid,'Plait')
        influence('Chest',braid,'Plait')
    shoulder=smooth(.888,1.208,y)
    influence('Chest',shoulder,'Coat')
    lower=smooth(.953,.674,y)
    lower=lower*(1.-shoulder)*(.93 if index in (0,2,4) else .32)
    if look:
        # Keep the seam at the waist, let a tailored hem lag the thighs.
        lower=smooth(.944,.652,y)*(1.-shoulder)*look.carry
        fly=smooth(.822,.405,y)*(1.-lower)*.84
        influence('Skirt',fly,'Coat')
        influence('Hips',1.-shoulder-lower-fly,'Coat')
    else:
        influence('Hips',1.-shoulder-lower,'Coat')
    for s,k in ((1,'L'),(-1,'R')):
        influence('Thigh'+k,lower*smooth(-.077,.077,s*x),'Coat')
        high=[.238,.148,.345,.185,.154,.205][index]
        boot=smooth(.099,min(high,.207),y)*.946
        if look:
            if look.tucked:
                boot = smooth(.102,min(.212,look.boot),y)*.95
            else:
                boot = smooth(.094,max(.130,min(.16,look.boot)),y)*.9
        influence('Foot'+k,1.-boot,'Foot'+k)
        influence('Calf'+k,boot,'Foot'+k)
        influence('Palm'+k,1.,'Palm'+k)
        bend=smooth(.368,.594,y) if look else smooth(.404,.576,y)
        waist=smooth(.788,.947,y)
        ankles=smooth(.189,.096,y)*(.4 if index in (0,2,5) else 1.)
        if look:
            ankles=smooth(.214,.083,y)*.4 if look.tucked else 1.-smooth(.096,max(.134,min(.163,look.boot)),y)*.97
            if not look.tucked:
                ankles*=1.-smooth(.17,.24,y)
        influence('Thigh'+k,bend-waist,'Leg'+k)
        influence('Calf'+k,1.-bend-ankles,'Leg'+k)
        influence('Foot'+k,ankles,'Leg'+k)
        influence('Hips',waist,'Leg'+k)
        elbow=smooth(1.039,1.173,y)
        cuff=smooth(.86,.803,y) if look else smooth(.881,.807,y)
        top=smooth(1.342,1.484,y)*.43
        influence('Chest',top,'Arm'+k)
        influence('Upper'+k,elbow-top,'Arm'+k)
        influence('Lower'+k,1-elbow-cuff,'Arm'+k)
        influence('Palm'+k,cuff,'Arm'+k)
    assert np.abs(weights.sum(1)-1.).max()<.0001
    def coords(v):return (-v[0],v[2],v[1])
    if look:index=look.guest
    rig=bpy.data.armatures.new('Pedestrian'+str(index))
    arm=bpy.data.objects.new('Winter'+str(index),rig)
    bpy.context.scene.collection.objects.link(arm)
    bpy.context.view_layer.objects.active=arm
    bpy.ops.object.mode_set(mode='EDIT')
    for name,(pt,parent) in bones.items():
        bone=rig.edit_bones.new(name)
        bone.head=coords(pt)
        bone.tail=bone.head+Vector((0.,0.,.085))
        if parent:bone.parent=rig.edit_bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    arm.data.display_type='STICK'
    mesh=bpy.data.meshes.new('Person'+str(index))
    mesh.from_pydata((allv[:,[0,2,1]]*[-1.,1.,1.]).tolist(),[],F)
    mesh.polygons.foreach_set('use_smooth',np.ones(len(F),dtype=bool))
    colors=mesh.color_attributes.new(name='Pigment',type='BYTE_COLOR',domain='POINT')
    pigment=np.clip(A(C),0,1)
    if '--fitting' not in sys.argv:
        import drape
        shadow=drape.shade(mesh,pigment,attr)
        pigment=shadow if look else .66*shadow+.34*pigment
    data=np.c_[pigment,np.ones(len(V))].astype(np.float32)
    colors.data.foreach_set('color_srgb',data.ravel())
    mesh.color_attributes.active_color=colors
    uv=mesh.uv_layers.new(name='SurfaceGroup')
    ids=np.empty(len(mesh.loops),dtype=np.int32)
    mesh.loops.foreach_get('vertex_index',ids)
    # Secondary coordinate holds the local eyelid weight in the face.
    blink=np.where(face & (attr==SKIN),np.clip(1.-np.hypot((abs(x)-.03)/.027,(y-1.615)/.019)**2,0.,1.)*smooth(.042,.077,z),0.)
    blink=np.where(blink!=0.,.5+.5*blink*np.clip((1.615-y)*84.,-1.,1.),.5)
    # UV and UV2 together encode the full rest position of a garment.
    blink=np.where(np.isin(attr,[WOOL,COAT,DENIM,SHOE,8]),.5+z,blink)
    uvs=np.c_[attr[ids]/8.,1.-blink[ids]].astype(np.float32)
    uv.data.foreach_set('uv',uvs.ravel())
    yarn=mesh.uv_layers.new(name='ClothCoordinates')
    textile=np.c_[x+.462*z,1.-y-.294*z].astype(np.float32)
    yarn.data.foreach_set('uv',textile[ids].ravel())
    mesh.materials.append(MATERIAL)
    mesh.update()
    obj=bpy.data.objects.new(mesh.name,mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent=arm
    arm.location.x=(index-2.5)*.95
    obj.modifiers.new(name='Articulation',type='ARMATURE').object=arm
    for j,key in enumerate(order):
        group=obj.vertex_groups.new(name=key)
        unique=np.round(weights[:,j]*255).astype(int)
        for k in np.unique(unique):
            if k:group.add(np.flatnonzero(unique==k).tolist(),k/255.,'REPLACE')
    print(obj.name,len(mesh.vertices),'vertices',len(mesh.polygons),'faces')
    V.clear(); F.clear(); C.clear(); M.clear(); W.clear()
if __name__=='__main__':
    for i in range(6):
        human=sculpt(**{
            'caucasian-female-young':[.93,0.,.87,0.,0.,.97][i],
            'caucasian-male-young':[0,.59,0,.92,.16,0][i],
            'caucasian-male-old':[0,.38,0,.021,.78,0][i],
            'mouth-open':[.058,.01,.025,.048,.014,.026][i],
            'mouth-corner-puller':.294+.156*cos(i),
            'mouth-upward-retraction':.145,
            'eyebrows-left-up':.104,'eyebrows-right-up':.085,
            'eye-left-slit':.108,'eye-right-slit':.098,
            'eye-left-closure':.04,'eye-right-closure':.04
        })
        zone='Head';head(i,human)
        coat(i)
        for s in (-1,1):
            trousers(i,s);shoe(i,s);arm(i,s)
        export_person(i)
    # A reduced bind mesh really cuts skinning work on GL Compatibility.
    # Merely trimming the render index buffer leaves all vertices to pose.
    # Both meshes are exported under the same skin, including named binds.
    for i in range(6):
        hero=bpy.data.objects[f'Person{i}']
        far=hero.copy()
        far.data=hero.data.copy()
        far.name=far.data.name=f'Distant{i}'
        bpy.context.scene.collection.objects.link(far)
        bpy.context.view_layer.objects.active=far
        modifier=far.modifiers.new(name='Distance', type='DECIMATE')
        modifier.ratio=.129
        bpy.ops.object.modifier_move_to_index(modifier=modifier.name,index=0)
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        print(far.name,len(far.data.vertices),'vertices',len(far.data.polygons),'faces')
    out=ROOT/'build/wardrobe'
    out.mkdir(parents=True,exist_ok=True)
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(out/'people.blend'),compress=True)
    if '--fitting' in sys.argv:
        sys.exit(0)
    bpy.ops.export_scene.gltf(filepath=str(ROOT/'memory/opera/patrons/people.glb'),export_format='GLB',export_animations=False,
        export_vertex_color='ACTIVE',export_skins=True,export_yup=True)
