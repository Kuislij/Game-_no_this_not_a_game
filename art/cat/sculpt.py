"""Misha, an original domestic shorthair. Run with the Python environment in docs/CAT.md.
All sculpt/rig coordinates are millimetres, Y up, nose along -Z. No external assets."""
from pathlib import Path

import numpy as np
from skimage.measure import marching_cubes
from scipy.interpolate import CubicSpline
from collections import defaultdict
from numpy import sin, cos, pi, sqrt, abs, exp, clip

ROOT = Path(__file__).resolve().parents[2]
rng = np.random.default_rng(591)
A = lambda p: np.asarray(p, dtype=np.float64)
def smooth(a,b,t):
    v=clip((t-a)/(b-a),0,1)
    return v*v*(3-2*v)
def unit(v):
    return v / np.maximum(1e-8, np.linalg.norm(v,axis=-1,keepdims=True))
def mix(a,b,t):
    return a+(b-a)*t
def colour(s):
    return A(list(bytes.fromhex(s)))/255.
def grad(a,b,t):
    return mix(colour(a), colour(b), t[...,None])
def gauss(t):
    return exp(-t*t)
def smin(a,b,r):
    return np.minimum(a,b)-.25/r*np.maximum(r-abs(a-b),0)**2
def frame(normal):
    u=unit(np.cross(normal,[1,0,0] if abs(normal[0])<.9 else [0,1,0]))
    return u, np.cross(normal,u)

# Shoulder, elbow, carpus and toes / hip, stifle, hock and toes.
chains={'Front':[(42,233,-141),(42,156,-103),(37,58,-141),(36,17,-151)],
        'Back':[(41,240,143),(44,151,84),(45,95,170),(40,17,134)]}
rig={'Pelvis':(0,231,124),'Spine':(0,220,4),'Chest':(0,231,-126),
     'Neck':(0,254,-164),'Head':(0,287,-211),'Jaw':(0,268,-255),
     'Bellows':(0,200,-229)}
for i in range(15):
    rig[f'Tip{i}']=(0,269,179+23*i)
for s in [-1,1]:
    rig[f'Pinna{s}']=(42*s,330,-220)
    rig[f'Bristle{s}']=(16*s,273,-289)
    rig[f'Lid{s}']=(24*s,300,-289)
    for k,joints in chains.items():
        for i,(x,y,z) in enumerate(joints):
            rig[f'{k}{s}_{i}']=(x*s,y,z)
bones=list(rig)
batches=defaultdict(list)

def add(mat,V,F,W,C,flip=False):
    V=A(V).reshape(-1,3)
    F=np.array(F,dtype=np.int32).reshape(-1,3)
    if flip: F=F[:,::-1]
    if isinstance(W,str):
        W={W:1}
    if isinstance(W,dict):
        weights=np.zeros((len(V),len(rig)),np.float32)
        for k,b in W.items(): weights[:,bones.index(k)]=b
        W=weights
    if isinstance(C,str): C=colour(C)
    C=np.broadcast_to(C,V.shape)
    batches[mat].append((V,F,W,C))

def grid(nr,nc,loop=True):
    i,j=np.mgrid[:nr-1,:nc if loop else nc-1]
    a=i*nc+j
    b=i*nc+(j+1)%nc
    return np.stack((a,b,a+nc,b,b+nc,a+nc),axis=-1).reshape(-1,3)
def tube(P,r,c,w,mat='Metal',steps=10):
    P=A(P)
    d=unit(np.gradient(P,axis=0))
    u,_=frame(d[0])
    R=[]
    for a in d:
        u=unit(u-a*np.dot(a,u))
        R.append([u,np.cross(a,u)])
    t=np.arange(steps)*2*pi/steps
    V=(P[:,None,:]+np.einsum('ij,kil->kjl',np.stack([cos(t),sin(t)]),A(R))*
       np.broadcast_to(r,(len(P),))[:,None,None])
    if not isinstance(c,str) and np.ndim(c)==2: c=np.repeat(c,steps,axis=0)
    if isinstance(w,dict): w={k:np.repeat(v,steps) if np.ndim(v) else v for k,v in w.items()}
    add(mat,V,grid(len(P),steps),w,c)

