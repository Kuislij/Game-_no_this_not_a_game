"""Small model workshop for the house. Y up, metres, portal faces +Z.
Meshes are joined per finish. Repeats retain linked mesh data in the library.
"""
from pathlib import Path
from math import sin, cos, pi, tau, sqrt, atan2, exp
import numpy as np
from mathutils import Matrix, Vector
import bpy
import random

ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / 'build/salon'
DEST.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
A = lambda p: np.asarray(p, float)
BL = Matrix.Rotation(pi/2,4,'X')
def col(c):
    return A(list(bytes.fromhex(c)))/255. if isinstance(c,str) else A(c)
def unit(v):
    return v / max(np.linalg.norm(v),1e-10)
def turn(yaw=0.,pitch=0.,roll=0.):
    return A(Matrix.Rotation(yaw,3,'Y') @ Matrix.Rotation(pitch,3,'X') @ Matrix.Rotation(roll,3,'Z'))
def bez(a,b,c,d,n):
    t = np.linspace(0,1,n)[:,None]
    return (1-t)**3*A(a)+3*t*(1-t)**2*A(b)+3*t*t*(1-t)*A(c)+t**3*A(d)
def distances(p):
    return np.r_[0,np.cumsum(np.linalg.norm(np.diff(A(p),axis=0),axis=-1))]

class Batch:
    def __init__(self):
        self.v,self.f,self.c,self.uv,self.s=[],[],[],[],[]
    def add(self,v,f,color,uv=None,smooth=True):
        k = len(self.v)
        self.v.extend(v)
        self.f.extend((np.array(f)+k).tolist())
        self.c.extend(np.broadcast_to(col(color),(len(v),3)))
        self.uv.extend(A(v)[:,:2] if uv is None else uv)
        self.s.extend([smooth]*len(f))
    def mesh(self,name):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata((A(self.v)[:,[0,2,1]]*A([1,-1,1])).tolist(),[],self.f)
        mesh.update()
        mesh.polygons.foreach_set('use_smooth',np.asarray(self.s,dtype=bool))
        colors = mesh.color_attributes.new(name='Enamel',type='BYTE_COLOR',domain='POINT')
        colors.data.foreach_set('color_srgb',np.c_[np.clip(A(self.c),0,1),np.ones(len(self.v))].astype(np.float32).ravel())
        mesh.color_attributes.active_color=colors
        layer=mesh.uv_layers.new(name='Metres')
        indices=np.empty(len(mesh.loops),dtype=np.int32)
        mesh.loops.foreach_get('vertex_index',indices)
        uv=A(self.uv)[indices]
        uv[:,1]=1-uv[:,1]
        layer.data.foreach_set('uv',uv.astype(np.float32).ravel())
        return mesh

