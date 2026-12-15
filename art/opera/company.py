"""Generate seated patrons, players and articulated ballet costumes for the opera.
Run with bpy 4.5 (Python + numpy). Coordinates in mm, Y up, face towards +Z.
Procedural designs and palette are original to this game.
"""
from pathlib import Path
from math import sin, cos, pi, sqrt, exp
import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
A = lambda p: np.asarray(p, dtype=float)
def unit(v):
    return v / max(1e-10, np.linalg.norm(v))

def col(c):
    if isinstance(c, str):
        return A(list(bytes.fromhex(c)))/255.0
    return A(c)

V,F,C = [],[],[]
def surface(rows, dye, flip=False):
    """Connect successive closed rings. Angular order is from front to right."""
    n = len(rows[0])
    offset = len(V)
    for k,row in enumerate(rows):
        for j,p in enumerate(row):
            V.append(p)
            C.append(col(dye(k, j, p) if callable(dye) else dye))
            if k:
                a = offset+(k-1)*n+j
                b = offset+(k-1)*n+(j+1)%n
                f = [a,b,b+n,a+n]
                F.append(f[::-1] if flip else f)

def loft(profile,dye,n=12,x0=0,z0=0,mod=None):
    rows = []
    for k,(y,rx,rz,*offs) in enumerate(profile):
        z = z0+(offs or [0])[0]
        x = x0+(offs[1] if len(offs)>1 else 0)
        row=[]
        for i in range(n):
            t=2*pi*i/n
            p=A([x+rx*sin(t), y, z+rz*cos(t)])
            if mod:
                p=mod(t,k,p)
            row.append(p)
        rows.append(row)
    surface(rows,dye)

def drop(p,r,dye,n=8,m=5):
    x,y,z=p
    u,v,w=r
    loft([(y-v*cos(pi*j/m),max(.05,u*sin(pi*j/m)),max(.05,w*sin(pi*j/m))) for j in range(m+1)],dye,n,x,z)

def tube(points,radii,dye,n=7):
    points=A(points)
    rows=[]
    for i,p in enumerate(points):
        direction=unit(points[min(i+1,len(points)-1)]-points[max(0,i-1)])
        if i==0:
            up = A([0,1,0] if abs(direction[1])<.9 else [0,0,1])
        across = unit(np.cross(direction,up))
        up = unit(np.cross(across,direction))
        rows.append([p+radii[i]*(cos(pi*2*j/n)*up+sin(pi*2*j/n)*across) for j in range(n)])
    surface(rows,dye)

def save(name):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata((A(V)[:,[0,2,1]]*A([.001,-.001,.001])).tolist(),[],F)
    mesh.update()
    mesh.polygons.foreach_set('use_smooth',np.ones(len(F),dtype=bool))
    colors=mesh.color_attributes.new(name='Dye',type='BYTE_COLOR',domain='POINT')
    data=np.c_[np.clip(A(C),0,1),np.ones(len(V))].astype(np.float32)
    colors.data.foreach_set('color_srgb',data.ravel())
    mesh.color_attributes.active_color=colors
    mesh.materials.append(material)
    obj=bpy.data.objects.new(name,mesh)
    bpy.context.scene.collection.objects.link(obj)
    V.clear()
    F.clear()
    C.clear()

