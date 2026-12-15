"""Winter park furniture. Blender 4.5 in background mode, Y up, metres.

blender -b --factory-startup -noaudio -t 3 --python art/boulevard/promenade.py
Add -- --study for CPU clay views. The neighbouring sculpture workshop
supplies only its shared curve/sheet functions, no existing mesh is read.
"""
from pathlib import Path
import math
import sys
import random

import bpy
import bmesh
import numpy as np
from math import cos, sin, pi, tau, sqrt
from mathutils import Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(HERE / 'art/soloist'))
from studio import X, Y, Z, O, A, xyz, angles, rot, steps, unit, spline, reset, bank
from studio import surface, rail, ring, jewel, lathe, stud, grey, shot
import studio

RESULT = HERE / 'memory/winter/boulevard'
STUDY = HERE / 'build/boulevard'
STUDY.mkdir(parents=True, exist_ok=True)
RESULT.mkdir(parents=True, exist_ok=True)
studio.WORK = STUDY
FER, BRASS, WINE, SNOW, WOOD, HONEY = ('Forge', 'Honeyed', 'Rosehip', 'Flakes', 'Pine', 'Opal')
reset()
forms = {}
mats = {}
for label in (FER, BRASS, WINE, SNOW, WOOD, HONEY):
    mats[label] = bpy.data.materials.new(name=label)


def illuminate(data):
    """Trace near occlusion and independent snow access for metal.gdshader."""
    from mathutils.bvhtree import BVHTree
    solids = BVHTree.FromPolygons([v.co for v in data.vertices], [p.vertices[:] for p in data.polygons])
    emit = [Vector((cos(t)*sqrt(1.-z*z),sin(t)*sqrt(1.-z*z),z))
            for t,z in ((i*2.399963,1.-(i+.5)*.1) for i in range(20))]
    sky = [Vector(d).normalized() for d in ((0,0,1),(.26,0,1),(-.32,0,1),(0,.33,1),(0,-.32,1))]
    field = []
    for vert in data.vertices:
        normal = vert.normal
        start = vert.co+normal*.00094
        total = hidden = 0.
        for ray in emit:
            weight = normal.dot(ray)
            if weight<=0.:
                continue
            distance = solids.ray_cast(start,ray,.19)[3]
            if distance is not None:
                hidden += weight*(1.-distance/.19)**2
            total += weight
        clear = 0.
        if normal.z>-.2:
            for ray in sky:
                clear += float(solids.ray_cast(start,ray,.65)[3] is None)
        # Blender to glTF reverses the second texture coordinate.
        field.append((1.-hidden/max(.01,total),1.-clear/len(sky)))
    uv = data.uv_layers.new(name='Shelter')
    for loop in data.loops:
        uv.data[loop.index].uv = field[loop.vertex_index]


def finish(label):
    """One reusable mesh per casting, one surface per finish."""
    points, faces, slots = [], [], []
    for i, (name, (v, f, smooth)) in enumerate(bank.items()):
        offset = len(points)
        points.extend(v)
        faces.extend([[j+offset for j in row] for row in f])
        slots.extend([i]*len(f))
    vertices = A(points)
    assert np.isfinite(vertices).all()
    data = bpy.data.meshes.new(label)
    data.from_pydata([xyz(v) for v in points], [], faces)
    for name in bank:
        data.materials.append(mats[name])
    data.polygons.foreach_set('material_index', slots)
    data.polygons.foreach_set('use_smooth', [True]*len(faces))
    data.validate(verbose=False)
    data.update()
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(data)
    bm.free()
    data.set_sharp_from_angle(angle=1.04)
    if '--preview' not in sys.argv:
        illuminate(data)
    obj = bpy.data.objects.new(label, data)
    bpy.context.collection.objects.link(obj)
    print(label, len(data.loop_triangles), 'triangles /', len(data.materials),
          'finishes', vertices.min(0).round(3), vertices.max(0).round(3), flush=True)
    forms[label] = obj
    bank.clear()


def slab(material, p, a, b, c, r=.004, steps=2):
    """Bevel all twelve edges of a rectangular billet, not only the ends."""
    w, d, h = [np.linalg.norm(q) for q in (a,b,c)]
    u, v, t = unit(a), unit(b), unit(c)
    if np.cross(u,v)@t < 0:
        t = -t
    r = min(.94*min(w,d,h), r)
    corners = ((1,1),(-1,1),(-1,-1),(1,-1))
    rings = []
    for z, k in [(-h,.08),(-h+.26*r,.685),(-h+r,1.),(h-r,1.),(h-.26*r,.685),(h,.08)]:
        row = []
        for i, (sx, sy) in enumerate(corners):
            for j in range(steps+1):
                q = (i+j/steps)*pi*.5
                row.append(p+u*((w-r)*sx+r*k*cos(q))+v*((d-r)*sy+r*k*sin(q))+z*t)
        rings.append(row)
    surface(material, rings, cap=True)


def nut(p, axis, r):
    # Washer, hexagonal head and a slightly rounded striking face.
    lathe(FER, [(-.22*r,1.26*r),(.1*r,1.3*r),(.2*r,1.15*r)], 9, p, axis)
    lathe(BRASS, [(.12*r,r),(.63*r,r),(.79*r,.82*r)], 6, p, axis)


