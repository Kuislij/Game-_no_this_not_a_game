"""Blender 4.5, run from project root. Millimetres in the artist's front elevation."""
import bpy
from pathlib import Path
from mathutils import Vector as V, Matrix
from math import sin, cos, pi, tau
from collections import defaultdict
root=Path(__file__).resolve().parents[2]
(root/'build/statuary').mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
group='Silhouette'
X,Y,Z=V((1,0,0)),V((0,1,0)),V((0,0,1))
parts=defaultdict(lambda:defaultdict(lambda:([],[])))
palette={'Gunmetal':'3b444c','Steel':'616b73','Oxide':'7c5134','Bronze':'c68d4d','Gilt':'ebc283',
         'Forging':'42484e','Eye':'42484e','Plaque':'777872','BrightPin':'aeb3ae','Jet':'101721','Hide':'212629','Mahogany':'76392a',
         'Brilliant':'bfccd4','Optic':'17527b','Window':'426378','Enamel':'1c3342','Powder':'e3eaf1'}
all_m={}
for m,c in palette.items():
    mat=bpy.data.materials.new(m)
    mat.diffuse_color=tuple((int(c[i:i+2],16)/255.)**2.2 for i in [0,2,4])+(1.,)
    all_m[m]=mat
def rings(mat,rows,caps=True,rev=False):
    vs,fs=parts[group][mat]
    first=len(vs)
    n=len(rows[0])
    for i,r in enumerate(rows):
        if i:
            a=len(vs)-n
            for j in range(n):
                b=a+(j+1)%n
                f=(a+j,b,b+n,a+j+n)
                fs.append(f[::-1] if rev else f)
        vs.extend(r)
    if caps:
        for i,k in [(first,rev),(len(vs)-n,not rev)]:
            f=tuple(range(i,i+n))
            fs.append(f if k else f[::-1])
def samples(controls,n):
    pts=[V(p) for p in controls]
    out=[]
    for i,(b,c) in enumerate(zip(pts,pts[1:])):
        a=pts[max(0,i-1)]
        d=pts[min(i+2,len(pts)-1)]
        for k in range(n):
            t=k/n
            out.append(b+(c-a)*(.5*t)+(2*a-5*b+4*c-d)*(.5*t*t)+(-a+3*b-3*c+d)*(.5*t**3))
    return out+[pts[-1]]
def bar(mat,points,r,n=4,k=8,depth=.68,up=Z,twist=0,flat=True):
    ps=samples(points,n)
    widths=[r]*len(ps) if type(r) in (float,int) else [v.x for v in samples([(a,0) for a in r],n)]
    shape=[(1,.51),(.77,1),(-.77,1),(-1,.51),(-1,-.51),(-.77,-1),(.77,-1),(1,-.51)] if flat else [(cos(t*tau/k),sin(t*tau/k)) for t in range(k)]
    rows=[]
    for i,p in enumerate(ps):
        t=(ps[min(i+1,len(ps)-1)]-ps[max(0,i-1)]).normalized()
        if i==0:
            s=up if abs(t.dot(up))<.96 else X
            u=s.cross(t).normalized()
        else:
            u=last.rotation_difference(t)@u
        last=t
        q=Matrix.Rotation(twist*i/(len(ps)-1),3,t)@u if twist else u
        w=max(.13,widths[i])
        h=t.cross(q)*w*depth
        rows.append([p+w*x*q+y*h for x,y in shape])
    rings(mat,rows)
def wire(mat,ps,r,n=4,k=8):
    bar(mat,ps,r,n,k,1,flat=False)
def roundel(mat,c,rad,u=X,v=Y,r=2,k=40):
    wire(mat,[V(c)+rad*(cos(i*tau/k)*u+sin(i*tau/k)*v) for i in range(k+1)],r,1)
