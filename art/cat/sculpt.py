"""Misha, an original domestic shorthair. Run with the Python environment in docs/CAT.md.
All sculpt/rig coordinates are millimetres, Y up, nose along -Z. No external assets."""
from pathlib import Path
import os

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
chains={'Front':[(41,229,-146),(42,147,-100),(37,57,-145),(35,17,-151)],
        'Back':[(41,241,140),(45,154,83),(43,81,151),(39,17,125)]}
rig={'Pelvis':(0,231,124),'Spine':(0,220,4),'Chest':(0,231,-126),
     'Neck':(0,254,-164),'Head':(0,287,-211),'Jaw':(0,268,-255),
     'Bellows':(0,200,-229)}
for i in range(15):
    rig[f'Tip{i}']=(0,269,179+23*i)
for s in [-1,1]:
    rig[f'Pinna{s}']=(42*s,330,-220)
    rig[f'Bristle{s}']=(16*s,273,-289)
    rig[f'Lid{s}']=(24*s,300,-289)
    rig[f'Pupil{s}']=(24*s,300,-300)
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
    coords=(np.arange(-88,89,2.2),
            np.r_[np.arange(-6,35,1.8),np.arange(35,256,3.2),np.arange(256,364,1.8)],
            np.r_[np.arange(-330,-245,1.4),np.arange(-245,240,2.9)])
    x,y,z=np.ix_(*(v.astype(np.float32) for v in coords))
    def egg(cx,cy,cz,rx,ry,rz,a=0):
        dx=x if cx==0 else abs(x)
        dy,dz=y-cy,z-cz
        u,v=dy*cos(a)+dz*sin(a),dz*cos(a)-dy*sin(a)
        return (sqrt(((dx-cx)/rx)**2+(u/ry)**2+(v/rz)**2)-1)*min(rx,ry,rz)
    # A deep ribcage tapering into the abdomen, narrow pelvis, long neck.
    D=egg(0,218,-76,62,81,112)
    for p,r in [
        ((0,217,-13,58,77,112,-.11),23),
        ((0,236,117,51,70,83),26),
        ((0,253,45,51,52,115,.04),26),
        ((0,198,-136,48,57,65,-.27),23),
        ((0,252,-163,48,55,92,.53),26),
        ((0,273,-196,46,54,76,.32),22),
        ((0,297,-239,56,56,66),17),
        ((27,284,-241,33,39,49),13),
        ((33,276,-232,29,30,36),11),
        ((0,269,-266,37,30,37),11),
        ((0,286,-289,13,22,22,-.27),7),
        ((12.3,272,-295,16.3,14.4,20),7),
        ((0,253,-288,20,11,19),4),
        ((28,312,-277,18,10,16,.20),8),
        ((23,267,-114,27,42,38,.22),18),
        ((20,247,126,37,48,65,-.19),19),
    ]:
        D=smin(D,egg(*p),r)
    D=-smin(-D,egg(24.8,301,-292,12.6,10.4,11.4),3.9)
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
    head=smooth(-173,-225,z-y*.27+73)*smooth(177,223,y)
    neck=(1-head)*smooth(-106,-190,z-y*.1+23)*smooth(153,221,y)
    rest=1-neck-head
    jaw=smooth(264,253,y)*smooth(-272,-298,z)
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
    def link(p,q,r1,r2):
        v=A(q)-A(p)
        dx,dy,dz=x-p[0],y-p[1],z-p[2]
        t=clip((dx*v[0]+dy*v[1]+dz*v[2])/np.dot(v,v),0,1)
        return sqrt((dx-v[0]*t)**2+(dy-v[1]*t)**2+(dz-v[2]*t)**2)-mix(r1,r2,t)
    if front:
        D=egg(37,220,-123,29,79,43,.16)
        D=smin(D,egg(36,242,-129,28,52,39,.47),13)
        D=smin(D,egg(41,172,-119,23,48,31,-.29),14)
        D=smin(D,egg(41,124,-111,18.7,36,21,.41),9)
        radii=[25,20,14.1,14.6]
    else:
        D=egg(35,222,127,36,83,60,.19)
        D=smin(D,egg(41,192,114,31,64,50,.55),19)
        D=smin(D,egg(43,160,103,26,46,39,.52),13)
        D=smin(D,egg(43,132,107,23,49,26,-.77),12)
        D=smin(D,egg(42,139,135,19,44,21,-.37),9)
        radii=[30,25,15.2,13.8]
    for j in range(3):
        D=smin(D,link(*joints[j:j+2],*radii[j:j+2]),[14,10,5][j])
    x0,_,z0=joints[3]
    D=smin(D,egg(x0,16.3,z0-9,19.5,16.5,23),4)
    for j in [-1.5,-.5,.5,1.5]:
        D=smin(D,egg(x0+9.4*j,11.4,z0-28+abs(j)*4,7.4,12,12),2)
    D=-smin(-D,y+0*x+0*z,1.8)
    return D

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
    x,y,z=V.T
    ax=abs(x)
    # Marbled broken tabby, with a warmer saddle and a creamy undercoat.
    n=sin(z*.125+cos(y*.18)+sin(x*.06))+sin(x*.32+y*.18+z*.035)*.52
    a=z*.142+1.07*sin(.069*z)+1.2*sin(.035*y+.017*z+.19*sin(.07*x))+.011*x
    v=cos(a-.018*y-.011*x+.30*n)+.18*n+.30*cos(.26*z+sin(y*.029))
    stripes=smooth(.03,1.08,v)*smooth(126,242+14*n,y)
    dorsal=gauss((ax+3*n)/19)*smooth(232,293,y)
    warmth=.5+.18*n+.21*gauss((y-235)/59)
    field=grad('d8a678','f5bc77',warmth)
    field=mix(field,grad('b46a37','d5904d',.48+.23*n),np.maximum(stripes,dorsal)[:,None])
    h=smooth(-176,-229,z)
    crown=smooth(.06,.98,cos(.342*ax+sin(z*.081)+.31*n+sin(y*.09)))*smooth(304,331+n*3,y)
    cheek=smooth(.13,.96,cos(.32*(y-.31*z-.21*ax)+.36*n))*smooth(21,46,ax)*smooth(306,285,y)
    eye=sqrt(((ax-25)/16.1)**2+((y-300-.17*(ax-24))/11.5)**2)
    face=grad('d68c49','ffcf8b',.49+.15*n)
    face=mix(face,colour('a35528'),(np.maximum(crown,cheek)*.74)[:,None])
    face=mix(face,colour('ffe2ba'),(gauss((eye-1.10)/.36)*smooth(-246,-276,z))[:,None])
    face=mix(face,colour('743e2c'),(smooth(1.02,.76,eye)*smooth(-268,-283,z))[:,None])
    field=mix(field,face,h[:,None])
    f=smooth(-22,-68,z)
    ankle=smooth(-.21,.96,cos(y*.247+.62*n+z*.021))*smooth(174,96,y)
    field=mix(field,colour('ae683e'),(ankle*.63)[:,None])
    bib=smooth(-115,-200,z)*smooth(66,22,ax+3*n)*smooth(284,238,y)*smooth(112,162,y)
    belly=smooth(194,126,y)*smooth(66,18,ax+4*n)*smooth(163,88,abs(z))
    muzzle=smooth(-222,-290,z)*smooth(291,270,y+ax*.13+2*n)
    boots=smooth(66+7*n+f*10,34+f*8,y)
    white=np.maximum.reduce([bib,belly,muzzle,boots])
    field=mix(field,grad('f4daba','fff7e6',.53+.18*n),white[:,None])
    return field

