"""Shared readers for CC0 HM08 data. Y up, face towards +Z, lengths in dm."""
from pathlib import Path
from functools import lru_cache
import gzip
import numpy as np

ROOT=Path(__file__).resolve().parents[2]
CACHE=ROOT/'build/arena/mh'
PACK=CACHE/'makehuman_system_assets'

class Obj:
    def __init__(self,path):
        self.path=path
        groups={}
        current='all'
        v,uv,f,ft=[],[],[],[]
        for row in path.read_text(encoding="utf-8",errors="replace").splitlines():
            if row.startswith('g '): current=row.split()[1]
            elif row.startswith('v '): v.append([float(a) for a in row.split()[1:4]])
            elif row.startswith('vt '): uv.append([float(a) for a in row.split()[1:3]])
            elif row.startswith('f '):
                pairs=[t.split('/') for t in row.split()[1:]]
                groups.setdefault(current,[]).append(len(f))
                f.append([int(q[0])-1 for q in pairs])
                ft.append([int(q[1])-1 for q in pairs])
        self.v=np.asarray(v)
        self.uv=np.asarray(uv)
        self.f=np.asarray(f)
        self.ft=np.asarray(ft)
        self.groups={k:np.asarray(z) for k,z in groups.items()}
    def joint(self,v,name):
        return v[np.unique(self.f[self.groups['joint-'+name]])].mean(axis=0)
    def fit(self,v):
        # Apply the asset file's binding to the shaped human.
        rows=self.path.with_suffix('.mhclo').read_text(encoding="utf-8",errors="replace").split('verts 0',1)[1]
        weights=[s.split() for s in rows.strip().splitlines() if s.strip() and s.strip()[0].isdigit()][:len(self.v)]
        a=np.array(weights,dtype=float)
        if a.shape[1]==1:return v[a[:,0].astype(int)]
        return np.sum(v[a[:,:3].astype(int)]*a[:,3:6,None],axis=1)+a[:,6:9]
    def dye(self,path):
        """Average the material albedo at incident UVs, retaining original sRGB."""
        import bpy
        image=bpy.data.images.load(str(path),check_existing=False)
        image.colorspace_settings.name='Non-Color'
        w,h=image.size
        pixels=np.empty(w*h*4,dtype=np.float32)
        image.pixels.foreach_get(pixels)
        pixels=pixels.reshape(h,w,4)
        x,y=np.floor(self.uv*[w,h]).astype(int).T
        lookup=pixels[y.clip(0,h-1),x.clip(0,w-1)]
        bpy.data.images.remove(image)
        ids=self.f.ravel()
        mapped=lookup[self.ft.ravel()]
        colors=np.zeros((len(self.v),4))
        np.add.at(colors,ids,mapped)
        return colors/np.maximum(np.bincount(ids,minlength=len(self.v))[:,None],1)

@lru_cache(None)
def asset(path):
    return Obj(PACK/path)
BASE=Obj(CACHE/'base.obj')
@lru_cache(None)
def morph(name):
    rows=np.loadtxt(CACHE/(name+'.target.gz'))
    delta=np.zeros_like(BASE.v)
    delta[rows[:,0].astype(int)]=rows[:,1:4]
    return delta
def sculpt(**weights):
    result=BASE.v.copy()
    for name,value in weights.items():result+=morph(name)*value
    return result
