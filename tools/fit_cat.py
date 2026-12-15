"""Fit Ember's surface and fur to Cat-Locomotion in its bind pose.
Run from the Godot project with Python, NumPy and SciPy. Units below are mm.
"""
import json
from pathlib import Path
import struct
import sys
import numpy as np
from scipy import sparse
from scipy.spatial import cKDTree
from scipy.interpolate import RBFInterpolator

class GLB:
    def __init__(self, path):
        with open(path, 'rb') as f:
            f.seek(12)
            length, kind = struct.unpack('<I4s', f.read(8))
            assert kind == b'JSON'
            self.doc = json.loads(f.read(length))
            f.read(8)
            self.bin = f.read()
        self.names = [self.doc['nodes'][i]['name'] for i in self.doc['skins'][0]['joints']]

    def array(self, index):
        a = self.doc['accessors'][index]
        view = self.doc['bufferViews'][a['bufferView']]
        cols = {'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}[a['type']]
        typ = np.dtype({5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']])
        return np.ndarray((a['count'], cols), dtype=typ, buffer=self.bin,
            strides=(view.get('byteStride',cols*typ.itemsize),typ.itemsize),
            offset=view.get('byteOffset',0)+a.get('byteOffset',0))

    def surface(self, mesh, primitive=0):
        p = self.doc['meshes'][mesh]['primitives'][primitive]
        data = {k:self.array(i) for k,i in p['attributes'].items()}
        data['F'] = self.array(p['indices']).reshape(-1,3).astype(int)
        data['P'] = data['POSITION'].astype(float)*1000
        data['N'] = data['NORMAL'].astype(float)
        return data

def into_source(v):
    return v[:,[2,1,0]]*[-1,1,1]

def unit(v):
    return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1.e-10)

def edges(f):
    return np.vstack([(f[:,0:2]),f[:,1:],f[:,[2,0]]])

def graph(f, count):
    a,b = edges(f).T
    g = sparse.coo_matrix((np.ones(len(a)),(a,b)),shape=(count,count)).tocsr()
    g = g+g.T
    g.data[:] = 1
    return g

def outer(m):
    # Skip claws, teeth, tongue and the inner mouth when finding the coat.
    _,idx = np.unique(m['P'].round(2),axis=0,return_inverse=True)
    _,labels = sparse.csgraph.connected_components(graph(idx[m['F']],idx.max()+1),directed=False)
    return m['F'][labels[idx[m['F'][:,0]]] == np.bincount(labels).argmax()]

def initial(p):
    # Corresponding section centres, crown and eye landmarks in the two bind poses.
    # X is forward, Y up. Mirror paired landmarks across the sagittal plane.
    points = [
        ((-200,230,0),(-194,216,0)), ((-170,295,0),(-163,265,0)),
        ((-120,301,0),(-113,272,0)), ((-65,295,0),(-61,275,0)),
        ((0,289,0),(0,274,0)), ((68,294,0),(57,269,0)),
        ((126,299,0),(105,262,0)), ((167,305,0),(145,261,0)),
        ((190,323,0),(165,273,0)), ((220,351,0),(195,303,0)),
        ((257,352,0),(232,307,0)), ((288,335,0),(264,292,0)),
        ((309,290,0),(289,248,0)), ((288,306,22),(267,269,22)),
        ((284,257,0),(262,210,0)), ((235,233,0),(214,206,0)),
        ((219,205,0),(195,193,0)), ((172,149,0),(151,141,0)),
        ((125,133,0),(108,127,0)), ((0,145,0),(0,130,0)),
        ((-63,151,0),(-57,138,0)), ((-129,133,0),(-126,150,0)),
        ((258,381,52),(229,338,55)), ((240,345,59),(212,304,58)),
        ((275,303,54),(252,262,45)), ((211,268,52),(187,243,45)),
        ((134,211,65),(114,194,55)), ((77,220,63),(68,203,51)),
        ((0,201,57),(0,196,50)), ((-65,214,56),(-59,206,45)),
        ((-145,204,67),(-144,199,57)), ((-179,165,44),(-170,167,42))
    ]
    # Use both edges of each pad, not only the joint centres.
    for x0,x1,y,z,X0,X1,Y,Z in [
        (138,180,4,42,142,188,4,46),(132,178,16,42,124,186,16,46),
        (129,162,30,40,113,150,30,46),(129,160,45,40,105,136,45,45),
        (125,159,65,41,96,131,65,44),(109,153,85,41,85,127,85,42),
        (92,146,110,42,72,124,110,40),(84,144,130,43,65,132,130,39),
        (-148,-105,4,44,-139,-88,4,51),(-156,-108,16,44,-152,-87,16,51),
        (-164,-129,30,43,-169,-131,30,50),(-171,-137,45,43,-187,-151,45,50),
        (-178,-145,65,42,-193,-146,65,50),(-178,-137,85,42,-183,-123,85,49),
        (-164,-104,110,43,-171,-98,110,46),(-157,-78,130,43,-167,-81,130,44)
    ]:
        for x,tx in [(x0,X0),(x1,X1)]:
            points.append(((x,y,z),(tx,Y,Z)))
    for x,tx,r,R in [(-230,-214,22,12),(-290,-258,20,8),(-390,-341,16,7),(-490,-425,13,5)]:
        points.extend([((x,264+r,0),(tx,252+R,0)),((x,264-r,0),(tx,252-R,0)),((x,264,r),(tx,252,R))])
    points.append(((-510,264,0),(-438,252,0)))
    landmarks = np.array(points,float)
    landmarks = np.vstack([landmarks,landmarks[landmarks[:,0,2]>0]*[1,1,-1]])
    warp = RBFInterpolator(landmarks[:,0],landmarks[:,1],smoothing=18)
    return warp(p)

def normals(p,f):
    tri = p[f]
    n = np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
    v = np.zeros_like(p)
    for i in range(3):
        np.add.at(v,f[:,i],n)
    return unit(v)

def dot(x,y):
    return np.einsum('...i,...i->...',x,y)

class Surface:
    def __init__(self, p, f):
        self.f = f
        self.count = len(p)
        self.tri = p[f]
        self.tree = cKDTree(self.tri.mean(1))
        self.n = unit(np.cross(self.tri[:,1]-self.tri[:,0],self.tri[:,2]-self.tri[:,0]))

    def project(self,p,n=None):
        # Compare orthogonal projections and closest points on all three edges.
        lookup = self.tree.query(p, k=12, workers=4)[1]
        a,b,c = self.tri[lookup].transpose(2,0,1,3)
        r = p[:,None,:]
        ab,ac,d = b-a,c-a,r-a
        u,v,w = dot(ab,ab),dot(ab,ac),dot(ac,ac)
        scale = np.maximum(u*w-v*v,1e-14)
        s = (w*dot(ab,d)-v*dot(ac,d))/scale
        t = (u*dot(ac,d)-v*dot(ab,d))/scale
        coeff = np.stack((1-s-t,s,t),axis=2)
        err = r-(a+s[:,:,None]*ab+t[:,:,None]*ac)
        cost = np.where((coeff>=0).all(2),dot(err,err),np.inf)
        for i,(l,h) in enumerate([(a,b),(b,c),(c,a)]):
            e=h-l
            k=np.clip(dot(r-l,e)/np.maximum(dot(e,e),1e-12),0,1)
            err=r-l-k[:,:,None]*e
            update=dot(err,err)<cost
            cost[update]=dot(err,err)[update]
            coeff[update]=0
            coeff[:,:,i][update]=1-k[update]
            coeff[:,:,(i+1)%3][update]=k[update]
        if n is not None:
            cost += (3.0*np.maximum(0,1.-dot(n[:,None],self.n[lookup])))**2
        idx = np.arange(len(p)),cost.argmin(1)
        ids, bary = self.f[lookup[idx]], coeff[idx]
        return sparse.csr_matrix((bary.ravel(),ids.ravel(),np.arange(0,len(ids)*3+1,3)),shape=(len(p),self.count))

def smoothstep(x):
    t = np.clip(x,0,1)
    return t*t*(3.-2.*t)

def winter_coat(p,n,mean):
    # Distances in mm. Feather out before the pads, eyes, nose and ears.
    x,y,z = p.T
    trunk = smoothstep((y-52)/112)*smoothstep((221-x)/48)
    cheeks = smoothstep((x-172)/40)*smoothstep((265-x)/32)*smoothstep((296-y)/38)
    tail = smoothstep((-x-192)/48)*smoothstep((y-194)/35)
    # The fur lies flatter over the spine. Comb along the flanks and fill
    # the tail radially, tapering to a rounded tip rather than a spike.
    direction = n.copy()
    for _ in range(5):
        direction = .35*direction+.65*(mean@direction)
    undercoat = direction*(4.4*trunk+2.6*cheeks)[:,None]
    undercoat[:,1] *= 1.-.86*smoothstep((y-210)/48)
    undercoat[:,2] *= smoothstep((abs(z)-4)/24)
    brush = direction*(6.5-2.8*smoothstep((-x-397)/42))[:,None]
    brush[:,0] *= .55
    return p+undercoat*(1-tail[:,None])+brush*tail[:,None]

def fit(coat,body,head):
    # Weld UV seams only for the surface solve, retaining original vertex order and UVs.
    _,unique,split = np.unique(coat['P'].round(3),axis=0,return_index=True,return_inverse=True)
    split = split.ravel()
    f = split[coat['F']]
    src = coat['P'][unique]
    p = initial(src)
    adj = graph(f,len(p))
    mean = sparse.diags(1./np.asarray(adj.sum(1)).ravel())@adj
    ref = np.vstack([body['P'],head['P']])
    surf = Surface(ref,np.vstack([outer(body),outer(head)+len(body['P'])]))
    # Preserve Ember's eyelids, muzzle and ear topology. Do not follow the
    # donor's eye sockets or the inside of its mouth with the closed face.
    x,y,z = src.T
    mask = 1.-smoothstep((x-201.)/40.)*smoothstep((y-204.)/33.)
    for steps in [18,10,5,3,2,1]:
        transfer = surf.project(p,normals(p,f))
        delta = transfer@ref-p
        for _ in range(steps):
            delta = .25*delta+.75*(mean@delta)
        p += .77*delta*mask[:,None]
    n=normals(p,f)
    transfer=surf.project(p,n)
    # Sample weights on the fitted skin before adding any thickness.
    p=winter_coat(p,n,mean)
    n=normals(p,f)
    return p[split],n[split],transfer[split]

def weights(m, count):
    j=m['JOINTS_0'].astype(int)
    return sparse.csr_matrix((m['WEIGHTS_0'].ravel(),j.ravel(),np.arange(0,j.size+1,4)),shape=(len(j),count))

def skin(data, p, n, influences):
    # glTF supports two sets of four influences. Renormalise only after
    # merging duplicate joints at the corners of the reference triangle.
    w=influences.toarray().astype(np.float32)
    order=np.argsort(-w,axis=1,kind='stable')[:,:8]
    kept=np.take_along_axis(w,order,axis=1)
    assert np.all(kept.sum(1)>.90)
    kept/=kept.sum(1,keepdims=True)
    order[kept==0]=0
    data['POSITION']=(p*.001).astype('<f4')
    data['NORMAL']=unit(n).astype('<f4')
    for i,sl in enumerate((slice(0,4),slice(4,8))):
        data[f'JOINTS_{i}']=order[:,sl].astype('<u2')
        data[f'WEIGHTS_{i}']=kept[:,sl]
    print(len(p),'vertices,',len(np.unique(order)),'joints, max influences',np.count_nonzero(kept,axis=1).max())

def refit(ember,ref):
    coat=ember.surface(0)
    coat['P']=into_source(coat['P'])
    coat['N']=into_source(coat['N'])
    body,head=ref.surface(0),ref.surface(0,1)
    p,n,transfer=fit(coat,body,head)
    w=transfer@sparse.vstack([weights(m,len(ref.names)) for m in (body,head)])
    skin(coat,p,n,w)
    # Anchor the root of each fur triangle on the same reshaped surface.
    fur=ember.surface(2)
    tri=into_source(fur['P']).reshape(-1,3,3)
    roots=tri[:,:2].mean(1)
    attach=Surface(coat['P'],coat['F']).project(roots)
    old_n,new_n=unit(attach@coat['N']),unit(attach@n)
    axis=np.cross(old_n,new_n)[:,None,:]
    delta=tri-(attach@coat['P'])[:,None,:]
    turn=np.cross(axis,delta)
    rotated=delta+turn+np.cross(axis,turn)/np.maximum(.01,1+dot(old_n,new_n))[:,None,None]
    base=attach@p
    x,y,z=base.T
    growth=smoothstep((y-48)/94)*smoothstep((277-x)/68)*smoothstep((324-y)/37)
    tail=smoothstep((-x-189)/56)*smoothstep((y-190)/40)
    # Widen the roots and lengthen the tips along the existing groom.
    # Keep the UVs, per-strand variation and triangle count unchanged.
    root=rotated[:,:2].mean(1)
    tip=rotated[:,2]-root
    spread=1.+growth*(1.15-.72*tail)
    rotated[:,:2]=root[:,None]+(rotated[:,:2]-root[:,None])*spread[:,None,None]
    rotated[:,2]=root+tip*(1.+growth*(1.35-.43*tail))[:,None]+new_n*(growth*(.62+tail*.48))[:,None]
    points=base[:,None,:]+rotated
    skin(fur,points.reshape(-1,3),np.repeat(new_n,3,axis=0),(attach@w)[np.arange(len(tri)).repeat(3)])
    whiskers=ember.surface(3)
    # Translate whole whiskers with the fitted muzzle, preserving the tapers.
    v=into_source(whiskers['P'])
    count,labels=sparse.csgraph.connected_components(graph(whiskers['F'],len(v)),directed=False)
    roots=np.array([v[labels==j][np.abs(v[labels==j,2]).argmin()] for j in range(count)])
    lookup=Surface(coat['P'],coat['F']).project(roots)
    skin(whiskers,v+(lookup@(p-coat['P']))[labels],into_source(whiskers['N']),(lookup@w)[labels])
    # Keep the cord on the new neck surface. Its tips attach to the
    # spring-mounted case via a private root bind on the cord only.
    cord=ember.surface(1)
    v=into_source(cord['P'])
    along=cord['TEXCOORD_0'][:,0]
    attach=Surface(coat['P'],coat['F']).project(v)
    case=1.-smoothstep((np.minimum(along,1.-along)-.025)/.19)
    contact=attach@p+unit(attach@n)*1.4
    rest=(1.-case[:,None])*contact+case[:,None]*(v+[-31,-22,0])
    links=sparse.diags(1.-case)@attach@w
    assert ref.names[0]=='root' and links[:,0].sum()==0
    links+=sparse.csr_matrix((case,(np.arange(len(v)),np.zeros(len(v),int))),shape=links.shape)
    skin(cord,rest,into_source(cord['N']),links)
    return {'Coat':coat,'Fringe':fur,'Vibrissae':whiskers,'Cord':cord}

def write_glb(ref, meshes, dest):
    # Keep the native hierarchy, inverse bind matrices and key data unchanged.
    from copy import deepcopy
    doc=deepcopy(ref.doc)
    doc.pop('materials',None)
    buf=bytearray()
    doc['meshes'],doc['accessors'],doc['bufferViews']=[],[],[]
    def add(a, bounds=False):
        a=np.ascontiguousarray(a)
        buf.extend(bytes(-len(buf)%4))
        view={'buffer':0,'byteOffset':len(buf),'byteLength':a.nbytes}
        buf.extend(a.tobytes())
        section={'bufferView':len(doc['bufferViews']),'count':len(a),
                 'componentType':{'f':5126,'H':5123,'I':5125}[a.dtype.char],
                 'type':{1:'SCALAR',2:'VEC2',3:'VEC3',4:'VEC4',16:'MAT4'}[a.shape[1]]}
        if bounds:
            section.update(min=a.min(0).tolist(),max=a.max(0).tolist())
        doc['bufferViews'].append(view)
        doc['accessors'].append(section)
        return len(doc['accessors'])-1
    skin_data=doc['skins'][0]
    skin_data['inverseBindMatrices']=add(ref.array(skin_data['inverseBindMatrices']))
    remap={}
    for anim in doc['animations']:
        for sampler in anim['samplers']:
            for key in ('input','output'):
                idx=sampler[key]
                if idx not in remap:
                    remap[idx]=add(ref.array(idx),key=='input')
                sampler[key]=remap[idx]
    assert doc['nodes'][-1].get('mesh')==0
    doc['nodes'].pop()
    doc['scenes'][0]['nodes'].remove(len(doc['nodes']))
    for name,m in meshes.items():
        attr={key:add(a,key=='POSITION') for key,a in m.items() if key not in ('P','N','F')}
        indices=add(m['F'].astype('<u2').reshape(-1,1))
        doc['scenes'][0]['nodes'].append(len(doc['nodes']))
        doc['nodes'].append({'mesh':len(doc['meshes']),'skin':0,'name':name})
        doc['meshes'].append({'name':name,'primitives':[dict(attributes=attr,indices=indices)]})
    buf.extend(bytes(-len(buf)%4))
    doc['buffers']=[{'byteLength':len(buf)}]
    js=json.dumps(doc,separators=(',',':')).encode()
    js+=b' '*(-len(js)%4)
    dest.parent.mkdir(exist_ok=True)
    dest.write_bytes(struct.pack('<4s4I',b'glTF',2,28+len(js)+len(buf),len(js),0x4e4f534a)+js+struct.pack('<I4s',len(buf),b'BIN\0')+buf)

if __name__=='__main__':
    source=GLB(sys.argv[1])
    model=GLB('memory/cat/tabby/Ember.glb')
    write_glb(source,refit(model,source),Path('build/EmberMotion.glb'))
