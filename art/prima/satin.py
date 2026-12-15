"""Pack the CC0 Crepe Satin swatch for the performance. All channels linear."""
from pathlib import Path
import requests,hashlib
import numpy as np
from PIL import Image
from io import BytesIO

def get(channel,sha):
    url='https://dl.polyhaven.org/file/ph-assets/Textures/jpg/1k/crepe_satin/crepe_satin_'+channel+'_1k.jpg'
    response=requests.get(url,timeout=30)
    response.raise_for_status()
    if hashlib.sha256(response.content).hexdigest()!=sha:
        raise ValueError(url)
    return np.array(Image.open(BytesIO(response.content)).convert('RGB').resize(
        (512,512),Image.Resampling.LANCZOS)).astype(float)/255.

normal=get("nor_gl","a60130ba163d1742644793ccce3332efc6b5c76e051fcb4805d57fdf98a0359f")
rough=get("rough","8aa2fc46a9028f7404cecd9337b24f5b312a94bdee8301a281b955ebb4e877eb")[:,:,0]
albedo=get("diff","403b5af633cb194117bcd63b3158497507290ee3fd7b7092fb5638d05426bb86")
channels=np.dstack([.5+(normal[:,:,:2]-.5)*13.,
                    .5+(rough-.496)*5.2,.5+(albedo.mean(axis=2)-.665)*16.])
out=Path(__file__).resolve().parents[2]/'memory/opera/prima/satin.png'
Image.fromarray(np.round(np.clip(channels,0.,1.)*255.).astype('uint8')).save(out)
