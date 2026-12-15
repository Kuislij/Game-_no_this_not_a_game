"""Fetch only the rig and CC0 MakeHuman source assets used by the captain."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'stands'))
from mh_assets import core, Pack

MORPHS=[
    'macrodetails/caucasian-male-young',
    'macrodetails/universal-male-young-maxmuscle-averageweight',
    'macrodetails/proportions/male-young-maxmuscle-averageweight-idealproportions',
]+['expression/units/caucasian/'+a for a in (
    'mouth-open','mouth-corner-puller','mouth-upward-retraction','eye-left-slit','eye-right-slit',
    'eyebrows-left-up','eyebrows-right-up')]
FILES=['clothes/shoes06','clothes/male_casualsuit04','teeth/teeth_base','hair/short01',
       'eyes/low-poly','eyelashes/eyelashes01','eyebrows/eyebrow001']

if __name__=='__main__':
    pack=Pack("makehuman_system_assets")
    assets=[v for v in pack.archive.namelist() if v.startswith(tuple(FILES)) and v.endswith(('.obj','.mhclo','_diffuse.png'))]
    assets+=['skins/young_caucasian_male/young_lightskinned_male_diffuse.png',
             'eyes/materials/brown_eye.png','eyebrows/eyebrow001/eyebrow001.png','eyelashes/eyelashes01/eyelashes01.png']
    with ThreadPoolExecutor(5) as pool:
        list(pool.map(core,['3dobjs/base.obj','rigs/standard/rig.default.json','rigs/standard/weights.default.json']+
                           ['targets/'+m+'.target.gz' for m in MORPHS]))
        for key in assets:
            print(pack.get(key).name)
