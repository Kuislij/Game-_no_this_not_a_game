"""Generate seated patrons, players and articulated ballet costumes for the opera.
Run fetch_people.py once, then use bpy 4.5 and NumPy to build the company.
Coordinates in mm, Y up, face towards +Z.
Uses CC0 MakeHuman body topology, morphology, hair, eyes, skin and tailored suits. See docs/OPERA.md.
"""
from pathlib import Path
from math import sin, cos, pi, sqrt, exp
import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
A = lambda p: np.asarray(p, dtype=float)
def unit(v):
    return v / max(1e-10, np.linalg.norm(v))

def col(c):
    if isinstance(c, str):
        return A(list(bytes.fromhex(c)))/255.0
    return A(c)

V,F,C = [],[],[]
def surface(rows, dye, flip=False):
    """Connect successive closed rings. Angular order is from front to right."""
    n = len(rows[0])
    offset = len(V)
    for k,row in enumerate(rows):
        for j,p in enumerate(row):
            V.append(p)
            C.append(col(dye(k, j, p) if callable(dye) else dye))
            if k:
                a = offset+(k-1)*n+j
                b = offset+(k-1)*n+(j+1)%n
                f = [a,b,b+n,a+n]
                F.append(f[::-1] if flip else f)

def loft(profile,dye,n=12,x0=0,z0=0,mod=None):
    rows = []
    for k,(y,rx,rz,*offs) in enumerate(profile):
        z = z0+(offs or [0])[0]
        x = x0+(offs[1] if len(offs)>1 else 0)
        row=[]
        for i in range(n):
            t=2*pi*i/n
            p=A([x+rx*sin(t), y, z+rz*cos(t)])
            if mod:
                p=mod(t,k,p)
            row.append(p)
        rows.append(row)
    surface(rows,dye)

def drop(p,r,dye,n=8,m=5):
    x,y,z=p
    u,v,w=r
    loft([(y-v*cos(pi*j/m),max(.05,u*sin(pi*j/m)),max(.05,w*sin(pi*j/m))) for j in range(m+1)],dye,n,x,z)

def tube(points,radii,dye,n=7):
    points=A(points)
    rows=[]
    for i,p in enumerate(points):
        direction=unit(points[min(i+1,len(points)-1)]-points[max(0,i-1)])
        if i==0:
            up = A([0,1,0] if abs(direction[1])<.9 else [0,0,1])
        across = unit(np.cross(direction,up))
        up = unit(np.cross(across,direction))
        rows.append([p+radii[i]*(cos(pi*2*j/n)*up+sin(pi*2*j/n)*across) for j in range(n)])
    surface(rows,dye)

def save(name):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata((A(V)[:,[0,2,1]]*A([.001,-.001,.001])).tolist(),[],F)
    mesh.update()
    mesh.polygons.foreach_set('use_smooth',np.ones(len(F),dtype=bool))
    colors=mesh.color_attributes.new(name='Dye',type='BYTE_COLOR',domain='POINT')
    data=np.c_[np.clip(A(C),0,1),np.ones(len(V))].astype(np.float32)
    colors.data.foreach_set('color_srgb',data.ravel())
    mesh.color_attributes.active_color=colors
    mesh.materials.append(material)
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.scene.collection.objects.link(obj)
    V.clear()
    F.clear()
    C.clear()

skin=['e7ab87','b77e61','f3bf97','d19b78','e4ad85','eab68c','b68264','f1b08a']
hair=['38241f','251b21','99754f','817d7b','4a261e','66382c','1e171a','665046']
cloth=['29424a','252332','682643','393946','354a52','86443b','181d28','372735']
trim=['a28f68','778096','d3a883','8c8885','ac907f','cd9e62','9c9794','a07c87']
cream=col('f5e4ce')
gold=col('e8b465')
dark=col('241528')
# CC0 source meshes are read outside the Godot project import path.
import sys
from functools import lru_cache
from mathutils import Vector
sys.path.insert(0,str(ROOT/'art/stands'))
from mh_mesh import BASE, PACK, asset, sculpt