def leaf(base, blade, outward, width, material=FER, vein=True):
    """A pressed lanceolate leaf, midrib standing clear of two rolled edges."""
    d = unit(blade)
    u = unit(np.cross(d, outward))
    n = np.cross(u,d)
    pts = []
    ridge = []
    for t in (0.,.16,.41,.69,.86,1.):
        w = width*(.035 + sin(t*pi)**.79*(1.17-.38*t))
        mid = base+t*blade+n*(width*(.43*sin(t*pi)+.31*t**4)) + .12*w*u*sin(t*tau)
        pts.append([mid+u*(s*w)+n*(w*(.16*(1.-abs(s))+.12*abs(s)**4+.075*s*sin(10*t)))
                    for s in (-1.,-.53,0.,.59,1.)])
        ridge.append(mid+n*w*.17)
    surface(material,pts,closed=False)
    if vein:
        rail(BRASS if material == FER else FER,ridge,[.073*width,.083*width,.069*width,.042*width,.026*width,.01*width],n=5)


def rose(center, face, side, scale=1., layers=11):
    """Individually flared steel petals around a rolled copper heart."""
    n = unit(face)
    e = unit(np.cross(side,n))
    f = np.cross(n,e)
    def orient(a):
        return e*cos(a)+f*sin(a)
    edges = []
    for j in range(layers):
        angle = j*2.399963
        t = (j+.3)/layers
        r = scale*(.012+.061*t)
        strips = []
        for lift in (0.,.47,.86,1.):
            row = []
            for s in np.linspace(-1.,1.,7):
                q = angle+s*(.82-.24*t+.12*lift)+(.31-t*.17)*lift
                curled = max(0.,lift-.72)/.28
                reach = r*(.19+.57*lift+.23*curled + .245*sin(pi*lift))*(1.-.076*s*s)
                height = .052*lift-.019*t*lift-.012*s*s*lift+.006*cos(s*pi*1.35+j)*lift
                row.append(center+n*(height*scale)+orient(q)*reach)
            strips.append(row)
        surface(WINE,strips,closed=False)
        if t>.65:
            edges.append(strips[-1])
    # Each snow curl follows the highest real petal profile.
    edge = A(max(edges, key=lambda row: row[3][1]))
    rail(SNOW, edge[1:-1] + .002*Y, A([.001,.005,.009,.006,.001])*scale,
         n=6,k=1,axis=n,depth=A([.001,.004,.006,.004,.001])*scale)
    jewel(BRASS, center+n*.025*scale, e*.011*scale, f*.011*scale, n*.024*scale, n=8,h=5)
    lathe(FER,[(-.021*scale,.009*scale),(-.003*scale,.034*scale),(.007*scale,.038*scale)],8,center,n)


def batten(y, x, i, back=False):
    # Grain follows Z. A shallow saddle drains the boards to the front.
    angle = (-.144 if back else .021*(i-2))
    p = X*x+Y*y
    across = rot(Z,angle)@(Y if back else X)
    top = rot(Z,angle)@(-X if back else Y)
    half = .046 if back else .0505
    depth = .021 if back else .0225
    slab(WOOD, p, across*half, top*depth, Z*.975, .0057,3)
    for mark in (-.79,.79):
        q = p+Z*mark+top*(depth-.0002)
        lathe(BRASS,[(-.002,.009),(.0007,.009),(.0023,.0075),(.0028,.0031)],9,q,top)
        rail(FER,[q+top*.0027+Z*j for j in (-.005,.005)],.00073,n=5)


