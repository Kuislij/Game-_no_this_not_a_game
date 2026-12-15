"""Blender 4.5. --background --factory-startup --python art/surfaces/carve.py
World X, height, Z in metres. Only visual geometry. Collision stays in the scene."""
import bpy, bmesh, math, random, sys
from pathlib import Path
from math import sin, cos, pi, tau, sqrt, exp, atan2
from mathutils import Vector, Matrix, noise
from collections import defaultdict
V=Vector
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'memory/opera/craft'
random.seed(42375)
noise.seed_set(1724)
bpy.ops.wm.read_factory_settings(use_empty=True)
groups=defaultdict(lambda:[[],[]])
region="Approach"
origin=V((0,0,0))
R=Matrix.Identity(3)
def pivot(o=(0,0,0),angle=0):
    global R,origin
    R=Matrix.Rotation(angle,3,'Y')
    origin=V(o)
def face(mat,points,faces):
    verts,polys=groups[region,mat]
    k=len(verts)
    for p in points:
        x,y,z=origin+R@V(p)
        verts.append((x,-z,y))
    polys.extend(tuple(k+t for t in f) for f in faces)
def loft(mat,rings,cap=True,flip=False):
    n=len(rings[0]); end=(len(rings)-1)*n
    quads=[]
    for a in range(0,end,n):
        for i in range(n):
            j=(i+1)%n
            quads.append((a+i,a+n+i,a+n+j,a+j))
    if cap:
        quads.extend([tuple(range(n)),tuple(range(end+n-1,end-1,-1))])
    face(mat,[p for ring in rings for p in ring], [q[::-1] for q in quads] if flip else quads)
def ring(w,d,r,seg):
    w*=.5;d*=.5;r=min(w*.994,d*.994,r)
    if r<.00003: return [(w,d),(-w,d),(-w,-d),(w,-d)]
    return [(cx*(w-r)+r*cos((i+j/seg)*pi/2),cz*(d-r)+r*sin((i+j/seg)*pi/2)) for i,(cx,cz) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))) for j in range(seg+1)]
def block(mat,p,size,b=.004,corner=None,segs=2,tilt=0,along=0):
    w,h,d=size
    b=min(b,min(size)*.39)
    r=max(b*1.16,corner or 0)
    if b<.0001: layers=[(-h/2,0),(h/2,0)]
    else:
        layers=[(-h*.5,b),(-h*.5+b,0),(h*.5-b,0),(h*.5,b)]
        if b>.007: layers=[layers[0],(-h*.5+b*.3,b*.29),layers[1],layers[2],(h*.5-b*.3,b*.29),layers[-1]]
    T=Matrix.Rotation(tilt,3,'Z')@Matrix.Rotation(along,3,'X')
    c=V(p)
    loft(mat,[[c+T@V((x,y,z)) for x,z in ring(w-2*t,d-2*t,r-t,segs)] for y,t in layers])
def turned(mat,p,profile,n=24,phase=0):
    x,y,z=p
    loft(mat,[[(x+rad*cos(tau*i/n+phase),y+level,z+rad*sin(tau*i/n+phase)) for i in range(n)] for level,rad in profile])
def tube(mat,path,r=.01,n=8):
    path=[V(a) for a in path]
    loops=[]
    for i,p in enumerate(path):
        axis=(path[min(len(path)-1,i+1)]-path[max(0,i-1)]).normalized()
        if not i:u=axis.orthogonal().normalized()
        v=axis.cross(u).normalized()
        u=v.cross(axis).normalized()
        radius=r[i] if isinstance(r,list) else r
        loops.append([p+radius*(u*cos(tau*j/n)+v*sin(tau*j/n)) for j in range(n)])
    loft(mat,loops,True,True)
def bulb(mat,p,radii,n=12,m=7):
    x,y,z=p; w,h,d=radii
    loft(mat,[[(x+w*cos(a)*cos(tau*i/n),y+h*sin(a),z+d*cos(a)*sin(tau*i/n)) for i in range(n)] for a in [(j/m-.5)*3.11 for j in range(m+1)]])
def bez(mat,pts,r=.01,steps=13,n=8):
    a,b,c,d=map(V,pts)
    curve=[]
    for j in range(steps+1):
        t=j/steps;s=1-t
        curve.append(s**3*a+3*s*s*t*b+3*s*t*t*c+t**3*d)
    if isinstance(r,tuple):
        r=[r[0]+(r[1]-r[0])*sin(pi*.5*j/steps) for j in range(steps+1)]
    tube(mat,curve,r,n)