def orb(p,r,c,w,mat='Metal',n=16,m=11,rot=None):
    v,u=np.meshgrid(np.linspace(-pi/2,pi/2,m),np.arange(n)*2*pi/n,indexing='ij')
    V=(np.stack([cos(u)*cos(v),sin(u)*cos(v),sin(v)],axis=-1)*A(r)).reshape(-1,3)
    if rot is not None: V=V@rot.T
    add(mat,V+A(p),grid(m,n),w,c)
def spline(points,n):
    t=np.linspace(0,1,len(points))
    return CubicSpline(t,A(points))(np.linspace(0,1,n))

def body():
    # Adaptive samplings increase resolution at the muzzle, eyes and toe pads.
    xs=np.arange(-92,93,2.4)
    ys=np.r_[np.arange(-6,35,2),np.arange(36,263,3.8),np.arange(264,365,1.9)]
    zs=np.r_[np.arange(-330,-245,1.4),np.arange(-245,240,3.6)]
    coords=(xs,ys,zs)
    x,y,z=np.ix_(*(v.astype(np.float32) for v in coords))
    def egg(cx,cy,cz,rx,ry,rz,a=0):
        dx=x if cx==0 else abs(x)
        dy,dz=y-cy,z-cz
        u,v=dy*cos(a)+dz*sin(a),dz*cos(a)-dy*sin(a)
        return (sqrt(((dx-cx)/rx)**2+(u/ry)**2+(v/rz)**2)-1)*min(rx,ry,rz)
    def link(p,q,r1,r2):
        v=A(q)-A(p)
        dx,dy,dz=abs(x)-p[0],y-p[1],z-p[2]
        t=clip((dx*v[0]+dy*v[1]+dz*v[2])/np.dot(v,v),0,1)
        return sqrt((dx-v[0]*t)**2+(dy-v[1]*t)**2+(dz-v[2]*t)**2)-mix(r1,r2,t)
    # Continuous sculpt, including tucked flank and raised scapulae.
    D=egg(0,223,-79,63,79,119)
    for p,r in [
        ((0,223,0,56,70,117,-.07),25),
        ((0,238,121,61,73,91),25),
        ((0,246,29,53,52,107,.04),26),
        ((0,207,-133,55,60,70,-.35),22),
        ((0,256,-171,51,58,87,.6),23),
        ((0,281,-197,48,54,68,.4),22),
        ((0,296,-237,61,55,66),18),  # cranium
        ((30,285,-245,33,38,47),11),  # zygomatic arch
        ((34,274,-235,29,36,36),12),
        ((0,268,-267,37,29,34),7),
        ((0,285,-289,16,24,20,-.26),7),  # nasal bridge
        ((13,272,-294,17,15,21),5),   # vibrissal pads
        ((0,255,-288,20,11,18),4),
        ((39,225,-119,31,76,45,.28),18),
        ((41,220,134,34,81,57,.38),16),
        ((40,174,102,27,46,43,.53),13),
    ]:
        D=smin(D,egg(*p),r)
    # Supraorbital ledge and slight hollow under each eye.
    D=-smin(-D,egg(25,301,-292,15,11.9,10),3.7)
    for k,joints in chains.items():
        fore=k=='Front'
        radii=[25,22,14.7,14] if fore else [32,26,17,14.6]
        for j in range(3):
            D=smin(D,link(*joints[j:j+2],*radii[j:j+2]),[15,9,5][j])
        x0,_,z0=joints[3]
        D=smin(D,egg(x0,16.3,z0-8,20.3,15.7,24),4)
        for j in [-1.5,-.5,.5,1.5]:
            D=smin(D,egg(x0+9.4*j,11.8,z0-28+abs(j)*4,7.6,12,12),2)
    D=-smin(-D,y+0*x+0*z,1.8)
    V,F,_,_=marching_cubes(D,0,gradient_direction='ascent')
    V=np.stack([np.interp(v,np.arange(len(g)),g) for v,g in zip(V.T,coords)],axis=-1)
    # Orient outward consistently, then remove sampling facets with HC-like smoothing.
    if np.sum(np.einsum('ij,ij->i',V[F[:,0]],np.cross(V[F[:,1]],V[F[:,2]])))<0: F=F[:,::-1]
    for f in [.48,-.38,.46,-.32]:
        a,b=F.ravel(),np.roll(F,-1,axis=1).ravel()
        V+=f*(np.stack([np.bincount(a,v[b])/np.bincount(a) for v in V.T],axis=-1)-V)
    add('Coat',V,F,weights(V),paint(V))

