"""Ginger II, an original domestic shorthair. Run with the Python environment in docs/CAT.md.
All sculpt/rig coordinates are millimetres, Y up, nose along -Z. No external assets."""
from pathlib import Path
import os

import anatomy

import numpy as np
from skimage.measure import marching_cubes
from scipy.interpolate import CubicSpline
from collections import defaultdict
from numpy import sin, cos, pi, sqrt, abs, exp, clip

ROOT = Path(os.environ.get('GINGER_REVIEW',Path(__file__).resolve().parents[2]))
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
chains={'Front':[(38,227,-152),(41,148,-113),(36,57,-152),(34,17,-156)],
        'Back':[(38,242,146),(43,161,96),(43,77,165),(40,17,139)]}
rig={'Pelvis':(0,231,124),'Spine':(0,220,4),'Chest':(0,231,-126),
     'Neck':(0,254,-164),'Head':(0,297,-228),'Jaw':(0,274,-272),
     'Bellows':(0,200,-229)}
for i in range(15):
    rig[f'Tip{i}']=(0,270,188+23*i)
for s in [-1,1]:
    rig[f'Pinna{s}']=(39*s,324,-238)
    rig[f'Bristle{s}']=(16*s,272,-320)
    rig[f'Lid{s}']=(22*s,303,-297)
    rig[f'Pupil{s}']=(22*s,303,-310)
    for k,joints in chains.items():
        for i,(x,y,z) in enumerate(joints):
            rig[f'{k}{s}_{i}']=(x*s,y,z)
        # Additional bisector frames retain the joint cross section at full flexion.
        for i in [1,2]:
            rig[f'{k}{s}_fold{i}']=rig[f'{k}{s}_{i}']
        rig[f'{k}{s}_blade']=rig[f'{k}{s}_0']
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

def surface(D,coords):
    V,F,_,_=marching_cubes(D,0,gradient_direction='ascent')
    V=np.stack([np.interp(v,np.arange(len(g)),g) for v,g in zip(V.T,coords)],axis=-1)
    if np.sum(np.einsum('ij,ij->i',V[F[:,0]],np.cross(V[F[:,1]],V[F[:,2]])))<0: F=F[:,::-1]
    a,b=F.ravel(),np.roll(F,-1,axis=1).ravel()
    for f in [.51,-.39,.52,-.36,.42]:
        V+=f*(np.stack([np.bincount(a,v[b])/np.bincount(a) for v in V.T],axis=-1)-V)
    return V,F

