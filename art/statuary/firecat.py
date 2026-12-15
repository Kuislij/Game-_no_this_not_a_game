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
         'Ivory':'f9e3b2','Amber':'e09636','Jet':'101721','Hide':'212629','Mahogany':'76392a',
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
def leaf(c,d,width,normal=Z,mat='Steel',lip='Bronze',curl=0):
    c,d=V(c),V(d)
    across=normal.cross(d).normalized()
    rows=[]
    mid=[]
    for i in range(13):
        t=i/12
        h=sin(t*pi)
        p=c+d*t+across*(curl*h)+normal*(.42*width*h+width*.29*t**4)
        l=width*(.03+h**.77*(.8+.23*cos(t*pi)))
        mid.append(p+normal*(l*.22+.75))
        rows.append([p+across*l*a+normal*(l*b+off) for a,b,off in [(1,.08,0),(.62,-.09,.9),(.09,.18,1),(-.12,.16,1),(-.59,-.085,.8),(-1,.03,0),(-.44,-.13,-1.2),(0,.1,-1.2),(.46,-.13,-1.2)]])
    rings(mat,rows,rev=True)
    if lip:wire(lip,mid[:-2],[max(.2,1.35-i*.11) for i in range(11)],1,6)
def spiral(mat,c,rx,ry,z,t0,turns,width=7,depth=0,hand=1):
    points=[]
    for i in range(33):
        t=i/32
        a=t0+hand*turns*tau*t
        sc=(1-t)*.94+.08
        points.append((c[0]+sc*rx*cos(a),c[1]+sc*ry*sin(a),z+sin(pi*t)*depth))
    bar(mat,points,[width*(.36+.64*(1-i/32)**.55) for i in range(33)],1)
    bead('Bronze',points[-1],width*.79)
    return points[0]
# A sheet hammer-formed over a stake. The local muzzle projects out of the picture plane.
rot=Matrix.Rotation(-.39,3,Y)@Matrix.Rotation(.072,3,Z)@Matrix.Rotation(.066,3,X)
U,H,F=[rot@a for a in (X,Y,Z)]
def face(x,y,z):
    return V((-143,1011,-72))+rot@V((x,y,z))
def jaw(m,coords,r,n=4,depth=.6):
    bar(m,[face(*p) for p in coords],r,n,depth=depth,up=F)
def spot(m,p,r,k=16,h=10):
    bead(m,face(*p),r,U,H,k,h)
# Drawn shell, open cheeks, chiselled ears and two deep-set cabochons
turn('Gunmetal',face(0,0,0),[(-85,16,19,0,10,0),(-78,58,50,0,12,0),(-54,93,76,0,13,0),
    (-26,107,93,0,10,0),(6,113,99),(36,105,95,0,-1,0),(58,86,83,0,-7,0),
    (72,70,69,0,-14,0),(79,49,58,0,-18,0),(83,27,42,0,-25,0)],U,H,36)