def bench_frame():
    for i in range(5):
        batten(.419+.00117*(i-2)**2,.11*(i-2),i)
    for i in range(4):
        batten(.534+.105*i,.246+.0153*i,i,True)
    # Cylindrical return detail on the underside of the cast apron.
    for sign in (-1,1):
        p = X*(sign*.174)
        rail(FER, [p+Z*j+Y*.38 for j in (-.807,.807)], .0145, axis=Y, depth=.012, square=True)
        for k in (-1,1):
            t = Z*k
            rail(FER,[p+t*i+Y*y for i,y in ((.354,.381),(.461,.339),(.571,.262),(.642,.244),
                 (.704,.271),(.71,.31),(.676,.335),(.654,.313),(.673,.30))],
                 [.011,.009,.009,.008,.009,.008,.007,.006,.009],axis=X,k=3,n=7)
            rail(FER,[p+t*.605+Y*.253,p+t*.661+Y*.207,p+t*.756+Y*.156,p+t*.791+Y*.161],
                 [.009,.008,.008,.018],axis=X,k=3,n=7)
        rail(FER,[p+Y*.2+Z*i for i in (-.79,.79)],.012,n=8)
        for end in (-1,1):
            lathe(BRASS,[(.6,.012),(.616,.019),(.633,.019),(.641,.013),(.751,.014),(.79,.025)],10,
                  at=p+Y*.20,d=Z*end)
    for sign in (-1,1):
        side = sign*Z
        at = side*.79
        def arc(points, width, mat=FER, shift=0., **kw):
            rail(mat,[at+shift*side+X*x+Y*y for x,y in points],width,axis=Z,k=3,n=7,**kw)

        slab(FER, at+Y*.386, X*.282, Z*.03, Y*.018, .006,1)
        for k in (-1,1):
            p = at+k*X*.254
            slab(FER,p+Y*.014,X*.057,Z*.049,Y*.019,.006,1)
            lathe(FER,[(.022,.052),(.039,.053),(.046,.044),(.052,.031),(.064,.034),(.074,.022)],
                  n=12,at=p)
            nut(p+Y*.033+X*.039*k+side*.029,Y,.006)
            # Splayed, concave cast legs with a rolled metal shoe.
            arc([(k*.254,.052),(k*.238,.095),(k*.201,.164),(k*.19,.211),(k*.207,.274),
                 (k*.251,.332),(k*.249,.378)],
                [.026,.02,.017,.024,.021,.024,.026],depth=[.029,.026,.021,.024,.019,.022,.03],square=True)
            arc([(k*.208,.184),(k*.165,.163),(k*.136,.114),(k*.093,.091),
                 (k*.063,.109),(k*.069,.134),(k*.091,.135),(k*.09,.119)],
                [.014,.013,.011,.008,.009,.008,.006,.01])
            arc([(k*.236,.315),(k*.179,.335),(k*.119,.33),(k*.089,.29),(k*.096,.256),
                 (k*.135,.245),(k*.153,.267),(k*.134,.285),(k*.123,.273)],
                 [.017,.014,.011,.01,.009,.008,.008,.006,.011])
            arc([(k*.193,.20),(k*.116,.196),(k*.054,.229),(0.,.299),(0.,.364)],
                [.018,.011,.012,.014,.019], square=True, depth=.009)
            nut(at+X*k*.191+Y*.204+side*.023,side,.015)
            leaf(at+side*.012+X*k*.077+Y*.212,X*k*.015+Y*.074,side,.016,BRASS,False)
        # Backrest brackets follow the raked milled slats.
        arc([(.214,.358),(.253,.41),(.267,.505),(.29,.647),(.318,.83),(.323,.91)],
            [.031,.023,.024,.021,.017,.021],square=True,depth=.014)
        arc([(.248,.41),(.329,.492),(.359,.57),(.344,.654),(.303,.728)],
             [.022,.015,.013,.013,.019],square=True,depth=.0087)
        arc([(.324,.87),(.357,.907),(.346,.941),(.317,.946),(.303,.929),(.307,.902)],
            [.017,.012,.01,.009,.009,.013])
        # Each handrail continues below the edge of the seat. Terminate it
        # on the upright instead of letting the ends float above the slats.
        bow = [(-.25,.378),(-.306,.407),(-.328,.487),(-.315,.574),(-.264,.63),
               (-.171,.652),(-.044,.649),(.108,.623),(.244,.587)]
        widths = [.021,.022,.02,.02,.023,.027,.027,.024,.022]
        arc(bow,widths,depth=[.024,.018,.016,.013,.012,.012,.012,.013,.019],square=True)
        arc(bow[2:],.0041,BRASS,.019)
        arc([(-.32,.497),(-.274,.503),(-.222,.553),(-.185,.591),(-.133,.599),
             (-.099,.577),(-.111,.544),(-.142,.54),(-.151,.558),(-.135,.569)],
            [.012,.01,.009,.009,.008,.009,.008,.009,.006,.011])
        arc([(-.112,.648),(-.079,.6),(-.032,.564),(.01,.562),(.071,.594),(.115,.62)],
            [.013,.01,.01,.011,.01,.013])
        leaf(at+side*.013+X*(-.061)+Y*.572,.099*X+.04*Y,side,.021,BRASS)
        nut(at+side*.03-X*.3+Y*.445,side,.014)
        nut(at+side*.029+X*.226+Y*.592,side,.014)
        arc([(-.292,.628),(-.232,.662),(-.161,.672),(-.075,.675),(.058,.653),(.126,.631)],
            [.002,.015,.021,.023,.016,.003],SNOW,depth=[.002,.008,.012,.014,.009,.003])
    finish('Settee')


def windblown(start, direction, width, normal, radius, depth, sections, seed):
    """A tapered cap on the top surface, with a tucked, irregular lip."""
    rng = random.Random(seed)
    rows = []
    profile = [(-.91,-.21),(-.992,.085),(-.96,.417),(-.82,.74),(-.43,.93),(-.057,1.),(.364,.96),(.732,.816),(.92,.56),(.995,.21),(.958,-.16)]
    for i,u in enumerate(steps(sections+5)):
        t = .5-.5*cos(pi*u)
        f = max(0.,1.-(2.*t-1.)**6)
        q = (.042+.958*f**.359) * (1.+.067*sin(t*16.+seed)+.048*rng.uniform(-1,1))
        center = start+t*direction+width*(radius*.086*sin(t*12.-seed))
        height = depth*q*(.89+.14*cos(t*11.+seed))
        rows.append([center+width*(x*radius*q)+normal*(height*v*(1.+.07*rng.uniform(-1.,1.)))
                     for x,v in profile])
    surface(SNOW,rows,cap=True)