def body():
    # Adaptive samplings increase resolution at the muzzle and eyes.
    coords=(np.arange(-88,89,2.0),
            np.r_[np.arange(-6,35,1.8),np.arange(35,256,3.2),np.arange(256,364,1.8)],
            np.r_[np.arange(-360,-245,1.28),np.arange(-245,240,2.9)])
    x,y,z=np.ix_(*(v.astype(np.float32) for v in coords))
    def egg(cx,cy,cz,rx,ry,rz,a=0):
        dx=x if cx==0 else abs(x)
        dy,dz=y-cy,z-cz
        u,v=dy*cos(a)+dz*sin(a),dz*cos(a)-dy*sin(a)
        return (sqrt(((dx-cx)/rx)**2+(u/ry)**2+(v/rz)**2)-1)*min(rx,ry,rz)
    D=smin(anatomy.torso(x,y,z), anatomy.neck(x,y,z), 21)
    H=anatomy.skull(x,y,z)
    # The upper muzzle is divided into two pale whisker cushions below
    # a tapering bridge. Leave a real hollow for the eye and the tear duct.
    H=smin(H,egg(0,287,-318.7,11.7,25.,11.4,.67),8.8)
    H=smin(H,egg(11.3,270,-321.7,15.2,13.3,15.,.11),6.5)
    H=smin(H,egg(0,256.7,-310,17,7.6,14.7,.04),4.)
    H=smin(H,egg(32.4,291,-269,23.,22.5,32.1,-.20),10.4)
    H=smin(H,egg(23,314,-291,18,7.8,14.4,.12),6.)
    H=-smin(-H,egg(22,303,-310,12.2,8.7,10.3),3.1)
    D=smin(D,H,22.)
    # Fuse the shoulders and haunches to the same skin as the torso. Preserve
    # their distance fields to compute an anatomical skinning mask at vertices.
    from scipy.interpolate import RegularGridInterpolator
    trunk=RegularGridInterpolator(coords,D,bounds_error=False,fill_value=1000.)
    field={}
    for kind,joints in chains.items():
        field_values=leg_field(kind,joints,abs(x),y,z)
        field[kind]=RegularGridInterpolator(coords,field_values,bounds_error=False,fill_value=1000.)
        D=smin(D,field_values,3.+15.*smooth(150.,210.,y))
    V,F=surface(D,coords)
    x,y,z=V.T
    head=smooth(-179,-229,z-y*.24+61)*smooth(199,244,y)
    neck=(1-head)*smooth(-106,-190,z-y*.1+23)*smooth(153,221,y)
    rest=1-neck-head
    jaw=smooth(262,253,y)*smooth(-280,-314,z)
    chest=smooth(5,-111,z)
    hip=smooth(0,118,z)
    w={'Head':head*(1-jaw),'Jaw':head*jaw,'Neck':neck,
       'Pelvis':hip*rest,'Chest':chest*rest,'Spine':(1-hip-chest)*rest}
    d=trunk(V)
    free={}
    for kind in chains:
        diff=d-field[kind](V)
        width=mix(13.,38.,smooth(138.,218.,y))
        free[kind]=smooth(-width,width,diff)*(1.-smooth(214.,285.,y))
        free[kind]*=smooth(0.,25.,abs(x))+(1.-smooth(0.,25.,abs(x)))*smooth(153.,121.,y)
    fixed=clip(1.-free['Front']-free['Back'],0.,1.)
    w={k:v*fixed for k,v in w.items()}
    for kind,joints in chains.items():
        bind_limb(kind,joints,V,w,free[kind])
    add('Coat',V,F,w,paint(V))

def leg_field(kind,joints,x,y,z):
    front=kind=='Front'
    def egg(cx,cy,cz,rx,ry,rz,a=0):
        dy,dz=y-cy,z-cz
        u,v=dy*cos(a)+dz*sin(a),dz*cos(a)-dy*sin(a)
        return (sqrt(((x-cx)/rx)**2+(u/ry)**2+(v/rz)**2)-1)*min(rx,ry,rz)
    D=anatomy.leg(front,x,y,z)
    x0,_,z0=joints[3]
    D=smin(D,egg(x0,15.4,z0-9,18.3,15.6,21,-.31),6.1)
    for j in [-1.5,-.5,.5,1.5]:
        # Unequal toe lengths and a slightly oblique front edge.
        forward=27.-(4.5 if j<0 else 5.2)*abs(j)
        D=smin(D,egg(x0+8.9*j,11.1,z0-forward,7.3,11.7,12.7,-.26),1.75)
    return -smin(-D,y+0*x+0*z,1.6)

def bind_limb(kind,joints,V,weights,freedom):
    front=kind=='Front'
    x0,_,z0=joints[3]
    x,y,z=V.T
    # Measure along the bisector of each joint. A horizontal cut across the
    # lower leg was pulling the heel with the shin on the reach frame.
    directions=unit(np.diff(A(joints),axis=0))
    plate=[]
    for i in [1,2]:
        dir0=unit(directions[i]+directions[i-1])
        plate.append((np.stack((abs(x),y,z),axis=-1)-A(joints[i]))@dir0)
    for s in [-1,1]:
        key=f'{kind}{s}_'
        blend_h=smooth(159,259,y) if front else smooth(150,243,y)
        mask=freedom*(x*s>0)
        weights[key+'blade']=mask*blend_h
        rest=mask*(1-blend_h)
        reach=smooth(-42,14,plate[0])
        cap=smooth(-10,26,plate[0])
        weights[key+'0']=rest*(1-reach)
        weights[key+'fold1']=rest*reach*(1-cap)
        rest*=reach*cap
        reach=smooth(-25,6,plate[1])
        cap=smooth(-6,21,plate[1])
        weights[key+'1']=rest*(1-reach)
        weights[key+'fold2']=rest*reach*(1-cap)
        rest*=reach*cap
        toes=smooth(36,15,y+.36*(z-z0))
        weights[key+'2']=rest*(1-toes)
        weights[key+'3']=rest*toes
        for toe in [-1.5,-.5,.5,1.5]:
            orb(((x0+9.3*toe)*s,.42,z0-27+abs(toe)*4),(4.1,.96,5.6),'b07868',key+'3','Skin',9,5)
        orb((x0*s,.56,z0-6),(10.2,1.26,7.3),'b87862',key+'3','Skin',12,6)