def weights(V):
    x,y,z=V.T
    w={}
    head=smooth(-169,-229,z-y*.27+73)*smooth(177,223,y)
    neck=(1-head)*smooth(-110,-192,z-y*.1+23)*smooth(153,221,y)
    rest=1-neck-head
    w['Head']=head
    jaw=smooth(264,253,y)*smooth(-272,-298,z)
    w['Jaw']=head*jaw
    w['Head']*=1-jaw
    w['Neck']=neck
    chest=smooth(-5,-114,z)
    hip=smooth(12,121,z)
    legs=0
    for s in [-1,1]:
        for k,joints in chains.items():
            fore=k=='Front'
            sideways=smooth(8,51,s*x)
            limb=np.maximum(sideways*smooth(291,156,y),smooth(169,122,y)*smooth(0,17,x*s))
            region=smooth(-36,-95,z)*smooth(-235,-163,z) if fore else smooth(37,94,z)
            total=limb*region
            if fore: total=np.maximum(total,smooth(145,108,y)*smooth(0,17,x*s)*smooth(0,-29,z))
            else: total=np.maximum(total,smooth(145,108,y)*smooth(0,17,x*s)*smooth(0,29,z))
            legs+=total
            pending=total*rest
            for i,(_,a,b) in enumerate(joints[1:]):
                d=z-b
                q= (d*(-.47 if fore else .18) if i==0 else d*(.08 if fore else .13) if i==1 else d*.37)
                width=[32,21,12][i]
                blend=smooth(a-width,a+width,y+q)
                w[f'{k}{s}_{i}']=pending*blend
                pending=pending*(1-blend)
            w[f'{k}{s}_3']=pending
    for k,v in zip(['Pelvis','Chest','Spine'],[hip,chest,1-hip-chest]):
        w[k]=v*rest*(1-legs)
    return w

def paint(V):
    x,y,z=V.T
    ax=abs(x)
    n=sin(z*.125+cos(y*.18)+sin(x*.06))+sin(x*.32+y*.18+z*.035)*.52
    a=z*.144+1.23*sin(.069*z)+.92*sin(.026*y+.009*z)+.010*x
    v=cos(a-.007*y-.011*x+.19*n)+.20*n+.29*cos(.29*z+sin(y*.029))
    stripes=smooth(.41,1.02,v)*smooth(135,234+12*n,y)
    dorsal=gauss((ax+3*n)/19)*smooth(232,293,y)
    warmth=.5+.24*n+.25*gauss((y-235)/59)
    field=grad('ca8754','eca65b',warmth)
    field=mix(field,grad('975029','be7134',.44+.33*n),np.maximum(stripes,dorsal)[:,None])
    h=smooth(-181,-231,z)
    # Crown M, mascara, cheek bars and pale brow rings.
    crown=smooth(.29,.92,cos(.342*ax+sin(z*.081)+.31*n+sin(y*.09)))*smooth(303,331+n*3,y)
    cheek=smooth(.32,.91,cos(.39*(y-.31*z-.21*ax)+.36*n))*smooth(21,46,ax)*smooth(306,285,y)
    eye=sqrt(((ax-25)/18)**2+((y-300-.17*(ax-24))/12.8)**2)
    face=grad('d68440','ffc573',.41+.22*n)
    face=mix(face,colour('9b4b22'),(np.maximum(crown,cheek)*.91)[:,None])
    face=mix(face,colour('ffe7bf'),(gauss((eye-1.10)/.32)*smooth(-256,-281,z))[:,None])
    face=mix(face,colour('643017'),(smooth(1.02,.76,eye)*smooth(-268,-283,z))[:,None])
    field=mix(field,face,h[:,None])
    f=smooth(-22,-68,z)
    ankle=smooth(.4,.91,cos(y*.247+.42*n+z*.021))*smooth(174,96,y)
    field=mix(field,colour('9b582d'),(ankle*.93)[:,None])
    bib=smooth(-160,-209,z)*smooth(51,25,ax+3*n)*smooth(273,234,y)*smooth(118,181,y)
    belly=smooth(175,133,y)*smooth(48,18,ax+4*n)*smooth(163,88,abs(z))
    muzzle=smooth(-244,-299,z)*smooth(291,270,y+ax*.13+2*n)
    boots=smooth(51+5*n+f*10,33+f*9,y)
    white=np.maximum.reduce([bib,belly,muzzle,boots])
    field=mix(field,grad('ffe4be','fff8e6',.55+.21*n),white[:,None])
    return field