def features():
    # The amber-green iris is a convex meniscus under an oblique almond opening.
    for s in [-1,1]:
        lid=f'Lid{s}'
        def cornea(u,v):
            x=24.8+11.89*u
            y=300+.154*(x-25)+(9.82*v+.28)*np.maximum(0,1-u*u)**.57
            z=-299.7+.49*(x-25)+4.82*(u*u+v*v*(1-u*u))
            return x,y,z
        v,u=np.meshgrid(np.linspace(-1,1,39),np.linspace(-1,1,53),indexing='ij')
        x,y,z=cornea(u,v)
        X,Y=(x-23.9)/10.1,(y-300)/10.2
        a=np.arctan2(Y,X)
        r=sqrt(X*X+Y*Y)
        streaks=sin(43*a+2.5*r+sin(28*a))+sin(19*a+.76*r)*.64
        C=grad('6cba90','ebe697',.36+.32*Y+.20*streaks)
        C=mix(C,colour('cabe61'),gauss((r-.48)/.17)[...,None])
        C=mix(C,colour('361e14'),smooth(.90,1.14,r)[...,None])
        C=mix(C,colour('0e1518'),(1-smooth(.94,1.08,sqrt((X/.53)**2+(Y/.93)**2)))[...,None])
        C=mix(C,colour('14141b'),smooth(.34,1,Y)[...,None]*.82)
        C=mix(C,colour('9fb4c9'),(gauss((Y-.40)/.235)*gauss((X+.15*s)/.65)*.47)[...,None])
        inner=(1-smooth(.34,.99,np.maximum(abs(u),abs(v)))).ravel()
        add('Cornea',np.stack([x*s,y,z],axis=-1),grid(len(v),v.shape[1],False),
            {lid:1-inner,f'Pupil{s}':inner},C.reshape(-1,3),s>0)
        # Upper and lower lids close over the globe. The far edge buries into the socket.
        for side in (-1,1):
            t,q=np.meshgrid(np.linspace(0,1,7),np.linspace(-1.,1.,49),indexing='ij')
            lx,ly,lz=cornea(q,side)
            px=lx+t*4*q
            py=ly+t*(5.9*side+.92*q)
            pz=lz+.55*q*t+12*t**2-1.2*sin(pi*t)
            T=t.ravel()
            W={lid:1-T,'Head':T}
            hue=grad('965535','ffce98',smooth(0,.27,T))
            add('Lids',np.stack([px*s,py,pz],axis=-1),grid(len(t),t.shape[1],False),W,hue,side*s>0)
        for a,b,r in [(-.166*s,.43,1.53),(.175*s,.573,.66),(.35*s,-.62,.45)]:
            x0,y0,z0=cornea(a,b+.207*(-a))
            orb((s*x0,y0,z0-.20),(r,r,r*.49),'fff9e8',lid,'Shine',10,7)
        for t in [-1,1]:
            x,y,z=cornea(u[0],t)
            tube(np.stack([x*s,y,z-.18],axis=1),1.+t*.27,'43211c',lid,'Skin',7)
        # Cheek whiskers. Taper and follow individual paths to break symmetry.
        for j in range(10):
            t=np.linspace(0,1,12)
            u=j/9
            x0,y0,z0=10+(.7*j%2)*5,279-u*13,-314+sin(j)*1.3
            root=A([x0*s,y0,z0])
            p=mix(root,A([(82+23*sin(2.4*u)+rng.uniform(-5,5))*s,296-67*u,-292+rng.uniform(-12,10)]),t[:,None])
            p[:,1]+=8*sin(pi*t)
            p[:,2]-=5*sin(pi*t)
            touch=smooth(0,.35,t)
            tube(p,mix(.31,.09,t),'fff5db',{'Head':1-touch,f'Bristle{s}':touch},'Silk',5)

        for j in range(4):
            t=np.linspace(0,1,10)
            p=spline([[s*(19+3*j),319,-291+j*2],[s*(24+5*j),340,-304+3*j],[s*(29+9*j),360-5*j,-300+6*j]],10)
            tube(p,mix(.36,.035,t),'ffe2b7','Head','Silk',4)
        # Pinnae curved around a pink, fur-lined concha.
        v,u=np.meshgrid(np.linspace(0,1,25),np.linspace(-1,1,23),indexing='ij')
        width=(1-v)**.64*(26.2+1.6*sin(v*pi))+1.1
        x=35+u*width+v*23+4.4*sin(v*pi)-7.2*(1-smooth(0,.35,v))*smooth(.2,1,u)
        y=309+69*v-9*u*(1-v)+1.2*v*(1-u*u)-2.1*(1-abs(u))*(1-v)
        z=-234+v*16+u*width*.89
        rim=z-(10+3.7*sin(v*1.6*pi))*abs(u)**3*(1-v)
        front=rim+6*(1-u*u)*(1-v)+2.4*sin(11*u+v*4)*(1-v)
        shell=z+3+23*(1-u*u)*(1-v)
        P=np.stack([x*s,y,front],axis=-1).reshape(-1,3)
        B=np.stack([x*s,y,shell],axis=-1).reshape(-1,3)
        C=grad('af6956','ffb5a0',v*.78+u*.11+.16)
        C=mix(C,colour('ffe3b5'),smooth(.35,.91,abs(u))[...,None])
        C=mix(C,colour('dfa04b'),smooth(.84,1,v)[...,None])
        G=grid(len(v),v.shape[1],False)
        outer=grad('b7693c','f4b069',.44+.18*cos(x*.26+v*4)+.12*sin(y*.16))
        ear=smooth(-.04,.34,v).ravel()
        W={'Head':1-ear,f'Pinna{s}':ear}
        add('Skin',P,G,W,C.reshape(-1,3),s>0)
        add('Coat',B,G,W,outer.reshape(-1,3),s<0)
        idx=np.arange(len(P)).reshape(v.shape)
        edge=np.r_[idx[:,0],idx[-1,1:],idx[-2::-1,-1]]
        WW={k:np.tile(val[edge],2) for k,val in W.items()}
        add('Coat',np.vstack((P[edge],B[edge])),grid(2,len(edge),False),WW,'ef9c45',s<0)
        tube(P[edge],np.linspace(2.02,1.4,len(edge)),'efb070',{k:val[edge] for k,val in W.items()},'Skin',8)
        for j in range(220):
            a=rng.integers(3,19)
            b=rng.choice([1,2,3,15,16,17,18,19,20,21])
            p=P[idx[a,b]]
            t=np.linspace(0,1,4)
            end=p+[s*np.sign(9-b)*rng.uniform(2,13), rng.uniform(3,14),rng.uniform(-8,-2)]
            tube(mix(p,end,t[:,None]),mix(.38,.03,t),'ffe9c2',f'Pinna{s}','Silk',4)

    # Pink nose leather and philtrum.
    t=np.linspace(0,1,14)
    v,u=np.meshgrid(t,2*pi*np.arange(23)/23,indexing='ij')
    x=cos(u)*(1+9.1*v**.72)*(1-.19*v**9)
    y=277.8+9.6*v+.65*gauss((abs(cos(u))-.62)/.28)*v
    z=-311.9+sin(u)*(4.1+1.3*v)
    C=grad('a0504b','ffa191',.21+.70*v+.08*sin(4*u))
    add('Skin',np.stack([x,y,z],axis=-1),grid(len(v),v.shape[1]),'Head',C.reshape(-1,3),True)
    orb((0,286.7,-312),(8.2,1.20,4.76),'e99283','Head','Skin')
    # Project the lips onto the actual triangulated muzzle instead of fixing
    # their depth. Its two closing edges have different jaw weights.
    from scipy.interpolate import LinearNDInterpolator
    V=batches['Coat'][0][0]
    V=V[(V[:,2]<-290)&(V[:,1]<285)]
    lip=LinearNDInterpolator(V[:,:2],V[:,2],fill_value=-292.)
    for s in [-1,1]:
        orb([5.4*s,283,-315.74],[1.68,.92,.62],'733633','Head','Skin')
        crest=spline([[s*3.6,282.7,-316.85],[s*4.1,284,-316.44],[s*5.7,284.5,-315.9],[s*7,283.7,-314.9],[s*7.7,282.7,-312.6]],15)
        tube(crest,.46,'e79182','Head','Skin',7)
    y=np.linspace(278,260.,24)
    z=lip(np.zeros_like(y),y)-.54
    tube(np.stack([np.zeros_like(y),y,z],axis=1),.44,'945448','Head','Skin',7)
    v,u=np.meshgrid(np.linspace(0,1,16),np.linspace(-1,1,63),indexing='ij')
    x=18.4*u
    y=260.6-2.16*sin(abs(u)*pi)+1.27*u*u-.61*v
    z=lip(x,y)-.93-.54*sin(v*pi)
    jaw=v*np.maximum(0,1-u*u)**1.37
    palate=grad('422124','ff9c99',smooth(.43,.84,v.ravel())*gauss(u.ravel()*1.8))
    add('Skin',np.stack([x,y,z],axis=-1),grid(len(v),v.shape[1],False),
        {'Jaw':jaw.ravel(),'Head':1-jaw.ravel()},palate)
    rim=np.stack([x[0],y[0],z[0]],axis=-1)
    tube(rim,mix(.42,.12,abs(u[0])),'9d644f','Head','Skin',7)
    orb((0,256,-296),(10,1.6,6),'ce8172','Jaw','Skin')

