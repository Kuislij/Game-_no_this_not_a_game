"""Blender 4.5. Trophy cross-section and 32 sewn panels. Model coordinates are Y-up."""
import bpy, math, itertools
from mathutils import Vector as V
from math import cos,sin,pi,atan2,sqrt,tau
from pathlib import Path
out=Path(__file__).resolve().parents[2]/'memory/arena/silver'
bpy.ops.wm.read_factory_settings(use_empty=True)
O=V((0,0,0))
Y=V((0,1,0))
X=V((1,0,0))
Z=V((0,0,1))
def meridian(a): return Z*cos(a)+X*sin(a)
points=[]; faces=[]; indices=[]; pale=[]
def add(p):
    points.append((p.x,-p.z,p.y))
    return len(points)-1
def face(*f):
    faces.append(f); indices.append(m); pale.append(smooth)
def join(a,b):
    for i in range(len(a)):
        face(a[i-1],a[i],b[i],b[i-1])
def bowl(rows,sides=64,flats=0):
    global m,smooth
    last=None
    for y,r,t,facets in rows:
        ring=[]
        for i in range(sides):
            a=tau*i/sides
            theta=(a+pi/8)%(pi/4)-pi/8
            f=cos(pi/8)/cos(theta)
            ring.append(add(meridian(a)*r*(1.+(f-1.)*facets)+Y*y))
        if last:
            m=t; smooth=not (flats and facets)
            join(last,ring)
        last=ring
def pod(a,b,r,ry=None,n=7):
    global smooth
    d=(b-a).normalized()
    u=d.cross(Y if abs(d.y)<.9 else X).normalized()
    v=d.cross(u)
    smooth=True; h=None
    for f,k in ((-.12,.04),(0.,.77),(.3,1.),(.74,.97),(1.,.72),(1.12,.04)):
        ring=[add(a.lerp(b,f)+(u*cos(tau*i/n)*r+v*sin(tau*i/n)*(r if ry is None else ry))*k) for i in range(n)]
        if h: join(h,ring)
        h=ring
def export(name,colors):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(points,[],faces)
    for label,c,rough,metal in colors:
        mat=bpy.data.materials.new(label)
        mat.diffuse_color=(*c,1);mat.metallic=metal;mat.roughness=rough
        mesh.materials.append(mat)
    mesh.polygons.foreach_set('material_index',indices)
    mesh.polygons.foreach_set('use_smooth',pale)
    mesh.update()
    ob=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(ob)
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active=ob
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),use_selection=True,export_yup=True,export_animations=False)
    print(name,len(points),len(faces))
    points.clear();faces.clear();indices.clear();pale.clear()
# A warm marble plinth, two minuscule courses of enamel, dark felt beneath.
bowl([(-.05,.00001,2,0),(-.05,.102,2,0),(-.048,.107,1,0),(-.044,.11,1,0),
(-.035,.112,1,0),(-.033,.114,0,0),(-.03,.114,0,0),(-.00,.119,1,0),
(.002,.1196,0,0),(.015,.12,1,0),(.019,.12,0,0),(.028,.114,1,0),
(.035,.124,0,0),(.040,.125,0,0),(.043,.124,0,0),(.048,.116,0,0),
(.052,.109,0,0),(.07,.103,0,0),(.088,.064,0,0),(.133,.056,2,0),
(.169,.071,2,0),(.193,.082,0,0),(.2,.07,0,0),(.2,.000001,0,0)])
for i in range(32):
    a=tau*i/32
    u=meridian(a);v=meridian(a+pi/2)
    for j in range(3):
        m=[(4,3,5),(5,3,4),(3,4,3),(6,3,4),(5,6,4),(4,6,5)][i%6][j];smooth=False
        y=-.025+j*.006
        face(*[add(u*(.117+(y+dy+.025)*.17)+v*x+Y*(y+dy)) for x,dy in ((-.009,0),(.009,0),(.009,.006),(-.009,.006))])
