"""Read the original CC BY 4.0 Cat named Maggie GLB, verifying its hash."""
import struct,json,pathlib,numpy as np,sys,hashlib
root=pathlib.Path(__file__).parent
src=pathlib.Path(sys.argv[1]) if len(sys.argv)>1 else root/'40.glb'
target=pathlib.Path(sys.argv[2]) if len(sys.argv)>2 else root/'Maggie.glb'
url='https://huggingface.co/datasets/allenai/objaverse/resolve/main/glbs/000-080/7a078f6d97c748e3b19a042d71e2f012.glb'
if not src.exists():
    import requests
    src.parent.mkdir(parents=True,exist_ok=True)
    response=requests.get(url,timeout=120)
    response.raise_for_status()
    d=response.content
else:
    d=src.read_bytes()
if hashlib.sha256(d).hexdigest()!='c167645292e6a99055ec2abb3f6e0034cafaa51046d69466689ad3b486fd7b0e':
    raise ValueError('Unexpected Maggie GLB checksum')
if not src.exists():src.write_bytes(d)
if src.resolve()==target.resolve():raise ValueError('Keep the original asset separate')
sz=struct.unpack('<I',d[12:16])[0]
x=json.loads(d[20:sz+20])
buf=memoryview(d)[28+sz:]
def ar(i):
    a=x['accessors'][i];v=x['bufferViews'][a['bufferView']]
    dtype={5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']]
    m={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
    return np.ndarray((a['count'],m),dtype=dtype,buffer=buf,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',np.dtype(dtype).itemsize*m),np.dtype(dtype).itemsize))
def mesh(i):return x['meshes'][i]['primitives'][0]
def attr(i,k):return ar(mesh(i)['attributes'][k])