skin=['e7ab87','b77e61','f3bf97','d19b78','e4ad85','eab68c','b68264','f1b08a']
hair=['38241f','251b21','b68b65','817d7b','4a261e','8c4f30','1e171a','665046']
cloth=['29424a','252332','682643','393946','354a52','86443b','181d28','372735']
trim=['a28f68','778096','d3a883','8c8885','ac907f','cd9e62','9c9794','a07c87']
cream=col('f5e4ce')
gold=col('e8b465')
dark=col('241528')
def head(id,stage=False):
    base=col(skin[id])
    h=col(hair[id])
    female=stage or id in [0,2,4,5,7]
    n=24 if stage else 14
    def face(t,k,p):
        p[0]*=1 if female else 1.055
        p[2]+=5*exp(-((p[1]-4)/57)**2)*sin(2*t)**2-6*max(0,cos(t))**8*exp(-((p[1]-6)/17)**2)
        return p
    def shade(k,j,p):
        return base*(.84+.16*max(0,p[2]/88)+.055*cos(j*.47))
    loft([(-103,6,6,49),(-98,29,30,39),(-84,48,57,20),(-61,62,69,11),
          (-30,70,83,4),(1,73,88,0),(31,73,93,-2),(72,69,84,-6),
          (93,54,67,-8),(113,31,42,-8),(119,1,1,-7)],shade,n,mod=face)
    # Nose, mouth, brows, eyes, ears.
    loft([(-39,2,3,84),(-31,11,13,91),(-24,10,16,92),(-1,7,10,86),(20,5,5,85)],base*.97,7)
    tube([(-16,-51,80),(0,-49,84),(16,-51,80)],[1,4,1],'974644',6)
    for s in [-1,1]:
        tube([(s*12,15,85),(s*30,22,82),(s*47,17,68)],[2,4,1],h*.8,5)
        tube([(s*15,1,84),(s*30,1,81),(s*44,4,72)],[.7,3,.6],'271b20',5)
        drop((73*s,-14,-8),(11,27,15),base*.9,6,4)
        if female:
            drop((75*s,-42,-5),(4,10,4),gold,6,3)
    # Swept hairline with shaped temple, parting and nape. Each profile is
    # directly deformed to a different cut instead of intersecting a scalp ball.
    length=[110,62,222,51,88,255,36,141][id] if not stage else 65
    def cut(t,k,p):
        front=max(0,cos(t))
        behind=1-front**3
        swing=sin(t)
        amount=[1.,.86,.42,.13,0,0,0][k]
        p[1]-=amount*behind*(length+28)
        p[1]+=amount*(9*sin(4*t+id)+13*sin(t+id))
        p[0]+=swing*amount*(9+length*.046)*behind + 7*cos(id)*max(0,p[1]/120.)
        p[2]-=behind*amount*(15+length*.072)
        p[2]+=18*front*(1-amount)*(.63 if female else .3)
        return p
    def fibres(k,j,p):
        return h*(.76+.145*cos(j*2.7)+.21*sin(k*.76)+.14*max(0,-p[2]/87))
    loft([(55,68,88,-6),(66,79,103,-10),(78,84,105,-10),(99,74,89,-10),
          (120,53,64,-10),(131,23,34,-9),(133,1,1,-9)],fibres,24 if stage else 17,mod=cut)
    if stage or id in [0,4]:
        radius=47 if stage else 53
        drop((0,82,-93),(radius,45,radius),h,12,7)
        for j in range(10):
            a=2*pi*j/10
            drop((radius*.8*cos(a),82+36*sin(a),-109),(14,17,22),h*(1.08+sin(a)*.12),6,4)
        if stage:
            for j in range(13):
                a=(j-6)*.177
                drop((72*sin(a),104+13*cos(3*a),53*cos(a)),(6,14+4*cos(a*5),7),gold if j%2 else cream)
            for s in [-1,1]:
                tube([(0,87,-112),(49*s,110,-133),(59*s,85,-136),(0,84,-115)],[5,18,15,5],cream)
    if id in [2,5,7]:
        for s in [-1,1]:
            for i in range(4):
                path=[]
                for j in range(7):
                    y=70-j*(length+22)/6
                    path.append((s*(73+7*sin(j*1.56+i)+i*4),y,34-i*20-14*sin(j*1.16+i)))
                tube(path,[5,14,13,15,14,9,1],h*(.85+i*.061),5)
    save('Head'+str(id) if not stage else 'Ballerina')

