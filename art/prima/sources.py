"""Fetch the original weighted standard MPFB skeleton and CC0 meshes.

Run after art/stands/mh_assets.py. The licence for the data, separate
from the software, is pinned in docs/PRIMA.md.
"""
import sys
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"stands"))
from mh_assets import core, CACHE, Pack

MORPHS = {
    "macrodetails/caucasian-female-young":1.,
    # Remaining .36 is the identity average-muscle / average-weight target.
    "macrodetails/universal-female-young-averagemuscle-minweight":.25,
    "macrodetails/universal-female-young-maxmuscle-averageweight":.24,
    "macrodetails/universal-female-young-maxmuscle-minweight":.15,
    "torso/measure-waist-circ-decr":.11,
    "neck/measure-neck-height-incr":.24,
    "neck/measure-neck-circ-decr":.083,
    "chin/chin-width-decr":.058,
    "expression/units/caucasian/mouth-open":.071,
    "expression/units/caucasian/mouth-corner-puller":.32,
    "expression/units/caucasian/mouth-upward-retraction":.097,
    "expression/units/caucasian/eyebrows-left-up":.09,
    "expression/units/caucasian/eyebrows-right-up":.118,
    "expression/units/caucasian/eye-left-slit":.082,
    "expression/units/caucasian/eye-right-slit":.082,
}
if __name__=="__main__":
    deps=["3dobjs/base.obj","rigs/standard/rig.default.json","rigs/standard/weights.default.json"]
    deps += ["targets/"+s+".target.gz" for s in MORPHS]
    with ThreadPoolExecutor(5) as pool:
        for path in pool.map(core,deps):
            print(path.name)
