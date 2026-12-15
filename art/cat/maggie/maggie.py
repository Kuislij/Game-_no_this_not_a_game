"""Adapt ChamberSu1996's CC-BY-4.0 Cat named Maggie from its original GLB.
Requires Python 3 + Numpy and Scipy. Does not rewrite the original asset."""
from trim import *
from scipy.spatial.transform import Rotation,Slerp
from scipy.interpolate import interp1d
import re,copy
F=61
T=np.linspace(0,1,F)
factor=.01242
rot=np.diag([-1.,1.,-1.])
raw=Rotation.from_quat(x['nodes'][4]['rotation']).as_matrix()
anim=x['animations'][0]
skin=x['skins'][0]
joints=skin['joints']
inverse=ar(skin["inverseBindMatrices"]).reshape((-1,4,4)).transpose(0,2,1).astype(float)
parents={j:i for i,n in enumerate(x['nodes']) for j in n.get('children',[])}
nodes={re.sub(r'_[0-9]+$','',n['name']).replace('DEF-','').replace('ORG-',''):i for i,n in enumerate(x['nodes']) if i in joints and '_end' not in n['name']}
tracks={}
for ch in anim['channels']:
    sid=ch['sampler']
    s=anim['samplers'][sid]
    key=ch['target']['path']
    ts=ar(s['input']).ravel()
    vs=ar(s['output'])
    tracks[ch['target']['node'],key]=Slerp(ts,Rotation.from_quat(vs))(T).as_quat() if key=='rotation' else interp1d(ts,vs,axis=0)(T)
def src(ii):
    def tr(k,base):
        return tracks.get((ii,k),np.tile(x['nodes'][ii].get(k,base),(F,1)))
    A=np.tile(np.eye(4),(F,1,1))
    A[:,:3,3]=tr('translation',[0,0,0])
    A[:,:3,:3]=Rotation.from_quat(tr('rotation',[0,0,0,1])).as_matrix()*tr('scale',[1,1,1])[:,None,:]
    if parents[ii]!=6:A=src(parents[ii])@A
    return A
# All original transforms are re-expressed in metres with the cat looking toward -Z.
used=['spine']+['spine.%03d'%i for i in range(1,7)]
defs={}
def joint(key,name,parent):
    defs[key]=name,parent
for i,k in enumerate(used):joint(k,['Hips','Lumbar','Spine','Chest','Neck','Nape','Head'][i],used[i-1] if i else None)
for i in range(1,5):joint('tail.%03d'%i,'Tail'+str(i),'tail.%03d'%(i-1) if i>1 else 'spine')
for k,name,pa in [('belly.C','Belly',used[1]),('Breast.C','Sternum',used[3]),('pelvis.C','Pelvis',used[0]),('nose','Nose',used[6]),('jaw','Jaw',used[6]),('tongue','Tongue','jaw')]:joint(k,name,pa)
for side in ('L','R'):
    for path in [('pelvis','thigh','thigh*','shin','shin*','foot','foot*','r_toe'),('shoulder','upper_arm','upper_arm*','forearm','forearm*','hand','hand*','f_toe'),('ear',),('eye',),('lid.T',),('lid.B',)]:
        pa={'pelvis':'spine','shoulder':'spine.003'}.get(path[0],'spine.006')
        for k in path:
            key=k.replace('*','')+'.'+side+('.001' if '*' in k else '')
            name={'lid.T':'UpperLid','lid.B':'LowerLid','ear':'Ear','eye':'Eye','pelvis':'Hip','shoulder':'Shoulder','thigh':'Thigh','shin':'Shin','foot':'Heel','upper_arm':'UpperArm','forearm':'Forearm','hand':'Wrist','r_toe':'HindPaw','f_toe':'FrontPaw'}[k.replace('*','')]+('B' if '*' in k else '')+'_'+side
            joint(key,name,pa)
            pa=key