def features():
    # The amber-green iris is a convex meniscus under an oblique almond opening.
    for s in [-1,1]:
        lid=f'Lid{s}'
        def cornea(u,v):
            x=25+13.9*u
            y=300+.207*(x-25)+(10.65*v+.4)*np.maximum(0,1-u*u)**.67
            z=-301.2+.49*(x-25)+5.42*(u*u+v*v*(1-u*u))
            return x,y,z
        v,u=np.meshgrid(np.linspace(-1,1,39),np.linspace(-1,1,53),indexing='ij')
        x,y,z=cornea(u,v)
        X,Y=(x-23.9)/10.9,(y-300)/11
        a=np.arctan2(Y,X)
        r=sqrt(X*X+Y*Y)
        streaks=sin(43*a+2.5*r+sin(28*a))+sin(19*a+.76*r)*.64
        C=grad('75a46b','ecdf95',.48+.38*Y+.17*streaks)
        C=mix(C,colour('b09138'),gauss((r-.55)/.24)[...,None])
        C=mix(C,colour('361e14'),smooth(.90,1.14,r)[...,None])
        C=mix(C,colour('0e1518'),(1-smooth(.94,1.08,sqrt((X/.44)**2+(Y/.93)**2)))[...,None])
        C=mix(C,colour('14141b'),smooth(.34,1,Y)[...,None]*.82)
        C=mix(C,colour('9fb4c9'),(gauss((Y-.40)/.235)*gauss((X+.15*s)/.65)*.47)[...,None])
        add('Cornea',np.stack([x*s,y,z],axis=-1),grid(len(v),v.shape[1],False),lid,C.reshape(-1,3),s>0)
        # Upper and lower lids close over the globe. The far edge buries into the socket.
        for side in (-1,1):
            t,q=np.meshgrid(np.linspace(0,1,7),np.linspace(-1.,1.,49),indexing='ij')
            lx,ly,lz=cornea(q,side)
            px=lx+t*6*q
            py=ly+t*(5.2*side+.92*q)
            pz=lz+.55*q*t+11*t**2-1.6*sin(pi*t)
            T=t.ravel()
            W={lid:1-T,'Head':T}
            hue=grad('965535','ffce98',smooth(0,.27,T))
            add('Lids',np.stack([px*s,py,pz],axis=-1),grid(len(t),t.shape[1],False),W,hue,side*s>0)
        for a,b,r in [(-.166*s,.43,1.53),(.175*s,.573,.66),(.35*s,-.62,.45)]:
            x0,y0,z0=cornea(a,b+.207*(-a))
            orb((s*x0,y0,z0-.20),(r,r,r*.49),'fff9e8',lid,'Shine',10,7)
        for t in [-1,1]:
            x,y,z=cornea(u[0],t)
            tube(np.stack([x*s,y,z-.18],axis=1),1.1+t*.35,'43211c',lid,'Skin',7)
        # Cheek whiskers. Taper and follow individual paths to break symmetry.
        for j in range(10):
            t=np.linspace(0,1,12)
            u=j/9
            x0,y0,z0=10+(.7*j%2)*5,279-u*13,-314+sin(j)*1.3
            root=A([x0*s,y0,z0])
            p=mix(root,A([(85+26*sin(2.4*u)+rng.uniform(-5,5))*s,305-75*u,-292+rng.uniform(-12,10)]),t[:,None])
            p[:,1]+=10*sin(pi*t)
            p[:,2]-=5*sin(pi*t)
            touch=smooth(0,.35,t)
            tube(p,mix(.37,.10,t),'fff5db',{'Head':1-touch,f'Bristle{s}':touch},'Silk',5)
            orb(root,[.67,.75,.49],'a75f40','Head','Skin',7,5)
        for j in range(4):
            t=np.linspace(0,1,10)
            p=spline([[s*(19+3*j),319,-291+j*2],[s*(24+5*j),340,-304+3*j],[s*(29+9*j),360-5*j,-300+6*j]],10)
            tube(p,mix(.36,.035,t),'ffe2b7','Head','Silk',4)
        # Pinnae curved around a pink, fur-lined concha.
        v,u=np.meshgrid(np.linspace(0,1,25),np.linspace(-1,1,23),indexing='ij')
        width=(1-v)**.66*25+1.5
        x=39+u*width+v*22
        y=316+77*v-11*u*(1-v)
        z=-227+v*5+u*width*.66
        rim=z-9*abs(u)**3*(1-v)
        front=rim+6*(1-u*u)
        shell=z+4+15*(1-u*u)*(1-v)
        P=np.stack([x*s,y,front],axis=-1).reshape(-1,3)
        B=np.stack([x*s,y,shell],axis=-1).reshape(-1,3)
        C=grad('823424','ffada1',v*.71+u*.14+.22)
        C=mix(C,colour('ffe3b5'),smooth(.49,1,abs(u))[...,None])
        C=mix(C,colour('dfa04b'),smooth(.84,1,v)[...,None])
        G=grid(len(v),v.shape[1],False)
        outer=grad('b75520','fcac56',.46+.24*cos(x*.3+v*4)+.25*sin(y*.16))
        ear=smooth(-.04,.34,v).ravel()
        W={'Head':1-ear,f'Pinna{s}':ear}
        add('Skin',P,G,W,C.reshape(-1,3),s>0)
        add('Coat',B,G,W,outer.reshape(-1,3),s<0)
        idx=np.arange(len(P)).reshape(v.shape)
        edge=np.r_[idx[:,0],idx[-1,1:],idx[-2::-1,-1]]
        WW={k:np.tile(val[edge],2) for k,val in W.items()}
        add('Coat',np.vstack((P[edge],B[edge])),grid(2,len(edge),False),WW,'ef9c45',s<0)
        tube(P[edge],np.linspace(2.35,1.8,len(edge)),'ffcd88',{k:val[edge] for k,val in W.items()},'Skin',8)
        for j in range(90):
            a=rng.integers(3,19)
            b=rng.choice([1,2,3,18,19,20,21])
            p=P[idx[a,b]]
            t=np.linspace(0,1,4)
            end=p+[s*np.sign(9-b)*rng.uniform(1,11), rng.uniform(2,15),rng.uniform(-10,1)]
            tube(mix(p,end,t[:,None]),mix(.37,.02,t),'ffe9c2',f'Pinna{s}','Silk',4)

    # Pink nose leather and philtrum.
    t=np.linspace(0,1,14)
    v,u=np.meshgrid(t,2*pi*np.arange(23)/23,indexing='ij')
    x=cos(u)*(2+9*v)*(1-.14*v**12)
    y=277.5+10.2*v
    z=-312+sin(u)*(4+1.2*v)
    C=grad('773e34','ef9487',.14+.72*v+.11*sin(5*u))
    add('Skin',np.stack([x,y,z],axis=-1),grid(len(v),v.shape[1]),'Head',C.reshape(-1,3),True)
    orb((0,287,-312),(9.5,1.45,5.),'e78876','Head','Skin')
    for s in [-1,1]:
        orb([6.7*s,283,-316],[2.5,1.25,1.35],'562928','Head','Skin')
        p=spline([[0,278,-315],[0,269,-311],[0,262,-306],[s*9,258.1,-305],[s*19,258.4,-299],[s*24,263,-294]],22)
        tube(p,.70,'623a2a','Head','Skin')
    # Flexible mouth interior: stretch between the lower jaw and fixed upper lip.
    v,u=np.meshgrid(np.linspace(0,1,7),np.linspace(-1,1,23),indexing='ij')
    y=261.7-2*v-abs(u)*2+v*abs(u)*4
    z=-307.8+u*u*5.2+v*2.6
    interior=grad('37171c','e77b7a',smooth(.46,.79,v.ravel())*gauss(u.ravel()*1.8))
    add('Skin',np.stack([u*15,y,z],axis=-1),grid(len(v),v.shape[1],False),
        {'Jaw':v.ravel(),'Head':1-v.ravel()},interior)
    orb((0,256,-296),(10,1.6,6),'ce8172','Jaw','Skin')