def seat_cover(seed):
    rng = random.Random(seed)
    # Two variants. A patch of brushed wood remains visible on the seat.
    for i in range(5):
        x = .11*(i-2)
        y = .419+.00117*(i-2)**2+.0217
        if i==4 or (i==3 and seed==1):
            spans = [(-.973,.972)]
        else:
            gap = .18*seed+.07*sin(2.4*i+seed)
            spans = [(-.97,gap-rng.uniform(.185,.39)),(gap+rng.uniform(.27,.44),.97)]
        for j,(a,b) in enumerate(spans):
            offset = rng.uniform(.002,.047)
            a += offset if a<-.95 else .0
            b -= offset if b>.95 else .0
            windblown(x*X+Z*a+y*Y, Z*(b-a), X, Y, .055, rng.uniform(.015,.031),
                      10+int((b-a)*10),seed*31+i*3+j)
            if i<3 and len(spans)>1:
                z = (b+.037) if j==0 else (a-.037)
                for k in range(3):
                    p = X*(x+rng.uniform(-.041,.041))+Z*(z+rng.uniform(-.035,.035))+Y*y
                    jewel(SNOW,p,X*rng.uniform(.004,.012),Y*rng.uniform(.003,.006),Z*rng.uniform(.009,.021),n=7,h=4)
    windblown(X*.297+Y*.893-Z*.974, Z*1.948, X, Y, .026, .035, 27, seed)
    for i in range(3):
        at = X*(.231+.0153*i)+Y*(.579+.105*i)+Z*rng.uniform(-.96,-.41)
        windblown(at,Z*rng.uniform(.63,1.33), X,Y, .008, .011, 10, i+seed)
    finish('DriftWest' if seed<0 else 'DriftEast')


def pickets():
    # A one-metre bay, repeated in short batches by avenue.gd. The central
    # pair of opposing curls sits on a twisted square, between two uprights.
    lathe(FER,[(-.07,.041),(.093,.042),(.124,.035),(.149,.024),(.765,.024),
          (.781,.033),(.808,.035),(.823,.026),(.866,.026),(.881,.035),(.913,.02),(.981,.002)],8)
    lathe(BRASS,[(.827,.028),(.838,.029),(.843,.026)],8)
    for y in (.22,.78):
        rail(FER,[Y*y,Y*y-Z],.019,axis=X,square=True,depth=.014)
    for j in range(4):
        p = -Z*(.125+.25*j)
        rail(FER, [p+y*Y for y in (.224,.396,.441,.48,.52,.56,.599,.64,.78)],
             .009, axis=X, square=True, twist=[0.,0.,.26,.91,1.56,2.2,2.84,pi,pi])
        lathe(FER,[(.686,.009),(.703,.018),(.738,.01)],7,at=p)
    for j in range(2):
        at = -Z*(.25+.5*j)
        for k in (-1,1):
            p = at+k*Z*.125
            rail(FER,[p+k*X*.0018+k*Z*s+Y*t for s,t in ((-.002,.657),(-.052,.604),(-.105,.516),
                (-.124,.449),(-.102,.378),(-.05,.357),(-.019,.387),(-.021,.426),(-.052,.436),(-.059,.409))],
                [.01,.009,.009,.009,.009,.008,.007,.007,.006,.009],axis=X,n=5,k=2)
            rail(FER,[p+k*Z*s+Y*t for s,t in ((-.006,.242),(-.058,.266),(-.104,.315),(-.122,.451))],.007,n=5,axis=X,k=2)
        ring(FER,at+Y*.696,Z*.048,Y*.065,.007,16,6)
        lathe(BRASS,[(.433,.014),(.447,.019),(.463,.014)],7,at)
        lathe(FER,[(.75,.012),(.758,.016),(.776,.014)],7,at)
    windblown(Y*.792,-Z,X,Y,.023,.023,12,2)
    finish('Railings')