def disc(mat,p,rad,depth,count=20):
    tube(mat,[(p[0],p[1],p[2]-.5*depth),(p[0],p[1],p[2]+.5*depth)],rad,count)
def note(x,z,y,outer,n=10):
    for k in range(n):
        angle=tau*k/n
        xx=x+outer*cos(angle); yy=y+outer*sin(angle)
        bulb('Bronze',(xx,yy,z),(.0095,.0095,.008),7,4)
def scroll(mat,x,y,z,r,sign=1,reverse=1,turns=1.38,diam=.013):
    pts=[]; widths=[]
    for j in range(40):
        u=j/39;a=tau*turns*u
        d=r*(1-.89*u)**1.11
        pts.append((x+sign*d*cos(a),y+reverse*d*sin(a),z))
        widths.append(diam*(1-.42*u))
    tube(mat,pts,widths,7)
    bulb('Bronze',pts[-1],(diam*1.3,diam*1.35,diam*1.5),9,5)
def grain(x,y,z):
    return noise.noise_vector(V((x,y,z)),noise_basis='PERLIN_NEW').x
def snow(p,w,d,thick=.045,nx=48,nz=35,bank=.032,ledge=False,wiped=False):
    # A continuous free surface and turned skirt. Height in the landing channel
    # follows the unchanged collision. Wind and thaw expose corners of the coping.
    x,y,z=p
    pts=[];faces=[]
    for j in range(nz+1):
        for i in range(nx+1):
            ux=i/nx-.5;uz=j/nz-.5
            px=x+ux*w; pz=z+uz*d
            s=grain(px*3.1,pz*2.7,y)
            f=grain(px*12.7,pz*11.3,3.8*y)
            t=grain(px*32.1,pz*34.8,y)
            a=(.5-abs(ux))*w;b=(.5-abs(uz))*d
            lip=min(a,b)
            bloat=1+.8*s+.38*f
            channel=min(1.,(abs(px-22.65)/.34)**2) if 21<x<24 else 1.
            h=(.005*s+.009*f+.004*t)+bank*bloat*(.78*exp(-a*9)+.4*exp(-b*12))*channel
            h-=(.024+.006*f)*exp(-lip*80)
            if ledge:
                h+=.043*exp(-a*5)*bloat*channel
                h-=.011*exp(-((px-22.62)/.12)**2)*(.72+f)
            if wiped:
                mark=exp(-((ux+.12)/.22)**2-((uz-.47)/.185)**2)+exp(-((ux-.43)/.125)**2-((uz+.24)/.28)**2)
                h-=mark*thick*(1.24+f*.64+s*.34)
            if ledge or wiped:
                # The wind scours a shallow track down the middle. Compress
                # only this strip. Preserve the raised rims and the ragged lip.
                path=abs(px-22.65+.011*sin(4.5*pz)+.008*f)
                taper=min(1.,max(0.,(path-.209)/.128))
                blend=taper*taper*(3.-2.*taper)
                level=3.38-y if ledge else 0.
                packed=level+.00051*math.tanh((h-level)/.0052)
                rim=min(1.,max(0.,(lip-.045)/.095))
                h+=(packed-h)*(1.-blend)*rim*rim*(3.-2.*rim)
            # Rounded, locally wind-eroded corners.
            change=max(0.,-.08+abs(ux*uz))**1.7
            pts.append((px+ux*(.052*s+.029*f+.014*t-.48*change)*exp(-a*22),y+h,pz+uz*(.042*s+.021*f+.011*t-.42*change)*exp(-b*20)))
            if i and j:
                k=len(pts)-1
                faces.append((k-nx-2,k-1,k,k-nx-1))
    edge=[i for i in range(nx)]+[j*(nx+1)+nx for j in range(nz)]+[nz*(nx+1)+i for i in range(nx,0,-1)]+[j*(nx+1) for j in range(nz,0,-1)]
    for depth,inset in ((.013,.001),(.0,-.026)):
        new=[]
        for k in edge:
            xx,yy,zz=pts[k]
            new.append(len(pts))
            pts.append((xx+inset*2*(xx-x)/w,yy-depth if depth else min(yy-.004,y-thick-.005),zz+inset*2*(zz-z)/d))
        for i,a in enumerate(edge):
            j=(i+1)%len(edge)
            faces.append((a,edge[j],new[j],new[i]))
        edge=new
    face('Powder',pts,faces)
