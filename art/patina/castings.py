"""Pack unsigned material data from local Poly Haven CC0 scans. Pass the
directory containing the original 2K JPG files as the single argument.
Cast Iron Sheet and Rusty Iron by Amal Kumar, https://polyhaven.com/license
https://polyhaven.com/a/cast_iron_sheet and https://polyhaven.com/a/rusty_iron
No colour images are used by the runtime. Non-colour channels hold pigment
variation, wear, surface roughness, salt streaks and a tangent normal.
"""
from pathlib import Path
import hashlib
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

SOURCES = {
    'cast_iron_sheet_diff':'0a43362e923c20de601814a8e057bbb4322646d10c83e0ef9c458ddb0ed14174',
    'cast_iron_sheet_rough':'78fb5a40fd57e37c334e57697f093834eab25665ac44ac40a1393572865627bd',
    'cast_iron_sheet_nor_gl':'4507dd9a58fc84c4b3ab2b4aad655767a1c66a923eabb34c8dd282f35308756a',
    'rusty_iron_diff':'ca3ae445dadfbc7b010d8923fc71c447722f85d2b06e48d0d575b588ce923657',
    'rusty_iron_rough':'bd437f897fee1319a5750f3ee99d74d1f927b58c0b6d13167e3170d1b8fdfef0',
    'rusty_iron_nor_gl':'1d64a5507303e39a878e6cf4a8188dea9b8caf871427cbf106385d75309a3bf1',
    'rusty_iron_disp':'4390404cbe8c48d6073b0e85b7a054b9d46b3013f722b58c176a442dd35c29ab',
    'rusty_iron_ao':'e41cf755176e1eb017cdfa40e287d99fea9ae0d389bb29acec6c59a2977506bb',
}
source=Path(sys.argv[1])
out=Path(__file__).resolve().parents[2]/'memory/opera/patina'

def source_data(key, mode='L'):
    path=source/(key+'_2k.jpg')
    if hashlib.sha256(path.read_bytes()).hexdigest()!=SOURCES[key]:
        raise ValueError(f'Unexpected scan data: {path}')
    with Image.open(path) as scan:
        # Preserve signal precision through the preshrink.
        pixels=np.asarray(scan.convert(mode),dtype=np.float32)/255
    return pixels.reshape(1024,2,1024,2,*pixels.shape[2:]).mean(axis=(1,3))

def blur(a,scale):
    return ndi.gaussian_filter(a,scale,mode="wrap")
def unit(a,limit=3.25):
    return np.clip((a-a.mean())/max(a.std(),.00001),-limit,limit)
def sat(a):
    return np.clip(a,0.,1.)
def pack(name,values):
    data=np.stack([sat(v) for v in values],axis=-1)
    print(name,np.round(np.percentile(data,[1,16,50,84,99],axis=(0,1)),2))
    dest=out/(name+'.png')
    temp=dest.with_suffix('.tmp')
    Image.fromarray(np.round(data*255).astype('uint8')).save(temp,format="PNG")
    temp.replace(dest)

# Preserve broad pigment variation and pinholes individually rather than
# scaling the dynamic range of both at once.
iron=source_data('cast_iron_sheet_diff')
rust=source_data('rusty_iron_diff','RGB')
metal=unit(iron)
scale=unit(rust[:,:,0]-.67*rust[:,:,2])
rough=unit(source_data('cast_iron_sheet_rough'))
eroded=unit(source_data('rusty_iron_rough'))
height=source_data('rusty_iron_disp')
occ=source_data('rusty_iron_ao')
pore=unit(1.-occ)
broad=unit(blur(scale,13.3))
grain=unit(metal-blur(metal,2.1))
# Isolate scratches, then extend the oxidised spots vertically on the
# wall-facing axes. The shader handles kerb height and exposure to rain.
groove=unit(blur(height,3.8)-height)
stain=unit(blur(scale+.39*pore,(15.8,1.3)))
salt=unit(blur(pore,(25.,4.7)))
edge=unit(blur(groove,(5.6,.68)))
pigment=.50+.068*metal+.059*scale+.057*broad+.045*grain-.046*groove-.048*pore
oxide=.335+.124*scale+.062*broad+.066*groove+.081*pore+.049*edge-.032*grain
roughness=.51+.117*rough+.081*eroded+.034*pore+.042*groove-.024*edge
brine=.44+.126*stain+.064*salt+.074*edge+.031*scale
pack('relief', [pigment,oxide,roughness,np.maximum(.018,brine)])

# Combine the very low pit relief with the sparse open scratches. Encode
# tangent +Y up, normalising again before storage and mip generation.
iron_n=source_data('cast_iron_sheet_nor_gl','RGB')
rust_n=source_data('rusty_iron_nor_gl','RGB')
iron_n-=iron_n.mean(axis=(0,1),dtype=np.float64)
rust_n-=rust_n.mean(axis=(0,1),dtype=np.float64)
height=.046*grain+.027*groove-.043*pore
def slope(a,axis): return .5*(np.roll(a,-1,axis)-np.roll(a,1,axis))
x=iron_n[:,:,0]*18.+rust_n[:,:,0]*10.-slope(height,1)
y=iron_n[:,:,1]*18.+rust_n[:,:,1]*10.+slope(height,0)
z=1./np.sqrt(x*x+y*y+1)
pack('grain',[.5*x*z+.5,.5*y*z+.5,.5*z+.5])
