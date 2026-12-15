"""Populate the CC0 input cache for squad.py. Uses the pinned MPFB revision."""

from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[0] / 'stands'))
from mh_assets import CACHE, Pack, core
from source import MORPHS

SHAPES = MORPHS + [
    'macrodetails/caucasian-male-old',
    'macrodetails/african-male-young',
    'head/head-square',
    'head/head-round',
    'head/head-oval',
    'head/head-rectangular',
    'head/head-diamond',
    'mouth/mouth-dimples-in',
    'mouth/mouth-upperlip-volume-incr',
    'mouth/mouth-scale-horiz-incr',
    'cheek/r-cheek-bones-incr',
    'cheek/l-cheek-bones-incr',
    'chin/chin-width-decr',
    'nose/nose-curve-concave',
    'nose/nose-width3-decr',
]
CORE = ['3dobjs/base.obj', 'rigs/standard/rig.default.json', 'rigs/standard/weights.default.json']
CORE += ['targets/' + m + '.target.gz' for m in SHAPES]
ASSETS = [
    'skins/young_caucasian_male/young_lightskinned_male_diffuse.png',
    'skins/young_african_male/young_darkskinned_male_diffuse.png',
    'eyebrows/eyebrow001/eyebrow001.png',
]
for item in (
    'clothes/male_casualsuit04',
    'clothes/shoes06',
    'eyes/low-poly',
    'eyebrows/eyebrow001',
    'teeth/teeth_base',
):
    ASSETS += [item + '/' + Path(item).name + ext for ext in ('.obj', '.mhclo')]

if __name__ == '__main__':
    with ThreadPoolExecutor(4) as pool:
        list(pool.map(core, CORE))
    pack = 'makehuman_system_assets'
    missing = [key for key in ASSETS if not (CACHE / pack / key).is_file()]
    if missing:
        archive = Pack(pack)
        for key in missing:
            archive.get(key)