def turn(mat,c,ringspec,u=X,v=Y,k=36):
    c=V(c)
    z=u.cross(v)
    rows=[]
    for level,a,b,*offset in ringspec:
        d=V(offset) if offset else V()
        rows.append([c+d+level*z+a*cos(i*tau/k)*u+b*sin(i*tau/k)*v for i in range(k)])
    rings(mat,rows)
def bead(mat,c,r,u=X,v=Y,k=12,h=8):
    a,b,d=r if type(r)==tuple else (r,r,r)
    turn(mat,c,[(sin(t)*d,cos(t)*a,cos(t)*b) for t in [pi*((i+.2)/(h-.6)-.5) for i in range(h)]],u,v,k)
def box(mat,c,d,b=1.5,orient=Matrix.Identity(3)):
    x,y,z=[w/2 for w in d]
    b=min(b,min(x,y,z)*.85)
    rows=[]
    for h,f in [(-z,b*.66),(-z+b*.32,b*.14),(-z+b,0),(z-b,0),(z-b*.32,b*.14),(z,b*.66)]:
        row=[]
        for i in range(4):
            for j in range(4):
                t=i*pi/2+j*pi/6
                row.append(V(c)+orient@V(((x-b)*(1 if i in (0,3) else -1)+(b-f)*cos(t),(y-b)*(1 if i<2 else -1)+(b-f)*sin(t),h)))
        rows.append(row)
    rings(mat,rows)