def icicle(p,l,r):
    x,y,z=p
    l*=.78+.23*sin(41*x+z*13)
    r*=.82+.19*cos(28*x-z*12)
    tube('Glaze',[(x,y+.018,z-.015),(x,y,z-.007),(x+.001,y-l*.14,z+.001),(x-.001,y-l*.42,z+.003),(x+.002,y-l*.49,z+.004),(x+.003,y-l*.86,z+.005),(x+.002,y-l,z+.006)],[r*.71,r*1.03,r*.83,r*.48,r*.57,r*.223,.00092],8)
def lyre(x,y,z,s):
    def xy(a,b):return x+a*s,y+b*s,z
    for side in (-1,1):
        a,b,c,d=[xy(side*a,b) for a,b in ((.0,-.143),(.201,-.105),(.041,.032),(.139,.134))]
        bez('Gold',(a,b,c,d),.014*s,19)
        bez('Gold',(d,xy(side*.154,.19),xy(side*.193,.13),xy(side*.156,.113)),.009*s,9)
        bulb('Gold',d,(.017*s,.021*s,.019*s),8,5)
    tube('Gold',[xy(-.13,.098),xy(.13,.098)],.011*s)
    for i in range(-3,4):
        tube('Gold',[xy(.021*i,.1),xy(.017*i,-.118)],.003*s,6)
    block('Gold',xy(0,-.15),(.172*s,.024*s,.024*s),.004)
def badge(x,y,z,r):
    # Garnished bronze theatre seal. The strings are actual filaments.
    disc('Ink',(x,y,z),r,.019,44)
    for radius,bead in ((.98,.006),(.805,.0038)):
        pts=[(x+r*radius*cos(tau*k/48),y+r*radius*sin(tau*k/48),z+.012) for k in range(49)]
        tube('Bronze',pts,bead)
    note(x,z+.012,y,.9*r,20)
    lyre(x,y,z+.016,r*3.51)
def podium():
    global region
    region="Pier"
    x,z=22.65,-.10
    for y,h,w,b in ((.05,.125,.86,.021),(.137,.048,.826,.009),(.194,.068,.772,.017),(.52,.635,.707,.018),(.864,.065,.742,.012),(.923,.057,.809,.014),(1.004,.081,.858,.016)):
        block('Stone',(x,y,z),(w,h,w),b,.034,3)
    for y,w in ((.115,.842),(.237,.734),(.826,.737),(.966,.822)):
        block('Bronze',(x,y,z),(w,.015,w),.004,.032)
    for side in range(4):
        pivot((x,0,z),side*pi/2)
        block('Ink',(0,.533,.353),(.577,.51,.015),.004,.009)
        for t in (-1,1):
            block('Bronze',(t*.295,.533,.363),(.021,.531,.023),.004)
            block('Bronze',(0,.533+t*.255,.363),(.594,.021,.023),.004)
            block('Gold',(t*.261,.533,.367),(.006,.436,.009),.002)
            block('Gold',(0,.533+t*.216,.367),(.523,.006,.009),.002)
            for u in (-1,1):
                disc('Bronze',(t*.244,.533+u*.199,.368),.012,.013,8)
                bez('Bronze',[(t*a,.533+u*b,.369) for a,b in ((.24,.146),(.17,.142),(.17,.024),(.205,.012))],(.008,.003),10)
        badge(0,.533,.363,.187)
    pivot()
    snow((x,1.09,z),.861,.856,bank=.028,wiped=True)