def paint(V):
    # Ginger agouti guard hairs over a pale undercoat. Markings on either
    # flank break and branch in different places as they reach the belly.
    x,y,z=V.T
    ax=abs(x)
    n=sin(.151*x+.083*y+.021*z)+.61*sin(.219*z-.176*y+.1*x)+.3*cos(.44*z+.19*x+.12*y)
    wisps=.34*sin(.11*y+.102*x+.05*z)+.24*sin(.079*y-.27*z)+.14*n
    high=smooth(172,297,y+7*n)
    field=grad('edc796','d58a4a',.08+.62*high+.13*n+.11*wisps)
    # A warm saddle, broken flank dapples and fine stripe forks.
    trail=z+11*sin(.034*y+.018*z)+3.6*sin(.049*z+.017*x)-.16*(y-232)+1.55*n
    mackerel=cos(.177*trail+.66*sin(.049*z-.013*x))+.37*sin(.25*z+.094*y+.014*x)
    branch=cos(.345*trail-.047*y+.022*x+wisps)
    bars=smooth(.19,1.31,mackerel+.28*branch+.24*n)
    broken=smooth(-1.1,.56,sin(.059*y+.054*z+.082*x)+.34*n)
    marks=bars*(.36+.56*broken)*smooth(152,226,y+10*wisps)
    dorsal=gauss((ax+1.6*n)/11.)*smooth(258,300,y)
    field=mix(field,grad('b36936','d88a4b',.52+.17*n),np.maximum(marks,dorsal*.75)[:,None])
    # The underside and a narrow asymmetric blaze rise onto the face.
    belly=smooth(198,140,y+2*n)*smooth(67,15,ax+2.7*n)*smooth(176,82,abs(z))
    bib=smooth(-130,-202,z+4*n)*smooth(60,22,ax+5*n)*smooth(272,218,y)*smooth(118,163,y)
    lower=gauss((y-104)/53)*smooth(22,51,ax)
    bands=smooth(.27,1.06,cos(.196*y+.040*z+.38*n+sin(.062*z))) * lower
    field=mix(field,colour('c78244'),(.68*bands)[:,None])
    field=mix(field,colour('f8d7a4'),(1.-smooth(36.,131.,y))[:,None]*.56)
    head=smooth(-196,-246,z)
    eye=np.sqrt(((ax-22)/15.1)**2+((y-303-.16*(ax-22))/10.9)**2)
    face=grad('dc9049','f6c580',.43+.17*n+.15*wisps)
    # Crown M, bridge streaks and a long narrow stroke from each outer canthus.
    top=smooth(309,328,y)
    arc=abs(ax-9.-.54*np.maximum(328.-y,0.)+1.35*wisps)
    crown=gauss(arc/3.2)+.78*gauss((ax+.81*wisps)/2.5)+.55*gauss((ax-18+3.1*wisps)/3.3)
    crown*=smooth(311,327,y)*smooth(-214,-260,z)
    crown+=smooth(.44,1.,cos(.266*x+.64*sin(.12*z)+.07*n))*.62*top*smooth(-298,-233,z)
    cheek_y=y-(287+.40*(z+289)+.16*(ax-40)+2.4*wisps)
    cheek=gauss((cheek_y-7.)/4.0)+.76*gauss((cheek_y+7.)/3.8)
    cheek*=smooth(24,46,ax)*smooth(322,301,y)
    face=mix(face,colour('aa5725'),clip(.83*crown+.78*cheek,0,.92)[:,None])
    face=mix(face,colour('ffe8c9'),(gauss((eye-1.16)/.34)*smooth(-268,-297,z)*.82)[:,None])
    face=mix(face,colour('754229'),(smooth(.91,.67,eye)*smooth(-274,-300,z))[:,None])
    bridge=gauss((ax-8.8+.77*wisps)/4.3)*smooth(-304,-321,z)*smooth(281,292,y)
    face=mix(face,colour('ca7d43'),(.73*bridge)[:,None])
    field=mix(field,face,head[:,None])
    muzzle=smooth(-235,-309,z+3.7*wisps)*smooth(291,271,y+.17*ax+1.64*n)
    chin=smooth(-173,-269,z)*smooth(264,246,y+4*n)*smooth(61,30,ax)
    socks=smooth(48+4*n+3*wisps+5*(x<0),25.,y)
    white=np.maximum.reduce([bib,belly,muzzle,chin,socks])
    field=mix(field,grad('f2ddbc','fffbed',.55+.18*n),white[:,None])
    return field