def lantern():
    # Cast plinth with a bolted flange, fluted vase, taper and necking.
    slab(FER,Y*.013,X*.127,Z*.127,Y*.031,.013,1)
    for i in (-1,1):
        for j in (-1,1):
            nut(X*(i*.099)+Z*(j*.099)+Y*.044,Y,.012)
    lathe(FER,[(.032,.121),(.062,.127),(.072,.123),(.078,.106),(.086,.112),
               (.095,.111),(.105,.102),(.172,.102),(.181,.111),(.192,.11),(.204,.091),
               (.214,.088),(.227,.092),(.251,.079),(.281,.066),(.324,.055),(.353,.059),
               (.383,.065),(.391,.073),(.408,.073),(.417,.056),(.44,.053),
               (.448,.057),(.457,.052),(.49,.042),(1.721,.034),
               (1.744,.044),(1.759,.044),(1.769,.038),(1.787,.035),
               (1.796,.047),(1.818,.047),(1.825,.039)],20)
    for h,r in ((.09,.113),(.18,.112),(.401,.074),(.45,.057),(1.807,.051)):
        lathe(BRASS,[(h-.003,r),(h+.002,r+.001),(h+.009,r)],16)
    for angle in angles(10):
        d = X*cos(angle)+Z*sin(angle)
        rail(FER,[Y*h+d*r for h,r in ((.215,.084),(.249,.078),(.298,.059),(.337,.055),(.383,.064))],
            [.004,.011,.007,.005,.002],axis=d,n=6,k=2)
        rail(FER,[d*.039+Y*.487,d*.041+Y*.522,d*.035+Y*1.686,d*.033+Y*1.747],
             [.001,.005,.003,.001],axis=d,n=5)
    slab(FER, Y*.14-X*.102, X*.008, Y*.031,Z*.049,.004,1)
    for i in (-1,1):
        nut(-X*.11+Y*.14+i*Z*.036,-X,.005)
    for j in range(2):
        slab(BRASS,Y*(.131+.016*j)-X*.109,X*.002,Y*.002,Z*.015,.0007,1)

    finish("Pedestal")
    lathe(FER,[(1.819,.038),(1.851,.036),(1.928,.052),(1.96,.053),
               (1.977,.041),(2.035,.051)],20)
    lathe(BRASS,[(1.925,.055),(1.93,.056),(1.937,.055)],16)
    # The upper tulip has six scroll brackets. They bear directly against
    # a stepped drip cup with a fine brass inset below the glass.
    for a in angles(6):
        d = X*cos(a)+Z*sin(a)
        v = np.cross(d,Y)
        pts = [(1.835,.035),(1.852,.059),(1.891,.076),(1.966,.081),(2.009,.095),
               (2.027,.129),(2.017,.152),(1.986,.156),(1.972,.136),(1.993,.128)]
        rail(FER,[Y*h+d*r for h,r in pts],[.009,.01,.011,.009,.008,.008,.007,.006,.006,.009],
             axis=v,k=3,square=True,depth=.006)
        leaf(d*.043+Y*1.917,d*.056+Y*.132,v,.016,BRASS,False)
        stud(BRASS,Y*1.993+d*.127+v*.011,.009,v)
    lathe(FER,[(1.982,.051),(2.005,.074),(2.032,.086),(2.04,.101),(2.057,.115),
               (2.071,.145),(2.078,.143),(2.083,.125),(2.107,.127),(2.122,.117)],12)
    lathe(BRASS,[(2.064,.138),(2.068,.144),(2.075,.146)],12)

    # Opal glass kept in six rebates and a scalloped raised lintel.
    r0, r1, bottom, top = .112,.181,2.101,2.483
    lathe(HONEY,[(bottom,r0),(top,r1)],6)
    for a in angles(6) + pi/6:
        d = X*cos(a)+Z*sin(a)
        v = np.cross(d,Y)
        cross = X*cos(a+pi/6)+Z*sin(a+pi/6)
        across = np.cross(cross,Y)
        p = d*r0+Y*bottom
        end = d*r1+Y*top
        rail(FER,[p,end],.012,axis=v,depth=.015,square=True)
        rail(BRASS,[p+d*.014,end+d*.014],.0032,n=5,axis=v)
        for sign in (-1,1):
            rail(FER,[across*x*sign+Y*y+cross*(.159+.155*(y-top)) for x,y in (
                (.084,2.391),(.056,2.438),(.02,2.461),(.0,2.464))],.005,axis=cross,k=2,n=6)
        stud(BRASS,cross*.158+Y*2.444,.011,cross)
    lathe(FER,[(2.473,.201),(2.493,.208),(2.501,.224),(2.51,.224),(2.518,.209),
               (2.527,.213),(2.537,.231),(2.545,.23),(2.555,.203)],12)
    lathe(BRASS,[(2.519,.214),(2.523,.217),(2.53,.218)],12)
    lathe(FER,[(2.542,.21),(2.557,.214),(2.568,.171),(2.596,.118),(2.643,.069),
               (2.658,.06),(2.667,.067),(2.681,.067),(2.693,.049)],12)
    lathe(SNOW,[(2.547,.219),(2.56,.228),(2.575,.213),(2.59,.17),(2.617,.115),
               (2.66,.067),(2.667,.059)],24)
    lathe(FER,[(2.689,.04),(2.697,.047),(2.704,.046),(2.715,.028),
               (2.751,.038),(2.773,.027),(2.807,.002)],12)
    lathe(BRASS,[(2.704,.043),(2.706,.046),(2.711,.045)],12)
    for a in angles(6):
        d = X*cos(a)+Z*sin(a)
        rail(FER,[Y*h+d*r for h,r in ((2.547,.225),(2.563,.215),(2.592,.132),(2.65,.065))],
            [.009,.008,.006,.003],n=6,k=2)
    finish('Lantern')