class Model:
    def __init__(self,name):
        self.name=name
        self.batches={}
        self.meshes={}
        self.reset()
    def reset(self):
        self.axes=np.eye(3)
        self.center=A([0,0,0])
    def at(self,pos,axes=None):
        self.center=A(pos)
        self.axes=A(axes) if axes is not None else np.eye(3)
        return self
    def add(self,finish,color,v,f,uv=None,smooth=True):
        if finish not in self.batches:
            self.batches[finish]=Batch()
        if np.linalg.det(self.axes)<0:
            f=np.array(f)[:,::-1]
        self.batches[finish].add(A(v)@self.axes.T+self.center,f,color,uv,smooth)
    def grid(self,m,c,rows,wrap=False,flip=False,uv=None,smooth=True):
        p=A(rows)
        h,w=p.shape[:2]
        idx=np.arange(h*w).reshape(h,w)
        a=idx[:-1,:]
        b=np.roll(a,-1,axis=1)
        if not wrap:
            a,b=a[:,:-1],b[:,:-1]
        f=np.stack([a,b,b+w,a+w],axis=-1).reshape(-1,4)
        if uv is None:
            u=distances(p[h//2])
            v=distances(p[:,w//2])
            uv=np.stack(np.meshgrid(u,v),axis=-1)
        self.add(m,np.broadcast_to(col(c),p.shape).reshape(-1,3),p.reshape(-1,3),f[:,::-1] if flip else f,A(uv).reshape(-1,2),smooth)
    def loft(self,m,c,profile,pos=(0,0,0),n=12,mod=None,smooth=True):
        rows=[]
        for i,(y,r,*d) in enumerate(profile):
            row=[]
            for j in range(n):
                t=tau*j/n
                x=r*sin(t)+(d[2] if len(d)>2 else 0)
                z=(d[0] if d else r)*cos(t)+(d[1] if len(d)>1 else 0)
                point=A([x,y,z])
                row.append(point if mod is None else mod(t,i,point))
            rows.append(A(row)+pos)
        self.grid(m,c,rows,True,smooth=smooth)
    def oval(self,m,c,pos,radii,n=10,k=6,smooth=True):
        w,h,d=radii
        self.loft(m,c,[(h*-cos(pi*j/k),max(.0001,w*sin(pi*j/k)),max(.0001,d*sin(pi*j/k))) for j in range(k+1)],pos,n,smooth=smooth)
    def pipe(self,m,c,path,r,n=7,smooth=True):
        path=A(path)
        v=np.gradient(path,axis=0)
        v/=np.maximum(1e-8,np.linalg.norm(v,axis=-1))[:,None]
        up=A([0,1,0] if abs(v[0,1])<.9 else [0,0,1])
        rows=[]
        rr=np.broadcast_to(A(r),(len(v),))
        for i,p in enumerate(path):
            h=unit(np.cross(v[i],up))
            up=np.cross(h,v[i])
            rows.append([p+rr[i]*(cos(tau*j/n)*up+sin(tau*j/n)*h) for j in range(n)])
        self.grid(m,c,rows,True,smooth=smooth)
    def ring(self,m,c,pos,r,s,n=18,k=6,xy=True):
        path=[(r*sin(tau*j/n),r*cos(tau*j/n) if xy else 0,0 if xy else r*cos(tau*j/n)) for j in range(n+1)]
        self.pipe(m,c,A(path)+pos,s,k)
    def cove(self,m,c,center,w,h,profile):
        # Mitred stepped architrave, offsets from a rectangular reveal.
        x,y,z=center
        rows=[]
        for off,d in profile:
            rx,ry=w*.5+off,h*.5+off
            rows.append([(x-rx,y-ry,z+d),(x-rx,y+ry,z+d),(x+rx,y+ry,z+d),(x+rx,y-ry,z+d)])
        self.grid(m,c,rows,True,smooth=False)
    def block(self,m,c,pos,dims,b=.0):
        x,y,z=pos
        w,h,d=A(dims)/2
        r=min(b,w*.87,h*.87,d*.87)
        if r==0:
            v=[(x+i*w,y+j*h,z+k*d) for k in (-1,1) for i,j in [(-1,-1),(-1,1),(1,1),(1,-1)]]
            self.add(m,c,v,[[0,1,2,3],[7,6,5,4],[4,5,1,0],[1,5,6,2],[2,6,7,3],[3,7,4,0]],smooth=False)
            return
        rows=[]
        for level,u in [(-h,.8*r),(-h+.3*r,.26*r),(-h+r,0),(h-r,0),(h-.3*r,.26*r),(h,.8*r)]:
            dx,dz=w-u,d-u
            rows.append([(x+a,y+level,z+v) for a,v in [(dx-r,dz),(dx,dz-r),(dx,r-dz),(dx-r,-dz),(r-dx,-dz),(-dx,r-dz),(-dx,dz-r),(r-dx,dz)]])
        self.grid(m,c,rows,True,smooth=False)
        self.add(m,c,rows[0]+rows[-1],[list(reversed(range(8))),list(range(8,16))],smooth=False)
    def instance(self,pos=(0,0,0),axes=None):
        if self.batches:
            for m,batch in self.batches.items():
                self.meshes[m]=batch.mesh(m+'_'+self.name)
            self.batches.clear()
        loc=Matrix.Translation(Vector(pos))
        rot=Matrix(axes).to_4x4() if axes is not None else Matrix.Identity(4)
        result=[]
        for mesh in self.meshes.values():
            obj=bpy.data.objects.new(mesh.name,mesh)
            bpy.context.scene.collection.objects.link(obj)
            obj.matrix_world=BL @ loc @ rot @ BL.inverted()
            result.append(obj)
        return result

M='Gilt'
P='Plaster'
V='Velvet'
W='Timber'
G='Opal'
D='Stain'
X='Ice'
SL='Snow'
WINE='91142d'
CLARET='65152b'
GOLD='f2c276'
BRONZE='915426'
IVORY='f8e6c6'
CORN='dfb379'
CLAY='c58169'
PLUM='8a453b'
OAK='a95b2f'
DARK='381b20'
FIRE='ffe9bd'