@lru_cache(None)
def character(id):
    female=id in (0,2,4,5,7)
    weights={'caucasian-female-young' if female else 'caucasian-male-young':
             [.92,.91,.65,.14,.81,.76,.61,.955][id],
             'mouth-corner-puller':[.16,.035,.15,.02,.12,.19,.06,.22][id],
             'eyebrows-right-up':.055*(id%3),'eyebrows-left-up':.043*(id%3)}
    if id==3:weights['caucasian-male-old']=.71
    v=sculpt(**weights)
    # Independent jaw width, cheekbones and cranial proportions.
    e=BASE.joint(v,'l-eye')
    r=np.clip((v[:,1]-e[1]+1.5)/.43,0.,1.)
    v[:,0]*=1.+r*np.interp(v[:,1]-e[1],[-1.,-.24,.76],
        [[-.068,.01,.03],[.061,.026,.01],[.01,-.032,-.029],[.03,.026,.02],
         [.027,.05,.028],[-.037,-.01,-.03],[.11,.04,.05],[.02,-.018,.02]][id])
    return v

@lru_cache(None)
def complexion(id):
    sex='female' if id in [0,2,4,5,7] else 'male'
    age='middleage' if id==3 else 'young'
    skin=BASE.dye(PACK/f'skins/{age}_caucasian_{sex}/{age}_lightskinned_{sex}_diffuse.png')[:,:3]
    tint=A([[1.03,.971,.929],[.842,.736,.674],[1.,.98,.93],[1.,.93,.89],
       [1.,.91,.833],[1.,.866,.786],[.719,.562,.455],[.893,.795,.71]][id])
    return skin*tint

def insert(points,faces,dye,ratio=1.):
    """Append one clothing or anatomy layer, preserving its sculpt and its colors.
    The house seats use reduced geometry. The stage and orchestra use finer detail.
    """
    ix,remap=np.unique(np.asarray(faces).ravel(),return_inverse=True)
    vv=A(points)[ix]
    ff=remap.reshape(faces.shape)
    cc=np.broadcast_to(A(dye),(len(points),3))[ix]
    start=len(V)
    if ratio<1.:
        mesh=bpy.data.meshes.new('Reduction')
        mesh.from_pydata((vv*.001).tolist(),[],ff.tolist())
        mesh.update()
        attr=mesh.color_attributes.new(name='Base',type='BYTE_COLOR',domain='POINT')
        attr.data.foreach_set('color_srgb',np.c_[cc,np.ones(len(vv))].astype(np.float32).ravel())
        obj=bpy.data.objects.new('Reduction',mesh)
        bpy.context.scene.collection.objects.link(obj)
        mod=obj.modifiers.new('Preserve profile','DECIMATE')
        mod.ratio=ratio
        mod.use_collapse_triangulate=True
        dg=bpy.context.evaluated_depsgraph_get()
        evalobj=obj.evaluated_get(dg)
        reduced=evalobj.to_mesh()
        vv=np.empty(len(reduced.vertices)*3,dtype=np.float32)
        reduced.vertices.foreach_get('co',vv)
        vv=vv.reshape(-1,3)*1000.
        colors=np.empty((len(vv),4),dtype=np.float32)
        reduced.color_attributes['Base'].data.foreach_get('color_srgb',colors.ravel())
        cc=colors[:,:3]
        ff=np.empty(len(reduced.polygons)*3,dtype=np.int32)
        reduced.loops.foreach_get('vertex_index',ff)
        ff=ff.reshape(-1,3)
        evalobj.to_mesh_clear()
        bpy.data.objects.remove(obj,do_unlink=True)
        bpy.data.meshes.remove(mesh)
    V.extend(vv)
    C.extend(cc)
    F.extend((ff+start).tolist())

@lru_cache(None)
def part(group,name):
    model=asset(f'{group}/{name}/{name}.obj')
    png=model.path.with_name(f'{name}_diffuse.png')
    dye=model.dye(png) if png.is_file() else None
    return model,dye

