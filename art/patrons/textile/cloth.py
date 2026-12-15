"""Pack the CC0 Poly Haven scans and generate the seamless powder/wetness masks.
Python 3 with numpy, scipy and Pillow. No Blender session or credentials needed.
Usage: python cloth.py [--cache path] [--output path]
"""
from pathlib import Path
import argparse, hashlib, json
from urllib.request import Request, urlopen
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

HERE=Path(__file__).resolve().parent
PROJECT=HERE.parents[2]
SOURCES=json.loads((HERE/'sources.json').read_text('utf8'))
LAYERS={'tweed':'poly_wool_herringbone','knit':'knitted_fleece',
        'denim':'denim_fabric_06','leather':'brown_leather','shell':'rough_linen'}

def source(name,slot,cache):
    key=SOURCES[name][slot]
    file=cache/key['url'].rsplit('/',1)[1]
    if not file.exists():
        req=Request(key['url'],headers={'User-Agent':'MurshrutWinterGame/1.0 (desktop texture lookdev)'})
        with urlopen(req,timeout=60) as res: raw=res.read()
        if hashlib.md5(raw).hexdigest()!=key['md5']:
            raise ValueError(f'Unexpected file revision for {file.name}')
        file.write_bytes(raw)
    if hashlib.md5(file.read_bytes()).hexdigest()!=key['md5']:
        raise ValueError(f'Check original Poly Haven map {file}')
    return Image.open(file)

def smooth(t):
    t=np.clip(t,0.,1.)
    return t*t*(3.-2.*t)

def save(out,channels):
    values=np.clip(np.stack(channels,-1),0.,1.)
    q=np.array([63.,63.,127.,31.])
    im=np.uint8(np.rint(np.rint(values*q)/q*255.))
    Image.fromarray(im).save(out,compress_level=8)
    print(out.name,out.stat().st_size)

def pack(key,name,cache,out):
    # RG are signed tangent normal XY in [0,1], B a dye-independent weave
    # value centred on 0.5. A keeps the original measured roughness.
    def read(kind,mode):
        im=source(name,kind,cache).convert(mode)
        im=im.resize((512,512),Image.Resampling.LANCZOS)
        return np.asarray(im,dtype=np.float32)/255.
    normal=read('nor_gl','RGB')
    lumin=read('Diffuse','L')
    roughness=read('Rough','L')
    yarn=(lumin-lumin.mean())/max(.011,lumin.std())
    save(out/(key+'.png'), [normal[...,0],normal[...,1],.5+.167*yarn,roughness])

def powder(out):
    # The snow mask is a periodic 32 cm square. Clustered grains, a damp
    # boundary and capillary flecks each survive the averaging of distant mips.
    rng=np.random.default_rng(20261215)
    shape=(512,512)
    def field(scale):
        noise=gaussian_filter(rng.normal(size=shape),scale,mode='wrap')
        return (noise-noise.mean())/noise.std()
    accum=field(17.)*.79+field(7.)*.48+field(3.)*.28+field(.86)*.22
    dust=field(.69)
    grit=field(1.63)
    damp=.5+.153*(field(38.)*.84+field(10.)*.7+grit*.31)
    pile=smooth((accum+grit*.47+dust*.24-.64)/1.08)
    specks=smooth((dust+grit*.48+accum*.36-1.6)/1.43)
    salt=.5+.158*(field(6.)*.71+field(2.4)*.69+dust*.31)
    save(out/'rime.png',[damp,pile,specks,salt])

if __name__=='__main__':
    args=argparse.ArgumentParser()
    args.add_argument('--cache',type=Path,default=PROJECT/'build/textile-data')
    args.add_argument('--output',type=Path,default=PROJECT/'memory/opera/patrons/front')
    opt=args.parse_args()
    opt.cache.mkdir(parents=True,exist_ok=True)
    opt.output.mkdir(parents=True,exist_ok=True)
    for k,n in LAYERS.items():pack(k,n,opt.cache,opt.output)
    powder(opt.output)
