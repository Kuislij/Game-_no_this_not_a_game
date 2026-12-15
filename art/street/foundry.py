"""Blender 4.5: opera exterior castings and timber. All dimensions in metres.
blender -t 3 -b -noaudio --factory-startup --python art/street/foundry.py -- --clay
"""
import bpy
import sys
import random
from math import sin, cos, pi, tau, sqrt, exp
from mathutils.noise import noise
from pathlib import Path
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree

BASE = Path(__file__).resolve().parents[2]
ART = BASE / "memory" / "opera" / "street"
REV = BASE / "build" / "street"
REV.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
X, Y, Z, O = [V(t) for t in ((1,0,0),(0,1,0),(0,0,1),(0,0,0))]
IRON, GOLD, POWDER, OPAL, OAK = range(5)
MATERIALS = {}
for k,label in ((IRON,'Wrought'),(POWDER,'Flurry'),(OPAL,'Opal'),(OAK,'Timber')):
    m = bpy.data.materials.new(name=label)
    m.diffuse_color={IRON:(.08,.12,.14,1), POWDER:(.76,.81,.88,1),
        OPAL:(1,.71,.36,1), OAK:(.5,.19,.09,1)}[k]
    MATERIALS[k]=m
def unit(t):
    return cos(t)*X + sin(t)*Y

def basis(n):
    a=Z if abs(n.z)<.75 else Y
    u=a.cross(n).normalized()
    return u,n.cross(u)

def knots(points,steps):
    # Centred tangents avoid hard kinks where a scroll leaves a bracket.
    points = [V(p) for p in points]
    out=[]
    for i in range(len(points)-1):
        a,b,c,d=points[max(0,i-1)], points[i], points[i+1], points[min(i+2,len(points)-1)]
        for j in range(steps):
            t=j/steps
            out.append(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t))
    return out+[points[-1]]

def rounded(w,h,b,steps=2):
    b=min(w*.499,h*.499,b)
    return [(x*(w/2-b)+b*cos((i+j/steps)*pi*.5),y*(h/2-b)+b*sin((i+j/steps)*pi*.5))
        for i,(x,y) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))) for j in range(steps+1)]