def skin_faces(coords,mask):
    f=BASE.f[BASE.groups['body']]
    return f[np.all(mask[f],axis=1)]

def head(id,stage=False):
    v=character(id)
    eye=BASE.joint(v,'l-eye')
    origin=A([0,eye[1],eye[2]-.709])
    # Match the jaw line to the collar without an independent neck cylinder.
    rel=(v-origin)*100.
    rel[:,2]+=np.clip((-rel[:,1]-112.)/50,0.,1.)*7.
    tone=complexion(id)
    if stage:
        # A continuous face, neck and collarbone surface bends below the jaw.
        hip=BASE.joint(v,'l-upper-leg')
        scale=629./(eye[1]-hip[1])
        rel=blend(rel,(v-origin)*scale,(-rel[:,1]-103.)/64.)
        region=(rel[:,1]>-270.)&(abs(rel[:,0])<154.)
        narrow=np.clip((-rel[:,1]-190.)/49.,0.,1.)
        rel[:,2]=(rel[:,2]+15.)*(1.-narrow*.38)-15.
        rel[:,0]*=1.-narrow*.12
    else:
        region=(rel[:,1]>-145.)&(np.abs(rel[:,0])<86.)
        taper=np.clip((-rel[:,1]-81.)/53.,0.,1.)*np.clip((55.-rel[:,2])/43.,0.,1.)
        rel[:,0]*=1.-.39*taper
        rel[:,2]=-29.+(rel[:,2]+29.)*(1.-.49*taper)
        loft([(-169,32,31,-22),(-143,36,35,-22),(-115,37,35,-24),(-90,36,35,-26)],
             col(skin[id])*.72,12)
    shadow=.91+.09*np.clip((rel[:,1]+149)/70.,0.,1.)
    shade=(complexion(0) if stage else tone)*shadow[:,None]
    # Hair cards have cutouts, so the scalp below each parting also carries hair pigment.
    hairline=56.-57.*np.clip((abs(rel[:,0])-39.)/23.,0.,1.)-100.*np.clip((25.-rel[:,2])/45.,0.,1.)
    scalp=(np.clip((rel[:,1]-hairline)/16.,0.,1.)*np.clip((rel[:,1]+88.)/42.,0.,1.))[:,None]
    shade=shade*(1.-scalp)+scalp*col(hair[id])*.87
    if stage:
        # Stage makeup, a little extra definition under the footlights.
        blush=np.exp(-((np.abs(rel[:,0])-39)/19)**2-((rel[:,1]+27)/16)**2)
        lip=np.exp(-((rel[:,1]+54)/8)**2-(rel[:,0]/21)**4)
        shade*=A([.994,.958,.991])-blush[:,None]*A([.0,.085,.064])-lip[:,None]*A([.11,.49,.37])
    insert(rel,skin_faces(v,region),shade,1. if stage else .123)
    eyeballs,_=part('eyes','low-poly')
    eyes=(eyeballs.fit(v)-origin)*100.
    insert(eyes,eyeballs.f,col('dbcabc'))
    for s in (-1,1):
        half=eyes[eyes[:,0]*s>0]
        centre=(half.min(0)+half.max(0))*.5
        centre[2]=half[:,2].max()-.62
        centre[1]+=.8 if stage else 1.5
        iris=col(['474637','4d372c','536976','44534c','665942','4a393a','2e3439','6a7c7b'][id])
        drop(centre,(5.94,5.84,1.61),iris,10 if stage else 6,5 if stage else 3)
        drop(centre+A([-.19,0,1.31]),(3.43,3.54,.87),'18181f',8 if stage else 5,4 if stage else 3)
        if stage:
            drop(centre+A([-1.83,1.74,2.1]),(.97,.98,.44),'fff8df',7,4)
        if id in [0,2,4,5,7]:
            drop((73*s,-45,-6),(4,7,5),gold,7,4)
            drop((74*s,-54,-6),(4,8,4),cream,7,4)
    brow,_=part('eyebrows','eyebrow001' if id%2 else 'eyebrow006')
    locks=col(hair[id])
    insert((brow.fit(v)-origin)*100.,brow.f,locks*.76,.69)
    style=['ponytail01','short04','bob02','short02','braid01','bob02','short01','ponytail01'][id]
    if stage:style='ponytail01'
    wig,dye=part('hair',style)
    locks3=(wig.fit(v)-origin)*100.
    # Roll the long hair up into a chignon for the ballerina.
    if stage:
        lower=(locks3[:,2]<-66)&(locks3[:,1]<61)
        locks3[lower,1]=61+(61-locks3[lower,1])*.103
        locks3[lower,2]=(locks3[lower,2]+91)*.44-91
    if style=='bob02':
        bang=np.clip((locks3[:,2]-42.)/32.,0.,1.)*np.clip((65.-abs(locks3[:,0]))/23.,0.,1.)
        locks3[:,1]+=bang*np.clip(39.-locks3[:,1],0.,89.)
    if id==5:
        locks3[:,0]*=-1.082
        locks3[:,1]-=np.clip((-locks3[:,1]+12.)*.477,0.,64.)
    tint=locks*(.57+1.81*dye[:,:3].mean(axis=1,keepdims=True))*A([1.,.971,.968])
    insert(locks3,wig.f[:,::-1] if id==5 else wig.f,tint,1. if stage else .204)
    if stage:
        radius=48.
        drop((0,72,-94),(radius,44,radius),locks,14,9)
        for j in range(12):
            a=2*pi*j/12
            drop((radius*.81*cos(a),75+34*sin(a),-109),(14,17,22),locks*(1.08+sin(a)*.19),6,4)
        for j in range(17):
            a=(j-8)*.119
            drop((73*sin(a),88+8*cos(3*a),76*cos(a)),(4,6+6*cos(a*5),6),gold if j%2 else cream)
    save('Head'+str(id) if not stage else ('Ballerina' if id==0 else 'Ballerina'+str(id)))

