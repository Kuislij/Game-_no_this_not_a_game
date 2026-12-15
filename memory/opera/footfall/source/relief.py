"""Bake four original winter tread height fields, 0.75 mm per texel.
Run with Python, numpy, scipy and pillow. No external image sources.
Red = pressure/occlusion. Green and blue = tangent gradients of snow.
"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter


def ramp(low, high, value):
    a = np.clip((value-low)/(high-low), 0., 1.)
    return a*a*(3.-2.*a)


def period(p, step):
    return abs((p+.5*step) % step-.5*step)


def boot(style):
    rng = np.random.default_rng(550+style)
    v, u = np.mgrid[-256:256, -128:128]*.75+.375

    def grain(size):
        a = gaussian_filter(rng.normal(size=u.shape), size)
        return a/a.std()

    drift = grain(8.)
    chips = grain(1.35)
    snow = grain(.42)
    # Right sole. Inside arch on the left. Ball is wider than the heel.
    y = v+.67*grain(2.2)+.32*snow
    axis = [-145,-140,-129,-102,-68,-45,-18,8,36,55,72,93,123,136,145]
    widths = [1,22,36,48,53,52,48,42,36,33,38,41,38,32,1]
    line = [-9,-9,-8,-4,-1,1,3,7,9,10,5,3,2,2,2]
    mid = PchipInterpolator(axis, line)(np.clip(y,-145,145))
    width = np.sqrt(PchipInterpolator(axis, np.square(widths))(np.clip(y,-145,145)))
    width *= [1.,.945,.984,.917][style]
    x = u-mid+.58*grain(1.6)+.42*drift+.31*snow
    d = np.maximum(abs(x)-width, abs(y)-145)
    inside = ramp(1.9,-1.7,d)
    rim = ramp(2.8,.5,abs(d+3.4))
    heel = ramp(44,63,y)
    fore = ramp(34,12,y)
    pad = fore+heel
    ax = abs(x)
    # Channels are the raised snow between adjacent sole blocks. Vary the
    # direction of drainage and the heel bite between the four moulds.
    if style==0:
        chevron = y-.48*ax*np.sign(32-y)
        tread = ramp(6.7,4.7,period(chevron,18.3))
        tread *= ramp(1.,3.,period(x+3.,22.))
        tread *= .67+.33*ramp(.45,1.35,period(chevron,18.3))
    elif style==1:
        blocks = period(y+.36*ax,21.)
        tread = ramp(7.7,6.,blocks)*ramp(1.8,3.8,abs(ax-24.))
        tread *= .81+.19*ramp(.3,1.6,period(y+.34*ax+1.6*np.sin(x*.45),5.5))
        tread = np.where(ax<20.,ramp(2.8,4.8,period(x*.97+y*.59,17.)+period(y*.69-x*.5,19.)),tread)
    elif style==2:
        lugs = np.maximum(period(x+.11*y,22.),period(y+np.where(x>0,7,-4),23.))
        tread = ramp(9.,6.2,lugs)
        tread = np.where(ax>24.,ramp(7.5,5.6,period(y-.25*ax,19.)),tread)
        tread *= ramp(.7,2.1,abs(ax-24.))
    else:
        tread = ramp(4.3,2.4,period(y+.45*x,10.5))
        tread *= ramp(.65,2.4,period(x+6.,19.5))
        tread = np.where(y>54.,ramp(4.8,2.9,period(y-.31*ax,13.3)),tread)
    edge = ramp(2.,6.,-d)
    contact = inside*(.56+.44*pad)
    contact *= ramp(-2.2,-.53,drift+.26*chips+.92*pad)
    block = np.maximum(tread*edge*pad, rim*(.8+.2*np.sin(y*.19)))
    # Displaced, crumbling snow catches the light on the raised lip.
    bank = np.exp(-((d-4.-chips)/5.7)**2)*(.6+.25*drift+.18*chips)
    toe = np.exp(-((y+129)/17.)**2)
    scuff = np.exp(-((d-8.-toe*6.)/11.)**2)*ramp(1.05,2.,chips+.34*snow)
    bed = contact*(.45+.50*block+.08*chips+.05*snow)
    height = -6.2*bed+bank*3.1+scuff*(1.34+.87*toe)
    height = gaussian_filter(height,1.22)
    dy, dx = np.gradient(height,.75)
    ao = .51*bed+.49*gaussian_filter(bed,2.16)
    ao += .125*(gaussian_filter(height,5.3)-height)+.09*scuff
    return np.stack((np.clip(ao,0,1),.5+.49*np.tanh(dx),.5+.49*np.tanh(dy)),axis=2)


if __name__ == "__main__":
    atlas = np.hstack([boot(style) for style in range(4)])
    Image.fromarray(np.round(255*atlas).astype(np.uint8)).save(
        Path(__file__).resolve().parents[1]/"relief.png", optimize=True)