# Survey points and gauges from d5eaf03a35, sculptures.gd::filament.
# Leave the silhouette in its original 600-pixel reference plane. Forge the
# section around it. Small varying flats catch light without moving the spine.
UNIT=1660./606.
def filament(coords,z=0.,steps=9,mat="Forging",neck=False):
    path=[((x-274)*UNIT,(730-y)*UNIT,z) for x,y in zip(coords[::3],coords[1::3])]
    gauges=[w*UNIT*.52 for w in coords[2::3]]
    spine=samples(path,steps)
    if neck:
        # Set the bar back just behind the case without altering its XY trace.
        # The lens centre and the contact point of the snowflake stay fixed.
        for point in spine:
            t=max(0.,min(1.,(abs(point.y-760.)-41.)/53.))
            point.z=-30.*(1-t*t*(3-2*t))
    rows=[]
    length=0.
    for i,p in enumerate(spine):
        if i:length+=(p-spine[i-1]).length
        a=min(i//steps,len(path)-2)
        radius=gauges[a]+(gauges[a+1]-gauges[a])*(i/steps-a)
        direction=(spine[min(i+1,len(spine)-1)]-spine[max(0,i-1)]).normalized()
        across=Z.cross(direction)
        row=[]
        for j in range(20):
            angle=tau*j/20
            phase=angle+.1*sin(length*.019)+.03*sin(length*.075)
            x,y=cos(phase),sin(phase)
            r=radius*(1.+.014*sin(length*.152+phase*3)+.011*sin(.234*length-2*phase))
            # Rounded, lightly planished, near-circular stock
            r/=(abs(x)**2.55+abs(y)**2.55)**(1/2.55)
            row.append(p+across*r*x+Z*(.97*r*y))
        rows.append(row)
    # Close and soften the stock ends at the original mitres and free tips.
    def cap(p,edge,neighbour,r):
        v=(p-neighbour).normalized()
        return [[p+(q-p)*a+v*(r*b) for q in edge] for a,b in
                ((.96,.21),(.75,.39),(.43,.50),(.14,.55))]
    front=cap(spine[0],rows[0],spine[1],gauges[0])
    back=cap(spine[-1],rows[-1],spine[-2],gauges[-1])
    rings(mat,list(reversed(front))+rows+back)

filament([277,740,13,276,700,10,285,645,7,277,590,5,253,540,7,228,493,9,220,444,8,228,414,6,222,398,4,201,404,5,198,397,4,208,382,6], neck=True)
filament([208,382,9,174,380,8,164,367,7,169,355,6,194,334,5,203,316,5,201,285,5])
filament([201,285,5,223,318,4,221,311,4,245,280,5], 0, 1)
filament([245,280,5,252,311,5,265,335,5,279,357,6,276,376,6,254,403,6,252,423,6,263,438,7,289,437,7,306,410,5,321,393,5,341,391,6,358,413,8,370,442,8,379,479,7])
filament([203,316,4,203,340,3,211,353,3,223,358,3,226,364,4,215,362,3,207,365,3,207,352,3,214,343,3,222,345,3,226,355,3,224,360,3], 3, mat="Eye")
filament([221,452,6,230,475,7,248,487,10,267,484,9,284,467,7,304,423,5])
filament([232,503,5,258,525,5,285,531,4,305,521,5,318,485,6])
filament([318,478,8,311,514,7,301,542,8,312,591,10,316,626,10,335,656,8])
filament([345,629,8,334,608,8,335,555,6,327,503,4,336,490,5,352,489,6,366,503,7,365,541,8])
filament([316,738,11,324,695,12,342,646,14,361,576,13,378,474,9])

# Original small tag with its two fastening pins. Front surface z = 22.5 mm.
box('Plaque',(140,690,18),(110,55,9),1.55)
for x in (93,187):
    turn("Forging",(x,690,12),[(0,2.4,2.4),(4,2.4,2.4)],k=16)
    bead("BrightPin",(x,690,22.3),(2.2,2.2,1.15),k=16)
# The two leg tips behind the plate lie at x=120 and x=170 mm.
for x,h in ((120,690),(170,666)):
    turn("Forging",(x,h,0),[(0,5,5),(14,5,5)],k=16)
group='Plume'
filament([378,478,6,385,421,5,376,347,5,345,276,8,330,225,12,336,172,11,349,151,9,364,151,7,371,161,5,365,171,4,357,169,3,359,164,3])
filament([370,441,8,364,382,8,344,298,5,318,244,5,328,202,5])
filament([355,352,4,319,296,3,299,257,5,294,194,7,308,148,8,328,129,8,345,127,7,351,138,4,346,145,3,341,141,3])
# Separate functional pendant, mounted at the scripted lens position.
group='Photograph'
box('Hide',(0,0,0),(119,71,39),6)
box('Jet',(0,0,-18),(114,66,8),3)
for sign in [-1,1]:
    box('Bronze',(0,sign*31,0),(121,11,41),3.7)
    box('Oxide',(0,sign*25.55,0),(120,1.3,40),.5)
    for x in [-51,51]:
        turn('Brilliant',(x,sign*31,20),[(0,2,2),(.85,2,2),(1.2,1.65,1.65)],k=16)
        box('Jet',(x,sign*31,21.21),(2.6,.37,.09),.02,Matrix.Rotation(.7*sign,3,Z))
    box('Mahogany',(sign*53,0,19),(11,50,5),2)
    for j in range(10):
        box('Bronze',(sign*49,-22+4.8*j,21.55),(.41,2.4,.51),.18)
    roundel('Gilt',(sign*60,16,6),4.3,X,Y,1.05,22)
    roundel('Bronze',(sign*61,21,6),4.5,Z,Y,.8,20)
    # shaped leather strap with solid metal keepers
    x=sign*61
    # Each strap wraps around one of the original iron neck uprights.
    a,b=(24,104) if sign<0 else (90,108)
    strap=[(x,21,6),(x+3*sign,31,5),(x+5*sign,43,4),
           ((x+a)*.5,73,4),(a-9,b-11,6),(a-5,b,6),
           (a-4,b+4,4),(a+3,b+6,3),(a+10,b+6,0),
           (a+13,b+5,-6),(a+10,b+3,-15),(a+2,b+1,-19),
           (a-6,b-1,-18),(a-12,b-6,-12),(a-13,b-9,-6),
           (a-12,b-12,1),(a-9,b-13,6)]
    bar('Mahogany',strap,4.2,6,depth=.34,up=Z)
    for j in [-1,1]:
        wire('Oxide',[(a+j*3,b,c+.9) for a,b,c in strap[:6]],.58,4,6)
    box('Bronze',(x+5*sign,39,4),(10,5,4.5),1)
    bead('Gilt',(x+5*sign,33,7),(1.4,1.4,.76),k=10)
for x,r,h in [(37,10,9),(-37,8,7),(-19,4.25,4)]:
    turn('Gunmetal',(x,36,0),[(a,b*r,b*r) for a,b in [(0,.75),(1,1),(h-1,1),(h,.83)]],X,-Z,32)
    roundel('Bronze',(x,36+h-.65,0),r*.9,X,-Z,.55,36)
    for i in range(24):
        t=tau*i/24
        wire('Steel',[(x+r*cos(t),37+j,r*sin(t)) for j in (0,h-2)],.28,1,6)
    turn('Brilliant',(x,36+h,0),[(0,.6*r,.6*r),(.72,.5*r,.5*r)],X,-Z,24)
box('Steel',(0,37,0),(16,2,16),.75)
box('Jet',(0,38,0),(11,1,15),.3)
for i in [-1,1]:box('Brilliant',(6*i,39,0),(3,2,16),.4)
box('Bronze',(39,12,21),(18,14,6),2.1)
box('Jet',(39,12,24),(16,12,2),.9)
box('Window',(39,12,25),(13,9,1),.6)
for i in range(5):bead('Gilt',(-44+2.55*i,-14,19.65),.74,k=8,h=5)
for m,layers in [('Bronze',[(17,31.8),(21.2,32.4),(22.2,31.8),(23,29.4),(26,29.4)]),
                 ('Gunmetal',[(23,29),(26.5,31),(28,31),(29,29.8),(39.5,29.8),(41,30.4),(42,30),(42.5,27),(46,27)]),
                 ('Bronze',[(42.5,27.7),(44,27.7),(44.7,27.2),(46.4,27.2),(47.2,26.8),(48.1,26)]),
                 ('Jet',[(47,25),(48,26.7),(50,26.7),(51,25.9),(54.6,25.9),(55.3,26),(56,25.4),(56,20.8),(54,20),(53,18.9)])]:
    turn(m,(0,0,0),[(h,r,r) for h,r in layers],k=80)
for i in range(100):
    t=tau*i/100
    A=Matrix.Rotation(t,3,Z)
    box('Steel',A@V((30,0,34.4)),(1.35,1.15,10.6),.42,A)
    if i%2==0:
        box('Gilt',A@V((24.26,0,56.15)),(1.5 if i%10 else 2.45,.31,.16),.05,A)
for r,z,w,m in [(31,24,.4,'Oxide'),(30,41,.51,'Steel'),(27,45,.41,'Bronze'),(25.56,55.8,.4,'Gilt'),(21,56,.48,'Bronze'),(20,54,.36,'Steel')]:
    roundel(m,(0,0,z),r,X,Y,w,72)
bead('Optic',(0,0,54.4),(20.3,20.3,5.6),k=56,h=22)
for j in range(8):
    a=j*pi/4+.2
    bead('Brilliant',(31*cos(a),31*sin(a),22.2),(.86,.86,.54),k=8,h=6)
# write one mesh per moving assembly with a small material palette
def local_scale(name,p):
    x,y,z=p
    return (x*.001,-z*.001,y*.001)
def blanket(bvh,name):
    # Intersect a snowfall grid with the metal. Wind locally scours the
    # convex crowns. Edge vertices are pulled back into the underlying plate.
    width=.0016
    cloud={}
    for i in range(-210,215):
        for j in range(-18,20):
            x=(i+.13*sin(i*3.1+j))*width
            y=(j+.11*cos(j*2.7+i))*width
            p,n,tri,dist=bvh.ray_cast(V((x,y,1.8)),-Z,1.85)
            if p is None or n.z<.49:continue
            if name=='Silhouette' and p.z<.31:continue
            if name=='Plume' and p.z<1.46:continue
            dust=.48+.22*sin(x*98+y*31)+.17*cos(y*163-x*29)+.15*sin(40*x+6*j+p.z*74)
            if dust<.17:continue
            cloud[(i,j)]=(p,dust)
    ids={};snow=[];polys=[]
    for i,j in cloud:
        for tri in [[(i,j),(i+1,j),(i+1,j+1)],[(i,j),(i+1,j+1),(i,j+1)]]:
            if any(k not in cloud for k in tri):continue
            heights=[cloud[k][0].z for k in tri]
            if max(heights)-min(heights)>.006:continue
            res=[]
            for key in tri:
                if key not in ids:
                    ids[key]=len(snow)
                    p,dust=cloud[key]
                    a,b=key
                    near=sum(1 for k in [(a+1,b),(a-1,b),(a,b+1),(a,b-1)] if k in cloud and abs(cloud[k][0].z-p.z)<.007)
                    depth=.001+.0055*dust if near==4 else (.0013 if near==3 else -.0019)
                    snow.append(p+Z*depth)
                res.append(ids[key])
            polys.append(tuple(res))
    return snow,polys

for name,bins in parts.items():
    vs=[];fs=[];ms=[]
    for i,(mat,(verts,faces)) in enumerate(bins.items()):
        off=len(vs)
        vs.extend(local_scale(name,p) for p in verts)
        fs.extend([tuple(o+off for o in face) for face in faces])
        ms.extend([i]*len(faces))
    if name!='Photograph':
        from mathutils.bvhtree import BVHTree
        cap,cells=blanket(BVHTree.FromPolygons(vs,fs),name)
        off=len(vs)
        vs.extend(cap)
        fs.extend([tuple(o+off for o in face) for face in cells])
        ms.extend([len(bins)]*len(cells))
        bins['Powder']=([],[])
        print('snow',name,len(cells))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vs,[],fs)
    for m in bins:mesh.materials.append(all_m[m])
    mesh.polygons.foreach_set('material_index',ms)
    mesh.polygons.foreach_set('use_smooth',[True]*len(ms))
    mesh.validate()
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    # Visibility through the cage from above and the four sides, baked per vertex.
    if name!='Photograph':
        from mathutils.bvhtree import BVHTree
        bvh=BVHTree.FromPolygons(vs,fs)
        values=[]
        samples_3d=[V(d).normalized() for d in [(0,0,1),(.34,0,1),(-.34,.04,1),(.02,.36,1),(.01,-.4,1),(1,0,.24),(-1,0,.15),(0,1,.05),(0,-1,.09),(0,0,-1)]]
        for vertex in mesh.vertices:
            p=vertex.co+vertex.normal*.001
            openness=0
            exposure=0
            for i,ray in enumerate(samples_3d):
                if vertex.normal.dot(ray)>-.05:
                    distance=bvh.ray_cast(p,ray,.23)[3]
                    d=1. if distance is None else min(1,distance*6)
                    openness+=d
                    if i<5:exposure+=d
            values.append((min(1,openness*.185),1.-exposure*.2))
        uv=mesh.uv_layers.new(name='Shelter')
        for l in mesh.loops:uv.data[l.index].uv=values[l.vertex_index]
    print(name,len(vs),len(fs))
scene=bpy.context.scene
bpy.ops.export_scene.gltf(filepath=str(root/'memory/winter/statuary/Firecat.glb'),export_format='GLB',export_normals=True,export_yup=True,export_texcoords=True,export_animations=False,export_cameras=False,export_lights=False)
bpy.ops.wm.save_as_mainfile(filepath=str(root/'build/statuary/Firecat.blend'))
