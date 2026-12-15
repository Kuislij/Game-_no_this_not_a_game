"""Acquire only selected CC0 MakeHuman mesh assets, outside the project import path."""
from pathlib import Path
import requests,zipfile,io
ROOT=Path(__file__).resolve().parents[2]
CACHE=ROOT/'build/arena/mh'
REV='232321450cb8f1090efb30dd70465c6749dc94d6'
CACHE.mkdir(exist_ok=True,parents=True)
class Pack(io.RawIOBase):
    def __init__(self,name):
        self.name=name
        self.url=f'https://files.makehumancommunity.org/asset_packs/{name}/{name}_cc0.zip'
        self.pos=0
        self.tail=download(self.url,{'Range':'bytes=-131072'})
        self.size=int(self.tail.headers.get('Content-Range','/0').split('/')[-1]) or len(self.tail.content)
        self.archive=zipfile.ZipFile(self)
    def seekable(self):return True
    def readable(self):return True
    def tell(self):return self.pos
    def seek(self,offset,whence=0):
        self.pos=offset+[0,self.pos,self.size][whence]
        return self.pos
    def read(self,n=-1):
        start=self.pos
        end=self.size if n<0 else min(start+n,self.size)
        self.pos=end
        if start>=self.size-len(self.tail.content):
            s=start-(self.size-len(self.tail.content))
            return self.tail.content[s:s+(end-start)]
        response=download(self.url,{'Range':f'bytes={start}-{end-1}'})
        return response.content if response.status_code==206 else response.content[start:end]
    def get(self,name):
        p=(CACHE/self.name/name).resolve()
        if not p.is_relative_to(CACHE.resolve()): raise ValueError(name)
        if not p.exists():
            p.parent.mkdir(parents=True,exist_ok=True)
            info=self.archive.getinfo(name)
            offset=info.header_offset
            source=download(self.url,{"Range":f"bytes={offset}-{offset+info.compress_size+1023}"}).content
            import struct,zlib
            skip=30+sum(struct.unpack_from("<HH",source,26))
            raw=source[skip:skip+info.compress_size]
            data=zlib.decompress(raw,-15) if info.compress_type else raw
            assert zlib.crc32(data)==info.CRC
            p.write_bytes(data)
        return p
def download(url,headers=None):
    r=requests.get(url,headers=headers or {},timeout=45)
    r.raise_for_status()
    return r
def core(asset):
    p=CACHE/Path(asset).name
    if not p.is_file():
        r=download(f'https://raw.githubusercontent.com/makehumancommunity/mpfb2/{REV}/src/mpfb/data/{asset}')
        p.write_bytes(r.content)
    return p
if __name__=='__main__':
    import sys
    for name in sys.argv[1:]:
        pack=Pack(name)
        (CACHE/(name+'.txt')).write_text('\n'.join(pack.archive.namelist()))
        print(name,len(pack.archive.namelist()))
def fetch():
    from concurrent.futures import ThreadPoolExecutor
    pack=Pack("makehuman_system_assets")
    select=['hair/short02','hair/short01','hair/short04','hair/ponytail01','hair/bob02','hair/braid01','teeth/teeth_base',
            'clothes/shoes04','clothes/shoes01','clothes/shoes05','clothes/male_casualsuit02',
            'eyes/low-poly','eyebrows/eyebrow001','eyebrows/eyebrow006']
    names=[v for v in pack.archive.namelist() if v.startswith(tuple(select)) and v.endswith(('.obj','.mhclo','_diffuse.png'))]
    names+=['skins/young_caucasian_female/young_lightskinned_female_diffuse.png',
            'skins/young_caucasian_male/young_lightskinned_male_diffuse.png',
            'skins/middleage_caucasian_male/middleage_lightskinned_male_diffuse.png']
    morph=['macrodetails/caucasian-male-young','macrodetails/caucasian-female-young','macrodetails/caucasian-male-old',
            'expression/units/caucasian/mouth-open','expression/units/caucasian/mouth-corner-puller',
            'expression/units/caucasian/mouth-upward-retraction','expression/units/caucasian/eyebrows-left-up',
            'expression/units/caucasian/eyebrows-right-up','expression/units/caucasian/eye-left-slit','expression/units/caucasian/eye-right-slit',
            'expression/units/caucasian/eye-left-closure','expression/units/caucasian/eye-right-closure']
    with ThreadPoolExecutor(5) as pool:
        list(pool.map(core,['3dobjs/base.obj']+['targets/'+p+'.target.gz' for p in morph]))
        list(pool.map(pack.get,names))
if __name__=='__main__' and len(sys.argv)==1: fetch()
