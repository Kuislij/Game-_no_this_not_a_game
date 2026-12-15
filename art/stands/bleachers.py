"""Blender 4.5 procedural row wardrobe. No external geometry required."""
import bpy

import math
from math import sin,cos,pi,sqrt
from pathlib import Path

import numpy as np
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]

bpy.ops.wm.read_factory_settings(use_empty=True)
MATERIAL=bpy.data.materials.new('Dyed cloth and skin')
MATERIAL.use_nodes=True
tree=MATERIAL.node_tree
attr=tree.nodes.new('ShaderNodeVertexColor')
attr.layer_name='Pigment'
tree.links.new(attr.outputs['Color'],tree.nodes['Principled BSDF'].inputs['Base Color'])
tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.79
A=np.asarray
TAU=2*pi
V,F,C,M=[],[],[],[]
SKIN,HAIR,WOOL,COAT,DENIM,SHOE,METAL,EYES=range(8)
def col(c):return A(list(bytes.fromhex(c)))/255. if isinstance(c,str) else A(c)
def append(v,f,c,material):
    global V,F,C,M
    v,f=A(v),A(f)
    used,reverse=np.unique(f.ravel(),return_inverse=True)
    colors=col(c)
    F.extend((reverse.reshape(f.shape)+len(V)).tolist())
    V.extend(v[used].tolist())
    C.extend(np.broadcast_to(colors,v.shape)[used].tolist())
    M.extend([material]*len(used))
def save(name,id,origin=(0,0,0),orientation=None,scale=1.):
    mesh=bpy.data.meshes.new(name)
    vertices=A(V)[:,[0,2,1]]*[-1.,1.,1.]
    mesh.from_pydata(vertices.tolist(),[],F)
    mesh.polygons.foreach_set('use_smooth',np.ones(len(F),dtype=bool))
    colors=mesh.color_attributes.new(name='Pigment',type='BYTE_COLOR',domain='POINT')
    data=np.c_[np.clip(A(C),0,1),np.ones(len(V))].astype(np.float32)
    colors.data.foreach_set('color_srgb',data.ravel())
    mesh.color_attributes.active_color=colors
    uv=mesh.uv_layers.new(name='SurfaceGroup')
    ids=np.empty(len(mesh.loops),dtype=np.int32)
    mesh.loops.foreach_get('vertex_index',ids)
    uvs=np.c_[A(M)[ids]/8.,np.zeros(len(ids))].astype(np.float32)
    uv.data.foreach_set('uv',uvs.ravel())
    mesh.materials.append(MATERIAL)
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.scene.collection.objects.link(obj)
    x,y,z=origin
    obj.location=(id*1.35-x,z,y)
    obj.scale.z=scale
    if orientation is not None:
        obj.rotation_mode='QUATERNION'
        obj.rotation_quaternion=orientation
    V.clear(); F.clear(); C.clear(); M.clear()
    return obj
def surf(rows,colors,material):
    v=A(rows)
    m,n=v.shape[:2]
    base=np.arange((m-1)*n).reshape(m-1,n)
    edge=np.roll(base,-1,axis=1)
    f=np.stack([base,edge,edge+n,base+n],axis=-1).reshape(-1,4)
    colors=col(colors)
    append(v.reshape(-1,3),f,np.broadcast_to(colors,v.shape).reshape(-1,3),material)
def drop(p,r,c,mat=METAL,n=10,m=6):
    rows=[]
    for i in range(m+1):
        a=(i/m-.5)*pi
        ring=max(.001,cos(a))
        rows.append([A(p)+A(r)*[sin(t)*ring,sin(a),cos(t)*ring] for t in np.arange(n)*TAU/n])
    surf(rows,c,mat)
def tube(path,w,c,mat=COAT,n=6):
    path=A(path)
    widths=np.broadcast_to(w,(len(path),))
    points=[]
    for j,p in enumerate(path):
        axis=Vector(path[min(j+1,len(path)-1)]-path[max(j-1,0)]).normalized()
        if j==0:
            up=Vector((0,0,1)) if abs(axis[2])<.9 else Vector((1,0,0))
        side=axis.cross(up).normalized()
        up=side.cross(axis).normalized()
        points.append([p+widths[j]*(A(side)*sin(t)+A(up)*cos(t)) for t in np.arange(n)*TAU/n])

    surf(points,c,mat)