def features():
    # Project fine features on the actual front of the sculpt.
    from scipy.interpolate import LinearNDInterpolator
    V=batches['Coat'][0][0]
    V=V[(V[:,2]<-297)&(V[:,1]<289)]
    skin=LinearNDInterpolator(V[:,:2],V[:,2],fill_value=-301.)
    for sign in (-1,1):
        eye(sign)
        ear(sign)
        whiskers(sign,skin)
    nose()
    mouth(skin)


def eye(s):
    # The upper and lower canthi are asymmetric. The iris sits inside
    # a receding outer corner and behind a pigmented, fur-lined eyelid.
    def lens(u,v):
        x=21.9+10.45*u
        h=np.maximum(.0,1.-u*u)**.73
        y=302.6+1.22*u+v*h*(7.19+.57*v-.45*u)
        z=-312.5+4.9*u+4.37*(u*u+v*v*h*h)
        return x,y,z
    lid=f'Lid{s}'
    v,u=np.meshgrid(np.linspace(-1.,1.,45),np.linspace(-1.,1.,63),indexing='ij')
    x,y,z=lens(u,v)
    X,Y=(x-20.37)/8.93,(y-302.65)/8.63
    a=np.arctan2(Y,X)
    r=sqrt(X*X+Y*Y)
    rim=smooth(.82,1.05,r)
    streaks=.53*sin(77*a+3.1*r+sin(62*a))+.39*sin(24*a+4.33*r)+.37*sin(49*a-2.7*r)
    C=grad('96b47e','dfd191',.38+.24*Y+.27*streaks)
    C=mix(C,colour('b59254'),(.8*gauss((r-.55)/.18))[...,None])
    C=mix(C,colour('30211a'),rim[...,None])
    pupil=sqrt((X/(.439+.023*sin(a)))**2+(Y/.906)**2)
    C=mix(C,colour('0f1518'),(1.-smooth(.93,1.05,pupil))[...,None])
    C=mix(C,colour('1e1713'),smooth(.38,.93,Y)[...,None]*.83)
    C=mix(C,colour('adc6d0'),(gauss((Y-.33)/.22)*gauss((X+.15*s)/.69)*.34)[...,None])
    inner=(1-smooth(.39,.99,np.maximum(abs(u),abs(v)))).ravel()
    add('Cornea',np.stack([s*x,y,z],axis=-1),grid(len(v),v.shape[1],False),
        {lid:1-inner,f'Pupil{s}':inner},C.reshape(-1,3),s>0)
    for k in (-1.,1.):
        w,q=np.meshgrid(np.linspace(0.,1.,12),np.linspace(-1.,1.,57),indexing='ij')
        px,py,pz=lens(q,k)
        px=px+w*5.8*q
        py=py+w*(k*6.1+1.06*q)*(1.-.94*abs(q)**5)
        pz=pz+1.8*q*w+10.*w*w-.7*sin(pi*w)+3.6*w*abs(q)**4
        T=w.ravel()
        W={lid:1-T,'Head':T}
        hue=grad('87603e','ebca94',smooth(0,.57,T))
        hue=mix(hue,colour('efad64'),smooth(.52,1.,T)[:,None])
        add('Lids',np.stack([px*s,py,pz],axis=-1),grid(len(w),w.shape[1],False),W,hue,k*s>0)
        x,y,z=lens(q[0],k)
        tube(np.stack([x*s,y,z-.22],axis=-1),(.74+.17*k)*(.81+.23*cos(pi*q[0])),
             '4e2e22',lid,'Skin',8)
    for du,dv,r in [(-.29*s,.39,1.17),(-.103*s,.53,.44),(.39*s,-.30,.29)]:
        x,y,z=lens(du,dv)
        orb((s*x,y,z-.24),(r,r*.79,r*.55),'fff6df',lid,'Shine',12,8)