def swan_neck():
    """Matching brackets on the four lanterns behind the musician and cup."""
    # The sleeve and the terminal shoe have the same mating diameter.
    lathe(FER,[(1.721,.039),(1.752,.045),(1.799,.052),(1.829,.054),(1.873,.042),
               (1.886,.036),(1.897,.044),(1.917,.044),(1.949,.024),(1.981,.005)],16)
    lathe(BRASS,[(1.89,.044),(1.897,.046),(1.903,.045)],16)
    lathe(FER,[(1.705,.003),(1.735,.017),(1.748,.029),(1.776,.046),
               (1.786,.046),(1.794,.039),(1.821,.042),(1.839,.038)],14,X)
    lathe(BRASS,[(1.782,.045),(1.787,.048),(1.793,.046)],14,X)

    def bar(points, width, material=FER, depth=None, z=0.):
        rail(material,[x*X+y*Y+z*Z for x,y in points],width,axis=Z,k=3,square=True,depth=depth)
    arc = [(0.,1.824),(.074,1.825),(.188,1.843),(.346,1.909),(.458,1.938),(.564,1.937),
           (.728,1.876),(.839,1.807),(.922,1.779),(.998,1.77)]
    bar(arc,[.028,.027,.022,.021,.022,.022,.021,.022,.022,.031],depth=.018)
    for s in (-1,1):
        bar(arc[1:-1],.0035,BRASS,depth=.005,z=.021*s)
    bar([(.023,1.694),(.092,1.706),(.182,1.771),(.255,1.801),(.366,1.798),
         (.523,1.73),(.612,1.708),(.716,1.719),(.747,1.779),(.708,1.819),
         (.668,1.806),(.667,1.774),(.693,1.77)],
        [.021,.016,.013,.012,.013,.012,.011,.01,.009,.009,.008,.006,.009],depth=.008)
    bar([(.082,1.826),(.155,1.769),(.202,1.712),(.206,1.66),(.176,1.634),(.133,1.64),
         (.126,1.669),(.15,1.683),(.165,1.67)],
        [.012,.01,.01,.009,.008,.008,.007,.006,.009],depth=.008)
    bar([(.481,1.928),(.373,1.886),(.361,1.83),(.401,1.797),(.442,1.815),
         (.435,1.846),(.412,1.848)],.008,depth=.006)
    bar([(.699,1.709),(.795,1.707),(.881,1.758),(.91,1.777)],.011,depth=.008)
    lathe(FER,[(1.658,.035),(1.676,.046),(1.694,.047),(1.709,.042)],14)
    lathe(BRASS,[(1.674,.046),(1.682,.048),(1.689,.047)],14)
    for side in (-1,1):
        leaf(X*.526+Y*1.93+side*.021*Z,X*.12-Y*.039,side*Z,.023,BRASS)
        nut(X*.242+Y*1.805+side*Z*.011,side*Z,.012)
        nut(X*.91+Y*1.779+side*Z*.02,side*Z,.011)
    rail(SNOW,[x*X+y*Y for x,y in ((.172,1.858),(.211,1.874),(.318,1.919),(.431,1.954),
         (.544,1.961),(.637,1.937),(.692,1.91))],
         [.002,.017,.024,.027,.027,.017,.002],depth=[.002,.01,.015,.022,.018,.009,.001],axis=Z,k=3,n=8)
    finish('Bracket')


def frame(side, t):
    # The elliptical rise keeps the sight line to the exhibits open.
    a = t*pi*.5
    p = X*side*1.95*cos(a)+Y*(.293+3.038*sin(a))
    along = unit(-X*side*1.95*sin(a)+Y*3.038*cos(a))
    out = unit(X*side*3.038*cos(a)+Y*1.95*sin(a))
    return p, along, out


def arch_point(side, t, offset=0., z=0.):
    p, tangent, n = frame(side,t)
    return p+n*offset+Z*z


def base(side):
    at = X*(1.95*side)
    slab(FER,at+Y*.02,X*.139,Z*.14,Y*.034,.012,1)
    for dx in (-.112,.112):
        for dz in (-.11,.11):
            nut(at+X*dx+Z*dz+Y*.054,Y,.012)
    lathe(FER,[(.048,.128),(.065,.137),(.08,.137),(.087,.128),(.091,.123),(.122,.122),
               (.136,.117),(.151,.106),(.217,.098),(.239,.096),(.258,.105),(.273,.123),
               (.286,.128),(.304,.13),(.31,.117),(.319,.109)],16,at)
    for h,r in ((.1,.125),(.268,.125),(.295,.131)):
        lathe(BRASS,[(h-.003,r),(h+.002,r+.001),(h+.008,r)],16,at)
    for a in angles(10):
        d = X*cos(a)+Z*sin(a)
        rail(FER,[at+d*r+Y*y for r,y in ((.117,.128),(.111,.16),(.103,.203),(.099,.231),(.108,.262))],
             [.003,.009,.012,.007,.003],n=6,k=1,axis=d)
    # A thick tapered socket captures all three bars before they separate.
    for sign in (-1,1):
        p = at+Z*(sign*.078)
        lathe(FER,[(.308,.028),(.347,.031),(.354,.036),(.366,.034),(.38,.026)],12,p)
        lathe(BRASS,[(.354,.037),(.362,.037),(.366,.033)],12,p)


STAYS = [.017,.161,.313,.475,.638,.806,.979]


