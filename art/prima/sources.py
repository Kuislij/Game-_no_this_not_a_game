"""Fetch the original weighted standard MPFB skeleton and CC0 meshes.

Run after art/stands/mh_assets.py. The licence for the data, separate
from the software, is pinned in docs/PRIMA.md.
"""
import sys
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"stands"))
from mh_assets import core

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
# Body proportions and facial profiles are edited on the skinned mesh, keeping
# the same animation landmarks for the whole cast. Values run Aurore, Corps1..4.
SHAPES = {
    'head/head-oval': (.26, 0., 0., .09, .04),
    'head/head-diamond': (.09, .25, 0., .12, 0.),
    'head/head-round': (.0, 0., .25, 0., .09),
    'chin/chin-width-decr': (.09, .11, -.07, .14, -.11),
    'chin/chin-height-decr': (.075, .05, -.04, -.11, .13),
    'nose/nose-curve-concave': (.13, -.15, .12, -.04, .08),
    'nose/nose-point-up': (.049, 0., .18, -.065, .04),
    'nose/nose-width3-decr': (.075, .15, -.095, .09, -.12),
    'nose/nose-scale-depth-decr': (.082, .01, .09, -.09, .052),
    'mouth/mouth-angles-up': (.145, .082, .21, .16, .18),
    'mouth/mouth-cupidsbow-incr': (.16, .09, .02, .16, .1),
    'mouth/mouth-upperlip-volume-incr': (.078, .02, .11, .017, .15),
    'mouth/mouth-scale-horiz-incr': (.04, .075, -.08, .11, .01),
    'expression/units/caucasian/mouth-open': (-.068, -.06, -.06, -.04, -.045),
    'expression/units/caucasian/mouth-corner-puller': (-.06, -.17, -.08, .07, .015),
    'torso/measure-bust-circ-decr': (.10, .055, .0, .08, .036),
    'torso/measure-waist-circ-decr': (.005, -.075, -.10, .03, -.01),
    'torso/torso-muscle-pectoral-incr': (.15, .125, .085, .06, .18),
    'torso/torso-muscle-dorsi-incr': (.09, .16, .055, .11, .19),
    'neck/measure-neck-circ-decr': (.05, -.028, -.045, .023, -.067),
}
for side in ('r-', 'l-'):
    SHAPES.update({
        'cheek/'+side+'cheek-bones-incr': (.21, .29, .065, .175, .13),
        'cheek/'+side+'cheek-volume-incr': (.064, -.12, .15, .035, .155),
        'eyes/'+side+'eye-corner2-up': (.113, .095, .0, .155, .08),
    })

if __name__=="__main__":
    deps=["3dobjs/base.obj","rigs/standard/rig.default.json","rigs/standard/weights.default.json"]
    deps += ["targets/"+s+".target.gz" for s in sorted(MORPHS.keys() | SHAPES.keys())]
    with ThreadPoolExecutor(5) as pool:
        for path in pool.map(core,deps):
            print(path.name)