def blend(a,b,t):
    t=np.clip(t,0.,1.)
    t=(t*t*(3.-2.*t))[:,None]
    return a*(1.-t)+b*t

def redirect(points,a,b,new_a,new_b,radius=1.):
    """Align the longitudinal axis of a limb and scale its length independently."""
    n=unit(b-a)
    r=unit(new_b-new_a)
    rot=A(Vector(n).rotation_difference(Vector(r)).to_matrix())
    along=((points-a)@n)[:,None]
    radial=(points-a)-along*n
    return new_a+(radial@rot.T)*radius+along*(new_b-new_a)/np.linalg.norm(b-a)

def seated(id, role=''):
    female=id in (0,2,4,5,7)
    v=character(id)
    hip=BASE.joint(v,'l-upper-leg')
    eye=BASE.joint(v,'l-eye')
    factor=593./(eye[1]-hip[1])
    origin=A([0.,hip[1],eye[2]-.71])
    offset=A([0.,481.,18.])
    def local(q):
        return (q-origin)*factor+offset
    def mark(j):
        return local(BASE.joint(v,'l-'+j))
    points=local(v)
    outfit='female_elegantsuit01' if female else 'male_elegantsuit01'
    jacket,dye=part('clothes',outfit)
    fabric=local(jacket.fit(v))
    shoulder,elbow,wrist=(mark(j) for j in ('shoulder','elbow','hand'))
    thigh,knee,ankle=(mark(j) for j in ('upper-leg','knee','ankle'))
    middle=mark('finger-3-1')
    def pose(p,side):
        e=A([218.,642.,32.])
        w=A([114. if id%2 else 68.,595.+(65. if (id+side)%3==0 else 0.),243.])
        direction=unit(A([-.46,-.25,.78]))
        if role=='Conductor':
            e=A([249.,737.,91.]) if side>0 else A([269.,761.,145.])
            w=A([207.,936.,278.]) if side>0 else A([304.,964.,228.])
            direction=unit(A([-.51,.55,.49]))
        if role=='Violinist':
            e=A([234.,722.,159.]) if side>0 else A([248.,704.,115.])
            w=A([182.,846.,324.]) if side>0 else A([186.,866.,244.])
            direction=unit(A([-.19,.52,.65]))
        if role=='Cellist':
            e=A([236.,688.,137.]) if side>0 else A([216.,591.,161.])
            w=A([152.,845.,149.]) if side>0 else A([199.,561.,297.])
            direction=unit(A([-.21,.47,.77]))
        shoulder2=shoulder+A([.0,12. if side>0 and role else -5.,9.])
        fore=redirect(p,elbow,wrist,e,w)
        upper=redirect(p,shoulder,elbow,shoulder2,e)
        palm=redirect(p,wrist,middle,w,w+direction*(61. if role else 75.),.864)
        if role:
            forward=((p-wrist)@unit(middle-wrist))
            curled=np.clip((forward-70.)/81.,0.,1.)[:,None]
            if role!='Conductor' or side<0:
                palm+=curled**1.5*A([-27.,-58.,-31.])
                palm[:,1]+=19.*np.clip(forward*.018,.0,1.)
            else:
                palm+=curled**2*A([-12.,-27.,-13.])
        fore=blend(fore,palm,((p-wrist)@unit(wrist-elbow)+24.)/46.)
        return blend(upper,fore,((p-elbow)@unit(wrist-shoulder)+63.)/122.)
    def dress(p,hands_only=False):
        sign=np.where(p[:,0:1]<0.,-1.,1.)
        m=np.c_[sign,np.ones((len(p),2))]
        q=p*m
        arms=np.where(sign>0,pose(q,1),pose(q,-1))
        if hands_only:return arms*m
        # Trousers/skirt fold over the lap. The conductor instead stands on the rostrum.
        t=A([85.,481.,3.])
        kn=A([94.,444.,335.])
        an=A([105.,75.,302.])
        upper=redirect(q,thigh,knee,t,kn)
        lower=redirect(q,knee,ankle,kn,an)
        legs=blend(upper,lower,((q-knee)@unit(ankle-thigh)+82.)/167.)
        base=blend(q,legs,(554.-q[:,1])/169.) if role!='Conductor' else q.copy()
        arm_start=shoulder[0]+np.clip((793.-q[:,1])*.158,0.,61.)-11.
        mask=np.clip((q[:,0]-arm_start)/49.,0.,1.)*np.clip((q[:,1]-491.)/80.,0.,1.)
        return blend(base,arms,mask)*m
    material=A(dye[:,:3])
    brightness=material.mean(axis=1)
    if female:
        material=col('232032' if role else cloth[id])*(.62+1.73*brightness[:,None])
        material[fabric[:,1]<471]=col(cloth[id])*.62
        # A patch of a matching underdress for the open neckline.
        loft([(668,88,78,13),(797,102,83,9),(874,86,79,6),(929,53,51,-11)],col(trim[id])*.81)
    else:
        pale=np.clip((brightness-.36)/.39,0.,1.)
        suit=col('2d2834') if role else col(cloth[id])
        material=suit*(.443+2.35*brightness[:,None])*(1.-pale[:,None])+cream*pale[:,None]
    insert(dress(fabric),jacket.f,material,.49 if role else (.24 if female else .069))
    hands=(np.abs(points[:,0])>wrist[0]-53)&(points[:,1]<wrist[1]+39)&(points[:,2]>wrist[2]-55)
    insert(dress(points,True),skin_faces(points,hands),complexion(id),.69 if role else .109)
    if female:
        for sign in (-1,1):
            tube([(82*sign,477,4),(92*sign,432,258),(92*sign,406,323),(92*sign,218,341),(103*sign,70,315)],
                [65,62,55,47,37],col(cloth[id])*.58,9)
        # Cover the dress fastening under a facing and a narrow shawl.
        fabric=col('221c29' if role else cloth[id])
        facing=col('494250' if role else trim[id])
        turtleneck=id in [0,5]
        loft([(703,101,96,-21),(812,133,117,-24),(865,134,115,-20),(912,101,89,-18),
              (942,69,67,-16),(956,62,56,-17)],fabric*.94,18)
        if turtleneck:
            loft([(904,111,93,-19),(933,84,78,-16),(958,73,71,-11),(973,61,65,-10)],
                lambda k,j,p:fabric*(1.08+.21*sin(k*.74+j*.62)),20,
                mod=lambda t,k,p:p+A([0,5*cos(t*4+k),0]))
        elif not role:
            for j in range(2):
                length=167 if id==2 else 148
                path=[A([length*sin(t),912-31*cos(t*2+id)-30*cos(t)-15*j,-123*cos(t)-19])
                      for t in np.linspace(-1.61,1.61,22)]
                tube(path,[17+3*sin(i*.36) for i in range(len(path))],
                    facing*(.44+j*.15),7)
        if id in [2,4,7]:
            beads=[]
            for j in range(23):
                a=(j-11)*.151
                beads.append((91*sin(a),908-78*cos(a),144*cos(a)-4))
            tube(beads,[1.6]*len(beads),gold,4)
            for p in beads[::2]:drop(p,(5,6,5),cream,5,3)
    for sign in (-1,1):
        drop((sign*101,43,331),(55,39,103),dark,8,5)
    save((role+('2' if female else '')) if role else 'Patron'+str(id))