# Each last has its own pitch, sole build-up and collar. Coordinates are in metres,
# Y up, toes towards +Z. Blender's glTF conversion turns that into -Z in Godot.
SOLE=8
SUEDE=9
STITCH=10
BIND=11
STRIDE=[.019,-.029,.023,-.026,.018,.024]
STANCE=[.111,.131,.098,.132,.125,.111]
LENGTH=[.932,1.037,.914,.992,1.02,1.006]
FOOTWEAR=['5e3125','814422','3e3133','806755','48352f','3c4148']
JEANS=['374461','38465c','292730','605347','464d56','41566a']

def ease(x,lo,hi):
    s=max(0.,min(1.,(x-lo)/(hi-lo)))
    return s*s*(3.-2.*s)

def ring(p,rx,rz,r,c,k):
    path=[A(p)+A([rx*sin(a),0,rz*cos(a)]) for a in np.linspace(0,TAU,33)]
    tube(path,r,c,k,6)

def last(i,side):
    leather=col(FOOTWEAR[i])
    sporty=i in (3,5)
    field=i in (1,5)
    low=i in (3,4)
    lit=col(['ad764b','f3bf80','927a71','f2ddba','998168','c6b7a3'][i])
    rubber=col(['29242b','382b25','241e27','ccc2a9','241f26','47423e'][i])
    hide=SUEDE if i in (1,3) else SHOE
    rear=.015 if i in (0,2) else .009 if i in (1,4) else .0
    # Toe box, metatarsal arch and heel. Each station gives its half-width
    # and top height. The last narrows on the inside below the arch.
    stations=A([(-.096,.0003,.093),(-.093,.018,.129),(-.088,.029,.137),
                (-.076,.039,.145),(-.057,.045,.147),(-.032,.048,.155),
                (-.009,.049,.156),(.014,.049,.145),(.036,.049,.132),
                (.055,.051,.116),(.078,.054,.099),(.094,.057,.091),
                (.115,.058,.081),(.138,.057,.076),(.156,.054,.074),
                (.17,.048,.071),(.182,.037,.067),(.19,.023,.061),
                (.194,.009,.054),(.195,.0004,.047)])
    stations[:,1]*=[.965,1.065,.941,1.01,1.,1.014][i]
    stations[:,2]+=([.0,.007,-.002,.0,-.006,.002][i])
    heft=[.023,.033,.026,.031,.021,.036][i]
    def heights(z):
        lift=ease(z,.134,.211)*(.015 if sporty else .006)
        arch=rear*(1.-ease(z,-.016,.098))
        return lift,arch
    def rim_height(z):return heft+sum(heights(z))
    def off(z):
        return side*(.005*sin(z*18.+.4)*ease(z,.055,.15)-.008*ease(z,.147,.194))
    # Layered outsole, leather welt and a groove above the treads.
    def perimeter(h,w):
        row=[]
        for d in (1,-1):
            for z,rx,top in stations[::d]:
                lift,arch=heights(z)
                clearance=ease(z,-.017,.006)*(1-ease(z,.032,.088))
                floor=lift+clearance*(.006+rear*.6)
                y=(1-h)*floor+h*rim_height(z)
                row.append([off(z)+d*rx*w,y,z])
        return row
    tread=col('232126')
    rows=[];colors=[]
    for h,w,c in [(.0,.949,tread),(.154,1.,tread*1.25),(.254,1.01,tread),
                  (.275,.978,rubber*.57),(.318,1.016,rubber),(.835,1.024,rubber),
                  (.906,1.012,rubber*.78),(.933,1.022,lit*.64),(1.,1.,leather*.64)]:
        row=perimeter(h,w)
        rows.append(row);colors.append([c])
    surf(rows,colors,SOLE)
    surf([[[off(z),.002,z] for x,y,z in rows[0]],rows[0]],tread,SOLE)
    surf([rows[-1],[[off(z),y-.003,z] for x,y,z in rows[-1]]],leather,SOLE)
    welt=perimeter(.898,1.014)
    tube(welt+[welt[0]],.00145,lit*.74,STITCH,5)
    if i in (0,1,2,5):
        for z,rx,top in stations[2:-2]:
            if .01<z<.053:continue
            for d in (-1,1):
                y=heights(z)[0]+.0035
                tube([[off(z)+d*rx*k,y,z+.004*cos(k*TAU)] for k in (.37,.82,1.)],.0035,tread,SOLE,5)
    def part(z):
        return np.interp(z,stations[:,0],stations[:,1]), np.interp(z,stations[:,0],stations[:,2])
    def instep(z,u):
        # u=0 is the inner welt, u=1 the ridge.
        rx,top=part(z)
        r=u*pi*.5
        width=.961*rx*(max(.00001,cos(r))**.61)
        y=rim_height(z)-.002+(top-rim_height(z)+.002)*max(0.,sin(r))**1.37
        return width,y
    rows=[];shade=[]
    for z,rx,top in stations:
        row=[];pig=[]
        for k in range(25):
            d=(k-12)/12.
            w,y=instep(z,1.-abs(d))
            value=leather*(.856+.137*(1.-abs(d))+.113*ease(z,.107,.183))
            if sporty and z<-.05:value*=.68
            if field and z>.158:value=leather*.67
            row.append([off(z)+math.copysign(w,d),y,z])
            pig.append(value)
        # Close only the concealed undersurface.
        rows.append(row);shade.append(pig)
    surf(A(rows)[:,::-1],A(shade)[:,::-1],hide)
    # Quarter panels, bumper cap and piping. Follow the actual last.
    for d in (-1,1):
        for j in range(2 if sporty else 1):
            panel=[]
            for t in np.linspace(0,1,12):
                z=(-.026+.114*t+.009*sin(t*pi))-.021*j
                w,y=instep(z,.13+.572*t-.102*j)
                panel.append([off(z)+d*(w+.00014),y+.00014,z])
            tube(panel,.0034 if sporty else .0012,lit*.669 if sporty else leather*.56,hide,6)
            tube(A(panel)+[d*.0009,.003,.001],.00072,lit*.81,STITCH,4)
        toe=[]
        for t in np.linspace(0,1,15):
            z=.105+.027*t+.01*float(low)
            w,y=instep(z,t)
            toe.append([off(z)+d*(w+.00014),y+.0002,z])
        if i not in (0,2):
            tube(toe,.0016,leather*.56,hide,6)
            tube(A(toe)+[d*.0009,.001,.0035],.00092,lit*.71,STITCH,5)
    # Ankle, top-line roll and rear loop.
    height=[.268,.163,.327,.121,.121,.186][i]
    sleeve=[(.063,.039,.047,-.033),(.095,.046,.069,-.019),
            (.111,.049,.073,-.015),(height*.88,.055,.069,-.004),(height,.058,.065,0.)]
    if i in (0,2):
        sleeve.extend([(.141,.051,.063,-.008),(.17,.051,.062,-.002),(.202,.054,.065,0.)])
    rows=[];shade=[]
    for y,rx,rz,z in sorted(sleeve):
        row=[]
        for a in np.arange(24)*TAU/24:
            wrinkle=.0018*sin(a*2+119*y+i)*.76
            tuck = 1.-.195*ease(y,.09,height) if i not in (0,2) else 1.
            row.append([(rx+wrinkle)*sin(a)*tuck,y+.002*cos(a*3),z+(rz+wrinkle)*cos(a)*tuck])
        rows.append(row);shade.append([leather*(.87+.079*sin(47*y))])
    surf(rows,shade,hide)
    if i in (0,2):ring((0,height-.007,0),.058,.066,.0058,leather*.74,hide)
    if i in (0,2):
        ring((0,height-.026,0),.058,.066,.0065,leather*.62,SHOE)
        ring((0,height-.033,0),.059,.066,.0012,lit,STITCH)
        drop((side*.061,height-.025,.01),(.005,.009,.007),'bd8150',METAL,8,4)
        for d in (-1,1):
            tube([(d*(rx+.0014),y,z) for y,rx,rz,z in sorted(sleeve)],.0019,leather*1.48,SHOE,5)
    else:
        lace=lit*.81 if i!=4 else col('917361')
        eyes=[]
        for j in range(5 if not low else 4):
            z=.118-.0124*j
            rx,y=instep(z,.819)
            y-=.0018
            eyes.append([A([off(z)+d*rx,y,z]) for d in (-1,1)])
            for p in eyes[-1]:
                drop(p,(.0056,.0048,.0056),'987655' if not low else '76624e',METAL,7,4)
                drop(p+[0,.0036,0],(.003,.002,.003),'231927',SOLE,6,3)
        w=.0021 if i==4 else .00265
        for a,b in zip(eyes,eyes[1:]):
            for d in (0,1):
                tube([a[d],(a[d]+b[1-d])*.5+[0,.007+d*.002,.001],b[1-d]],w,lace,BIND,6)
        center=np.mean(eyes[-1],axis=0)+[0,.0057,.007]
        for d in (-1,1):
            tube([eyes[-1][int(d>0)],center,center+[d*.023,.001,.012],center+[d*.028,-.005,.007],center+[d*.017,-.002,.002],center],w*.875,lace,BIND,6)
            tube([center,center+[d*.017,-.002,.013],center+[d*.029,-.014,.028]],w*.963,lace,BIND,6)