def seated(id, role=''):
    female=id in [0,2,4,5,7]
    suit=col('2d2834') if role else col(cloth[id])
    decoration=col('e8d8c6') if role else col(trim[id])
    base=col(skin[id])
    def drape(t,k,p):
        if not female:
            p[0]*=1.09
        p[2]+=sin(7*t+id)*3.1
        return p
    # From pelvis towards the shoulder seam.
    loft([(437,121,94,12),(483,174,125,1),(589,153,119,-8),(692,147,111,-11),
          (769,163,116,-7),(848,184,121,2),(888,199,97,-2),(922,169,74,-11),(943,70,57,-4)],
         lambda k,j,p:suit*(.63+.042*k+.071*sin(j*2)),14,mod=drape)
    loft([(864,53,55,-1),(923,57,52,-2),(969,51,56,2),(1020,48,52,10),(1051,45,46,16)],base*.86)
    for s in [-1,1]:
        # Fitted jacket sleeves with the wrist resting on a programme or armrest.
        yoff=126 if id%3==0 and s==1 else 0
        elbow=(s*221,640,20)
        wrist=(s*(134 if id%2 else 50),562+yoff,250)
        if role:
            if role=='Conductor':
                if s<0:
                    drop((-176,852,-17),(53,60,55),suit)
                    continue
                elbow=(282,777,143)
                wrist=(228,972,278)
            elif role=='Cellist':
                elbow=(s*207,611,118)
                wrist=(127,904,185) if s>0 else (-163,593,338)
            else:
                elbow=(s*245,712,133)
                wrist=(177,895,339) if s>0 else (-165,891,286)
            elbow=A(elbow)
            wrist=A(wrist)
            tube([(149*s,891,-6),(188*s,859,21),elbow,elbow*.81+wrist*.19,wrist],
                 [42,60,51,47,32],suit,10)
            tube([elbow*.17+wrist*.83,wrist],[38,36],cream,8)
            drop(wrist+A([5,22,10]),(37,44,32),base,8,6)
            for j in range(4):
                drop(wrist+A([(j-1.5)*12,35,28]),(7,22,10),base,6,3)
            tube([(s*62,493,9),(s*77,495,216),(s*90,442,338),(s*90,223,362),
                  (s*90,74,323)],[71,74,66,51,42],suit*.62,8)
            continue
        tube([(146*s,896,-11),(182*s,865,-8),(209*s,764,1),elbow,
              (s*182,591+yoff*.45,102),wrist],[34,62,56,47,45,31],
              lambda k,j,p:suit*(.78+.22*cos(j*1.56)),9)
        tube([wrist,(wrist[0]-15*s,wrist[1]-17,285),(wrist[0]-37*s,wrist[1]-29,323)],
             [23,29,9],base*.8,7)
        tube([(s*62,493,9),(s*77,495,216),(s*90,442,338),(s*90,223,362),
              (s*90,74,323)],[71,74,66,51,42],suit*.62,8)
        drop((s*90,49,366),(59,42,110),dark)
    if female:
        loft([(853,119,95,5),(904,151,94,-3),(935,131,84,-5),(965,77,64,-2)],
             lambda k,j,p:decoration*(.72+sin(j*.8+k)*.14),16,
             mod=lambda t,k,p:p+A([0,13*sin(t*3+id),0]))
        if id==2 or id==4:
            tube([(-99,926,-66),(-5,931,-95),(115,915,-71),(149,829,-26)],
                 [31,28,34,13],suit*1.3,9)
        else:
            for j in range(10):
                a=(j-4.5)*.27
                drop((74*sin(a),944-14*cos(a),-65*cos(a)-9),(5,5,5),cream,5,3)
    else:
        loft([(911,83,68,-7),(943,76,61,-4),(958,64,59,1)],cream*.94)
        loft([(894,110,86,-6),(918,101,77,-6),(952,68,62,-4)],suit*1.23)
        for s in [-1,1]:
            tube([(s*168,908,-45),(s*81,920,-24),(s*35,802,104),(0,691,102)],
                 [4,21,18,5],suit*1.26)
    if role:
        loft([(820,15,12,119),(882,52,16,112),(942,64,15,72)],cream,10)
        for side in (-1,1):
            drop((26*side,908,122),(25,18,14),dark,6,4)
    save(role or 'Patron'+str(id))

def instruments():
    # Origin is under the jaw. Profile of the bouts and waist, and separate
    # bridge, neck and strings. Rotate towards the left hand on export.
    body=col('a45124')
    for level in [0,1]:
        r=1+level*.045
        loft([(0,34*r,16),(22,83*r,21),(62,102*r,25),(98,99*r,27),(127,67*r,24),
              (146,56*r,19),(173,61*r,19),(198,81*r,24),(221,87*r,27),(249,72*r,26),
              (280,37*r,24),(294,9*r,14)],lambda k,j,p:body*(.77+.18*level+.04*cos(j)),14)
    tube([(0,107,27),(0,295,36),(0,492,28)],[21,16,14],dark,9)
    for k in range(4):
        tube([((k-1.5)*4,30,31),((k-1.5)*5,162,58),((k-1.5)*4,479,44)],[1]*3,cream,4)
        drop(((-1)**k*24,394+k*17,33),(12,7,9),dark)
    drop((0,490,30),(19,27,19),body)
    tube([(-27,151,35),(27,151,35)],[17,17],cream*.79,6)
    save('Violin')
    tube([(0,0,0),(-87,-103,57),(-114,-125,124),(-160,56,192)],
         [43,46,43,32],col('27313c'),11)
    drop((-160,81,192),(37,46,31),col('e5aa83'))
    tube([(-160,105,192),(-176,427,211)],[7,2],cream,7)
    save('Baton')