def instruments():
    # Origin is under the jaw. Profile of the bouts and waist, and separate
    # bridge, neck and strings. Rotate towards the left hand on export.
    body=col('a45124')
    for level in [0,1]:
        r=1+level*.045
        loft([(0,34*r,16),(22,83*r,21),(62,102*r,25),(98,99*r,27),(127,67*r,24),
              (146,56*r,19),(173,61*r,19),(198,81*r,24),(221,87*r,27),(249,72*r,26),
              (280,37*r,24),(294,9*r,14)],lambda k,j,p:body*(.77+.18*level+.04*cos(j)),14)
    tube([(0,107,27),(0,295,36),(0,492,28)],[21,16,14],dark,9)
    for k in range(4):
        tube([((k-1.5)*4,30,31),((k-1.5)*5,162,58),((k-1.5)*4,479,44)],[1]*3,cream,4)
        drop(((-1)**k*24,394+k*17,33),(12,7,9),dark)
    drop((0,490,30),(19,27,19),body)
    tube([(-27,151,35),(27,151,35)],[17,17],cream*.79,6)
    save('Violin')
    tube([(0,-42,0),(0,21,0),(0,62,0),(0,373,0)],[5,8,4,1.5],cream,9)
    save('Baton')

def ballerina():
    """Fit the costume, sleeves and satin ribbons to a dancer en pointe."""
    satin=col('f5efe6')
    v=character(0)
    hip=BASE.joint(v,'l-upper-leg')
    eye=BASE.joint(v,'l-eye')
    scale=629./(eye[1]-hip[1])
    origin=A([0.,hip[1],eye[2]-.71])
    def local(q):return (q-origin)*scale+A([0,0,21.])
    def joint(k):return local(BASE.joint(v,'l-'+k))
    p=local(v)
    skin=complexion(0)
    # Piqué on the three layers, a scalloped embroidered hem and silver beads.
    for layer in range(3):
        def pleat(a,k,point):
            fraction=1-k/7
            wave=sin(a*25+layer*.52)+.42*cos(a*13)+.5*sin(7*a)
            point[0]*=1+fraction*.038*wave
            point[2]*=1+fraction*.041*wave
            point[1]+=fraction*(17*wave+84*abs(sin(a))**4)+4*sin(11*a)*k*.28
            return point
        r=397+layer*18
        bottom=-257+layer*36
        loft([(bottom,r,r),(bottom+14,r*.957,r*.957),(bottom+19,r*.943,r*.943),
              (bottom+29,r*.913,r*.913),(-103+layer*11,326,315),(-39+layer*9,250,231),
              (27,158,153),(73,136,113)],
              lambda k,j,q:(gold if k in [1,3] and layer==2 else satin)*(.61+.11*layer+.081*sin(j*1.07)),
              192,mod=pleat)
        if layer==2:
            for j in range(48):
                a=j*pi/24.
                drop(pleat(a,2,A([r*.95*sin(a),bottom+21.,r*.95*cos(a)])),(4,4,4),cream,5,4)
    save('Tulle')
    x,y,z=p.T
    front=col('f3e5d7')
    profile=[(-35,128,112,-11),(17,139,112,-9),(69,135,105,-4),(112,125,101,-3),
             (169,112,97,-2),(222,111,99,1),(267,124,111,9),(311,139,121,13),
             (346,149,118,7),(376,151,111,5),(414,153,89,-3),(426,151,84,-6)]
    def cut(t,k,q):
        fraction=(k/11)**3.
        q[1]-=fraction*31.*max(cos(t),0.)**4
        q[0]*=1.+.013*cos(16*t)*sin(k*.59)
        q[2]*=1.+.009*sin(18*t+k*.47)
        return q
    def seam(k,t):
        y,rx,rz,oz=profile[k]
        return cut(t,k,A([(rx+2)*sin(t),y,(rz+2)*cos(t)+oz]))
    loft(profile,lambda k,j,q:front*(.886+.057*sin(j*.64+k*.16)+.049*cos(j*.45)),72,mod=cut)
    for k in (2,3,10):
        path=[seam(k,j*pi/42) for j in range(85)]
        tube(path,[3.2]*len(path),gold,6)
    for s in (-1,1):
        for row in range(3):
            path=[seam(k,s*(.064+.069*k+row*.126)) for k in range(2,12)]
            tube(path,[2.8,2,1.4,1.9,1.1,1.9,2,2,2,2],gold,5)
        for j in range(11):
            a=s*j*.106
            drop(seam(10,a),(5,5,5),cream,5,4)
        strap=[seam(10,.76*s),(121*s,448,53),(142*s,456,-10),(131*s,430,-71),seam(10,2.38*s)]
        tube(strap,[11,14,16,14,10],front,9)
        for j in range(6):
            a=seam(10-j,.08*s*(7-j))
            drop(a,(4,6,5),cream,5,4)
    save('Bodice')
    shoulder,elbow,wrist,tip=[joint(q) for q in ('shoulder','elbow','hand','finger-3-4')]
    upper=redirect(p,shoulder,elbow,A([0,0,0]),A([0,-281,0]),.925)
    axial=(p-elbow)@unit(wrist-shoulder)
    pivot=A([0,-479,0])
    arm=redirect(p,elbow,wrist,A([0,-281,0]),pivot,.97)
    palm=redirect(p,wrist,tip,pivot,A([21,-627,24]),.88)
    arm=blend(arm,palm,((p-wrist)@unit(wrist-elbow)+24.)/46.)
    full=blend(upper,arm,(axial+36.)/72.)
    insert(full,skin_faces(p,(x>164)&(y<457)&(y>10)),skin)
    for j in range(2):
        loft([(-91+j*15,54,51),(-82+j*17,63,61),(-58+j*16,66,63),
              (-32+j*15,64,61),(-6+j*14,63,58),(14+j*15,53,52),(36+j*10,41,38),(46+j*9,4,4)],
             lambda k,i,q:satin*(.86+.074*sin(i*1.45+j)),48,
             mod=lambda a,k,q:q*A([1.+.061*sin(a*12+j),1.,1.+.078*sin(a*12+j)]))
    loft([(-96,54,52),(-87,57,54)],gold,32)
    save('Sleeve')
    tights=col('f7d8c8')
    knee=joint('knee')
    ankle=joint('ankle')
    upper=redirect(p,local(hip),knee,A([0,0,0]),A([0,-405,0]),.91)
    lower=redirect(p,knee,ankle,A([0,-405,0]),A([0,-810,0]),.945)
    full=blend(upper,lower,(knee[1]-y+38.)/78.)
    insert(full,skin_faces(p,(x>0.)&(x<238.)&(y<49)&(y>ankle[1]-26.)),tights)
    save('Thigh')
    loft([(-563,20,19,66),(-554,36,31,61),(-516,37,35,47),(-476,28,32,22),
          (-439,33,44,2),(-404,33,34),(-387,30,30)],satin,29)
    for s in [-1,1]:
        loft([(-404,32,34),(-389,32,34)],gold,38,
            mod=lambda a,k,q:q+A([0,24*sin(a)*s,0]))
        tube([(s*24,-397,7),(s*49,-377,5),(s*41,-396,4),(s*31,-392,4)],[5,7,5,3],satin,6)
    save('Pointe')