class Foundry:
    def __init__(self,name):
        self.name=name
        self.v=[]
        self.tint=[]
        self.f=[]
        self.kind=[]
        self.uv=[]
        self.trim=.14

    def add(self,p,m,wear=None):
        self.tint.append((self.trim if wear is None else wear, int(m==GOLD)))
        self.v.append(p)
        return len(self.v)-1

    def face(self,idx,m,uv=None):
        self.f.append(idx)
        self.kind.append(IRON if m==GOLD else m)
        if uv is None:
            # Consistent world-scale UVs also give the importer a tangent space.
            a,b,c = (self.v[j] for j in idx[:3])
            norm=(b-a).cross(c-a)
            u,v = (X,Z) if abs(norm.y)>max(abs(norm.z),abs(norm.x)) else ((Y,Z) if abs(norm.x)>abs(norm.z) else (X,Y))
            uv = [(self.v[i].dot(u),self.v[i].dot(v)) for i in idx]
        self.uv.extend(uv)

    def skin(self,rings,m,caps=True):
        if caps:
            self.face(rings[0][::-1],m)
        for a,b in zip(rings,rings[1:]):
            for i in range(len(a)):
                self.face([a[i-1],a[i],b[i],b[i-1]],m)
        if caps:
            self.face(rings[-1],m)

    def lathe(self,p,profile,m=IRON,n=16,axis=Z,phase=0,flutes=0):
        """Axial station, radius, optional rubbed edge strength."""
        a,b=basis(axis)
        rows=[]
        for h,r,*wear in profile:
            ring=[]
            for j in range(n):
                t=phase+j*tau/n
                k=1 if not flutes else 1+.067*cos(t*flutes)
                ring.append(self.add(p+axis*h+k*r*(a*cos(t)+b*sin(t)),m,wear[0] if wear else None))
            rows.append(ring)
        self.skin(rows,m)

    def bead(self,p,r,m=IRON,n=10,s=6,axis=Z,h=None):
        h=h or r
        self.lathe(p,[(h*sin(j*pi/s),r*cos(j*pi/s),.25+.57*cos(j*pi/s)) for j in range(1-s//2,s//2)],m,n,axis)

    def slab(self,p,w,d,h,b=.004,m=IRON,axis=Z,up=Y,steps=2):
        u=up.cross(axis).normalized()
        v=axis.cross(u)
        r=min(b,h*.33,d*.24,w*.24)
        rings=[]
        for z,off,wear in ((-h/2,r*.92,.55),(-h/2+r*.31,r*.29,.97),(-h/2+r,0,.68),
                            (h/2-r,0,.63),(h/2-r*.31,r*.29,.97),(h/2,r*.92,.51)):
            ring=rounded(w-2*off,d-2*off,b-off,steps)
            rings.append([self.add(p+x*u+y*v+z*axis,m,wear) for x,y in ring])
        self.skin(rings,m)

    def sweep(self,pts,r,m=IRON,n=7,s=3,normal=None,height=1,strip=False):
        pts=knots(pts,s) if s>1 else pts
        if isinstance(r,list):
            sizes=[q.x for q in knots([V((w,0,0)) for w in r],s)] if s>1 else r
        else:
            sizes=[r]*len(pts)
        rings=[]
        for i,p in enumerate(pts):
            t=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
            a=(normal-t*normal.dot(t)).normalized() if normal is not None else basis(t)[0]
            b=t.cross(a)
            if normal is None: normal=a
            w=sizes[i]
            section=rounded(2*w,2*w*height,w*.31,1) if strip else [(w*cos(j*tau/n),w*height*sin(j*tau/n)) for j in range(n)]
            rings.append([self.add(p+a*x+b*y,m,.49 if abs(y)<.27*w else .21) for x,y in section])
        self.skin(rings,m)

    def pin(self,p,u,r):
        self.lathe(p,[(-.18*r,1.37*r),(.12*r,1.4*r,.69),(.19*r,1.23*r),(.22*r,.77*r)],IRON,10,u)
        self.lathe(p,[(.13*r,.9*r),(.65*r,.9*r,.56),(.83*r,.79*r,.98)],GOLD,6,u)

    def finish(self):
        mesh=bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.v,[],self.f)
        mesh.update()
        slots=sorted(set(self.kind))
        for k in slots:
            mesh.materials.append(MATERIALS[k])
        for i,f in enumerate(mesh.polygons):
            f.material_index=slots.index(self.kind[i])
            f.use_smooth=True
        mesh.set_sharp_from_angle(angle=1.48 if self.name in ("Rime","Snowbank","SnowFan") else .77)
        layer=mesh.uv_layers.new(name='Surface')
        for loop,uv in zip(layer.data,self.uv):
            loop.uv=uv
        attr=mesh.color_attributes.new(name="Finish",type='BYTE_COLOR',domain="POINT")
        mesh.color_attributes.active_color=attr
        # Hemispheric contact visibility, stored separately from edge wear and exposed brass.
        rays=0 if '--draft' in sys.argv or '--preview' in sys.argv else (6 if self.name in ('Snowbank','Rime','Coppice') or self.name.startswith('Avenue') else 18)
        sampling=[]
        for i in range(rays):
            z=sqrt((i+.5)/rays)
            sampling.append((sqrt(1-z*z)*cos(i*2.39996),sqrt(1-z*z)*sin(i*2.39996),z))
        tree=BVHTree.FromPolygons(self.v,self.f)
        for i,(p,(wear,gilt)) in enumerate(zip(self.v,self.tint)):
            n=mesh.vertices[i].normal
            u,v=basis(n)
            start=p+n*.0011
            occlusion=0
            for x,y,z in sampling:
                hit=tree.ray_cast(start,u*x+v*y+n*z,.25)[3]
                if hit is not None: occlusion+=(1-hit*4)**1.5
            attr.data[i].color=(1-occlusion/max(1,rays),min(1,max(.0,wear)),gilt,1)
        obj=bpy.data.objects.new(self.name,mesh)
        bpy.context.scene.collection.objects.link(obj)
        print(self.name, len(mesh.loop_triangles),'triangles',len(self.v),'points',flush=True)
        return obj


def spindle(g):
    # Square mounting flange, four anchor bolts, stepped cast base, faceted access hatch.
    g.slab(Z*.024,.401,.401,.064,.021)
    for i in range(4):
        t=i*tau/4+pi/4
        g.pin(unit(t)*.235+Z*.056,Z,.018)
    g.lathe(O,[(.040,.202),(.068,.206,.49),(.079,.199,.81),(.086,.181),(.108,.18),
               (.118,.189,.65),(.137,.192),(.15,.182,.66),(.244,.181),(.26,.177),
               (.28,.158),(.294,.154),(.302,.163,.54),(.315,.161),(.329,.147)],n=24,phase=pi/24)
    g.lathe(O,[(.145,.187),(.15,.188,.84),(.158,.186)],GOLD,n=24)
    g.lathe(O,[(.309,.149),(.324,.153),(.344,.144),(.405,.124),(.51,.095),(.656,.078),
               (.82,.069),(.861,.070),(.87,.094),(.884,.096,.76),(.91,.068)],n=40,flutes=10)
    for i in range(10):
        n=unit(i*tau/10)
        g.sweep([n*.139+Z*.337,n*.102+Z*.453,n*.082+Z*.573,n*.073+Z*.73,n*.067+Z*.85],
                [.017,.015,.011,.008,.003],IRON,n=6,s=2,normal=n,height=.73)
    g.slab(-Y*.18+Z*.207,.11,.086,.016,.006,axis=-Y,up=Z)
    for z in (.188,.207,.226):
        g.slab(-Y*.19+Z*z,.05,.01,.006,.0017,axis=-Y,up=Z,steps=1)
    for sx in (-1,1):
        g.pin(-Y*.187+Z*.207+X*.041*sx,-Y,.0075)
    g.lathe(O,[(.895,.064),(.912,.073),(.94,.094,.36),(.959,.099),(.985,.097),
        (1.012,.079,.55),(1.024,.059),(1.032,.059),(1.043,.069,.67),(1.058,.064),
        (1.067,.056),(1.104,.052),(2.785,.046),(2.802,.068,.59),(2.816,.072),
        (2.839,.059),(2.848,.058),(2.863,.074,.73),(2.895,.078),(3.001,.069),
        (3.071,.074),(3.172,.057),(3.184,.069,.75),(3.21,.061),
        (3.24,.050),(3.39,.046),(3.52,.038),(3.609,.036),(3.617,.051,.77),
        (3.628,.052),(3.638,.039),(3.91,.034),(3.971,.05),(4.007,.056)],n=20)
    g.lathe(O,[(.953,.098),(.957,.101,.69),(.968,.101,.92),(.972,.098)],GOLD,n=20)
    for z,r in ((1.075,.055),(2.82,.070),(3.09,.076),(3.20,.069),(3.641,.043),(3.903,.041)):
        g.lathe(O,[(z,r),(z+.008,r+.002,.88),(z+.015,r)],GOLD,n=16)
    # A thin uneven drift where the cast foot meets frozen granite.
    for i in range(4):
        f=unit(i*tau/4)
        l=Z.cross(f)
        g.sweep([f*(.195+.012*cos(j*2.35))+l*(j*.037-.185)+Z*(.061+.003*sin(j*.8)) for j in range(11)],
                [.002,.007,.024,.02,.018,.011,.01,.015,.023,.006,.002],POWDER,s=2,n=7,normal=Z,height=1.5)

def bracket(g,d):
    t=Z.cross(d)
    def line(points,r,m=IRON,side=0,strip=False,s=3,n=7,h=1):
        g.sweep([d*x+t*side+Z*z for x,z in points],r,m,n,s,t,h,strip)
    # Cast arm and raised rib. The scrolls return to bear on the stem below the drip cup.
    main=[(.016,2.966),(.108,3.027),(.187,3.124),(.265,3.162),(.37,3.15),
          (.44,3.096),(.507,3.076),(.553,3.09),(.571,3.15),(.571,3.192)]
    line(main,[.036,.033,.031,.032,.029,.026,.024,.025,.032,.037],strip=True,h=1.26)
    for side in (-.03,.03):
        line(main[:6],[.006,.008,.008,.009,.006,.003],GOLD,side=side,n=5)
    line([(.036,2.854),(.128,2.88),(.203,2.96),(.265,3.041),(.318,3.072),(.38,3.045),
          (.39,2.985),(.345,2.952),(.302,2.962),(.295,2.993),(.321,3.004)],
         [.026,.02,.018,.018,.016,.014,.013,.011,.009,.008,.013],h=.84)
    line([(.05,3.056),(.124,3.044),(.237,2.965),(.351,2.93),(.433,2.979),(.452,3.043),(.439,3.103)],
         [.018,.017,.013,.012,.014,.017,.024],strip=True,h=.80)
    line([(.071,2.841),(.112,2.808),(.176,2.817),(.189,2.857),(.167,2.876),(.146,2.86)],
        [.013,.012,.01,.009,.008,.014])
    line([(.023,3.478),(.093,3.257),(.171,3.19),(.249,3.185),(.301,3.226),
          (.285,3.266),(.246,3.273),(.226,3.239),(.245,3.219)],
        [.017,.014,.012,.012,.014,.012,.009,.008,.013],strip=True,h=.8)
    line([(.032,3.369),(.088,3.243),(.129,3.169),(.198,3.132)],[.01,.012,.016,.018],h=.83)
    line([(.03,3.592),(.065,3.66),(.111,3.68),(.133,3.654),(.12,3.637)],
        [.014,.013,.009,.009,.012])
    g.bead(d*.325+Z*3.003,.018,GOLD,n=8)
    g.bead(d*.246+Z*3.218,.014,GOLD,n=8)
    g.bead(d*.151+Z*2.86,.016,GOLD,n=8)
    for side in (-1,1):
        g.pin(d*.266+t*.031*side+Z*3.162,side*t,.014)
    line([(.324,3.182),(.352,3.193),(.403,3.175),(.459,3.13),(.501,3.11)],
        [.007,.026,.028,.022,.008],POWDER,h=.57)
    line([(.066,2.884),(.107,2.898),(.154,2.931),(.18,2.95)],
        [.004,.017,.012,.003],POWDER,h=.61)
    g.lathe(d*.571,[(3.105,.056),(3.127,.074),(3.14,.097,.87),(3.153,.093),
        (3.16,.057),(3.184,.046),(3.205,.052),(3.222,.065,.75),(3.237,.039),
        (3.26,.051),(3.279,.044),(3.316,.043),(3.341,.069)],n=12)
    g.lathe(d*.571,[(3.216,.061),(3.224,.073,.93),(3.234,.069)],GOLD,n=12)

def lantern(g,p,seed):
    # Six individual inset opal panes, rebated muntins, projecting rain lip and vented cap.
    rng=random.Random(seed)
    g.lathe(p,[(-.095,.043),(-.081,.059),(-.066,.064),(-.061,.088,.78),
            (-.042,.105),(-.031,.126),(-.019,.133,.81),(-.004,.132),(.003,.128),(.011,.132)],n=12)
    g.lathe(p,[(-.012,.134),(-.003,.136,.79),(.003,.133)],GOLD,n=12)
    g.lathe(p,[(.388,.211),(.404,.223),(.412,.252,.69),(.424,.263),(.438,.263,.56),
        (.443,.232),(.452,.231),(.461,.276,.84),(.477,.276),(.489,.255),
        (.518,.176),(.548,.089),(.556,.065)],n=6)
    g.lathe(p,[(.428,.262),(.433,.266,.83),(.441,.263)],GOLD,n=6)
    g.lathe(p,[(.538,.062),(.555,.059),(.574,.072),(.597,.089,.37),
         (.608,.091),(.613,.099,.89),(.621,.095),(.643,.040),(.657,.022)],n=8)
    g.lathe(p,[(.646,.023),(.656,.030,.62),(.677,.018),(.721,.004)],GOLD,n=10)
    for i in range(6):
        d,l=unit(i*tau/6),unit((i+1)*tau/6)
        g.face([g.add(p+v*r+Z*z,OPAL) for v,r,z in ((d,.124,.002),(l,.124,.002),
             (l,.224,.403),(d,.224,.403))],OPAL,[(0,1),(1,1),(1,0),(0,0)])
        side=Z.cross(d)
        g.sweep([p+d*.124-Z*.015,p+d*.231+Z*.419],[.014,.018],IRON,s=1,normal=side,height=1.11,strip=True)
        g.sweep([p+d*.138+Z*.012,p+d*.245+Z*.402],[.0035,.0045],GOLD,s=1,normal=side,n=6)
        g.sweep([p+d*.272+Z*.475,p+d*.061+Z*.553],[.008,.005],IRON,s=1,n=6,normal=side)
        g.pin(p+d*.238+Z*.4,d,.011)
        # Curved bronze fillets inside the top of each window.
        mid=(d+l)*.5
        g.sweep([p+d*.212+Z*.32,p+(.87*d+.13*l)*.221+Z*.376,
             p+mid*.234+Z*.397,p+(.87*l+.13*d)*.221+Z*.376,p+l*.212+Z*.32],
             [.008,.006,.006,.006,.008],IRON,n=5,s=2,normal=mid.normalized())
    # Wind coats the leeward roof facets and spills over the eaves in places.
    ring=[]
    row=[]
    for i in range(30):
        d,l=unit((i//5)*tau/6),unit((i//5+1)*tau/6)
        row.append((d.lerp(l,(i%5)/5),.004*cos(i*.61+seed)+rng.uniform(-.004,.004)))
    for r,z,sag in ((.274,.467,.6),(.278,.479,1.),(.263,.495,1.),(.17,.528,1.),(.081,.557,.39),(.046,.558,0)):
        ring.append([g.add(p+d*(r+f*sag)+Z*(z+f*sag),POWDER) for d,f in row])
    g.skin(ring,POWDER,False)
    g.lathe(p,[(.622,.082),(.631,.079),(.642,.054),(.653,.019)],POWDER,n=10)

def lamp():
    g=Foundry('Bouquet')
    spindle(g)
    for i in range(4):
        direction=unit(pi/4+tau*i/4)
        bracket(g,direction)
        lantern(g,direction*.571+Z*3.361,i)
    lantern(g,Z*4.014,7)
    return g.finish()


def lyre(g,p,x,z,scale):
    # Repeated lyre foundry pattern. x,z lie in the casting plane.
    front=x.cross(z)
    def curve(points,r,m=IRON,height=1):
        widths=[w*scale for w in r] if isinstance(r,list) else r*scale
        g.sweep([p+scale*(x*a+z*b) for a,b in points],widths,m,s=3,n=6,normal=front,height=height)
    for k in (-1,1):
        curve([(0,-.099),(.058*k,-.087),(.086*k,-.057),(.09*k,-.016),(.066*k,.038),
               (.065*k,.07),(.086*k,.086),(.105*k,.074),(.102*k,.058),(.091*k,.055)],
            [.016,.014,.011,.009,.009,.013,.012,.008,.006,.008],GOLD,height=.72)
        g.bead(p+scale*(.093*k*x+.058*z),.009*scale,GOLD,n=7)
    for h,l,w in ((.05,.079,.0065),(-.079,.062,.007),(-.106,.054,.009)):
        curve([(-l,h),(l,h)],w,GOLD)
    for j in range(-2,3):
        curve([(j*.015,-.079),(j*.019,.049)],.0027,GOLD)

def shoe(g,s,t):
    # Flared foot and cast vase. Physical contact follows the square shader's AO pivots.
    p=X*(s*.723)+Y*(t*.26)
    g.slab(p+Z*.012,.127,.144,.034,.011)
    g.lathe(p,[(.025,.062),(.038,.062,.61),(.047,.054),(.055,.041),(.068,.041),
        (.074,.048),(.083,.048,.8),(.09,.036),(.12,.03),(.155,.027),(.175,.025),
        (.194,.027),(.216,.033),(.24,.041),(.257,.042),(.268,.036),(.277,.03),
        (.291,.025),(.301,.026),(.309,.036,.69),(.318,.035),(.34,.032),
        (.348,.049),(.364,.054),(.393,.055)],n=14)
    for z,r in ((.079,.049),(.297,.032),(.363,.055)):
        g.lathe(p,[(z,r),(z+.006,r+.002,.89),(z+.011,r)],GOLD,n=14)
    for side in (-1,1):
        g.pin(p+Z*.028+X*.043*side+Y*.05*t,Z,.008)
    for a in range(7):
        d=unit(a*tau/7)
        g.sweep([p+Z*.166+d*.025,p+Z*.212+d*.033,p+Z*.241+d*.041,p+Z*.257+d*.04],
            [.0015,.005,.006,.003],GOLD,s=2,n=5,normal=d)
    g.sweep([p+X*(s*.047)+Y*y+Z*z for y,z in ((-.061,.028),(-.035,.037),(.005,.031),(.047,.035),(.064,.029))],
        [.012,.017,.014,.022,.009],POWDER,s=2,n=7,normal=Z,height=1.6)

def armrest(g,s):
    p=X*(s*.805)
    side=X*s
    def line(points,w,m=IRON,n=9,h=1,sided=.0):
        g.sweep([p+side*sided+Y*y+Z*z for y,z in points],w,m,n=n,s=3,normal=X,height=h)
    g.slab(X*(s*.723)+Z*.37,.109,.639,.039,.011)
    g.slab(p+Z*.375,.073,.624,.03,.008)
    for t in (-1,1):
        g.slab(p-side*.035+Z*.358+Y*t*.23,.174,.075,.035,.01)
        g.pin(p+side*.039+Z*.365+Y*.226*t,side,.013)
    trace=[(-.246,.366),(-.326,.372),(-.347,.435),(-.319,.514),(-.221,.57),
          (-.117,.606),(0,.615),(.117,.606),(.221,.57),(.319,.514),(.347,.435),(.326,.372),(.246,.366)]
    # Each casting wraps below and over the seat. The centre remains clear for the jump.
    line(trace,[.022,.024,.022,.022,.026,.031,.034,.031,.026,.022,.022,.024,.022],h=.74)
    for t in (-1,1):
        line([(t*.236,.55),(t*.197,.545),(t*.168,.517),(t*.172,.491),(t*.19,.488),(t*.197,.501)],
             [.015,.012,.009,.007,.006,.008],GOLD,n=7)
        line([(y*t,z) for y,z in ((.255,.16),(.171,.224),(.101,.287),(.057,.312),
                (0,.312),(-.036,.283),(-.019,.247),(.006,.251),(.011,.269))],
            [.022,.017,.015,.013,.012,.009,.008,.007,.011],sided=-.079)
        line([(y*t,z) for y,z in ((.259,.304),(.196,.271),(.125,.218),(.053,.151),
              (.007,.139),(-.031,.16),(-.017,.189),(.005,.184))],
            [.017,.015,.013,.011,.01,.009,.007,.009],sided=-.079)
        g.pin(p-side*.061+Y*t*.17+Z*.236,side,.013)
    seg=knots([Y*y+Z*z for y,z in trace],3)
    sizes=knots([(w,0,0) for w in (.022,.024,.022,.022,.026,.031,.034,.031,.026,.022,.022,.024,.022)],3)
    for edge in (-1,1):
        g.sweep([p+seg[i]+X*edge*sizes[i].x for i in range(6,len(seg)-6)],.0046,GOLD,s=1,n=6,normal=X,height=.86)
    line([(-.245,.571),(-.198,.607),(-.13,.626),(-.064,.64),(.024,.644),(.11,.633),(.146,.622)],
          [.002,.018,.026,.031,.029,.018,.004],POWDER,n=9,h=.57)
    for end in (-1,1):
        mount=p+Y*end*.345+Z*.426
        g.slab(mount,.076,.067,.041,.009,axis=Y*end,up=Z)
        g.lathe(mount,[(.018,.027),(.023,.026,.51),(.026,.02,.76),(.0265,.013)],GOLD,n=10,axis=Y*end)
        g.pin(mount+Y*end*.026,Y*end,.012)

def settee():
    g=Foundry('Settee')
    # Centre of the separate game snow skin is at .480. Planks meet it at .464.
    for i in range(6):
        p=Y*(i-2.5)*.11+Z*.426
        g.slab(p,1.86,.103,.076,.008,OAK,steps=3)
        for t in (-1,1):
            g.lathe(p+X*t*.723,[(.036,.012),(.039,.012),(.041,.009)],GOLD,n=9)
            g.slab(p+X*t*.723+Z*.041,.012,.002,.001,.00038,IRON,steps=1)
    for s in (-1,1):
        for t in (-1,1):
            shoe(g,s,t)
        armrest(g,s)
    for d in (-1,1):
        y=Y*d*.26
        g.slab(y+Z*.361,1.445,.061,.057,.007)
        g.slab(y+Z*.374+Y*d*.03,1.452,.008,.009,.002,GOLD,steps=1)
        g.slab(y+Z*.339+Y*d*.029,1.46,.008,.007,.0015,GOLD,steps=1)
        g.sweep([y+X*k*.724+Z*.21 for k in (-1,1)],.014,n=10,s=1)
        lyre(g,y+Y*d*.017+Z*.259,X,Z,.78)
        for k in (-1,1):
            def arc(path,r,material=IRON):
                g.sweep([y+X*x*k+Z*z for x,z in path],r,material,n=7,s=3,normal=Y,height=.94)
            arc([(.034,.338),(.133,.275),(.252,.211),(.384,.185),(.507,.203),
                (.591,.276),(.67,.326),(.731,.337)],[.016,.013,.012,.011,.012,.014,.017,.019])
            arc([(.225,.335),(.274,.282),(.335,.247),(.423,.238),(.509,.261),(.519,.299),
                 (.486,.317),(.458,.301),(.465,.286)],[.014,.012,.01,.009,.011,.01,.008,.007,.01])
            arc([(.679,.196),(.64,.219),(.637,.249),(.662,.258),(.679,.247),(.67,.232)],
                [.013,.012,.009,.009,.007,.011])
            arc([(.116,.205),(.124,.244),(.109,.277),(.079,.302)],[.009,.008,.007,.008])
            for px in (.163,.384,.587):
                g.pin(y+Y*d*.031+X*px*k+Z*.357,Y*d,.013)
            g.bead(y+X*.492*k+Z*.21,.019,GOLD,n=8)
            # Ferrules on the stretcher, seated against the turned legs.
            g.lathe(y+Z*.21,[(.584,.014),(.604,.017),(.62,.022),(.647,.023),(.673,.019),(.718,.019)],
                    n=9,axis=X*k)
            g.lathe(y+Z*.21,[(.621,.024),(.63,.026,.8),(.639,.024)],GOLD,n=10,axis=X*k)
    return g.finish()

def backrest():
    g=Foundry('Backrest')
    # Optional back, only used beyond the railings.
    up=(Y*.21+Z).normalized()
    for i in range(4):
        p=Y*.304+Z*.531+up*(i*.105)
        g.slab(p,1.84,.045,.096,.008,OAK,axis=up,up=Y)
        for k in (-1,1):
            g.pin(p+X*.725*k-Y*.024,-Y,.009)
    for k in (-1,1):
        g.sweep([X*.723*k+Y*y+Z*z for y,z in ((.233,.269),(.291,.359),(.339,.535),(.374,.713),(.411,.904))],
                [.023,.033,.025,.021,.024],IRON,n=9,s=3,normal=X)
    g.sweep([X*(-.918+j*.102)+Y*.37+Z*(.916+.005*sin(j*2.7)) for j in range(19)],
            [.013]+[.032+.007*sin(j*2.7) for j in range(17)]+[.018],POWDER,n=8,s=2,normal=Y,height=.7)
    for i in range(6):
        g.sweep([X*(-.918+j*.102)+Y*(i-2.5)*.11+Z*(.463+.004*cos(j*2.61+i)) for j in range(19)],
            [.023]+[.061+.009*sin(j*.91+i*1.41) for j in range(17)]+[.029],POWDER,n=9,s=2,normal=Y,height=.32)
    return g.finish()


def bollard():
    g=Foundry('Pillar')
    g.slab(Z*.033,.161,.161,.073,.011)
    g.lathe(O,[(.048,.078),(.091,.077),(.113,.066),(.148,.058),(.158,.065,.66),
               (.178,.066),(.187,.051),(.232,.044),(.772,.041),(.785,.056),
               (.804,.061,.57),(.821,.06),(.836,.049),(.873,.048),(.884,.061),
               (.90,.063,.76),(.912,.039),(.94,.032),(.954,.048)],n=12)
    g.lathe(O,[(.168,.067),(.176,.068,.8),(.183,.062)],GOLD,n=12)
    g.lathe(O,[(.804,.061),(.811,.063,.87),(.82,.061)],GOLD,n=12)
    g.lathe(O,[(.94,.041),(.958,.061),(.976,.067),(.998,.061),(1.033,.039),(1.064,.014),(1.073,.003)],
            GOLD,n=10)
    for i in range(8):
        d=unit(i*tau/8)
        g.sweep([d*.046+Z*.939,d*.059+Z*.955,d*.072+Z*.986], [.007,.012,.003],IRON,n=6,s=2,normal=d)
    g.lathe(X*.003,[(.986,.067),(1.003,.071),(1.025,.058),(1.051,.039),(1.08,.015),(1.082,.006)],POWDER,n=14)
    for k in (-1,1):
        g.pin(Y*.047*k+Z*.85,Y*k,.015)
    return g.finish()

def railing():
    g=Foundry('Overture')
    mid=X*.915
    for z,b in ((.203,.022),(.783,.023),(.852,.029)):
        g.sweep([X*.027+Z*z,X*1.803+Z*z],b,IRON,normal=Y,strip=True,height=1.1,s=1)
    g.sweep([X*(.037+j*.0732)+Z*(.886+.003*sin(j*.998)) for j in range(25)],
            [.014]+[.028+.007*sin(j*.58+1.97)+.004*cos(j*2.7) for j in range(23)]+[.017],
            POWDER,n=9,s=2,normal=Y,height=.58)
    for s in (-1,1):
        for j in range(4):
            px=mid+s*(.295+j*.161)*X
            g.sweep([px+Z*.218,px+Z*.848],.011,IRON,s=1,normal=Y,strip=True)
            g.lathe(px,[(.438,.014),(.472,.039),(.502,.023),(.536,.014)],GOLD,n=5)
            g.lathe(px,[(.211,.022),(.234,.023),(.252,.013)],n=7)
            g.lathe(px,[(.743,.013),(.76,.024),(.78,.023)],n=7)
            g.bead(px+Z*.819,.02,IRON,n=7)
        for j in range(3):
            p=mid+s*(.3755+j*.161)*X
            for z,k in ((.761,-1),(.217,1)):
                g.sweep([p+cos(i*pi/12)*.081*X+Z*(z+k*sin(i*pi/12)*.146) for i in range(13)],
                        .0085,IRON,n=6,s=1,normal=Y)
        p=mid+X*.296*s
        for z,k in ((.76,-1),(.226,1)):
            pts=[(.302,0),(.244,.093),(.164,.127),(.123,.091),(.128,.047),(.166,.04),(.175,.074)]
            g.sweep([mid+X*s*a+Z*(z+k*b) for a,b in pts],[.014,.011,.01,.009,.008,.007,.009],
                    IRON,n=6,s=2,normal=Y)
        g.sweep([mid+X*.243*s*sin(j*pi/21)+Z*(.491+.27*cos(j*pi/21)) for j in range(22)],
                .014,IRON,n=8,s=1,normal=Y,height=.72)
        for z in (.208,.785,.853):
            g.pin(X*(.915+s*.838)+Y*.023+Z*z,Y,.011)
    # Suspension lugs carry the brass motif within the oval frame.
    for z1,z2 in ((.215,.31),(.59,.786)):
        g.sweep([mid+Z*z1,mid+Z*z2],.011,IRON,s=1,n=7)
    for k in (-1,1):
        g.sweep([mid+X*k*x+Z*z for x,z in ((0,.717),(.036,.693),(.054,.648),(.076,.624),(.113,.6))],
                [.01,.009,.008,.007,.01],IRON,n=6,s=2,normal=Y)
    g.lathe(mid,[(.661,.012),(.699,.025),(.715,.017),(.734,.011)],GOLD,n=7)
    lyre(g,mid+Z*.498,X,Z,1.98)
    return g.finish()

def smooth(a,b,t):
    t=min(1.,max(.0,(t-a)/(b-a)))
    return t*t*(3.-2*t)

def variation(x,y,scale,phase=0.):
    return noise(V((scale*x,scale*y,phase)),noise_basis='PERLIN_NEW')

def pad():
    # The snow used to be a flat plane bent in the vertex shader. These are
    # actual swept and compacted volumes. A level patch supports all four paws.
    g=Foundry('Rime')
    rows=[]
    for j in range(59):
        y=(j/58-.5)*.636
        row=[]
        for i in range(157):
            x=(i/156-.5)*1.842
            a=variation(x,y,6.1,2.1)
            b=variation(x,y,18.3,1.8)
            c=variation(x,y,59.31,.86)
            rim=min(.921-abs(x),.318-abs(y))
            foot=smooth(.268,.163,abs(x))*smooth(.296,.24,abs(y))
            contour=smooth(.0,.038,rim)
            curl=sin(x*14.1+y*17.84)+.4*sin(x*39.13-y*26.15)
            # Uneven marks left by two visitors, and a lip pushed against the back.
            left=sqrt(((x+.444+y*.116)/.289)**2+((y+.061)/.273)**2)
            right=sqrt(((x-.433-y*.228)/.221)**2+((y+.175)/.281)**2)
            mark=min(left,right)+.139*a+.093*b+.051*c+.036*curl
            erased=smooth(.801,1.206,mark)
            lip=smooth(.96,1.207,mark)*smooth(1.46,1.181,mark)
            ridge=smooth(.13,.25,y)*smooth(.32,.259,y)
            grain=.007*a+.0031*b+.0021*c+.0018*curl
            slot=abs((y/.11+.5)%1.-.5)
            t=(.017+.008*lip+.008*ridge+.005*abs(x)+grain-.005*smooth(.022,.0,slot))*erased
            t+=.009*smooth(.94,.59,abs(x))*smooth(.51,.68,abs(x))*(.5+.5*a)
            h=.455+.006*contour+t*contour
            h=h*(1.-foot)+.48*foot
            offset=(.002*b+.003*c+.003*a)*(1.-contour)
            row.append(g.add(V((x+offset,y-offset*.63,h)),POWDER,1.-erased))
        rows.append(row)
    for a,b in zip(rows,rows[1:]):
        for i in range(1,len(a)):
            ids=[a[i-1],a[i],b[i],b[i-1]]
            if max(g.v[k].z for k in ids)>.4627:
                g.face(ids,POWDER)
    # Snow at the front edge breaks into little clumps where the sweep stopped.
    for j,(x,w) in enumerate(((-.719,.071),(.828,.037))):
        path=[]
        widths=[]
        for i in range(12):
            t=i/11
            s=x+w*(t*2-1)
            profile=sin(t*pi)**.66
            path.append(V((s,-.309-.004*profile+.003*cos(j*2.7+t*4),.463+.004*sin(s*41.433)+.004*profile)))
            widths.append(.003+profile*(.015+.003*sin(j*9.39+t*14.1)))
        g.sweep(path,widths,POWDER,n=8,s=1,normal=Y,height=.75)
    return g.finish()

def bank():
    # One continuous drift follows the line of all sixteen bays. The sinuous
    # windward edge rolls into the lower terrain, with short, harder plough ridges.
    g=Foundry('Snowbank')
    rows=[]
    for i in range(457):
        x=-.397+i/456*30.12
        taper=smooth(-.397,.24,x)*smooth(29.723,29.046,x)
        a=variation(x,0.,.824,2.156)
        b=variation(x,0.,2.97,1.08)
        c=variation(x,0.,.291,3.8)
        crest=.218+.16*a+.073*b+.086*sin(x*1.35)
        half=.67+.29*c+.16*a+.08*b
        core=.27+.107*c+.09*variation(x,0.,1.43,4.23)
        post=smooth(.352,.04,abs((x+.915)%1.83-.915))
        roots=max(exp(-((x-r)/.84)**2) for r in (2.88,12.82,23.61,26.84))
        lamp=exp(-((x-19.64)/.43)**2)
        row=[]
        for j in range(26):
            d=(j/25*2-1)
            y=crest+d*(half+.129*roots)
            drape=variation(x,y,3.09,.13)
            packed=variation(x,y,6.3,2.157)
            coarse=variation(x,y,1.75,7.27)
            curl=.035*packed+.055*drape+.036*coarse
            leeward=smooth(-.67,.20,d)*smooth(.941,.354,d)
            solid=core+.038*post+.10*roots-.067*lamp+curl
            spread=(1-d*d)**1.17
            plough=exp(-((d-.516-.22*drape)/.171)**2)
            h=taper*((solid+.038*leeward)*spread+(.039+.04*packed)*plough)
            h-=.023+.026*(1.-spread)
            row.append(g.add(V((x+.011*drape,y+.018*packed,h)),POWDER))
        rows.append(row)
    for a,b in zip(rows,rows[1:]):
        for j in range(1,len(a)):
            g.face([a[j-1],b[j-1],b[j],a[j]],POWDER)
    return g.finish()

def roots():
    # Raised snow caught by the bark and roots, also used at distant trees.
    g=Foundry('SnowFan')
    rings=[]
    for j in range(10):
        d=j/9
        row=[]
        for i in range(24):
            t=tau*i/24
            r=(.69*(1.-d)+.1)*(1.+.118*cos(3*t)+.087*sin(7*t+1.6))
            x=r*cos(t)
            y=r*sin(t)
            h=.208*d**.78-.037+.026*variation(x,y,6.,.41)+.016*sin(4*t+2.6*d)
            row.append(g.add(V((x,y,h)),POWDER))
        rings.append(row)
    g.skin(rings,POWDER,False)
    return g.finish()

def clay(objects):
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.device='CPU'
    scene.cycles.samples=6 if '--draft' in sys.argv else 24
    scene.cycles.max_bounces=3
    scene.cycles.use_denoising=True
    scene.render.resolution_x=1920
    scene.render.resolution_y=1080
    scene.render.resolution_percentage=60 if '--draft' in sys.argv else 100
    scene.render.image_settings.file_format='PNG'
    world=scene.world=bpy.data.worlds.new('Studio')
    world.color=(.16,.16,.16)
    scene.view_settings.look="AgX - Medium High Contrast"
    matte=bpy.data.materials.new(name='Plaster')
    matte.diffuse_color=(.39,.39,.39,1)
    matte.roughness=.55
    for obj in objects.values():
        for slot in obj.material_slots:
            slot.material=matte
    backdrop=bpy.data.materials.new(name="Paper")
    backdrop.diffuse_color=(.13,.13,.13,1)
    bpy.ops.mesh.primitive_plane_add(size=70,location=(0,0,-.004))
    bpy.context.object.data.materials.append(backdrop)
    bpy.ops.mesh.primitive_plane_add(size=70,location=(0,6,0),rotation=(pi/2,0,0))
    bpy.context.object.data.materials.append(backdrop)
    bpy.ops.object.camera_add()
    cam=bpy.context.object
    scene.camera=cam
    def look(obj,eye,where):
        obj.location=V(eye)
        obj.rotation_euler=(V(where)-V(eye)).to_track_quat('-Z','Y').to_euler()
    for pos,power,size in (((-3,-2,6),590,2.1),((3,2,6),590,1.95),((1,-4,1.8),48,2.8)):
        bpy.ops.object.light_add(type='AREA')
        obj=bpy.context.object
        obj.data.energy=power
        obj.data.size=size
        look(obj,pos,(0,0,1.7))
    views=[
        ('settee',['Settee'],(2.07,-3.22,1.09),(0,0,.32),56),
        ('lamp',['Bouquet'],(1.48,-4.75,3.49),(0,0,3.76),43),
        ('rail',['Overture','Pillar','Snowbank'],(2.23,-3.61,1.22),(.91,0,.53),53),
        ('foot',['Bouquet'],(.92,-1.64,.52),(0,0,.553),26),
        ('seat',['Settee','Rime'],(.01,-2.61,1.36),(.0,0,.32),43),
        ('slats',['Settee'],(1.45,-1.18,.812),(.64,0,.414),54),
        ('full',['Bouquet'],(1.3,-8.77,1.58),(0,0,2.34),33)]
    other=objects['Pillar'].copy()
    scene.collection.objects.link(other)
    other.location=X*1.83
    for name,ids,eye,focus,fov in views:
        if '--only' in sys.argv and name not in sys.argv:continue
        for key,obj in objects.items():
            obj.hide_render=key not in ids
        other.hide_render='Pillar' not in ids
        cam.data.lens=fov
        look(cam,eye,focus)
        scene.render.filepath=str(REV / ('clay_'+name+'.png'))
        bpy.ops.render.render(write_still=True)

if __name__=='__main__':
    items=[lamp(),settee(),backrest(),bollard(),railing(),bank(),pad(),roots()]
    objects={obj.name:obj for obj in items}
    path=REV/'ironwork.glb'
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_animations=False,
        export_normals=True,export_yup=True,export_texcoords=True,
        export_vertex_color='ACTIVE',export_materials='EXPORT')
    if '--draft' not in sys.argv and '--preview' not in sys.argv:
        path.replace(ART/path.name)
    if '--clay' in sys.argv:
        clay(objects)