def cut(i,s):
    start=len(V)
    last(i,s)
    boot=i in (0,2)
    ankle=[.189,.137,.232,.098,.091,.149][i]
    ink=col(JEANS[i])
    cargo=i in (1,3)
    blue=i in (0,1,5)
    leg=[(.09,.072,.077),(.15,.067,.071),(.218,.064,.071),(.313,.063,.071),(.389,.061,.071),
         (.446,.061,.067),(.494,.066,.077),(.538,.072,.076),(.625,.079,.085),(.739,.087,.097),
         (.831,.097,.113),(.917,.101,.122),(.974,.085,.076)]
    def at(y,a):
        w,d=(np.interp(y,A(leg)[:,0],p) for p in A(leg).T[1:])
        if boot:
            scale=.78+.109*ease(y,.32,.599)
            scale*=.75+.25*ease(y,[.253,0,.309][i],[.327,0,.402][i])
        else:scale=1.+(.05 if cargo else .017)*ease(y,.217,.34)
        w*=scale;d*=scale
        knee=math.exp(-125*(y-.451)**2)
        slack=math.exp(-167*(y-ankle-.03)**2)
        fold=.0024*sin(64.*y+3.*a+s*i)+.0016*cos(9.*a+24.*y)
        fold+=(.0043*knee+.0054*slack)*sin(109.*y+3.03*cos(a)+1.2*sin(a*2.0)+i)
        fold+=.0023*slack*cos(171*y-2*a+s)
        w+=fold;d+=fold
        x=-s*.016*ease(y,.617,.918)+.009*sin(y*5+i)
        z=.024*knee-.013*ease(y,.615,.83)
        seam=.006*math.cos(3*a+9*y)+s*.004*sin(7.*y+i+2*a)
        shade=(.893+fold*13.+.06*sin(23*y+3*a)+.139*knee*cos(a))
        shade*=1.-.39*ease(y,.663,.884)
        return A([x+w*sin(a),y+seam,z+d*cos(a)]),ink*shade
    rows=[];colors=[]
    for y in np.linspace(ankle,.974,62):
        results=[at(y,k*TAU/24.) for k in range(24)]
        rows.append([p for p,c in results])
        colors.append([c for p,c in results])
    surf(rows,colors,DENIM)
    # Double topstitching follows the fabric ripples, not a straight cylinder.
    outside=6 if s==1 else 18
    seam=A([row[outside] for row in rows])
    tube(seam,.0027,ink*.68,DENIM,5)
    tube(seam+[s*.0019,0,.0029],.00092,col('806048') if blue else ink*1.38,STITCH,5)
    if not boot:
        tube(rows[0]+[rows[0][0]],.0033,ink*.62,DENIM,6)
        tube(rows[1]+[rows[1][0]],.0012,ink*1.31,STITCH,4)
        if i in (1,5):
            band=[[[x*1.03,y,z*1.033] for x,y,z in row] for row in rows[:4]]
            surf(band,ink*1.14,DENIM)
            tube(band[-1]+[band[-1][0]],.003,ink*.867,DENIM,5)
    if cargo:
        pocket=[]
        for y in (.489,.501,.526,.566,.592,.603,.617):
            pocket.append([at(y,s*(pi*.5+b))[0]+[s*.009,0,0] for b in np.linspace(-.746,.787,10)])
        # Only the visible face is raised, stitching closes the side edges.
        for a,b in zip(pocket,pocket[1:]):
            f=np.array([[k,k+1,k+11,k+10] for k in range(9)])
            append(a+b,f,ink*.97,DENIM)
        for k in (0,-1):
            tube([row[k] for row in pocket],.0032,ink*.67,DENIM,5)
        for j in (0,4):tube(pocket[j],.0042,ink*.74,DENIM,5)
        drop(pocket[-3][4]+[s*.004,0,.0],(.004,.006,.006),'665043',METAL,7,4)
    for k in range(start,len(V)):
        x,y,z=V[k]
        factor=1.-ease(y,.129,.728)
        w=1.+(LENGTH[i]-1.)*(1.-ease(y,.108,.295))
        yaw=s*(.166+.073*sin(i*1.8+s))*factor
        x,z=w*(x*cos(yaw)+z*sin(yaw)),w*(z*cos(yaw)-x*sin(yaw))
        vx=s*(.098+(STANCE[i]-.098)*factor)
        vz=s*STRIDE[i]*factor
        # The top of the jeans goes under a coat. Give the turned hip an
        # extra allowance so it cannot flash through the side seam.
        waist=ease(y,.569 if i in (0,2) else .639,.812)
        V[k]=[(x+vx)*(1.-.278*waist),max(y,.0),(z+vz)*(1.-.304*waist)]


