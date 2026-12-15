"""Broken ribbons of wind-packed snow. All deposits are local to upward ledges."""
import numpy as np
from studio import A, Y, unit, steps, surface, sin, cos, pi


def drift(path,width,depth,seed):
    spine=A(path)
    tangent=unit(np.gradient(spine,axis=0))
    across=unit(np.cross(tangent,Y))
    section=[(-.91,-.44),(-1,.11),(-.78,.57),(-.3,.96),(.27,.97),(.77,.61),(.99,.1),(.87,-.44)]
    volume=[]
    for p,b,t in zip(spine,across,steps(len(path)-1)):
        phase=seed+t*13.
        taper=.054+.946*sin(pi*t)**.54
        broad=width*taper*(.93+.131*sin(phase)+.087*cos(2.4*phase))
        high=depth*taper*(.93+.12*sin(phase*1.52)+.082*cos(phase*2.83))
        shift=width*.14*sin(phase+2.03)
        volume.append([p+b*(shift+x*broad)+Y*(h*high*(1+.11*cos(phase+4.1*x))) for x,h in section])
    surface("Snow",volume,cap=True)