def ear(s):
    # Triangular, outward-leaning ears. Each shell curls around the concha,
    # with a folded outer lip and soft pale tufts along the leading edge.
    v,u=np.meshgrid(np.linspace(0.,1.,39),np.linspace(-1.,1.,35),indexing='ij')
    width=(1-v)**.61*(28.7+2.7*sin(v*pi))+.8
    x=28.7+32.9*v+u*width+1.7*sin(pi*v)
    y=296+84.*v-8.*u*(1-v)+1.2*v*(1-u*u)
    z=-246+18.7*v+u*width*.76
    edge=10.4*abs(u)**3*(1-v)
    curl=4.4*gauss((u-.71)/.29)*gauss((v-.41)/.22)
    front=z-edge+5.*(1-u*u)*(1-v)-curl
    shell=z+3.+19*(1-u*u)*(1-v)
    P=np.stack([x*s,y,front],axis=-1).reshape(-1,3)
    B=np.stack([x*s,y,shell],axis=-1).reshape(-1,3)
    C=grad('9d584c','f5b5a7',v*.71+.14*u+.14+.033*sin(18*u+11*v))
    C=mix(C,colour('f8d5a5'),smooth(.37,.95,abs(u))[...,None])
    C=mix(C,colour('d79052'),smooth(.78,1,v)[...,None])
    G=grid(len(v),v.shape[1],False)
    outer=grad('bd733b','efbc82',.46+.14*cos(x*.21+v*3)+.14*sin(y*.16))
    amount=smooth(.06,.38,v).ravel()
    W={'Head':1-amount,f'Pinna{s}':amount}
    add('Skin',P,G,W,C.reshape(-1,3),s>0)
    add('Coat',B,G,W,outer.reshape(-1,3),s<0)
    idx=np.arange(len(P)).reshape(v.shape)
    edge=np.r_[idx[:,0],idx[-1,1:],idx[-2::-1,-1]]
    WW={k:np.tile(val[edge],2) for k,val in W.items()}
    add('Coat',np.vstack((P[edge],B[edge])),grid(2,len(edge),False),WW,'d89057',s<0)
    radius=1.53-.6*v.ravel()[edge]
    tube(P[edge],radius,'eabb87',{k:val[edge] for k,val in W.items()},'Coat',9)
    for j in range(235):
        a=rng.integers(7,30)
        b=rng.choice([1,2,3,4,25,26,27,28,29,30,31,32])
        p=P[idx[a,b]]
        end=p+[s*np.sign(16-b)*rng.uniform(1,13),rng.uniform(3,14),rng.uniform(-6,.9)]
        t=np.linspace(0,1,6)
        tuft=mix(p,end,t[:,None])
        tuft[:,2]-=1.2*sin(pi*t)
        tube(tuft,mix(.32,.021,t),'ffebce',f'Pinna{s}','Silk',4)


def whiskers(s,skin):
    for j in range(13):
        t=np.linspace(0,1,16)
        u=j/12.
        x0=10.6+2.3*(j%4)+rng.uniform(-.48,.48)
        y0=276.-10.7*u+.28*(x0-14)
        z0=float(skin(x0*s,y0))
        root=A([x0*s,y0,z0+.3])
        tip=A([(81+26*sin(2.7*u)+rng.uniform(-7,6))*s,288-61*u+rng.uniform(-7,7),-301+rng.uniform(-14,12)])
        p=mix(root,tip,t[:,None])
        p[:,1]+=rng.uniform(4.,10.)*sin(pi*t)
        p[:,2]-=rng.uniform(8.,16.)*sin(pi*t)
        amount=smooth(.0,.35,t)
        tube(p,mix(.26,.061,t),'fff3d3',{'Head':1-amount,f'Bristle{s}':amount},'Silk',5)
    for j in range(4):
        t=np.linspace(0,1,14)
        p=spline([[s*(19+3*j),321,-294+j*2],[s*(24+5*j),339,-309+3*j],
                  [s*(31+9*j),361-5*j,-308+6*j]],len(t))
        tube(p,mix(.24,.025,t),'fbe4b8','Head','Silk',4)