def tail():
    # A straight bind pose lets the runtime curve the tail without stretching its fur.
    t=np.linspace(0,1,120)
    radius=(15.4+3.1*sin(t*pi)+2*gauss((t-.86)/.11))*(1-smooth(.956,1,t)*.99)
    P=A([[0,269,179],[0,269,501]])
    V=mix(P[0],P[1],t[:,None])
    wave=cos(17.2*pi*t+.29*sin(29*t))
    C=grad('e5a152','97471e',smooth(-.06,.50,wave))
    C=mix(C,colour('ffe1b3'),smooth(.91,.967,t)[:,None])
    W={f'Tip{i}':clip(1-abs(t*14-i),0,1) for i in range(15)}
    tube(V,radius,C,W,'Coat',24)

def guard_hairs(count=24500):
    # Scattered tapered locks. Follow the actual normals and bone weights at the root.
    V,F,W,C=join('Coat')
    origin,a,b=V[F[:,0]],V[F[:,1]],V[F[:,2]]
    n=np.cross(a-origin,b-origin)
    areas=np.linalg.norm(n,axis=1)
    ids=rng.choice(len(F),count,p=areas/areas.sum())
    abc=rng.dirichlet([1,1,1],size=count)
    def sample(data):
        return np.einsum('ij,ijk->ik',abc,data[F[ids]])
    P=sample(V)
    norm=unit(n[ids])
    x,y,z=P.T
    slow=smooth(-178,-265,z)
    L=rng.uniform(3.2,9.1,count)*(1-.58*slow)*smooth(8,45,y)
    # A groom radiating away from the muzzle, down the flanks, back over the spine.
    flow=np.stack([slow*x*.017, -.66+1.13*slow*clip((y-280)/35,-1,1), .97+.11*cos(y*.05)],axis=-1)
    flow[y<155]=[0,-1,.18]
    flow[z>202]=[0,-.04,1]
    flow+=rng.normal(0,.19,flow.shape)
    tangent=unit(flow-norm*np.sum(flow*norm,axis=1,keepdims=True))
    span=unit(np.cross(norm,tangent))*rng.uniform(.24,.91,count)[:,None]
    P0=P-.52*norm
    P1=P+L[:,None]*(tangent*.92+norm*rng.uniform(.25,.55,count)[:,None])
    V=np.concatenate([P0-span,P0+span,P1],axis=0)
    fibers=np.arange(len(V)).reshape(3,-1).T
    C=sample(C)*rng.uniform(.86,1.14,count)[:,None]
    weights=sample(W)
    global tuft_normals
    tuft_normals=np.tile(norm,(3,1))
    add('Tufts',V,fibers,np.tile(weights,(3,1)),np.vstack((C*.92,C*.92,C*1.12)))