for s in (-1,1):
    def ear(m,cs,r,depth=.55):jaw(m,[(s*x,y,z) for x,y,z in cs],r,4,depth)
    ear('Steel',[(29,69,30),(50,100,16),(87,143,-7),(110,164,-19),(113,131,-13),(110,74,-12),(96,35,-6)], [17,13,9,5,8,14,14])
    # Concave folded insert follows the rim
    for j in range(5):
        ear('Oxide' if j<4 else 'Bronze',[(38+j*15,60-j*4,32-j*5),(58+j*11,91,16-j*3),(102+j*1.6,151,-14)], [9,7,1])
    ear('Bronze',[(65,64,43),(86,90,16),(102,137,-10)],[3.6,3,1])
    ear('Steel',[(51,72,48),(70,67,48),(98,36,32),(118,10,14),(109,-24,14),(74,-77,28),(22,-89,46)], [9,12,11,8,8,9,8])
    for j in range(3):
        ear('Steel' if j!=1 else 'Oxide',[(93,27-j*22,40),(112,2-j*22,26),(124-j*6,-15-j*24,7),(131-j*9,-19-j*25,0)], [9,9,5,1.3])
    # Eye socket bevel, almond-shaped lid and vertical pupil
    a=Matrix.Rotation(s*.24,3,H)@Matrix.Rotation(.16*s,3,F)
    u,v=a@U,a@H
    c=face(46*s,8,72)
    n=u.cross(v)
    bead('Jet',c,(38,27,12),u,v,24)
    bead('Amber',c+n*6,(28,20,12),u,v,28,12)
    bead('Jet',c+n*16,(6.4,17,4.2),u,v,18,10)
    bead('Ivory',c+n*19-u*6+v*7,3.8,u,v)
    for j in (-1,1):
        ps=[c+u*x*s+n*(8+3*sin(pi*i/4))+v*(h*j) for i,(x,h) in enumerate([(-35,-3),(-17,16),(0,21),(20,14),(38,2)])]
        bar('Bronze' if j==1 else 'Steel',ps,[3,5,5,4,1.3],5,up=n)
    ear('Steel',[(8,9,86),(27,35,78),(63,48,64),(88,44,52),(102,28,29)],[6,9,8,5,1])
    ear('Bronze',[(76,-10,66),(88,-5,51),(93,9,47),(85,15,51),(81,7,55)],[3.2,3,2.4,1.9,1])
    spot('Steel',(24*s,-47,86),(33,25,24))
    for j in range(3):
        z=106-j*3
        spot('Oxide',((30+j*5)*s,-39-j*7,z),2.7,8,6)
        wire('Brilliant',[face(s*x,y,z+d) for x,y,d in [(34+j*4,-39-j*7,0),(71,-33-j*13,5),(132,-24-j*20,-1),(168-j*6,-29-j*26,-14)]],[1.6,1.25,1,.42],4,6)
    ear('Oxide',[(0,-55,110),(16,-65,104),(31,-62,104),(43,-56,99)],[1.7,2.3,2.6,.6])
    ear('Steel',[(9,14,82),(15,52,79),(32,76,56),(61,85,11),(77,60,-53)],[3,7,7,6,2])
    ear('Bronze',[(3,35,85),(11,69,65),(32,92,27),(44,84,-20)],[1.6,4,3.1,.8])
spot('Steel',(0,-71,77),(33,17,24))
jaw('Steel',[(0,99,-28),(0,101,12),(0,68,67),(0,14,85),(0,-26,100)],[9,11,8,6,13])
jaw('Bronze',[(0,-49,111),(0,-37,115),(0,-30,112)],[3,16,14],3,.57)
spot('Jet',(0,-37,117),(14,6,5))
spot('Gilt',(0,61,73),(4.5,8,3.5))

# Hollow barrel. Anticlastic straps run from the throat to the sacrum.
def ribs(s,scale,m,rad):
    coords=[(-142,957,-75),(-121,870,-93),(-57,746,-86),(10,689,-65),(94,745,-55),(175,798,-47),(233,759,-32),(261,653,-16),(244,557,-18)]
    ds=[55,76,80,87,86,80,77,65,56]
    bar(m,[(x,y,z+s*scale*d) for (x,y,z),d in zip(coords,ds)],rad,6,depth=.68)