def arbor():
    for side in (-1,1):
        base(side)
        for z in (-.078,.078):
            rail(FER,[arch_point(side,t,0.,z) for t in steps(72)],.022,n=8,axis=Z,square=True,depth=.021)
            rail(BRASS,[arch_point(side,t,0.,z*1.276) for t in steps(64)],.0046,n=6,axis=Z)
        # Recessed inner string and rolled scrolls connecting its top flange.
        inside = lambda t: -.208 if t>.108 else -.021-.187*(t/.108)**2*(3.-2.*t/.108)
        rail(FER,[arch_point(side,t,inside(t),0.) for t in steps(76)],.016,axis=Z,square=True,depth=.013)
        for j,t in enumerate(STAYS):
            p, tangent, n = frame(side,t)
            # Punched straps, side links and an exposed brass fastener.
            rail(FER,[p-Z*.108,p+Z*.108],.015,depth=.012,axis=tangent,square=True)
            for sign in (-1,1):
                slab(FER,p+Z*(sign*.078),tangent*.024,n*.026,Z*.027,.004,1)
                nut(p+Z*(sign*.106),Z*sign,.011)
            if j:
                rail(FER,[p,p-.208*n],.011,axis=Z,depth=.013,square=True)
                lathe(BRASS,[(-.128,.014),(-.113,.021),(-.09,.021),(-.078,.014)],8,p,n)
                slab(FER,p-.207*n,tangent*.021,n*.018,Z*.021,.003,1)
        # Crossing the depth ties with a twisted bar makes the arch read
        # as open ironwork when seen along the path or from under it.
        for j, (ta,tb) in enumerate(zip(STAYS, STAYS[1:])):
            s = 1 if j%2 else -1
            points = [arch_point(side,ta+(tb-ta)*f,0.,s*.069*(2*f-1.)) for f in steps(16)]
            rail(FER,points,.008,axis=Z,square=True,twist=pi)
            if j==0:
                continue
            def scroll(pts,w,depth=0.):
                rail(FER,[arch_point(side,ta+(tb-ta)*x,h,depth) for x,h in pts],w,
                     axis=Z,k=3,square=True,depth=.006)
            # A rolled flat, gradually tapered into the inner eye.
            scroll([(0.,-.203),(.132,-.197),(.246,-.167),(.43,-.093),(.547,-.036),
                    (.693,-.021),(.792,-.051),(.818,-.116),(.759,-.165),
                    (.679,-.154),(.657,-.118),(.696,-.097),(.726,-.125)],
                   [.012,.012,.011,.01,.009,.009,.009,.008,.007,.0065,.005,.005,.009])
            scroll([(.217,-.164),(.177,-.117),(.21,-.073),(.305,-.065),
                    (.338,-.092),(.313,-.112),(.277,-.098)],
                    [.009,.008,.007,.006,.006,.005,.008])
            scroll([(.768,-.157),(.866,-.155),(.949,-.084),(1.,-.019)],
                     [.008,.008,.009,.012])
        # Taper the snow cap before the steep spring line. The front and
        # rear bars carry separate beads, leaving visible air between them.
        for rear in (-.078,.078):
            ts = .412+.589*steps(44)
            widths = [.002+.029*min(1.,(t-.412)*4.)*(.92+.135*sin(t*53.+side)) for t in ts]
            rail(SNOW,[arch_point(side,t,.025+.003*cos(56*t+rear*13),rear) for t in ts],
                 widths,axis=Z,n=8,depth=np.array(widths)*.76)
        for j in (3,4,5):
            t = STAYS[j]
            p, tangent, n = frame(side,t)
            rail(SNOW,[p+.021*n+z*Z for z in (-.104,-.055,.039,.096)], [.005,.021,.017,.007],
                  axis=tangent,depth=[.004,.012,.013,.005],n=7,k=2)
    finish('Arbor')


def flight():
    # Paired swept wings of iron behind a brass body. The ribs hold
    # their own silhouette from the low camera under the arch.
    for s in (-1,1):
        o = Y*3.18+Z*.122
        def curve(pts,width,mat=FER):
            rail(mat,[o+X*(s*x)+Y*y+Z*(.173*x) for x,y in pts],width,
                 axis=Z,k=3,depth=.0065,square=True)
        curve([(.009,.004),(.091,.133),(.211,.224),(.336,.242),(.363,.195),
               (.334,.108),(.256,.039),(.134,.012),(.011,-.017)],.013)
        curve([(.009,-.017),(.11,.014),(.193,-.014),(.21,-.086),(.161,-.119),
               (.08,-.103),(.008,-.021)],.012)
        curve([(.023,.007),(.072,.041),(.206,.115),(.295,.195),(.322,.244)],.006,BRASS)
        curve([(.021,.002),(.128,.058),(.241,.055),(.276,.09),(.25,.113),(.215,.082)],.006,BRASS)
        curve([(.034,-.01),(.091,-.064),(.164,-.069),(.159,-.035),(.138,-.047)],.006,BRASS)
        curve([(.004,.072),(.043,.13),(.067,.142),(.076,.124),(.058,.12)],.004,BRASS)
        curve([(.075,.118),(.12,.133),(.238,.119)],.006,FER)
        rail(FER,[X*(s*.258)+Y*3.226+Z*.156,X*(s*.281)+Y*3.28+Z*.078],.009,n=7)
    jewel(BRASS,Y*3.19+Z*.132,X*.022,Z*.021,Y*.115,n=10,h=8)
    stud(BRASS,Y*3.281+Z*.141,.026,Z)