def target(k):
    if k in defs:return k
    side='L' if '.L' in k else 'R'
    if k.startswith(('f_','r_')):return k[:2]+'toe.'+side
    if k.startswith('ear.'):return 'ear.'+side
    if k.startswith(('lid.T.','lid.B.')):return k[:5]+'.'+side
    if k.startswith(('lip.B','chin','teeth.B','jaw.')):return 'jaw'
    if k.startswith('tongue.'):return 'tongue'
    if k.startswith('nose.'):return 'nose'
    return 'spine.006'
names=list(defs)
rest=np.tile(np.eye(4),(len(names),1,1))
walk=np.tile(np.eye(4),(F,len(names),1,1))
for k,(name,pa) in defs.items():
    i=names.index(k);ii=nodes[k]
    bind=inverse[joints.index(ii)]
    current=src(ii)
    rest[i,:3,3]=factor*rot@np.linalg.inv(bind)[:3,3]
    walk[:,i,:3,3]=factor*np.einsum('ij,tj->ti',rot@raw,current[:,:3,3])
    walk[:,i,:3,:3]=Rotation.from_matrix(rot@raw@current[:,:3,:3]@bind[:3,:3]@rot.T).as_matrix()
walk[-1]=walk[0]
mapid=np.zeros(len(joints),dtype=np.uint16)
for k,j in nodes.items():
    if j in joints:mapid[joints.index(j)]=names.index(target(k))
def convert(m,limit=None):
    if limit is None:limit=6839 if m==8 else len(attr(m,'POSITION'))
    p=attr(m,'POSITION')[:limit]@rot.T*factor
    n=attr(m,'NORMAL')[:limit]@rot.T
    uv=attr(m,'TEXCOORD_0')[:limit].copy()
    tr=ar(mesh(m)['indices']).reshape(-1,3)
    tr=tr[np.max(tr,axis=1)<limit]
    jj=mapid[attr(m,'JOINTS_0')[:limit]]
    ww=attr(m,'WEIGHTS_0')[:limit].copy()
    for a in range(4):
        for b in range(a+1,4):
            take=jj[:,a]==jj[:,b]
            ww[take,a]+=ww[take,b]
            ww[take,b]=0.
    rank=np.argsort(-ww,axis=1)
    jj=np.take_along_axis(jj,rank,axis=1)
    ww=np.take_along_axis(ww,rank,axis=1)
    return p,n,uv,jj,ww,tr
def deform(clip,bind,p,j,w):
    out=[]
    for pose in clip:
        mat=np.einsum('nijk,ni->njk',(pose@np.linalg.inv(bind))[j],w)
        out.append(np.einsum('nij,nj->ni',mat[:,:3,:3],p)+mat[:,:3,3])
    return np.array(out)
p,n,uv,jj,ww,tr=convert(8)
skinned=deform(walk,rest,p,jj,ww)
baseY=p[:,1].min()
rest[:,1,3]-=baseY
ground=skinned[:,:,1].min(axis=1)
walk[:,:,1,3]-=ground[:,None]
print('ground correction mm',np.round(ground[::4]*1000,1))
print('rest shape',np.ptp(p,axis=0),'walk shape',np.ptp(skinned[0],axis=0))
print('bones',len(names))
print('Root translation',walk[::10,0,:3,3].round(4))
print('Paws',walk[::5,names.index('f_toe.L'),:3,3].round(4))
# A single scene and a single armature. No hidden geometry or control bones.
import trim as source
def label(key):
    return ('ORG-' if key.startswith('eye.') else 'DEF-')+key
glb={'asset':copy.deepcopy(x['asset']),'scene':0,'scenes':[{'nodes':[0]}],
    'nodes':[{'name':'Maggie','children':[1]}],'meshes':[],'materials':[],'accessors':[],
    'textures':[],'images':[],'bufferViews':[],'samplers':x['samplers']}