ribs(0,0,'Gunmetal',20)
for s in [-1,1]:
    ribs(s,1,'Steel',[16,13,14,10,9,13,14,13,10])
    bar('Gunmetal',[(-157,935,-64+54*s),(-183,851,-76+57*s),(-168,716,-66+69*s),(-123,614,-51+74*s),(-41,540,-43+74*s),(66,521,-40+81*s),(128,560,-31+82*s),(184,650,-34+75*s)],[14,14,16,15,12,10,10,7],5)
    b=lambda z:z+(s-1)*76
    bar('Oxide',[(-177,788,b(-9)),(-173,699,b(10)),(-115,613,b(27)),(-34,590,b(43)),(36,605,b(50)),(95,682,b(48)),(132,762,b(40))],[8,10,8,7,6,6,3],6,twist=pi)
    for j in range(3):
        leaf((-94+j*36,680-j*13,b(32+j*5)),(-42+26*j,-63,3),17,Z*s,'Steel','Bronze',-6*s)
    for x,y,z in [(-121,610,26),(-172,698,7),(61,523,46),(181,755,34),(224,660,59)]:
        bead('Bronze',(x,y,b(z)),(7,7,6))
    # bent wrist and long metacarpals, with a second foot clearly back
    fx=-189+(1-s)*39
    for hind in [False,True]:
        px=(168+(1-s)*38 if hind else fx)
        z=s*77-28
        if not hind:
            path=[(-102,711,b(12)),(-105,619,z),(-97+(1-s)*11,497,z),(-117+(1-s)*18,422,z),(px+35,246,z),(px+14,121,z),(px+18,66,z),(px,30,z)]
            rad=[26,39,30,22,18,16,18,21]
        else:
            path=[(181,753,b(25)),(179,639,z-3),(137,514,z-7),(134,444,z),(px+25,317,z),(px+40,256,z),(px+19,145,z),(px+23,66,z),(px,30,z)]
            rad=[29,56,48,31,24,19,17,18,22]
        bar('Gunmetal',path,rad,5,depth=.84,twist=pi*.62*s)
        bar('Steel',[(x+w*1.22,y,d) for (x,y,d),w in zip(path,rad)],[w*.31 for w in rad],5)
        bar('Bronze',[(x-.24*w,y,d+s*w*.87) for (x,y,d),w in zip(path,rad)],[w*.15 for w in rad],5)
        bar('Steel',[(x-w*.88,y,d) for (x,y,d),w in zip(path,rad)],[w*.25 for w in rad],5)
        # hammered knuckles, individual lobes, rolled cuffs
        bead('Gunmetal',(px,34,z),(36,24,31))
        for j in [-1,0,1]:
            bead('Steel',(px-24+4*j*j,19,z+20*j),(26,16.3,12),k=12)
            bar('Bronze',[(px-47+5*j*j,13,z+20*j),(px-39+4*j*j,24,z+20*j),(px-22,33,z+20*j)], [1,1.9,.55],3)
        for j in [0,1]:
            roundel('Oxide' if j==0 else 'Bronze',(px+19,70+j*8,z),21,X,-Z,3.8 if j==0 else 2.4,22)
        turn('Gunmetal',(px-9,0,z),[(-16,52,40),(3,52,40),(7,48,37),(8,46,36)],X,-Z,24)
        for j in range(2):bead('Bronze',(px+30,8,z+15*(2*j-1)),(4,3.2,4),k=8)
        leaf((path[2][0]-2,path[2][1]+34,z+s*23),(8,-112,-6*s),16,Z*s,'Oxide','Bronze',-12*s)
    spiral('Steel',(-103,637),58,74,b(58),pi*.35,1.22,8,7*s,-1)
    spiral('Bronze',(174,648),67,98,b(87),-.48,1.21,7,6*s)
    leaf((172,557,b(91)),(58,90,0),16,Z*s,'Steel','Gilt',-10*s)
    spiral('Steel',(17,625),41,55,b(54),pi*.86,1.22,6,7*s)
    # scarf scallops and roots of the collar
    bar('Steel',[(-190,928,-68+31*s),(-177,881,-93+67*s),(-159,821,-93+77*s),(-116,745,-72+87*s),(-60,716,-66+77*s)], [11,13,12,11,4],5)
    leaf((-126,925,b(-3)),(64,-129,-1),24,Z*s,'Steel','Bronze',-20*s)
    leaf((-122,898,b(-5)),(101,-97,-10),21,Z*s,'Oxide','Bronze',-18*s)
    roundel('Bronze',(-111,848,b(-2)),15,X,Y,3.5,24)
for x,y,z,rx,rz in [(-136,886,-86,72,76),(-142,838,-80,62,72),(-113,749,-74,75,82),(187,696,-31,68,85)]:
    roundel('Oxide',(x,y,z),1,X*rx,-Z*rz,6,40)
    roundel('Bronze',(x,y+6,z),1,X*rx,-Z*rz,2,40)
# Segmented cheek plates continue around the nape.
for s in [-1,1]:
    for j in range(4):
        jaw('Steel' if j%2==0 else 'Oxide',[(s*19,97-j*7,-9),(s*(33+j*13),75-j*4,-47),(s*(36+j*15),45-j*8,-66+j*8),(s*(29+j*20),-17-j*10,-72+j*12),(s*(13+j*18),-72-j*7,-58+j*8)],[2,9,13,10,1.3])
    for j in range(4 if s==1 else 0):
        bar('Steel',[(-158,850-j*39,-123),(-120,828-j*34,-163),(-63+j*7,767-j*37,-141),(-7+j*8,703-j*33,-122)],[6,9,7,1])
    # Cast relief for the ribcage
    for j in range(3):
        a=-74+j*52
        bar('Steel',[(a,728-26*sin(j),-60),(a-22,694-24*sin(j),-56+s*79),(a-37,623-20*sin(j),-41+s*98),(a+7,551-16*sin(j),-39+s*76),(a+51,512,-28)], [5,7,7,5,4])
    spiral('Oxide',(82,607),43,58,b(59),-.42,1.31,5,4*s,-1)
    for j in range(3):
        a=156+j*29
        leaf((a,729,b(85)),(j*26-28,-115,-12),14,Z*s,'Gunmetal','Bronze',-12*s)