bpy.ops.wm.read_factory_settings(use_empty=True)
material=bpy.data.materials.new('Theatre')
material.use_nodes=True
material.use_backface_culling=False
tree=material.node_tree
attr=tree.nodes.new('ShaderNodeVertexColor')
attr.layer_name='Dye'
tree.links.new(attr.outputs['Color'],tree.nodes['Principled BSDF'].inputs['Base Color'])
for i in range(8):
    head(i)
    seated(i)
for role in ('Conductor','Violinist','Cellist'):
    seated(3 if role=='Conductor' else 1,role)
    if role!='Conductor': seated(4,role)
instruments()
for i in [0,2,4]:head(i,True)
ballerina()
bpy.ops.export_scene.gltf(filepath=str(ROOT/'memory/opera/company.glb'),export_format='GLB',export_animations=False,
    export_vertex_color='ACTIVE',export_skins=False,export_yup=True)

# A readable, assembled atelier file accompanies the runtime library. Transforms
# below are for inspection in Blender and deliberately follow the GLB export.
from mathutils import Matrix

def set_piece(name,location,rotation=(0.,0.,0.),mirror=False):
    obj=bpy.data.objects[name]
    if obj.get('placed',False):
        obj=obj.copy()
        bpy.context.scene.collection.objects.link(obj)
    obj['placed']=True
    obj.location=(location[0],-location[2],location[1])
    obj.rotation_euler=rotation
    if mirror:obj.scale.x=-1.
    return obj

