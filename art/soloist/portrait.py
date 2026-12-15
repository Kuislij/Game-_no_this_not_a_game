"""Read just the CC0 HM08 head and landmark cages from an existing MPFB asset cache."""
from pathlib import Path
import numpy as np


def likeness(cache):
    cache=Path(cache)
    v=[]; groups={}; f=[]
    for line in (cache/'base.obj').read_text(encoding="utf-8").splitlines():
        if line.startswith("g "):
            f=groups.setdefault(line.split()[1],[])
        elif line.startswith("v "):
            v.append([float(a) for a in line.split()[1:4]])
        elif line.startswith("f "):
            f.append([int(a.split("/")[0])-1 for a in line.split()[1:]])
    points=np.array(v)
    for key,weight in {
        'caucasian-female-young':1.,'chin-width-decr':.10,
        'eye-left-closure':1.,'eye-right-closure':1.,
        'mouth-corner-puller':.22,'mouth-upward-retraction':.08,
        'eyebrows-left-up':.12,'eyebrows-right-up':.09
    }.items():
        target=np.loadtxt(cache/(key+'.target.gz'))
        points[target[:,0].astype(int)]+=target[:,1:]*weight
    faces=np.array(groups['body'])
    ids=np.unique(faces)
    def joint(name):
        return points[np.unique(groups['joint-'+name])].mean(0)
    head=joint('head')
    points=(points-head)*1.655/np.ptp(points[ids,1])
    joints={k[6:]:joint(k[6:]) for k in groups if k.startswith('joint-')}
    return points,faces,joints