glb['asset']['generator']='Maggie rig reduction for Murshrut'
glb['asset']['extras']['changes']='Reduced anatomy and fur, replacement eyes, new skeleton hierarchy, retimed and grounded walk.'
binary=bytearray()
def blob(raw):
    glb['bufferViews'].append({'buffer':0,'byteOffset':len(binary),'byteLength':len(raw)})
    binary.extend(raw)
    binary.extend(bytes(-len(binary)%4))
    return len(glb['bufferViews'])-1
def acc(a,typ='float32',bounds=False):
    a=np.asarray(a,dtype=typ)
    if a.ndim==1:a=a[:,None]
    info={'type':{1:'SCALAR',2:'VEC2',3:'VEC3',4:'VEC4',16:'MAT4'}[a.shape[1]],
        'bufferView':blob(a.tobytes()),'componentType':5123 if typ=='uint16' else 5126,'count':len(a)}
    if bounds:info.update(min=a.min(0).tolist(),max=a.max(0).tolist())
    glb['accessors'].append(info)
    return len(glb['accessors'])-1
def tex(i):
    image=x['images'][i]
    b=x['bufferViews'][image['bufferView']]
    v=blob(buf[b['byteOffset']:b['byteOffset']+b['byteLength']])
    index=len(glb['images'])
    glb['images'].append({'bufferView':v,'mimeType':image['mimeType'],'name':'MaggieTexture'+str(i)})
    glb['textures'].append({'sampler':0,'source':index})
    return {'index':index}
glb['skins']=[{'joints':list(range(1,1+len(names))),'skeleton':1,'name':'MaggieSkin',
               'inverseBindMatrices':acc(np.linalg.inv(rest).transpose(0,2,1).reshape(-1,16))}]
clip={'name':'walk','channels':[],'samplers':[]}
glb['animations']=[clip]
t=acc(T,bounds=True)
def bake(index,prop,values):
    clip['channels'].append({'sampler':len(clip['samplers']),'target':{'node':index,'path':prop}})
    clip['samplers'].append({'input':t,'output':acc(values),'interpolation':'LINEAR'})
for i,k in enumerate(names):
    parent=defs[k][1]
    local=walk[:,i]
    v=rest[i,:3,3].copy()
    if parent:
        parent_id=names.index(parent)
        v-=rest[parent_id,:3,3]
        local=np.linalg.inv(walk[:,parent_id])@local
        glb['nodes'][1+parent_id].setdefault('children',[]).append(1+i)
    glb['nodes'].append({'name':label(k),'translation':v.tolist()})
    q=Rotation.from_matrix(local[:,:3,:3]).as_quat()
    for f in range(1,F):
        if q[f].dot(q[f-1])<0:q[f]*=-1
    bake(i+1,'translation',local[:,:3,3])
    bake(i+1,'rotation',q)