def canopy(y,z):
    global region
    region="Brackets"
    x=22.65
    for side in (-1,1):
        front=z+side*.428
        # The rail, wedge plate, scroll and rivet centres all meet in the same plane.
        block('Ink',(22.163,(y-.18)*.5,front),(.148,y-.18,.089),.012,.018)
        block('Bronze',(22.224,(y-.18)*.5,front),(.043,y-.19,.059),.009)
        for h,w,d in ((.08,.235,.14),(.179,.217,.127),(.237,.191,.102),(y-.795,.187,.116),(y-.199,.18,.118)):
            block('Bronze',(22.163,h,front),(w,.056,d),.009)
        block('Stone',(22.158,.048,front),(.288,.098,.199),.012)
        for a,b,r in ((.4,-.342,.153),(.708,-.297,.083),(.913,-.264,.05)):
            left=22+a-r
            rad=.013 if a<.43 else .009
            # The spring continues tangentially to a strap under the canopy.
            bez('Bronze',[(left,y+b,front),(left+.004,y+b-.08,front),(left+.17,y+b-.09,front),(left+.193,y-.185,front)],rad,10,7)
            bez('Bronze',[(left,y+b,front),(left-.014,y+b+.061,front),(left-.012,y-.234,front),(left+.044,y-.185,front)],rad,9,7)
            block('Gold',(left+.044,y-.203,front),(.044,.018,.062),.004)
            scroll('Bronze',22+a,y+b,front,r,-1,1,1.23,rad)
        bez('Ink',[(22.212,y-.773,front),(22.58,y-.398,front),(22.89,y-.469,front),(23.293,y-.178,front)],.036,20,10)
        bez('Bronze',[(22.207,y-.767,front+.031),(22.58,y-.392,front+.031),(22.89,y-.462,front+.031),(23.29,y-.171,front+.031)],.007,19,6)
        for xx,yy in ((22.203,-.655),(22.203,-.261),(23.19,-.174)):
            disc('Bronze',(xx,y+yy,front),.043,.116,18)
            disc('Ink',(xx,y+yy,front),.034,.122,16)
            disc('Gold',(xx,y+yy,front),.026,.129,6)
        block('Ink',(x,y-.134,front),(1.45,.136,.096),.012,.025)
        for level,d in ((-.19,.112),(-.084,.119)):
            block('Bronze',(x,y+level,front),(1.452,.018,d),.005)
        for k in range(13):
            xx=22.154+k*.093
            disc('Bronze',(xx,y-.136,front+.05*side),.012,.014,8)
        block('Warm',(x+.018,y-.109,front+.047*side),(1.16,.011,.006),.002)
        for k in range(22):
            if random.random()<.54:
                icicle((22.156+k*.055,y-.029,front+.065*side),random.uniform(.078,.214),random.uniform(.005,.016))
    block('Copper',(x,y-.089,z),(1.457,.083,.948),.014,.028,3)
    for i in range(7):
        block('Bronze',(x,y-.047,z+.151*(i-3)),(1.421,.016,.018),.005)
    for level,w in ((-.164,.028),(-.116,.041),(-.066,.028)):
        block('Ink',(23.357,y+level,z),(w,.054,.954),.008)
    for i in range(8):
        turned('Bronze',(23.361,y-.166,z+.111*(i-3.5)),[(0,.014),(.045,.018),(.071,.011)],8)
    block('Ink',(22.152,y-.856,z),(.106,1.306,.797),.012,.018)
    for k in [-1,1]:
        block('Gold',(22.211,y-.887,z+.34*k),(.014,1.195,.021),.004)
    snow((22.68,y,z),1.393,.955,.048,64,43,bank=.032,wiped=True)
def ledge():
    global region
    region="Gutter"
    for j in range(7):
        z=-3.85-(j+.5)*7.3/7
        block('Chalk',(22.51,3.236,z),(1.136,.159,1.04),.019,.037,3)
        block('Chalk',(22.501,3.132,z),(1.107,.072,1.04),.013)
        block('Chalk',(22.441,3.048,z),(1.01,.108,.274),.018)
        bez('Chalk',[(22.104,2.528,z),(22.226,2.999,z),(22.427,2.797,z),(22.824,3.05,z)],(.167,.081),14,10)
        block('Copper',(22.534,3.292,z),(1.134,.064,1.031),.009)
        block('Bronze',(22.552,3.322,z+.52),(1.126,.024,.022),.005)
    for z in (-3.86,-11.14):
        block('Bronze',(22.544,3.238,z),(1.115,.078,.025),.006)
    for xx,h,r in ((23.08,3.259,.023),(23.062,3.164,.019),(23.052,3.096,.018)):
        tube('Bronze',[(xx,h,-3.85),(xx,h,-11.15)],r,14)
    # Half-round rainwater gutter, two rolled rims and real hooked straps.
    for i in range(15):
        z=-3.872-i*.516
        path=[(23.103+.082*cos(j*pi/14),3.29-.091*sin(j*pi/14),z) for j in range(15)]
        tube('Bronze',path,.012,8)
        disc('Bronze',(23.133,3.288,z),.019,.044,8)
    for edge in [-1,1]:
        tube('Bronze',[(23.103+edge*.075,3.284,-3.841),(23.103+edge*.075,3.284,-11.145)],.012,10)
    path=[(23.103+.075*cos(j*pi/18),3.289-.084*sin(j*pi/18)) for j in range(19)]
    for j in range(18):
        x1,y1=path[j];x2,y2=path[j+1]
        face('Copper',[(x1,y1,-3.849),(x1,y1,-11.143),(x2,y2,-11.143),(x2,y2,-3.849)],[(0,1,2,3)])
    snow((22.587,3.379,-7.5),1.117,7.344,.062,54,248,bank=.033,ledge=True)
    for i in range(74):
        if random.random()>.52:continue
        z=-3.885-i*.098
        icicle((23.127,3.337,z),random.uniform(.08,.315),random.uniform(.009,.027))
    for k in range(10):
        if random.random()>.73:continue
        icicle((22.171+k*.096,3.317,-3.86),random.uniform(.074,.236),random.uniform(.008,.022))
    snow((22.198,3.765,-6.8),.19,1.69,.041,12,71,bank=.016)
    for i in range(14):
        icicle((22.278,3.738,-6.03-i*.11),random.uniform(.066,.149),random.uniform(.009,.019))