# Alternating raised athletes around the narrow waist.
for i in range(16):
    a=tau*i/16
    def p(x,y,z): return meridian(a)*z+meridian(a+pi/2)*x+Y*y
    m=0
    hip=p(0,.1,.083)
    pod(hip,p(0,.15,.075),.016,.013)
    pod(p(0,.151,.078),p(0,.173,.079),.012,.013,10)
    for s in (-1,1):
        knee=p(.012*s,.076,.094)
        ankle=p(.018*s,.052,.109)
        elbow=p(.023*s,.164,.081)
        arm=p(.012*s,.144,.078)
        pod(hip+p(.006*s,0,0),knee,.0095)
        pod(knee,ankle,.007)
        pod(arm,elbow,.0078)
        pod(elbow,p(.018*s,.222+(i%2)*.054,.089+(i%2)*.009),.0046)
# Silver with eight planar faces, hollow mouth and bright rolled lip.
bowl([(.15,.0001,0,1),(.15,.079,0,1),(.18,.087,0,1),
(.54,.154,0,1),(.591,.164,0,1),(.598,.165,0,1),(.600,.163,0,1),(.600,.159,0,1),
(.598,.157,0,1),(.591,.157,2,1),(.541,.148,2,1),(.186,.079,2,1),(.186,.00001,2,1)],8*4,1)
m=0
for i in range(8):
    u=meridian((i+.5)*pi/4)
    pod(u*.094+Y*.217,u*.156+Y*.553,.0019)
    for side in (-1,1):
        a=(i+.5)*pi/4+side*.196
        pod(meridian(a)*.0825+Y*.166,meridian(a)*.112+Y*.343,.0028)
def coin(x,y,z):return X*x+Y*(.514+y)+Z*(.138+.174*y+z)
for scale in (.034,.031):
    for i in range(32):
        a=tau*i/32;b=tau*(i+1)/32
        pod(coin(scale*sin(a),scale*cos(a),.002),coin(scale*sin(b),scale*cos(b),.002),.0014)
for i in range(5):
    u=V((sin(tau*i/5),cos(tau*i/5)))
    v=V((-u.y,u.x))
    def spot(d,e):return coin(*(u*d+v*e),.0016)
    pod(spot(.009,0),spot(.019,0),.0013)
    pod(spot(.019,0),spot(.024,.009),.0013)
    pod(spot(.019,0),spot(.024,-.009),.0013)
    pod(spot(.009,0),coin(.009*sin(tau*(i+1)/5),.009*cos(tau*(i+1)/5),.0016),.0012)
export('Chalice',[('Chased',(.82,.83,.79),.17,1),('Onyx',(.73,.58,.35),.31,.1),('Interior',(.2,.23,.25),.28,.9)]+[('Glaze'+str(i),c,.26,.18) for i,c in enumerate(((.86,.8,.67),(.68,.038,.015),(.012,.15,.32),(.8,.49,.06)))])
# Truncated icosahedron. Offset spherical patches have turned-under edges.
f=(1+sqrt(5))/2
q=[V((a,b*f,0)[i:]+(a,b*f,0)[:i]).normalized() for i in range(3) for a,b in itertools.product((-1,1),repeat=2)]
sides=[[j for j in range(12) if (q[i]-q[j]).length<1.1 and i!=j] for i in range(12)]
patches=[[(q[j]+p*2).normalized() for j in sides[i]] for i,p in enumerate(q)]
for a,b,c in itertools.combinations(range(12),3):
    if a in sides[b] and b in sides[c] and c in sides[a]:
        patches.append([(q[i]*2+q[j]).normalized() for i,j in itertools.permutations((a,b,c),2)])
for ix,poly in enumerate(patches):
    center=sum(poly,O).normalized()
    v=center.cross(poly[0]).normalized();u=v.cross(center)
    poly.sort(key=lambda t:atan2(t.dot(v),t.dot(u)))
    rim=[p.lerp(poly[(j+1)%len(poly)],k/4).normalized() for j,p in enumerate(poly) for k in range(4)]
    last=None
    smooth=True
    for f,r,layer in [(1,.112,0),(.982,.115,0),(.946,.116,1),(.84,.1166,1),(.74,.117,2),(.56,.117,1),(.06,.117,1),(.00001,.117,1)]:
        m=layer if ix>=12 or layer==0 else (3 if layer==2 else 0)
        ring=[add(center.lerp(p,f).normalized()*r) for p in rim]
        if last:join(last,ring)
        last=ring
export('Matchball',[('Carbon',(.011,.013,.023),.4,.08),('Leather',(.94,.92,.84),.41,.03),('Champagne',(.63,.38,.08),.31,.46),('Red',(.81,.133,.025),.36,.1)])