def tail():
    # A straight bind pose lets the runtime curve the tail without stretching its fur.
    t=np.linspace(0,1,120)
    radius=(15.4+3.1*sin(t*pi)+2*gauss((t-.86)/.11))*(1-smooth(.956,1,t)*.99)
    P=A([[0,269,179],[0,269,501]])
    V=mix(P[0],P[1],t[:,None])
    wave=cos(17.2*pi*t+.29*sin(29*t))
    C=grad('eeba73','b56334',smooth(-.42,.78,wave))
    C=mix(C,colour('ffe1b3'),smooth(.91,.967,t)[:,None])
    W={f'Tip{i}':clip(1-abs(t*14-i),0,1) for i in range(15)}
    tube(V,radius,C,W,'Coat',24)

def guard_hairs(count=34500):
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
    L=rng.uniform(3.6,9.6,count)*(1-.58*slow)*smooth(8,45,y)
    L*=1.-smooth(-285,-304,z)*smooth(278,261,y)*smooth(27,18,abs(x))
    # A groom radiating away from the muzzle, down the flanks, back over the spine.
    flow=np.stack([slow*x*.017, -.66+1.13*slow*clip((y-280)/35,-1,1), .97+.11*cos(y*.05)],axis=-1)
    flow[y<155]=[0,-1,.18]
    flow[z>202]=[0,-.04,1]
    flow+=rng.normal(0,.19,flow.shape)
    tangent=unit(flow-norm*np.sum(flow*norm,axis=1,keepdims=True))
    span=unit(np.cross(norm,tangent))*rng.uniform(.18,.69,count)[:,None]
    P0=P-.52*norm
    P1=P+L[:,None]*(tangent*.92+norm*rng.uniform(.25,.55,count)[:,None])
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

def refine_profile():
    def settle(verts):
        x,y,z=verts.T
        h=smooth(-169,-240,z)*smooth(204,256,y)
        d=smooth(-259,-313,z)
        return np.stack((x,y+h*(17+(y-290)*.058-5*d),z-h*(12+6*d+8.1*smooth(-298,-317,z)*smooth(257,283,y))),axis=-1)
    for parts in batches.values():
        for V,_,_,_ in parts:
            V[:]=settle(V)
    for key,pos in rig.items():
        rig[key]=settle(A(pos))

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
    refine_profile()
    export()