def kiosk():
    global region
    region="Playbill"
    x,z=21.22,4.726
    pivot((x,0,z),.452)
    turned('Ink',(0,0,0),[(-.013,.747),(.035,.76),(.084,.758),(.116,.721),(.128,.669),(.227,.647),(.256,.674),(.279,.701),(.319,.699),(.342,.591),(.374,.526),(2.28,.532)],56)
    for y,r,h in ((.079,.759,.022),(.116,.727,.012),(.136,.681,.019),(.251,.681,.017),(.313,.706,.021),(2.164,.737,.027),(2.346,.753,.016),(2.418,.779,.019)):
        turned('Bronze',(0,0,0),[(y-h*.5,r-.003),(y-h*.35,r+.003),(y+h*.35,r+.003),(y+h*.5,r-.003)],56)
    for i in range(44):
        a=tau*i/44
        bulb('Bronze',(.661*cos(a),.197,.661*sin(a)),(.021,.027,.021),14,7)
    turned('Ink',(0,0,0),[(2.087,.594),(2.108,.684),(2.131,.693),(2.158,.747),(2.185,.738),(2.21,.704),(2.345,.704),(2.361,.752),(2.387,.773),(2.443,.778),(2.467,.743),(2.496,.694),(2.556,.441),(2.64,.073)],64)
    turned('Warm',(0,0,0),[(2.21,.707),(2.347,.707)],64)
    for i in range(36):
        a=tau*i/36
        turned('Bronze',(.707*cos(a),2.205,.707*sin(a)),[(0,.017),(.016,.017),(.028,.01),(.119,.01),(.134,.017),(.147,.017)],7)
    for j in range(4):
        pivot((x,0,z),.452+j*pi*.5)
        for sign in (-1,1):
            block('Ink',(.51*sign,1.23,.529),(.052,1.82,.074),.009)
            block('Bronze',(.497*sign,1.23,.558),(.019,1.776,.021),.004)
            block('Bronze',(0,1.23+sign*.877,.548),(.989,.025,.024),.006)
            for y in (.415,.721,1.732,2.035):
                disc('Gold',(sign*.512,y,.57),.013,.008,8)
        block('Ink',(0,1.216,.499),(1.079,1.806,.052),.01)
        turned('Bronze',(.529,0,.529),[(.314,.062),(.374,.061),(.396,.043),(.434,.045),(.471,.033),(1.925,.033),(1.953,.043),(1.998,.043),(2.025,.057),(2.126,.057)],16)
        for y in (.387,.442,1.962,2.042):
            turned('Gold',(.529,y,.529),[(-.008,.049),(.008,.049)],16)
        for k in range(8):
            a=tau*k/8
            turned('Ink',(.529+.033*cos(a),.471,.529+.033*sin(a)),[(0,.004),(1.45,.004)],6)
        for u in (-1,1):
            block('Gold',(u*.467,2.091,.555),(.036,.104,.016),.004)
    pivot()
    # Scalloped drift at the crown rather than a symmetric ellipsoid.
    loops=[]
    for rad,h in ((.701,2.452),(.79,2.463),(.799,2.502),(.737,2.549),(.605,2.598),(.428,2.621),(.223,2.654),(.055,2.655)):
        loops.append([(x+(rad+.018*sin(9*a))*cos(a),h+.033*sin(a*3+rad*4)+.011*sin(a*14),z+(rad+.018*sin(9*a))*sin(a)) for a in [tau*i/64 for i in range(64)]])
    loft('Powder',loops)
    turned('Bronze',(x,2.58,z),[(0,.097),(.094,.074),(.116,.092),(.146,.088),(.155,.052),(.209,.025),(.268,.013),(.291,.002)],20)
    for k in range(12):
        a=tau*k/12
        if sin(a)>.1:icicle((x+.765*cos(a),2.47,z+.765*sin(a)),random.uniform(.069,.2),.016)