def nose():
    # Leather slopes down towards the white muzzle. The slits curve laterally
    # into the darker alar fold instead of two circular nostril beads.
    v,u=np.meshgrid(np.linspace(0,1,25),np.linspace(0,2*pi,41,endpoint=False),indexing='ij')
    x=cos(u)*(.73+8.64*v**.63)*(1-.13*v**9)
    y=274.3+8.7*v+.90*gauss((abs(cos(u))-.58)/.24)*v
    z=-334.6+sin(u)*(4.65+.98*v)-.41*sin(v*pi)
    C=grad('8d5351','f8a198',.13+.79*v+.06*sin(4*u))
    add('Skin',np.stack([x,y,z],axis=-1),grid(len(v),v.shape[1]),'Head',C.reshape(-1,3),True)
    orb((0,282.7,-334.3),(7.7,1.23,5.63),'eb9685','Head','Skin')
    for s in (-1,1):
        fold=spline([[s*3.4,278.7,-339.44],[s*3.8,279.7,-339.06],[s*5.25,280.0,-338.96],
                     [s*6.5,279.6,-338.14],[s*7.7,279.5,-336.22]],18)
        tube(fold,np.linspace(.84,.24,len(fold)),'673f37','Head','Skin',9)
        tube(fold+[0,.72,0],.47,'eb9984','Head','Skin',7)


def mouth(skin):
    # Both lips follow the cheeks at rest. The lower edge follows the jaw.
    y=np.linspace(275.6,261.3,25)
    z=skin(np.zeros_like(y),y)-.53
    tube(np.stack([np.zeros_like(y),y,z],axis=1),.35,'976352','Head','Skin',7)
    v,u=np.meshgrid(np.linspace(0,1,18),np.linspace(-1.,1.,61),indexing='ij')
    x=16.3*u
    y=261.2-1.82*sin(abs(u)*pi*.66)-.18*v
    z=skin(x,y)-.78-.57*sin(v*pi)
    jaw=v*np.maximum(0,1-u*u)**1.54
    palate=grad('452024','f59e96',smooth(.48,.84,v.ravel())*gauss(u.ravel()*1.7))
    add('Skin',np.stack([x,y,z],axis=-1),grid(len(v),v.shape[1],False),
        {'Jaw':jaw.ravel(),'Head':1-jaw.ravel()},palate)
    rim=np.stack([x[0],y[0],z[0]],axis=-1)
    tube(rim,mix(.45,.1,abs(u[0])),'99604c','Head','Skin',7)


def tail():
    # The dorsal stripe feathers out toward the tip. Sparse rings fade
    # along the cream underside rather than wrapping around a cylinder.
    t=np.linspace(0,1,147)
    width=(15.4+4.6*gauss(t/.12)-3.5*t+1.2*gauss((t-.87)/.15))
    width*=sqrt(1-.999*smooth(.963,1.,t))
    a=2*pi*np.arange(32)/32
    V=np.stack([width[:,None]*cos(a),270+width[:,None]*sin(a),
                np.broadcast_to(188.+322*t[:,None],(len(t),len(a)))],axis=-1)
    n=.46*sin(2*a+42*t[:,None])+.24*sin(5*a+67*t[:,None])+.37*sin(25*t[:,None]+a)
    streak=cos(14.8*pi*t[:,None]+.75*sin(t[:,None]*18)+n)
    bars=smooth(-.21,1.08,streak)*(.48+.25*sin(a))
    base=grad('f4c996','da904d',.5+.34*sin(a)+.11*n)
    C=mix(base,colour('ad5f2d'),bars[...,None])
    C=mix(C,colour('fcf0d7'),smooth(.912,.969,t[:,None]+.017*n)[...,None])
    W={f'Tip{i}':np.repeat(clip(1-abs(t*14-i),0,1),len(a)) for i in range(15)}
    add('Coat',V,grid(len(t),len(a)),W,C.reshape(-1,3))