def join(mat):
    V,F,W,C=zip(*batches[mat])
    offset=np.cumsum([0]+[len(v) for v in V[:-1]])
    return np.vstack(V),np.vstack([f+i for f,i in zip(F,offset)]),np.vstack(W),np.vstack(C)

def rangefinder():
    # Blackened brass and grained leather; bevelled rectangular case.
    def pad(p,size,r,c,mat='Metal'):
        x,y,z=A(size)/2
        contour=[]
        for i in range(4):
            t=(np.linspace(0,1,6)+i)*pi/2
            contour.extend(zip(np.sign(cos((.5+i)*pi/2))*(x-r)+r*cos(t),
                               np.sign(sin((.5+i)*pi/2))*(y-r)+r*sin(t)))
        uv=A(contour)
        V=[]
        for zk,k in [(-z,.001),(-z,.94),(-z+.7,1),(z-.7,1),(z,.94),(z,.001)]:
            V.extend(np.c_[uv*k,np.full(len(uv),zk)]+p)
        add(mat,V,grid(6,len(uv)),'Bellows',c)
    pad([0,199,-230],[69,43,23],5,'331e16','Leather')
    pad([0,214,-230],[70,10,24],4,'c0904b')
    pad([0,179,-230],[70,4,24],2,'95622c')
    pad([0,217,-231],[23,11,21],2,'292622')
    pad([0,218,-242],[14,6,2.4],1.3,'82683d')
    pad([0,218,-243],[11,4.7,2],1.1,'232837','Cornea')
    pad([-26,211,-243],[9,9,2],2,'191514')
    pad([-26,211,-244],[6,6,1.8],1,'ffffd3')
    for s in [-1,1]:
        tube([[s*24,219,-229],[s*24,223,-229],[s*24,223.04,-229]],
             [5,5,.1],'453c31','Bellows',steps=24)
        loop=np.linspace(0,pi*2,15)
        tube(np.stack([s*35+cos(loop)*4,212+sin(loop)*4,np.full(len(loop),-230)],axis=-1),.87,'a8803a','Bellows')
    for z1,z2,r,c in [(-240,-245,18.3,'b47839'),(-245,-248,16.9,'231812'),
                      (-248,-253,15.2,'a58354'),(-253,-255,14.4,'e0b76b'),
                      (-255,-255.2,12.9,'211b15'),(-255.2,-255.4,11.3,'654632')]:
        tube([[0,198,z1],[0,198,z2],[0,198,z2-.01]],[r,r,.01],c,'Bellows',steps=48)
    for t in 2*pi*np.arange(54)/54:
        tube([[15.23*cos(t),198+15.23*sin(t),-248],[15.23*cos(t),198+15.23*sin(t),-252]],
             .46,'5d3e2c','Bellows',steps=5)
    orb((0,198,-255),(9.9,9.9,2.4),'174457','Bellows','Cornea',30,14)
    orb((0,198,-256),(6.1,6.1,1.53),'101720','Bellows','Cornea',24,10)
    orb((-3.9,201,-257.1),(1.6,1.6,.6),'ffedbe','Bellows','Shine')
    for s in [-1,1]:
        t=np.linspace(0,1,109)
        P=spline([[0,322,-162],[s*36,314,-161],[s*55,289,-166],[s*56,266,-183],
                  [s*48,239,-209],[s*37,214,-230]],len(t))
        w=smooth(.52,1,t)
        for i,col in enumerate(('692c19','b54f2d','ef9854')):
            phase=t*26*pi+2*pi*i/3
            Q=P+np.stack([cos(phase),.71*sin(phase),.71*sin(phase)],axis=-1)*1.45
            tube(Q,1.48,col,{'Neck':1-w,'Bellows':w},'Leather',6)