def shadows(i):
    # A pair of graduated pads. They stay entirely inside the platform.
    for s in (-1,1):
        angle=s*(.166+.073*sin(i*1.8+s))
        shape=[(-.101,.012),(-.088,.04),(-.046,.048),(.042,.05),(.121,.06),
               (.17,.053),(.192,.027),(.195,.006)]
        rows=[];shades=[]
        for margin,opacity in ((-.019,.072),(.0,.158),(.018,.317),(.041,.462),(.055,.5)):
            row=[]
            for d in (1,-1):
                for z,rx in shape[::d]:
                    x=d*(rx+margin)
                    z=z+(z-.043)*margin*6.6
                    x,z=LENGTH[i]*(x*cos(angle)+z*sin(angle)),LENGTH[i]*(z*cos(angle)-x*sin(angle))
                    row.append([x+s*STANCE[i],.0012,z+s*STRIDE[i]])
            rows.append(row);shades.append([A([opacity*2]*3)])
        surf(rows,shades,SOLE)


def gloves(style):
    """Anatomical knitted glove. The wrist origin and grip aperture match actors.gd."""
    grip=style in ('Grasp','Fist')
    closed=style=='Fist'
    clap=style=='Applause'
    ink=col('40393a')
    binding=col('25222a')
    outline=col('655647')
    # Taper wrist bones into an asymmetrical palm with a softer thumb pad.
    rows=[];colors=[]
    for y,rx,depth,z0 in [(-.033,.036,.034,-.006),(-.016,.043,.039,-.007),(.0,.043,.035,-.01),
                 (.008,.041,.033,-.011),(.016,.039,.029,-.014),(.031,.041,.022,-.019),
                 (.045,.044,.021,-.021),(.058,.046,.019,-.023),(.071,.044,.017,-.024),
                 (.077,.041,.014,-.023),(.083,.027,.009,-.023),(.085,.003,.003,-.023)]:
        row=[];pig=[]
        for a in np.arange(20)*TAU/20:
            swell=.005*ease(y,.018,.05)*(.5+.5*sin(a))
            row.append([(rx+swell)*sin(a),y+.004*sin(a),z0+(depth+.45*swell)*cos(a)])
            pigment=binding if y<.016 else ink
            pig.append(pigment*(.863+.127*sin(a-.68)+.17*ease(y,.015,.08)))
        rows.append(row);colors.append(pig)
    surf(rows,colors,WOOL)
    for j in (2,4):tube(rows[j]+[rows[j][0]],.00155,outline,WOOL,5)
    for j in range(4):
        # The little finger starts lower. Thick rounded fingertips turn
        # through successive knuckles around the scarf, forming a closed hold.
        x=(j-1.5)*.0213
        base=[.066,.072,.077,.075][j]
        length=[.055,.071,.079,.068][j]
        width=[.0091,.0103,.0108,.0102][j]
        if grip:
            path=[(x*.88,base-.009,-.027),(x,base,-.026),(x,.086,-.023),
                  (x,.093,-.012),(x,.093,.003),(x,.087,.014),(x,.078,.021),
                  (x,.063,.022),(x,.055,.018),(x,.052,.016)]
            if closed:path=[(px,py,.685*pz-.009) for px,py,pz in path]
        else:
            path=[]
            for t in (0.,.111,.21,.367,.502,.622,.74,.907,.977,1.):
                curve=(.012 if clap else .027)*t**2
                lead=x*(1.+(.069 if clap else .244)*t)
                path.append((lead,base-.006+t*(length+.006),-.022+curve-.003*sin(t*pi)))
        tube(path,A([1.116,1.144,1.119,1.,1.02,.981,.936,.912,.753,.313])*width,ink*(.916+.06*j),WOOL,9)
        for k in (3,6):
            p=A(path[k])
            stripe=[p+[a*.007,.0,-width*b] for a,b in [(-1,.692),(-.5,.886),(0,1.03),(.51,.96),(1.,.693)]]
            if not grip:tube(stripe,.00071,outline,WOOL,5)
        tube([(x*.61,.029,-.039),(x*.944,.047,-.043),(x,.066,-.04),(x,.077,-.033)],.00106,ink*1.41,WOOL,5)
    thumb=[(.024,.012,-.018),(.034,.023,-.011),(.041,.032,-.005),(.046,.044,.006),
           (.045,.052,.016),(.039,.059,.024),(.031,.063,.025),(.027,.065,.024)]
    if not grip:
        thumb=[(.024,.01,-.014),(.036,.022,-.012),(.046,.031,-.009),(.053,.039,-.008),
               (.058,.046,-.008),(.061,.053,-.01),(.062,.061,-.012),(.062,.065,-.013)]
    tube(thumb,[.016,.019,.016,.014,.013,.012,.009,.004],ink,WOOL,10)
    drop(thumb[-1],(.005,.005,.005),ink,WOOL,7,3)
    # Short stitched strap at the wrist.
    tube([(-.028,.018,-.033),(-.011,.019,-.043),(.0,.019,-.044),(.023,.017,-.041),(.032,.014,-.035)],.004,binding,WOOL,6)
    drop((.025,.018,-.044),(.0038,.0038,.0027),'96765a',METAL,7,4)
    save(style,len(style),origin=(0,1.34,.0))


for style in ('Grasp','Fist','Applause','Salute'):gloves(style)

for i in range(6):
    for side in (-1,1):cut(i,side)
    save('Tailor'+str(i),i)
    shadows(i)
    save('Contact'+str(i),i)
bpy.context.preferences.filepaths.save_version=0
cache=ROOT/'build/arena'
cache.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.save_as_mainfile(filepath=str(cache/'bleachers.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(ROOT/'memory/arena/bleachers/tailor.glb'),export_format='GLB',export_animations=False,
    export_vertex_color='ACTIVE',export_skins=False,export_yup=True)
