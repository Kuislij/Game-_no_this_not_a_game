"""Build the cat-height walking surface directly from the packed CC0 scan heights.
Run from the root, followed by Godot --headless --audio-driver Dummy --script
res://tests/bake_square.gd. No gameplay physics mesh is generated here."""
from pathlib import Path
import numpy as np
from scipy import ndimage as ndi
from PIL import Image
import struct
ROOT=Path(__file__).resolve().parents[2]
src=ROOT/'memory/opera/thaw'
rng=np.random.default_rng(20891)
sat=lambda t:np.clip(t,0.,1.)
def soft(value,a,b):
    v=sat((value-a)/(b-a))
    return v*v*(3.-2.*v)
def field(x,z,rough):
    grid=rng.standard_normal((round(34/rough)+6,round(16/rough)+6)).astype('f')
    return ndi.map_coordinates(grid,[(z+13)/rough,(x-15)/rough],order=3,mode='mirror')*.67
def scan(name,u,v,ch=2,blur=0,repeat=True):
    a=np.asarray(Image.open(src/(name+'.jpg')),dtype='f')[:,:,ch]/255
    if blur:a=ndi.gaussian_filter(a,blur,mode="wrap")
    h,w=a.shape
    return ndi.map_coordinates(a,[v*h-.5,u*w-.5],order=1,mode="grid-wrap" if repeat else "nearest")
def axis(ranges):
    return np.concatenate([np.linspace(a,b,round((b-a)/step),endpoint=False) for a,b,step in ranges]+[[ranges[-1][1]]])
# More vertices across and between the worn joints than on either side.
xs=axis([(16.5,20.55,.091),(20.55,21.6,.0375),(21.6,23.7,.015),(23.7,24.75,.0375),(24.75,28.5,.075)])
zs=axis([(-12.,.9,.108),(.9,2.1,.046),(2.1,16.5,.01875),(16.5,18.,.076)])
x,z=np.meshgrid(xs,zs)
def blob(x0,z0,a,b):return np.exp(-((x-x0)/a)**2-((z-z0)/b)**2)
cover=scan("traffic",(x+13)/44,(z+4)/22,0,1.3,False)
stone=scan("setts_rah",x/1.5,z/1.5,blur=2.75)
packed=scan("press_crh",x*.5,z*.5,blur=5)
snow=scan("loose_crh",x*.78,z*.78,blur=4)
large=field(x,z,.83)
med=field(x,z,.27)
fine=field(x,z,.084)
frozen=field(x,z,.032)
air=.1*large+.108*med+.091*fine+.048*frozen
powder=sat(1.-soft(cover+.041*med,.08,.72))
# At the walking line: 12 mm deep joints. Existing footprints are drawn at
# +0.62 mm so the compressed snow and the crowns never cover the paw shadows.
bed=-.00025-.0112*(1-soft(stone,.015,.42))-.0021*sat(.89-stone*1.52)
bed*=soft(cover,.34,.83)
bed-=.0038*sat(1.05-packed*1.38)*powder
# Shovelled edges, sheltered heel of the case, windward sides of the lights.
banks=.112*blob(21.22,4.76,.92,.79)+.13*blob(20.64,4.08,.56,.64)
banks+=.13*blob(21.94,1.31,.53,.54)+.118*blob(23.46,1.38,.54,.42)
banks+=.11*blob(18.87,11.38,.34,.49)+.12*blob(25.61,4.08,.5,.5)
banks+=.134*blob(19.925,2.3,.46,2.7)+.121*blob(20.8,.127,2.4,.41)
banks+=.172*blob(22.18,-5.1,.639,8.74)
banks+=soft(x+air*.45,24.68,27.28)*(.113+.072*large+.032*med)
# Wind scallops at the entrance. Leave space by the seat and the end of each leg.
ridge=abs(x-22.65+.131*large+.085*med+.025*fine)
banks+=.046*np.exp(-((ridge-1.42-.078*np.sin(z*1.24))/.26)**2)*soft(z,2.25,4.27)*soft(16.57-z,0,2.)
depth=.022+.018*med+.009*fine+.007*frozen+.022*(snow-.53)
depth*=powder*soft(ridge,.64,1.35)
depth+=banks*(.83+air+.46*(snow-.47))*(.2+.8*powder)
depth*=soft(abs(x-22.65),.37,.64)+.001
depth*=1.-.62*blob(21.948,1.3,.55,.69)-.52*blob(23.41,1.3,.49,.59)
depth*=1.-.68*blob(24.11,3.98,.65,.82)
# The static visitors have pre-existing contact shadows 0.62 mm over the
# collision plane. Compress the drift under each pair of boots and in the
# passing lane without changing any actor, shadow projector or physics body.
import re
layout=(src.parent/'crowd.gd').read_text(encoding="utf-8")
standing=re.findall(r"stand\(\d+,([\d.]+),([\d.]+),",layout)
for cx,cz in [(float(cx),float(cz)) for cx,cz in standing]+[(19.07,12.41),(20.13,11.86),(17.34,7.66),(18.68,6.41),(19.58,7.11)]:
    at=(x-cx)**2+(z-cz)**2
    depth*=soft(at,.28**2,.52**2)
depth*=.07+.93*soft(np.abs(z-9.37),.31,.86)
height=bed+np.maximum(0,depth)
height*=soft(x,16.5,17.1)*soft(28.5-x,0,.62)*soft(z,-12,-11.08)*soft(18-z,0,.572)
# Packed snow bridges deep joints under the cat at the square entrance.
# Leave the scanned paving relief intact beyond this sheltered patch.
footprint=((x-22.65)/.40)**2+((z-15.)/.59)**2
bridge=1.-soft(footprint,.57,1.58)
height+=(.00045*np.tanh(height/.003)-height)*bridge
dz,dx=np.gradient(height,zs,xs)
normal=np.stack((-dx,np.ones_like(dz),-dz),axis=-1)
normal/=np.linalg.norm(normal,axis=-1)[:,:,None]
vertices=np.stack((x,height,z),axis=-1)
with (ROOT/'build/square.dat').open('wb') as f:
    def write(v,n,t):
        f.write(struct.pack("<II",v.size//3,t.size))
        f.write(v.astype('<f4').tobytes())
        f.write(n.astype('<f4').tobytes())
        f.write(t.astype('<i4').tobytes())
    for lo,hi in zip([-12,.9,5.7,10.5,15.3],[.9,5.7,10.5,15.3,18.]):
        ix=slice(np.argmin(abs(zs-lo)),np.argmin(abs(zs-hi))+1)
        v=vertices[ix]
        w=v.shape[1];t=np.arange(v.shape[0]*w).reshape(v.shape[:2])[:-1,:-1].ravel()
        inds=np.stack([t,t+1,t+w,t+w,t+1,t+w+1],axis=1)
        write(v,normal[ix],inds)
    # The outer apron meets the scan exactly at zero displacement.
    verts=[]
    for xa,xb,za,zb in ((-90.,16.5,-90,90),(28.5,90.,-90,90),(16.5,28.5,-90,-12),(16.5,28.5,18,90)):
        verts.extend([(xa,0,za),(xb,0,za),(xa,0,zb),(xb,0,zb)])
    write(np.array(verts),np.tile([0.,1.,0.],(16,1)),np.array([[i,i+1,i+2,i+2,i+1,i+3] for i in range(0,16,4)]))
print('Grid',height.shape,'depth',height.min(),height.max(),'centre',height[np.abs(x-22.65)<.35].max())