def plaza():
    global region
    region="Portico"
    # Stone cappings are individual mitred slabs on the original six risers.
    for j in range(6):
        y=(j+1)*.14;z=5.95-.36*j
        block('Stone',(0,y-.096,z),(16,.102,.353),.007,.014,1)
        for k in range(13):
            x=(k-6)*16/13
            block('Stone',(x,y-.039,z+.016),(16/13-.007,.071,.387),.009,.014,1)
            block('Bronze',(x,y-.006,z+.163),(16/13-.052,.012,.026),.002,None,1)
        for s in (-1,1):
            snow((s*7.37,y+.019,z),1.25,.354,.028,17,5,bank=.014)
    block('Stone',(0,.414,1.98),(39.8,.825,3.98),.006)
    block('Powder',(0,.828,1.98),(39.798,.027,3.973),.009)
    for side in (-1,1):
        region="Wing"+('R' if side>0 else 'L')
        x=side*13.4
        block('Stone',(x,.459,4.35),(10.795,.91,.962),.009)
        for i in range(12):
            xx=side*(8.45+i*.9)
            block('Stone',(xx,.487,4.825),(.892,.698,.089),.011,.016)
            block('Stone',(xx,.076,4.817),(.895,.148,.157),.01,.026)
            block('Stone',(xx,.868,4.35),(.894,.117,1.119),.014,.026)
            block('Bronze',(xx,.809,4.89),(.891,.013,.018),.003,None,1)
        snow((x,.954,4.35),10.818,1.094,.04,175,15,bank=.019)
        for k in range(2):
            xx=side*(9.04+7.82*k)
            block('Stone',(xx,.919,4.37),(.659,.088,.654),.017,.058)
    # Right-hand return appears next to the jumping path. Staggered joints
    # and a turned cap give the one-metre corner a finished face from both sides.
    for j in range(5):
        z=.397+j*.794
        block('Stone',(19.855,.424,z),(.197,.73,.789),.017,.032)
        block('Stone',(19.89,.114,z),(.226,.177,.79),.014,.027)
        block('Stone',(19.89,.776,z),(.27,.125,.79),.017,.027)
    snow((19.784,.851,2),.449,3.97,.021,7,67,bank=.018)
def export():
    colors={'Stone':'966f61','Chalk':'eee7d9','Ink':'1d4141','Bronze':'ab7240','Gold':'f7c275','Warm':'ffdaa1','Glaze':'a7d1e8','Powder':'e6effc','Copper':'46817e'}
    materials={}
    for key,rgb in colors.items():
        mat=bpy.data.materials.new(name=key)
        mat.diffuse_color=(*(int(rgb[i:i+2],16)/255 for i in (0,2,4)),1)
        materials[key]=mat
    total=0
    for (name,mat),(vertices,faces) in groups.items():
        objname=name+'_'+mat
        mesh=bpy.data.meshes.new(objname)
        mesh.from_pydata(vertices,[],faces)
        mesh.validate(verbose=False)
        mesh.update()
        bm=bmesh.new()
        bm.from_mesh(mesh)
        for f in bm.faces: f.smooth=True
        for e in bm.edges:
            e.smooth=e.calc_face_angle(0)<math.radians(53)
        bm.to_mesh(mesh)
        bm.free()
        o=bpy.data.objects.new(objname,mesh)
        bpy.context.collection.objects.link(o)
        mesh.materials.append(materials[mat])
        if mat in ['Bronze','Gold','Stone','Ink','Chalk','Copper']:
            mod=o.modifiers.new('Face area','WEIGHTED_NORMAL')
            mod.keep_sharp=True
            mod.weight=44
        total+=sum(len(f)-2 for f in faces)
    print("Sculptures",len(groups),"faces",total,flush=True)
    exec((ROOT/'art/patina/bake.py').read_text(encoding='utf-8'),{'bpy':bpy})
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'build/carved.blend'),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT/'carved.glb'),export_format='GLB',export_vertex_color='ACTIVE',export_apply=True,export_yup=True,export_tangents=False,export_animations=False,export_cameras=False,export_lights=False)
if __name__=="__main__":
    podium()
    canopy(1.87,-1.50)
    canopy(2.64,-2.90)
    ledge()
    kiosk()
    plaza()
    export()