for i in range(8):
    x=1.77+(i%4)*.68
    z=.81 if i<4 else -.19
    set_piece('Patron'+str(i),(x,0.,z))
    set_piece('Head'+str(i),(x,1.073,z+.018))
set_piece('Conductor',(-1.42,.34,0.))
set_piece('Head3',(-1.42,1.417,.014))
set_piece('Baton',(-1.701,1.341,.281),(.17,.33,0.))
for j in range(4):
    x=-2.21-j*.773
    cello=j>1
    set_piece(('Cellist' if cello else 'Violinist')+('2' if j%2 else ''),(x,0,0))
    set_piece('Head'+str([1,4,3,7][j]),(x,1.078,.027),(.14,-.132,0.))
    if cello:
        inst=set_piece('Violin',(x+.046,.088,.384),(-.23,-.09,.0))
        inst.scale*=2.09
    else:
        inst=set_piece('Violin',(x+.011,.959,.092))
        inst.rotation_euler=(Matrix.Rotation(.56,3,'Z')@Matrix.Rotation(pi*.56,3,'X')@Matrix.Rotation(pi,3,'Z')).to_euler()
for j in range(3):
    z=-1.63*j
    set_piece('Bodice',(0.,.969,z))
    set_piece('Tulle',(0.,1.014,z))
    set_piece(['Ballerina','Ballerina2','Ballerina4'][j],(0.,1.598,z+.021))
    for sign in (-1,1):
        set_piece('Sleeve',(.152*sign,1.374,z+.001),(0.,-sign*(1.56+.31*j),0.),sign<0)
        set_piece('Thigh',(.069*sign,.969,z),(0,0,0),sign<0)
        set_piece('Pointe',(.069*sign,.564,z),(0,0,0),sign<0)
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.shading.color_type='VERTEX'
        area.spaces.active.region_3d.view_distance=6.9
        area.spaces.active.region_3d.view_location=(0.,0.,1.)
bpy.context.preferences.filepaths.save_version=0
(ROOT/'build/opera').mkdir(parents=True,exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'build/opera/company.blend'),compress=True)