def groom():
    # Scatter fine triangular guard hairs along the animated surface. The root
    # inherits interpolated skin weights so the pile follows the full walk.
    rng=np.random.default_rng(1160)
    count=20500
    p,n,uv,j,w,tr=convert(8)
    f=p[tr]
    xyz=f.mean(1)
    area=np.linalg.norm(np.cross(f[:,1]-f[:,0],f[:,2]-f[:,0]),axis=1)
    area[xyz[:,1]<.033]=0.
    area[(xyz[:,2]<-.281)&(xyz[:,1]<.304)]=0.
    tri=tr[rng.choice(len(tr),count,p=area/area.sum())]
    mix=rng.dirichlet(np.ones(3),count)
    def blend(x):return np.einsum('ijk,ij->ik',x[tri],mix)
    def norm(x):return x/np.maximum(np.linalg.norm(x,axis=1,keepdims=True),1e-8)
    pos=blend(p);normal=norm(blend(n));texs=blend(uv)
    weights=np.zeros((count,len(names)))
    for i in range(3):
        for k in range(4):weights[np.arange(count),j[tri[:,i],k]]+=w[tri[:,i],k]*mix[:,i]
    bones=np.argsort(-weights,axis=1)[:,:4]
    weights=np.take_along_axis(weights,bones,axis=1)
    weights/=weights.sum(1,keepdims=True)
    under=pos[:,1]<.135
    head=(pos[:,2]<-.241)&~under
    tail=pos[:,2]>.297
    d=np.tile([0.,-.43,.9],(count,1))
    d[under]=[0.,-1.,-.12]
    d[tail]=[0.,-.12,1.]
    d[head]=[0.,.26,.78]
    d+=rng.standard_normal(d.shape)*.19
    d=norm(d-normal*np.sum(normal*d,axis=1,keepdims=True))
    size=rng.uniform(.0045,.0105,(count,1))
    size[under]*=.62;size[head]*=.46
    v=norm(np.cross(d,normal))*size*rng.uniform(.036,.103,(count,1))
    tip=pos+size*(.79*d+.40*normal)
    base=pos-normal*.00045
    verts=np.stack([base-v,base+v,tip],axis=1).reshape(-1,3)
    repeat=lambda x:np.repeat(x,3,axis=0)
    return verts,repeat(normal),repeat(texs),repeat(bones),repeat(weights),np.arange(count*3).reshape(-1,3)

def iris():
    # Original iris, built in polar coordinates. UV seams stay on the back of
    # the eyeball. PNG encoding uses only zlib, no source texture is modified.
    import zlib
    N=384
    y,x=np.mgrid[0:N,0:N].astype(float)
    x=(x+.5)/N*2-1;y=1-(y+.5)/N*2
    r=np.sqrt(x*x+y*y)
    a=np.arctan2(y,x)
    noise=np.random.default_rng(113).random(x.shape)
    fiber=np.sin(a*113.+3.*np.sin(7.*r+a*19.))*.14+np.cos(331*a+8*r)*.09+noise*.11
    def sat(t):return np.clip(t,0.,1.)
    def mix(a,b,t):return a+(np.array(b)-a)*sat(t)[...,None]
    pupil=np.sqrt((x/.297)**2+(y/.506)**2)
    color=mix([.83,.56,.14],[.22,.42,.26],(pupil-1.1)*1.32)
    color*=((.85+fiber)*(.89-.38*y))[...,None]
    color=mix(color,[.04,.078,.062],(r-.55)*7.8)
    color=mix(color,[.015,.026,.034],(1.-pupil)*16.)
    color=mix(color,[1.,1.,.98],(.007-(x+.195)**2-(y-.243)**2)*390.)
    color=mix(color,[.97,.985,.99],(.0015-(x+.312)**2-(y-.181)**2)*1700.)
    img=(sat(color)*255).astype('uint8')
    def chunk(key,payload):
        return struct.pack('>I',len(payload))+key+payload+struct.pack('>I',zlib.crc32(key+payload))
    png=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>2I5B',N,N,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(b''.join(b'\x00'+row.tobytes() for row in img)))+chunk(b'IEND',b'')
    index=len(glb['images'])
    glb['images'].append({'bufferView':blob(png),'mimeType':'image/png','name':'MaggieIris'})
    glb['textures'].append({'sampler':0,'source':index})
    return {'index':index}