def guard_hairs(count=47100):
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
    slow=smooth(-217,-292,z)
    L=rng.uniform(4.5,11.3,count)*(1-.58*slow)*smooth(8,45,y)
    L*=1.-smooth(-295,-313,z)*smooth(280,261,y)*smooth(27,18,abs(x))
    # Fine short hairs over the outer ear, a deeper ruff behind the jaw.
    L*=1.-.72*smooth(317,351,y)
    L*=1.+.38*gauss((z+214.)/43.)*gauss((y-251.)/31.)
    # A groom radiating away from the muzzle, down the flanks, back over the spine.
    flow=np.stack([slow*x*.017, -.66+1.13*slow*clip((y-280)/35,-1,1), .97+.11*cos(y*.05)],axis=-1)
    flow[y<155]=[0,-1,.18]
    flow[z>202]=[0,-.04,1]
    flow+=rng.normal(0,.19,flow.shape)
    tangent=unit(flow-norm*np.sum(flow*norm,axis=1,keepdims=True))
    span=unit(np.cross(norm,tangent))*rng.uniform(.18,.56,count)[:,None]
    P0=P-.52*norm
    P1=P+L[:,None]*(tangent*.92+norm*rng.uniform(.18,.50,count)[:,None])
    V=np.concatenate([P0-span,P0+span,P1],axis=0)
    fibers=np.arange(len(V)).reshape(3,-1).T
    C=sample(C)*rng.uniform(.91,1.12,count)[:,None]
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
    pad([0,199,-230],[69,43,23],5,'492b1c','Leather')
    # Wine-coloured side grip, saddle stitches, rewind dial and lens index.
    pad([28.1,194,-230],[14,34,25.9],4,'532f20','Leather')
    pad([-30.7,194,-230],[9,31,24],4,'3e2418','Leather')
    for s in (-1,1):
        for y in np.arange(182.,208.,3.2):
            line=[[s*25.8,y,-243.1],[s*25.8,y+1.6,-243.1]]
            tube(line,.23,'c69f6d','Bellows','Leather',5)
        for t in np.arange(26)*2*pi/26:
            x=s*24+5.1*cos(t)
            z=-229+5.1*sin(t)
            tube([[x,219.6,z],[x,222.6,z]],.34,'bc955f','Bellows','Metal',5)
    orb((16.1,206.7,-245.),(1.4,1.4,.51),'a14023','Bellows','Metal',10,7)
    pad([0,214,-230],[70,10,24],4,'d4b481')
    pad([0,179,-230],[70,4,24],2,'ad854f')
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
        P=spline([[0,328,-162],[s*34,311,-161],[s*47,289,-166],[s*48,266,-183],
                  [s*48,239,-209],[s*37,214,-230]],len(t))
        w=smooth(.52,1,t)
        for i,col in enumerate(('65341d','78432b','b67a49')):
            phase=t*53*pi+2*pi*i/3
            Q=P+np.stack([cos(phase),.71*sin(phase),.71*sin(phase)],axis=-1)*1.45
            tube(Q,1.33,col,{'Neck':1-w,'Bellows':w},'Leather',6)

def set_carriage():
    # Shorten the facial plane towards the stop, and lift the occiput.
    # The pendant and strap have their own transforms under the neck.
    def place(V):
        x,y,z=V.T
        h=smooth(-161,-235,z)*smooth(203,257,y)
        return np.stack((x,y+h*(8.4-.019*(z+260)),z+h*(.095*(-222-z)+4.2*gauss((y-265.)/22.)*smooth(10.,41.,abs(x)))),axis=-1)
    for name in ['Coat','Tufts','Skin','Lids','Cornea','Silk','Shine']:
        for V,_,_,_ in batches[name]:
            V[:]=place(V)
    for parts in batches.values():
        for V,_,W,_ in parts:
            pendant=W[:,bones.index('Bellows')]
            V[:]=V+(A(rig['Bellows'])-V)*(.092*pendant[:,None])
    for key,pos in rig.items():
        rig[key]=place(A(pos))


def export():
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    ctx=bpy.context
    # Preserve the section drawings alongside editable meshes, vertex groups
    # and materials in the .blend delivered to the artist.
    bpy.data.texts.load(str(Path(__file__).with_name('anatomy.py')))
    bpy.data.texts.load(str(Path(__file__)))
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
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'build'/'Ginger-v2.blend'),compress=True)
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
    set_carriage()
    export()
