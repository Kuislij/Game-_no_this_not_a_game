"""A square turf swatch. R chlorophyll, G disturbed thatch, BA folded blade normals."""
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw
from scipy.ndimage import gaussian_filter
rng=np.random.default_rng(51578)
n=1024
def billow(sx,sy):
    z=gaussian_filter(rng.normal(size=(n,n)).astype('f'),(sy,sx),mode='wrap')
    return z/z.std()
mass=billow(47,66)
fold=billow(3,8)
stems=billow(1,2.4)
noise=billow(.42,1.3)
a=Image.new("L",(n,n),120)
pen=ImageDraw.Draw(a)
for _ in range(250000):
    x,y=rng.integers(n,size=2)
    dx=rng.normal()*.96+fold[y,x]*.73
    dy=.65+rng.uniform()*2.9
    value=int(rng.uniform()*220+22)
    pen.line((x,y,x+dx,y+dy),value)
    if x<4 or x>n-5 or y>n-5:
        h=x+n if x<4 else x-n
        pen.line((h,y,h+dx,y+dy),value)
        pen.line((x,y-n,x+dx,y+dy-n),value)
height=(np.asarray(a).astype('f')-120)/59.
h=gaussian_filter(height+.46*stems,(.64,.55),mode='wrap')
shade=128+10*mass+13*billow(14,17)+18*fold+16*stems+27*noise+24*height
bare=128+12*mass+43*billow(12,21)+16*stems+24*billow(2,7)
slope=lambda k: 128.+67.*(np.roll(h,1,k)-np.roll(h,-1,k))
packed=np.stack((shade,bare,slope(1),slope(0)),-1).clip(0,255).astype('uint8')
Image.fromarray(packed).save(Path(__file__).resolve().parents[2]/"memory/arena/silver/sward.png")