def eyes():
    # A single closed, opaque cornea per eye with pupil, limbus and iris.
    # This avoids sorting the source's nested transmissive and iris materials.
    vs=[];ns=[];js=[];uv=[];tris=[]
    segments=44
    for side in (-1,1):
        center=np.array([1.604*side,23.831,25.79])
        forward=np.array([.27*side,0.,.963])
        horizontal=np.array([.963,0.,-.27*side])
        vertical=np.array([0.,1.,0.])
        bone=names.index('eye.'+('L' if side>0 else 'R'))
        for ring,rx in enumerate([0,.26,.41,.55,.69,.78,.86,.92,.97,1.,.707,0.]):
            ry=rx
            for i in range(segments):
                a=i*np.pi*2/segments
                u,v=rx*np.cos(a),ry*np.sin(a)
                w=np.sqrt(max(0,1-u*u-v*v))*(1 if ring<=9 else -1)
                axis=forward*w+horizontal*u+vertical*v
                pos=center+axis*1.03
                uv.append([.5-.5*u,.5-.5*v] if ring<=9 else [.01,.01])
                vs.append(pos);ns.append(axis);js.append([bone,0,0,0])
                if ring:
                    j=len(vs)-1
                    h=j+1 if i+1<segments else j+1-segments
                    tris.extend([(j-segments,j,h),(j-segments,h,h-segments)])
    return np.asarray(vs)@rot.T*factor,np.asarray(ns)@rot.T,np.asarray(uv),np.asarray(js),np.tile([1.,0.,0.,0.],(len(vs),1)),np.asarray(tris)
materials={}
for m in [8,11,3,4,12,13,14,17]:
    original=copy.deepcopy(x['materials'][mesh(m)['material']])
    name=original['name']
    if name not in materials:
        materials[name]=len(glb['materials'])
        pbr={'metallicFactor':0.,'roughnessFactor':.76}
        material={'name':name,'pbrMetallicRoughness':pbr}
        if m==17:
            pbr['roughnessFactor']=.18
            pbr['baseColorTexture']=iris()
        elif m==11:
            pbr['baseColorTexture']={'index':0}
            material['doubleSided']=True
        elif m in [3,4]:
            pbr['baseColorFactor']=[.76,.62,.46,1.]
            material['doubleSided']=True
        else:
            base=original['pbrMetallicRoughness']
            if 'baseColorTexture' in base:pbr['baseColorTexture']=tex(base['baseColorTexture']['index'])
            elif 'baseColorFactor' in base:pbr['baseColorFactor']=base['baseColorFactor']
            
        glb['materials'].append(material)
    if m==17:
        p,n,uv,j,w,index=eyes()
    elif m==11:p,n,uv,j,w,index=groom()
    else:p,n,uv,j,w,index=convert(m)
    if m in [3,4]:
        from scipy.spatial import cKDTree
        unique=np.unique(p,axis=0)
        distances,nearest=cKDTree(unique).query(p,3)
        center=unique[nearest].mean(1)
        delta=p-center
        length=np.linalg.norm(delta,axis=1,keepdims=True)
        p+=delta/np.maximum(length,1.e-7)*np.where(distances[:,2:3]<.00035,.000091 if m==4 else .00004,0.)
        if m==4:p[:,0]+=np.sign(p[:,0])*np.maximum(abs(p[:,0])-.031,0.)*.63
    p[:,1]-=baseY
    attrs={'POSITION':acc(p,bounds=True),'NORMAL':acc(n),'TEXCOORD_0':acc(uv),'JOINTS_0':acc(j,'uint16'),'WEIGHTS_0':acc(w)}

    primitive={'attributes':attrs,'material':materials[name],'indices':acc(index.ravel(),'uint16')}
    name={3:'EarFuzz',4:'Whiskers'}.get(m,name)
    glb['nodes'][0]['children'].append(len(glb['nodes']))
    glb['nodes'].append({'name':name,'mesh':len(glb['meshes']),'skin':0})
    glb['meshes'].append({'name':name,'primitives':[primitive]})
glb['buffers']=[{'byteLength':len(binary)}]
header=json.dumps(glb,separators=(',',':'),ensure_ascii=False).encode()
header+=b' '*(-len(header)%4)
b=struct.pack('<4sIII4s',b'glTF',2,28+len(header)+len(binary),len(header),b'JSON')+header+struct.pack('<I4s',len(binary),b'BIN\0')+binary
source.target.parent.mkdir(parents=True,exist_ok=True)
source.target.write_bytes(b)
print('OUTPUT',source.target, len(b))