def garland(sparse):
    # The climbing rose never floats free of its stem. Vines pass from
    # the outer string to the recessed scrolls and back under each clamp.
    for s in (-1,1):
        def runner(t):
            r = sin(38.*t+.9*s)
            return arch_point(s,t,-.079+.102*r,.068+.036*cos(19.*t+.5*s))
        ts = .012+.903*steps(109)
        rail(FER,[runner(t) for t in ts],.006+.006*(1.-ts),axis=Z,n=7)
        rail(FER,[s*1.95*X+Z*.048+Y*.29,runner(ts[0]),runner(ts[1])],[.019,.012,.011],axis=Z,n=7,k=2)
        sites = [.085,.189,.287,.398,.531,.638,.743,.852]
        blossoms = (2,5) if sparse else (1,3,6)
        for j,t in enumerate(sites):
            t += s*(.011 if j%2 else -.008)
            p, tangent, n = frame(s,t)
            stem = runner(t)
            sign = 1 if j%3!=1 else -1
            q = stem+n*.054*sign+.089*tangent+.023*Z
            tip = q+.068*tangent+n*.081*sign+.025*Z
            rail(FER,[stem,q,tip],[.007,.005,.0035],axis=Z,n=6,k=3)
            leaf(q, -.049*tangent+sign*n*.116+.009*Z, Z, .032, FER)
            leaf(tip, .077*tangent+.074*n*sign, Z, .023, BRASS,False)
            leaf(stem, -.092*n*sign+.139*tangent, Z, .031, FER)
            rail(FER,[stem,stem-.036*n*sign+.053*tangent, stem-.056*n*sign+.096*tangent],
                 [.006,.004,.002],axis=Z,n=5,k=2)
            if j in blossoms:
                face = unit(Z-.233*Y+.195*n*sign)
                scale = .96+.16*sin(j+s)
                center = q+.024*Z+.057*tangent
                rose(center, face,tangent,scale)
                rail(FER,[q,center-.015*face,center],[.006,.007,.008],n=7,k=2)
            elif j in (0,4,7):
                jewel(WINE,tip+tangent*.026,n*.021,Z*.02,tangent*.04,8,5)
        for t in (.11,.26,.41,.56,.71,.86):
            p = runner(t)
            rail(FER,[p,arch_point(s,t,-.01,.077)],.006,n=6)
    if sparse:
        flight()
    else:
        o = Y*3.205+Z*.131
        ring(FER, o, X*.159,Y*.157,.014,38,8)
        ring(BRASS, o+Z*.015, X*.148,Y*.15,.005,36,6)
        for a in angles(8):
            d = X*cos(a)+Y*sin(a)
            leaf(o+.05*d,d*.102,Z,.028,BRASS,False)
        for s in (-1,1):
            rail(FER,[Y*3.308+X*.105*s+Z*.066,o+X*.106*s+Y*.106],.014,n=7)
            rail(FER,[o+X*.08*s-Y*.132,Y*3.108+X*.086*s],.012,n=7)
        rail(FER,[Y*3.114,Y*3.313],.014,n=7)
        rail(FER,[Y*3.205,o],.022,n=9)
        rose(o+.011*Z,unit(Z-.22*Y),Y,1.36,layers=15)
    finish('Flights' if sparse else 'Ramblers')


def export():
    path = (STUDY if '--preview' in sys.argv else RESULT) / 'Rosarium.glb'
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_animations=False,
        export_normals=True,export_yup=True,export_texcoords=True,export_materials='EXPORT')


def studies():
    grey()
    views = [
        ('arm',('Pedestal','Lantern','Bracket'),(1.476,2.218,2.115),(.514,2.125,0.),2.016,(945,746)),
        ('bench',('Settee','DriftEast'),(-2.41,1.3,1.875),(0.,.489,0.),2.453,(1100,682)),
        ('end',('Settee',),(-.732,.421,2.215),(-.024,.461,.728),1.201,(760,840)),
        ('lamp',('Lantern','Pedestal'),(-1.07,2.151,1.269),(0.,2.326,0.),1.291,(716,840)),
        ('foot',('Pedestal',),(-.806,.469,.702),(0.,.235,0.),.683,(740,680)),
        ('rail',('Railings',),(-1.733,.703,.117),(0.,.49,-.50),1.277,(837,683)),
        ('gate',('Arbor','Ramblers'),(-1.069,1.758,5.121),(0.,1.703,0.),5.302,(1080,860)),
        ('gate2',('Arbor','Flights'),(-1.111,1.418,5.121),(0.,1.703,0.),5.302,(1080,860)),
        ('vine',('Arbor','Ramblers'),(.8,2.017,1.411),(1.72,1.438,0.),1.362,(790,895)),
        ('rose',('Arbor','Ramblers'),(-.435,2.538,1.637),(0.,3.169,0.),1.198,(820,655))]
    for key, keep, eye, aim, width, resolution in views:
        if '--only' in sys.argv and key not in sys.argv:
            continue
        if not all(name in forms for name in keep):
            continue
        for tag,obj in forms.items():
            obj.hide_render=tag not in keep
        forms['Lantern'].location.x = 1. if key=='arm' else 0.
        shot(key, A(eye), A(aim), width, resolution, samples=4)


if __name__ == '__main__':
    bench_frame()
    seat_cover(-1)
    seat_cover(1)
    lantern()
    swan_neck()
    pickets()
    arbor()
    garland(False)
    garland(True)
    export()
    if '--study' in sys.argv:
        studies()