def export():
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ctx=bpy.context
    def new(name,data):
        ob=bpy.data.objects.new(name,data)
        ctx.collection.objects.link(ob)
        return ob
    skel=new('Ginger',bpy.data.armatures.new('Ginger'))
    skel.show_in_front=True
    ctx.view_layer.objects.active=skel
    bpy.ops.object.mode_set(mode='EDIT')
    for name,(x,y,z) in rig.items():
        bone=skel.data.edit_bones.new(name)
        bone.head=(x*.001,-z*.001,y*.001)
        bone.tail=(x*.001,-z*.001,y*.001+.012)
    bpy.ops.object.mode_set(mode='OBJECT')
    for name in batches:
        V,F,W,C=join(name)
        print(name,len(V),'vertices and',len(F),'faces',flush=True)
        M=bpy.data.meshes.new(name)
        M.from_pydata((V[:,[0,2,1]]*A([.001,-.001,.001])).tolist(),[],F.tolist())
        M.update()
        M.polygons.foreach_set('use_smooth',np.ones(len(F),dtype=bool))
        if name=='Tufts':
            M.normals_split_custom_set_from_vertices((tuft_normals[:,[0,2,1]]*A([1,-1,1])).tolist())
        attr=M.color_attributes.new(name='Dye',type='BYTE_COLOR',domain='POINT')
        rgb=np.c_[clip(C,0,1),np.ones(len(C))].astype(np.float32)
        attr.data.foreach_set('color_srgb',rgb.ravel())
        M.color_attributes.active_color=attr
        shader=bpy.data.materials.new(name)
        shader.use_nodes=True
        shader.use_backface_culling=False
        tree=shader.node_tree
        pbsdf=tree.nodes['Principled BSDF']
        pbsdf.inputs['Roughness'].default_value={'Metal':.32,'Cornea':.16}.get(name,.87)
        pbsdf.inputs['Metallic'].default_value=.67 if name=='Metal' else .0
        vertex=tree.nodes.new('ShaderNodeVertexColor')
        vertex.layer_name='Dye'
        tree.links.new(vertex.outputs['Color'],pbsdf.inputs['Base Color'])
        M.materials.append(shader)
        if name in ['Coat','Tufts','Leather','Lids','Skin','Metal']:
            # Store object-space rest coordinates so the procedural grain stays fixed to the skin.
            for index,uv in enumerate([V[:,[0,1]],np.c_[V[:,2],np.zeros(len(V))]]):
                t=M.uv_layers.new(name='Coords'+str(index))
                data=(.5+uv[F.ravel()]*.0009).astype(np.float32)
                t.data.foreach_set('uv',data.ravel())
        obj=new(name,M)
        obj.parent=skel
        obj.modifiers.new('Skin','ARMATURE').object=skel
        W=np.maximum(W,0)
        W[W<np.partition(W,-4,axis=1)[:,[-4]]]=0
        W/=np.maximum(1e-8,W.sum(axis=1,keepdims=True))
        for i,k in enumerate(bones):
            group=obj.vertex_groups.new(name=k)
            V0=W[:,i]
            for j in np.nonzero(V0>.0001)[0]:
                group.add([int(j)],float(V0[j]),'REPLACE')
    ctx.scene.render.engine='CYCLES'
    ctx.scene.unit_settings.system='METRIC'
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'build'/'Ginger.blend'),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(ROOT/'memory/cat/ginger.glb'),export_format='GLB',
                              export_animations=False,export_all_influences=False,export_vertex_color='ACTIVE',
                              export_skins=True,export_yup=True)

if __name__=='__main__':
    (ROOT/'build').mkdir(exist_ok=True)
    from scipy.ndimage import gaussian_filter
    from PIL import Image
    grain=np.random.default_rng(591).normal(size=(1024,1024))
    channels=[]
    for sy,sx in [(1.13,13),(.65,5.3),(2.3,25.0)]:
        layer=gaussian_filter(grain,(sy,sx),mode='wrap')
        channels.append(clip(127.5+layer*49/layer.std(),0,255).astype('uint8'))
    Image.fromarray(np.stack(channels,-1)).save(ROOT/'memory/cat/undercoat.png')
    body()
    features()
    tail()
    guard_hairs()
    rangefinder()
    export()