# plaque tied through the two iron straps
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
for x in [-9,95]:
    bar('Oxide',[(x,539,60),(x,544,30),(x-7,557,-18)],5)
box('Bronze',(43,537,62),(122,46,9),4)
box('Jet',(43,537,67),(116,40,4),1.7)
for x in [-9,95]:
    for y in [524,550]:
        bead('Gilt',(x,y,69),2.6,k=8)
# Twin S-scroll echoed from the photographed two-line crest
group='Plume'
for j in range(4):
    path=[(224,653,-22),(284,749,-51),(294,891,-56),(238,1081,-43),(149,1283,-10),(118,1427,12),(147,1542,13),(219,1600,-6),(274,1591,-11),(297,1552,-18),(280,1523,-21),(255,1533,-22),(258,1551,-19)]
    if j==0:
        bar('Gunmetal',path,[23,24,24,21,21,21,21,18,16,11,9,6,2],6,depth=.96,twist=pi*1.68)
    elif j<3:
        line=[(x+(1 if j==2 else -1)*w,y,z+w*.33) for (x,y,z),w in zip(path,[14,32,38,40,46,49,49,24,11,9,7,4,0])]
        bar('Steel' if j==1 else 'Oxide',line,[8,10,10,9,9,11,10,7,5,4,3,2,1],5)
    else:
        bar('Bronze',[(x,y,z+w) for (x,y,z),w in zip(path,[24,24,29,25,26,23,21,18,14,10,9,6,4])],[6,6,6,5,5,5,4,4,4,3,2,2,1],5)
bar('Steel',[(295,832,-58),(255,1016,-33),(164,1206,-17),(77,1418,5),(61,1518,-3),(96,1613,-16),(165,1652,-37),(212,1645,-41),(222,1618,-44),(202,1615,-45)], [6,9,10,11,12,11,8,6,4,1],6)
for x,y,z,a,b in [(286,823,-25,-14,105),(283,946,-24,-41,104),(218,1102,-16,-57,118),(149,1261,23,-36,119),(111,1419,39,14,101),(149,1547,31,58,39)]:
    leaf((x,y,z),(a,b,0),16,Z,'Steel','Bronze',8)
for x,y,z,i in [(291,868,-52,-.1),(215,1138,-34,.44),(120,1425,9,.03)]:
    for j in [-1,0,1]:roundel('Bronze' if j else 'Oxide',(x-j*8*sin(i),y+j*8,z),1,V((47*cos(i),47*sin(i),0)),-Z*33,3 if j else 5,28)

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
    strap=[(x,21,6),(x+3*sign,31,5),(x+6*sign,49,1),(x+6*sign,76,-14),(x+7*sign,118,-66),(sign*49,133,-134),(sign*24,128,-174),(10,125,-177)]
    bar('Mahogany',strap,4.2,6,depth=.34,up=Z)
    for j in [-1,1]:
        wire('Oxide',[(a+j*3,b,c+.9) for a,b,c in strap],.58,4,6)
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
    if name!='Photograph':
        q=max(0,min(1,(y-505)/455))
        q=q*q*(3-2*q)
        rise=95*min(max(0,y)/510.,1)*(1-q)
        # bring down the belly, widen the step and the haunches, keep the optical centre
        x=-143+(x+143)*(1.23-.23*q)
        z=-38+(z+38)*(1.22-.22*q)
        y-=rise*.91
    return (x*.001,-z*.001,y*.001)
def blanket(bvh,name):
    # Intersect a snowfall grid with the metal. Wind locally scours the
    # convex crowns. Edge vertices are pulled back into the underlying plate.
    width=.0038
    cloud={}
    for i in range(-88,125):
        for j in range(-36,54):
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