def ballerina():
    satin=col('fff4e3')
    flesh=col('e2a982')
    # Fine tulle in multiple tiers. Lift the hem in anticipation of a split.
    for layer in range(3):
        def pleat(a,k,p):
            fraction=1-k/6
            wave=sin(a*25+layer*.52)+.42*cos(a*13)+.5*sin(7*a)
            p[0]*=1+fraction*.046*wave
            p[2]*=1+fraction*.054*wave
            p[1]+=fraction*(19*wave+119*abs(sin(a))**4)
            return p
        r=427+layer*19
        bottom=-284+layer*42
        loft([(bottom,r,r),(bottom+14,r*.957,r*.957),(bottom+28,r*.92,r*.92),
              (-109+layer*12,325,321),(-35+layer*8,243,235),(28,164,151),(69,115,91)],
             lambda k,j,p:(gold if k==1 and layer==2 else satin)*(.65+.09*layer+.081*sin(j*1.1)),
             144,mod=pleat)
    save('Tulle')
    loft([(-26,131,106),(26,137,104),(87,116,88),(159,103,87,-4),(227,120,91,-1),
          (303,136,104,11),(344,151,102,7),(389,155,83),(423,146,69),(468,51,46),
          (506,39,42),(584,46,51)],lambda k,j,p:flesh if k>=9 else satin*(.964+sin(j*3.1)*.056),28)
    loft([(81,121,97),(93,123,97),(113,116,95),(124,113,89)],gold,30)
    for s in [-1,1]:
        tube([(0,112,96),(55*s,214,85),(122*s,340,65),(151*s,431,21)],[3,4,5,7],gold)
    for j in range(30):
        a=j*2*pi/30
        drop((115*sin(a),439-31*cos(a),79*cos(a)),(15,9,8),satin)
    save('Bodice')
    loft([(-303,25,26),(-269,32,31),(-227,32,33),(-124,41,43),(-60,45,46),(-8,47,47),(21,26,25)],flesh,16)
    loft([(-88,53,54),(-74,58,56),(-59,66,69),(-11,67,66),(39,58,61),(57,33,44),(58,2,2)],
        lambda k,j,p:satin*(.891+.1*sin(j)),30,mod=lambda a,k,p:p*(1+.053*sin(a*12)))
    loft([(-91,51,52),(-82,57,56)],gold,22)
    save('Sleeve')
    loft([(-305,21,15,12),(-280,27,17,8),(-252,19,19),(-199,23,23),(-106,32,34),
          (-50,38,38),(-8,29,28),(6,24,24)],flesh,14)
    for j in range(4):
        tube([((j-1.5)*10,-289,9),((j-1.5)*12,-316,19),((j-1.5)*12,-342+6*abs(2-j),22)],
             [7,5,3],flesh,7)
    tube([(21,-276,0),(32,-289,17),(39,-305,21)],[9,7,5],flesh)
    save('Wrist')
    tights=col('f6d5bd')
    loft([(-436,25,33,4),(-404,42,43),(-370,46,50),(-298,51,59),
          (-184,68,71),(-87,76,74),(-15,69,67),(35,46,46)],tights,18)
    save('Thigh')
    loft([(-437,29,29,4),(-391,25,29),(-320,28,30,-4),(-203,42,45,-11),
          (-149,47,52,-13),(-116,46,52,-11),(-56,43,43,-5),(-8,42,46),(26,29,30)],tights,16)
    loft([(-563,20,19,66),(-554,36,31,61),(-516,37,35,47),(-476,28,32,22),
          (-439,33,44,2),(-404,29,31)],satin,17)
    for k in range(3):
        loft([(-401+k*22,29,32),(-388+k*22,29,33)],gold,16,
            mod=lambda a,i,p:p+A([0,9*sin(a+k),0]))
    save('Pointe')

bpy.ops.wm.read_factory_settings(use_empty=True)
material=bpy.data.materials.new('Theatre')
material.use_nodes=True
material.use_backface_culling=False
tree=material.node_tree
attr=tree.nodes.new('ShaderNodeVertexColor')
attr.layer_name='Dye'
tree.links.new(attr.outputs['Color'],tree.nodes['Principled BSDF'].inputs['Base Color'])
for i in range(8):
    head(i)
    seated(i)
for role in ('Conductor','Violinist','Cellist'):
    seated(1,role)
instruments()
head(0,True)
ballerina()
bpy.ops.export_scene.gltf(filepath=str(ROOT/'memory/opera/company.glb'),export_format='GLB',export_animations=False,
    export_vertex_color='ACTIVE',export_skins=False,export_yup=True)
