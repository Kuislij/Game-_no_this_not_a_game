"""Donbass Opera. Blender 4.5, metric drawings in Godot (x, elevation, projection).
python art/architecture/lettering.py  # needs fonttools and skia-pathops
blender -b --factory-startup -noaudio -t 3 -P art/architecture/facade.py -- install
Use -- draft clay all for a CPU-only check without installing assets.
"""
import bpy
import bmesh
import os
import sys
import random
from collections import defaultdict
from math import sin, cos, sqrt, pi, tau
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree

root = Path(__file__).resolve().parents[2]
out = root / 'build/architecture'
out.mkdir(parents=True, exist_ok=True)
target = root / 'memory/opera/architecture'
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.unit_settings.system = 'METRIC'
rnd = random.Random(190641)
palette = {
    'Lime':'deccae', 'Cream':'efdfc3', 'Carved':'fff8e9', 'Pale':'c0c9bb',
    'Recess':'796956','Joint':'807669', 'Shade':'a09282','Ice':'edf6ff',
    'Glaze':'4f5b69', 'Amber':'e9b468', 'Opal':'ffecbc', 'Bronze':'bf965b',
    'Walnut':'51332b', 'Slate':'34514d', 'Granite':'78534d','Iron':'24302d',
    'Satin':'aa7945','Inner':'232024', 'Rail':'58776f',
    'Cold':'3f5265','Honey':'dfa554','Tea':'996941'
}
blocks = defaultdict(lambda:[[],[],[]])
variation = defaultdict(list)
region = 'Body'
side = 0

def mesh(k, v, f, smooth=False):
    vs, fs, ss = blocks[region, k]
    a = len(vs)
    if k in ('Pale','Lime'):
        u,z,d=v[0]
        hue=.5+.415*sin(u*75.561-z*210.34+d*7.18)
        variation[region,k].extend([hue]*len(v))
    if side:
        vs.extend((side*(22+d), x+.01, y) for x,y,d in v)
    else:
        vs.extend((x, -d, y) for x,y,d in v)
    if smooth:
        ss.extend(range(len(fs),len(fs)+len(f)))
    fs.extend([[a+i for i in face] for face in f])

def loft(k, sections, ends=True, smooth=False):
    n = len(sections[0])
    faces = []
    for j in range(len(sections)-1):
        for i in range(n):
            a = n*j+i
            b = n*j+(i+1)%n
            faces.append((a,b,b+n,a+n))
    if ends:
        a = (len(sections)-1)*n
        faces.extend([tuple(reversed(range(n))),tuple(range(a,a+n))])
    mesh(k, [v for ring in sections for v in ring], faces, smooth)

def rect(x,y,d,w,h,b=0):
    a,c=w/2,h/2
    if not b:
        return [(x-a,y-c,d),(x+a,y-c,d),(x+a,y+c,d),(x-a,y+c,d)]
    return [(x+u,y+v,d) for u,v in ((-a+b,-c),(a-b,-c),(a,-c+b),(a,c-b),
                                    (a-b,c),(-a+b,c),(-a,c-b),(-a,-c+b))]

def block(k,x,y,d,w,h,t=.14,b=.008):
    b = min(b,h*.17,w*.17,t*.32)
    rings = [rect(x,y,d-t,w,h,b),rect(x,y,d-b,w,h,b)]
    if b: rings.append(rect(x,y,d,w-1.6*b,h-1.6*b,b*.54))
    loft(k,rings)

def casing(k,x,y,d,w,h,profile):
    # The four sides meet on real mitres. First and last rings close inside the stone.
    rings = [rect(x,y,d+depth,w+2*inc,h+2*inc) for inc,depth in profile]
    n = len(rings)
    mesh(k,[p for row in rings for p in row],
         [(4*i+j,4*i+(j+1)%4,4*((i+1)%n)+(j+1)%4,4*((i+1)%n)+j)
          for i in range(n) for j in range(4)])

architrave = [(0,-.076),(0,.021),(.009,.029),(.021,.031),(.027,.025),(.028,.016),
    (.053,.017),(.069,.024),(.084,.041),(.093,.047),(.106,.047),(.114,.042),
    (.114,.031),(.129,.031),(.134,.039),(.134,.059),(.141,.066),(.162,.066),
    (.169,.061),(.169,-.079)]
step = [(0,-.069),(0,.02),(.017,.041),(.036,.04),(.036,.021),(.088,.022),
        (.118,.052),(.146,.052),(.153,.042),(.153,-.086)]
ovolo = [(0,-.027),(0,.009),(.007,.018),(.013,.021),(.017,.02),(.02,.015),
         (.02,.009),(.035,.008),(.04,.023),(.053,.03),(.061,.03),(.066,.026),
         (.066,-.031)]

def frame(k,x,y,d,w,h,s=1,profile=step):
    casing(k,x,y,d,w,h,[(a*s,q*s) for a,q in profile])

def belt(k,x,y,d,w,profile,tail=.21,mitre=.52):
    rings=[]
    for h,e in profile:
        a=w/2+e*mitre
        rings.append([(x-a,y+h,d-tail),(x+a,y+h,d-tail),(x+a,y+h,d+e),(x-a,y+h,d+e)])
    loft(k,rings)

def pilaster(k,x,y,d,w,h,profile):
    # profile is ordered left arris to centre, mirror to right
    section=[(x-w/2+u,d+q) for u,q in profile]
    section += [(2*x-u,q) for u,q in reversed(section)]
    loft(k,[[(u,y+s*h*.5,q) for u,q in section] for s in (-1,1)])

def lathe(k,x,y,d,profile,n=20):
    loft(k,[[(x+cos(i*tau/n)*r,y+h,d+sin(i*tau/n)*r) for i in range(n)]
            for h,r in profile],True,True)

def disc(k,x,y,d,profile,n=16):
    loft(k,[[(x+r*cos(tau*i/n),y+r*sin(tau*i/n),d+q) for i in range(n)]
            for q,r in profile],True,True)

def arch(k,x,y,profile,n=32,a=0,b=pi):
    loft(k,[[(x+r*cos(t),y+r*sin(t),d) for r,d in profile]
            for t in (a+(b-a)*i/n for i in range(n+1))])

def tube(k,points,r,n=7):
    points=list(map(Vector,points))
    w=Vector((.12,.11,1))
    rings=[]
    for i,p in enumerate(points):
        tan=(points[min(i+1,len(points)-1)]-points[max(i-1,0)]).normalized()
        u=tan.cross(w).normalized()
        w=u.cross(tan).normalized()
        t=r[i] if isinstance(r,list) else r
        rings.append([p+t*(cos(j*tau/n)*u+sin(j*tau/n)*w) for j in range(n)])
    loft(k,rings,True,True)

def snow(x,y,d,w,t,h,detail=12):
    # An asymmetrical load, thinning at both ends and blowing past the copper edge.
    sections=[]
    for i in range(detail+1):
        f=i/detail
        z=h*min(1,.17+min(f,1-f)*10)*(.86+.14*cos(f*21)+.16*rnd.random())
        u=x+w*(f-.5)
        front=d+rnd.uniform(-.13,.14)*h
        sections.append([(u,y+a*z,front-t*v) for a,v in [
            (-.08,.04),(.17,.0),(.53,.07),(.84,.24),(1,.54),(.92,.9),(.5,1),(-.08,1)]])
    loft('Ice',sections,True,True)

def urn(x,y,d,r,k='Carved',n=16):
    disc(k,x,y,d,[(-.3*r,.75*r),(0,r),(.34*r,.94*r),(.62*r,.71*r),(.85*r,.31*r)],n)

def foliate(x,y,d,h,w,angle=0,k='Carved',detail=10):
    # Lobed, cupped leaf with a rolled central rib and deep lateral folds.
    sections=[]
    for i in range(detail+1):
        t=i/detail
        a=w*(.04+sin(pi*t)**.65*(.74+.23*sin(5*pi*t)+.18*t))
        q=d+h*(.07*t+.127*t**4)
        section=[]
        for u,v in ((-1,0),(-.63,.32),(-.39,.18),(0,.63),(.39,.18),(.63,.32),(1,0),(0,-.35)):
            b=h*(t-.055*abs(u)*sin(pi*t)-.036*t**10)
            section.append((x+a*u*cos(angle)+b*sin(angle),y-a*u*sin(angle)+b*cos(angle),q+v*a))
        sections.append(section)
    loft(k,sections,True,True)

def anthemion(x,y,d,s,k='Carved'):
    for i in range(-3,4):
        foliate(x,y,d,s*(.94-.087*abs(i)),s*.092,i*.39,k)
    urn(x,y,d+.07*s,.125*s,k)

def scroll(x,y,d,r,sign=1,ang=0,k='Carved'):
    pts=[]
    for j in range(28):
        t=ang-j*.319
        q=r*(1-j/31)
        pts.append((x+sign*q*cos(t),y+q*sin(t),d+.12*q))
    tube(k,pts,[r*(.205-.113*i/27) for i in range(28)],7)

def petals(x,y,d,r,n=8,k='Carved'):
    for j in range(n): foliate(x,y,d,r,r*.18,j*tau/n,k,6)
    urn(x,y,d+.11*r,.28*r,k)


def opening(x,y,w,h):
    return x-w/2,x+w/2,y-h/2,y+h/2


aging=random.Random(38491)
def ashlar(k,x,y,d,w,h,t,b,g):
    # Small spalls are cut in the arrises, preserving the flat bearing surface
    # and a recessed mortar bed behind the open parts of each joint.
    if min(w,h)<.164:
        block(k,x,y,d,w,h,t,b)
        return
    b=min(w*.066,h*.071,b)
    block('Joint',x,y,d-b-.014,w+g-.001,h+g-.001,t,0)
    corners=rect(x,y,d,w,h,b*1.3)
    rear=[]
    edges=[]
    fronts=[]
    facing=[(0,1),(-.74,.74),(-1,0),(-.74,-.74),
            (0,-1),(.74,-.74),(1,0),(.74,.74)]
    for i,p in enumerate(corners):
        q=corners[(i+1)%len(corners)]
        n=1 if i%2 else max(4,int(((w if i in (0,4) else h)+.01)*14))
        worn=aging.random()<.58
        centre=aging.uniform(1,n-1)
        for j in range(n):
            t0=j/n
            u=p[0]+(q[0]-p[0])*t0
            v=p[1]+(q[1]-p[1])*t0
            nx,ny=facing[i]
            chip=.001*aging.random()
            if worn and 0<j<n:
                chip+=aging.uniform(.007,.026)*max(0,1-abs(j-centre)/1.77)**2
            cut=b*.66+chip
            rear.append((u,v,d-t))
            edges.append((u+nx*.003,v+ny*.003,d-b-.61*chip))
            if j==0:
                px,py=facing[(i-1)%8]
                nx,ny=nx+px,ny+py
                cut*=.59
            fronts.append((u+nx*cut,v+ny*cut,d))
    loft(k,[rear,edges,fronts])

def quoin(sign):
    # One stone per course turns the corner, without a vertical seam.
    for j in range(7):
        y=.587+j*.515
        rings=[]
        for h,e in ((.006,.017),(.016,.006),(.024,0),(.488,0),(.499,.006),(.508,.016)):
            u=.17-e
            q=.194-e
            rings.append([(sign*(22+a),y+h,b) for a,b in (
                (-.377+e,-.408+e),(-.377+e,q-.019),(-.359+e,q),
                (u-.042,q),(u-.014,q-.009),(u,q-.031),(u,-.379+e),(u-.017,-.408+e))])
        loft('Cream',rings)
    block('Recess',sign*21.893,2.382,.161,.466,3.586,.545,.006)

def stone_wall(k,x0,x1,y0,y1,d,rows,pitch,holes=(),block_depth=.25,gap=.014,bevel=.012):
    # Lay in stretcher bond. Keep the bed joint across the full course, cutting
    # individual stones around the reveals instead of placing trim over a wall.
    for j in range(rows):
        bottom = y0+(y1-y0)*j/rows
        top = y0+(y1-y0)*(j+1)/rows
        x = x0
        while x<x1-.01:
            end = x+pitch*(.5 if x==x0 and j%2 else 1)
            if x1-end<.235: end=x1
            rest = [(x,end,bottom,top)]
            for a,b,c,e in holes:
                rem=[]
                for l,r,z,u in rest:
                    if b<=l or a>=r or e<=z or c>=u:
                        rem.append((l,r,z,u))
                    else:
                        if l<a: rem.append((l,a,z,u))
                        if b<r: rem.append((b,r,z,u))
                        if c>z: rem.append((max(a,l),min(b,r),z,c))
                        if e<u: rem.append((max(a,l),min(b,r),e,u))
                rest=rem
            for l,r,z,u in rest:
                if r-l>gap+.008 and u-z>gap+.008:
                    args=(k,(l+r)/2,(z+u)/2,d+rnd.uniform(-.0038,.0038),
                          r-l-gap,u-z-gap,block_depth,bevel)
                    if (side==1 and l<11.2 and z<6.45) or (side==0 and l>18.6 and z<4.2):
                        ashlar(*args,gap)
                    else:
                        block(*args)
            x=end

def drip(x,y,d,w,lip,deep=False):
    # Cavetto under a sloping lead flashing with a folded return.
    belt('Carved',x,y-.134,d,w-.16,[(0,.018),(.019,.032),(.027,.059),(.033,.06),
        (.057,.035),(.064,.041),(.093,.093),(.098,.121),(.13,.129)])
    belt('Slate',x,y-.037,d,w,[(0,lip-.012),(.007,lip+.002),(.016,lip+.007),
         (.022,lip),(.036,lip-.002),(.046,lip-.138)],.14,.056)
    snow(x,y+.002,d+lip+.002,w-.007,.132,.026,22 if deep else 7)

def pivot(x,y,d,sign):
    # Swaged knuckles, domed caps, visible slotted screws on the leaf.
    block('Satin',x+sign*.026,y,d,.072,.126,.016,.004)
    for h in [-.073,-.025,.023]:
        lathe('Bronze',x,y+h,d,[(0,.012),(.005,.016),(.042,.016),(.046,.012)],12)
    for h in [-.049,.049]:
        disc('Bronze',x+sign*.046,y+h,d,[(0,.009),(.004,.009),(.006,.006)],10)
        block('Inner',x+sign*.046,y+h,d+.0062,.009,.0016,.001,0)
    for h in [-1,1]:
        lathe('Bronze',x,y+.074*h,d,[(0,.013),(.005*h,.019),(.010*h,.019),
                        (.014*h,.012),(.024*h,.006)],12)

def latch(x,y,d,sign):
    block('Satin',x,y,d,.043,.157,.012,.005)
    for h in (-.084,.084):
        disc('Satin',x,y+h,d,[(-.012,.013),(0,.021),(.003,.019)],12)
        urn(x,y+h,d+.002,.006,'Bronze',10)
    disc('Bronze',x,y,d,[(-.007,.021),(.008,.025),(.013,.014),(.03,.012)],16)
    tube('Bronze',[(x+sign*u,y+v,d+q) for u,v,q in
        [(0,0,.026),(0,0,.041),(.009,-.002,.054),(.022,-.005,.059),
         (.047,-.019,.063),(.102,-.019,.068),(.131,-.011,.062)]],
         [.012,.014,.011,.011,.018,.016,.004],12)

def grille(x,y,d,w,h,near=False):
    # Low transom guard. A single arch springs between every pair of pickets.
    count = max(3,round(w/.191))
    spacing = w/count
    for j in range(count+1):
        a = x+(j-count*.5)*spacing
        lathe('Iron',a,y,d,[(0,.009),(.031,.009),(.036,.015),(.053,.015),
                  (.062,.009),(h-.022,.009),(h-.021,.015),(h,.015)],8)
        if j==count: break
        c=a+spacing/2
        path=[(c+spacing*.43*cos(i*pi/12),y+h*.66+.085*sin(i*pi/12),d) for i in range(13)]
        tube('Rail',[(a+.013,y+.011,d)]+path[::-1]+[(a+spacing-.013,y+.011,d)],.008,6)
        if near:
            disc('Bronze',c,y+h*.63,d,[(-.012,.019),(.007,.024),(.018,.014)],12)
            lathe('Iron',c,y,d,[(.012,.013),(.027,.016),(.042,.013),(.059,.01)],10)
            for s in (-1,1):
                tube('Iron',[(c,y+.038,d),(c+s*.012,y+.091,d),(c+s*.019,y+.127,d),
                     (c+s*.032,y+.144,d),(c+s*.044,y+.151,d),(c+s*.041,y+.159,d),
                     (c+s*.024,y+.192,d),(c,y+h*.63,d)],.006,7)
    for h0 in (0,h):
        block('Iron',x,y+h0,d+.014,w+.055,.027,.039,.005)
        block('Bronze',x,y+h0+.014,d+.013,w+.063,.008,.042,.003)
    if near:
        snow(x,y+h+.021,d+.021,w,.037,.019,19)
        for s in (-1,1):
            # Return the rails into two anchor plates instead of terminating
            # them in front of the glazing. Cast sockets sit above the sill.
            u=x+s*(w*.5-.004)
            block('Iron',u+s*.037,y+h-.029,d-.063,.105,.108,.104,.005)
            block('Rail',u,y+h,d+.008,.049,.043,.108,.006)
            disc('Bronze',u+s*.053,y+h-.038,d-.061,[(-.008,.022),(.006,.021),(.021,.017)],6)
            block('Slate',u,y-.027,d+.013,.067,.042,.063,.007)
            block('Bronze',u,y-.049,d+.014,.079,.011,.078,.003)
        for j in (1,count-1):
            u=x+(j-count*.5)*spacing
            tube('Iron',[(u,y+.057,d),(u,y+.053,d+.044),(u,y+.024,d+.062),
                 (u,y-.053,d+.062)],.011,9)
            block('Bronze',u,y-.051,d+.087,.059,.013,.052,.004)

def window(x,y,d,w,h,light='Cold',detail=0,guard=False):
    # The glazing is behind the plane of the masonry. The sill, stop beads,
    # bronze sash stays and counter-rebate of the hinged leaves are distinct.
    detail = max(0,detail)
    glass=d-.155
    block('Inner',x,y,glass-.024,w+.096,h+.1,.071,.004)
    block(light,x,y,glass,w-.071,h-.062,.016,0)
    casing('Cream',x,y,d,w,h,[(0,-.215),(0,-.045),(.025,.003),(.057,.014),
                                     (.077,.012),(.089,.003),(.089,-.203)])
    frame('Carved',x,y,d,w+.099,h+.099,.64 if not detail else .84,architrave if detail else step)
    frame('Walnut',x,y,glass+.031,w-.161,h-.162,1.34,ovolo if detail else
          [(0,-.04),(0,.018),(.017,.027),(.067,.029),(.067,-.051)])
    y_bar=y+h*.171
    block('Walnut',x,y,glass+.084,.083,h-.122,.102,.008)
    block('Walnut',x,y_bar,glass+.088,w-.087,.084,.099,.009)
    if detail:
        for dy in (-.039,.02,.036):
            block('Satin' if dy==.02 else 'Walnut',x,y_bar+dy,glass+.099,w-.14,
                  .006 if dy==.02 else .011,.021,.002)
        for s in (-1,1):
            u=x+s*(w-.084)/4
            leaf=(w-.386)/2
            for low,high in ((y-.5*h+.072,y_bar-.035),(y_bar+.035,y+.5*h-.072)):
                cy=(low+high)*.5
                ch=high-low-.11
                frame('Walnut',u,cy,glass+.049,leaf,ch,.91,ovolo)
                frame('Satin',u,cy,glass+.032,leaf-.019,ch-.019,.35,step[:2]+[(.026,.018),(.026,-.036)])
                if detail>=2:
                    frame('Walnut',u,cy,glass+.014,leaf-.048,ch-.048,.267,ovolo)
        block('Bronze',x,y,glass+.09,.009,h-.143,.018,.003)
        if detail>=2:
            for s in (-1,1):
                for z in (-.5*h+.303,-.11,.5*h-.257):
                    pivot(x+s*(w/2-.078),y+z,glass+.095,-s)
                latch(x+s*.077,y-.41,glass+.094,s)
    if detail>=2 and side:
        # The snow and icicles are generated by the existing ledge system.
        belt('Carved',x,y-h*.5-.135,d,w+.113,
            [(0,.001),(.024,.023),(.038,.062),(.058,.112),(.072,.112),(.093,.088),
             (.098,.124),(.106,.151),(.127,.151)])
        belt('Slate',x,y-h*.5-.02,d,w+.305,
             [(0,.202),(.007,.215),(.023,.216),(.031,.19),(.036,-.006)],.165,.17)
    else:
        drip(x,y-h*.5-.015,d,w+.355,.201,detail>0)
    if guard: grille(x,y-h*.5+.047,d+.108,w-.012,.385,detail>=2)

def crown(x,y,d,w,scale=1,brackets=False):
    stem=[(0,.019),(.019,.041),(.041,.045),(.054,.029),(.126,.031),(.164,.093),
          (.177,.111),(.193,.115),(.197,.145),(.246,.149),(.254,.127)]
    belt('Carved',x,y,d,w,[(h*scale,e*scale) for h,e in stem])
    snow(x,y+.255*scale,d+.138*scale,w+.085*scale,.11*scale,.044*scale)
    if brackets:
        for s in (-1,1):
            u=x+s*(w*.5-.168)
            block('Cream',u,y-.185,d+.086,.176,.392,.11)
            for q in (-.061,.061):
                tube('Carved',[(u+q,y+a,d+b) for a,b in
                    [(-.35,.061),(-.28,.092),(-.2,.087),(-.108,.163),(-.071,.175),(-.02,.148)]],
                    [.014,.026,.034,.049,.043,.061],9)
            foliate(u,y-.31,d+.11,.224,.059)

def jamb(x,y,d,w,h):
    # Vertical flutes terminate in rounded run-outs. Fascia, annulets and weathered foot.
    pilaster('Cream',x,y,d,w,h,[(0,-.123),(0,.02),(.012,.036),(.031,.044),
        (.044,.037),(.044,.018),(.056,.026),(.066,.035)])
    for i in (-1,0,1):
        q=x+i*.044
        lathe('Carved',q,y,d+.034,[(-h*.46,.004),(-h*.453,.016),
            (-h*.439,.019),(h*.414,.019),(h*.427,.017),(h*.437,.008)],10)
    belt('Carved',x,y-.5*h,d,w+.018,[(0,.059),(.033,.071),(.062,.072),(.067,.053),
        (.103,.045),(.12,.044),(.143,.079),(.173,.084),(.196,.054),(.208,.039)])
    belt('Carved',x,y+.5*h-.15,d,w,[(0,.031),(.021,.071),(.041,.071),(.052,.042),
                      (.087,.045),(.11,.076),(.124,.091),(.15,.091)])
    block('Carved',x,y-.5*h+.323,d+.065,w+.019,.233,.124,.011)
    petals(x,y-.5*h+.333,d+.072,.102,7)
    belt('Cream',x,y-.5*h+.431,d,w,[(0,.066),(.023,.079),(.045,.047)])
    snow(x,y-.5*h+.477,d+.062,w,.061,.018)

def casement():
    x,y=9.59,4.956
    # The animated curtain and rehearsal room retain their exact original planes.
    frame('Carved',x,y,.116,1.654,3.072,1.1,architrave)
    casing('Cream',x,y,.026,1.635,3.028,[(0,-.225),(0,.194),(.043,.229),(.077,.229),
                      (.107,.199),(.112,.129),(.135,.085),(.153,.067),(.153,-.239)])
    frame('Walnut',x,y,.2,1.493,2.921,1.52,ovolo)
    frame('Walnut',x,y,.244,1.451,2.887,.81,ovolo)
    frame('Bronze',x,y,.258,1.457,2.89,.36,ovolo)
    for s in (-1,1):
        jamb(x+s*1.107,y+.05,.117,.222,3.226)
        for h in (-1.22,-.052,.833):
            pivot(x+s*.77,y+h,.29,s)
        block('Walnut',x+s*.805,y,.272,.059,3.011,.065,.01)
        latch(x+s*.798,y-.667,.28,-s)
    crown(x,6.607,.121,2.494,1.13,True)
    block('Walnut',x,y-1.505,.391,1.926,.105,.224,.012)
    block('Walnut',x,y-1.543,.474,2.003,.036,.311,.008)
    belt('Satin',x,y-1.56,.361,1.974,[(0,.078),(.007,.113),(.013,.116),(.019,.11)],.071,.12)
    for j in (.26,1.032):
        block('Walnut',x,y+j,.309,1.64,.073,.112,.009)
        for s in (-1,1):
            block('Bronze',x,y+j+s*.021,.312,1.624,.007,.033,.003)
    block('Walnut',x,y+.872,.301,.068,1.321,.091,.008)

def vent(x,y,d):
    # Cast iron air brick under the service awning. Vanes tilt down to keep out snow.
    block('Inner',x,y,d-.056,1.24,.461,.153,.015)
    for j in range(6):
        z=y-.153+j*.061
        belt('Iron',x,z,d,1.094,[(-.021,.001),(-.017,.007),(.025,-.054),(.018,-.054)],.085,0)
    frame('Cream',x,y,d,1.122,.389,.79,architrave)
    frame('Rail',x,y,d+.012,1.074,.34,.683,ovolo)
    for j in range(-4,5):
        a=x+j*.115
        block('Rail',a,y,d+.031,.013,.353,.028,.004)
        for s in (-1,1):
            tube('Rail',[(a,y+s*.15,d+.027),(a-.056,y,d+.029),(a,y-s*.15,d+.026)],.007,6)
        urn(a,y,d+.036,.025,'Bronze',10)
    for u in (-.547,.547):
        for v in (-.182,.182):
            disc('Satin',x+u,y+v,d+.041,[(-.023,.014),(0,.014),(.007,.012)],6)

def downpipe(x,y0,y1,d):
    # Socketed fall pipe, folded seams and strap saddles at masonry anchors.
    if y0>3:
        lathe('Slate',x,y0,d,[(-.115,.066),(-.012,.077),(.002,.097),(.017,.097),
              (.031,.079),(.064,.061)],24)
        snow(x,y0+.017,d+.079,.205,.168,.029,14)
    else:
        # The low shoe returns to the foundation.
        tube('Rail',[(x,y0+.063,d),(x,y0-.044,d),(x,y0-.117,d-.015),
            (x,y0-.161,d-.067),(x,y0-.191,d-.137)],.063,18)
    lathe('Rail',x,y0,d,[(.021,.064),(.038,.074),(.051,.074),(.059,.064),
          (.329,.064),(.363,.057),(y1-y0-.106,.057),(y1-y0,.069)],22)
    tube('Slate',[(x-.042,y0+.074,d+.041),(x-.042,y1-.048,d+.041)],.005,6)
    for y in (y0+.206,y1-.362,(y0+y1)/2):
        lathe('Slate',x,y,d,[(-.05,.062),(-.044,.073),(-.032,.073),(-.028,.068),
             (.028,.068),(.032,.073),(.044,.073),(.05,.062)],22)
        lathe('Satin',x,y,d,[(-.008,.068),(-.006,.071),(.007,.071),(.008,.068)],22)
        for s in (-1,1):
            block('Slate',x+s*.082,y,d,.075,.061,.104,.007)
            disc('Bronze',x+s*.099,y,d,[(-.004,.012),(.006,.014),(.013,.011)],6)
    lathe('Rail',x,y1,d,[(-.15,.058),(-.12,.071),(-.115,.079),(-.093,.079),(-.073,.07),
             (-.036,.1),(-.013,.111),(.043,.117),(.054,.126),(.069,.127),(.077,.119)],24)


def recess(x,y,d,w,h):
    block('Shade',x,y,d+.002,w+.04,h+.04,.047,.004)
    frame('Carved',x,y,d,w,h,.44)
    block('Cream',x,y,d+.016,w-.045,h-.045,.029,.008)

def far_window(x,y,d,w,h,light):
    block(light,x,y,d-.082,w,h,.023,0)
    casing('Cream',x,y,d,w,h,[(0,-.106),(0,.021),(.028,.045),(.103,.045),(.124,.031),(.124,-.106)])
    casing('Walnut',x,y,d-.049,w-.15,h-.15,[(0,-.053),(0,.015),(.077,.015),(.077,-.047)])
    block('Walnut',x,y,d-.014,.071,h,.091,0)
    block('Walnut',x,y+h*.17,d-.018,w,.078,.073,0)
    block('Carved',x,y-.5*h-.074,d+.136,w+.37,.117,.26,.014)

def upper_bay(x,i):
    # The upper row forms a continuous arcade on the long side elevation.
    y=15.112
    d=.054
    far_window(x,13.50,d,1.691,3.225,'Tea' if i%4==1 else 'Cold')
    arch('Glaze',x,y,[(.003,-.062),(.003,.002),(.856,.002),(.856,-.062)],18)
    arch('Carved',x,y,[(.844,-.105),(.844,.126),(.891,.149),(.923,.138),
              (.948,.089),(1.019,.097),(1.044,.151),(1.097,.157),(1.129,.119),(1.129,-.14)],24)
    for j in (-1,0,1):
        a=pi*.5+j*.781
        tube('Walnut',[(x,y,.028),(x+.863*cos(a),y+.863*sin(a),.028)],.031,6)
    block('Walnut',x,y,.075,1.738,.068,.12,.005)
    u=x-1.397
    lathe('Cream',u,11.44,.076,[(0,.253),(.106,.256),(.138,.219),(.188,.228),
        (.234,.188),(3.221,.157),(3.237,.177),(3.292,.177),(3.341,.158),(3.51,.224),
        (3.587,.238),(3.605,.244)],16)
    belt('Carved',u,15.012,.076,.443,[(0,.151),(.082,.201),(.133,.214)])
    for col in (-2,-1,0,1,2):
        a=col*.56
        tube('Carved',[(u+.141*sin(a),14.717,.078+.148*cos(a)),
              (u+.2*sin(a),14.971,.078+.228*cos(a)),
              (u+.216*sin(a),14.923,.078+.269*cos(a))],[.035,.068,.024],6)
    disc('Carved',u,16.142,.044,[(-.07,.226),(.064,.247),(.097,.216),(.081,.176)],18)
    urn(u,16.142,.126,.112,'Cream',12)

def wing(sign):
    global side, region
    side=sign
    region='Gallery' if sign==1 else 'Annexe'
    # Joint bed sits behind the frame and leaves 200 mm for the reveal.
    block('Joint',17.422,9.3,-.25,35.157,18.6,.46,.005)
    lower=[]
    near=side==1
    if near: lower.append(opening(2.208,2.597,1.14,.42))
    for i in range(2,10):
        lower.append(opening(6.79+2.8*i,1.781,1.373,1.791))
    if near:
        vent(2.208,2.597,.071)
        downpipe(.574,.271,3.034,.148)
    stone_wall('Pale',.394,35,.587,3.162,.069,5,1.442,lower,.251,.012,.014)
    stone_wall('Granite',-.16,35,-.056,.538,.135,1,1.218,(),.387,.009,.009)
    belt('Granite',17.429,.517,.079,35.151,[(0,.029),(.006,.078),(.053,.081),
                (.067,.066),(.084,.023)],.319,.15)
    snow(2.557,.598,.132,5.24,.053,.018,58)
    belt('Carved',17.418,3.012,.018,35.104,[(0,.056),(.014,.081),(.035,.106),(.051,.114),
        (.059,.101),(.063,.088),(.091,.077),(.106,.085),(.141,.143),(.175,.176),
        (.192,.173),(.207,.146),(.229,.171),(.286,.19),(.304,.193),(.324,.171)])
    belt('Slate',17.39,3.303,.059,35.167,[(0,.153),(.011,.174),(.026,.174),(.046,.146)])
    snow(1.812,3.349,.221,3.98,.146,.046,47)
    snow(23.03,3.349,.221,23.72,.146,.053,82)
    belt('Cream',.105,.568,.08,.51,[(0,.041),(.026,.084),(.109,.092),(.135,.047)])
    pilaster('Carved',.354,1.872,.128,.081,2.322,
             [(0,-.074),(0,.039),(.007,.05),(.018,.056),(.024,.043),(.029,.044)])
    # Recessed paired windows on the return, with a continuous sill string.
    corner_glass=[]
    for i in range(2):
        x=1.493+2.056*i
        for row,(y,h) in enumerate(((5.87,2.77),(9.506,2.20),(14.578,1.42))):
            corner_glass.append(opening(x,y,1.31,h))
            light=('Cold','Tea','Cold')[(i+2*row)%3]
            if near and row==0: window(x,y,.066,1.31,h,light,1)
            else: far_window(x,y,.066,1.31,h,light)
    stone_wall('Lime',-.086,4.939,3.331,11.105,.062,15,1.307,corner_glass,.287,.012,.008)
    stone_wall('Lime',-.086,4.939,11.105,18.18,.063,4,2.427,corner_glass,.287,.01,.006)
    for j in range(5):
        y=4.782+j*2.087
        for i in range(4):
            block('Cream',.144,y+.257+i*.521,.154,.549,.506,.328,.016)
        belt('Carved',.148,y-.035,.118,.577,[(0,.041),(.058,.093),(.114,.112),(.135,.058)])
    belt('Carved',2.399,4.218,.069,4.971,[(0,.041),(.025,.069),(.068,.086),(.114,.077),
                 (.15,.093),(.189,.153),(.23,.164)])
    snow(2.395,4.448,.23,5.029,.142,.043,38)
    if near:
        downpipe(.584,3.377,11.031,.15)
        downpipe(4.943,3.391,11.022,.18)
    for x in (4.651,5.228):
        pilaster('Cream',x,7.292,.088,.34,7.753,[(0,-.133),(0,.054),(.016,.069),
                 (.047,.069),(.052,.05),(.121,.048)])
        for j in range(6):
            belt('Carved',x,3.474+1.376*j,.146,.31,[(0,0),(.026,.048),(.088,.063),(.121,.023)])
    # The near window projects detailed undercut profiles against the snow.
    holes=[]
    for i in range(10):
        x=6.79+2.8*i
        if near and i==1:
            holes.append(opening(x,4.956,1.721,3.079))
            casement()
        else:
            holes.append(opening(x,4.914,1.394,2.394))
            if near and i in (0,2,3):
                window(x,4.914,.064,1.39,2.39,['Tea','Cold','Cold','Honey'][i],2 if i==0 else 1,True)
                for s in (-1,1): jamb(x+s*.99,4.912,.07,.217,3.077)
                crown(x,6.382,.061,2.246,1,True)
            else:
                far_window(x,4.914,.061,1.39,2.39,'Tea' if i%4==0 else 'Cold')
        holes.append(opening(x,9.349,1.392,2.18))
        holes.append(opening(x,13.5,1.69,3.226))
        far_window(x,9.349,.061,1.39,2.179,'Tea' if i%5==1 else 'Cold')
        recess(x,7.357,.07,1.483,1.071)
        if i>1:
            far_window(x,1.781,.073,1.37,1.79,'Tea' if i%5==3 else 'Cold')
        upper_bay(x,i)
    stone_wall('Lime',4.93,11.005,3.344,9.411,.063,14,1.278,holes,.292,.012,.012)
    stone_wall('Lime',11.005,35,3.344,9.411,.063,7,2.8,holes,.292,.011,.008)
    stone_wall('Lime',4.93,35,9.411,15.111,.063,3,2.8,holes,.292,.01,.004)
    block('Lime',19.96,16.688,-.105,30.095,3.179,.197,0)
    for y in (11.025,17.963):
        belt('Carved',17.427,y,0,35.142,[(0,.087),(.061,.154),(.114,.163),(.14,.143),
             (.201,.153),(.274,.268),(.376,.273),(.415,.218)])
    belt('Cream',17.44,18.325,0,35.117,[(0,.183),(.254,.221),(.476,.533),(.587,.569),
            (.667,.43),(.727,.62),(.841,.724),(.925,.732)])
    for j in range(61):
        x=.287+.571*j
        block('Carved',x,18.653,.514,.211,.292,.381,.021)
        block('Cream',x,18.768,.537,.273,.115,.39,.015)
    block('Slate',17.471,19.253,.763,35.341,.078,1.536)
    block('Ice',17.467,19.348,.781,35.421,.122,1.589)
    # The lower house steps back behind the fly tower.
    block('Lime',43.01,6.108,-.911,16.02,12.213,.645)
    for i in range(5):
        for y in (2.26,6.49,10.05):
            far_window(36.95+i*2.85,y,-.747,1.42,2.1,'Cold')
    side=0


def leaf(angle,offset,H,reach,opening):
    # The abaxial and adaxial surfaces turn together around the arched
    # tip. A continuous thickness prevents needle-like silhouettes from below.
    R=.48+.184*offset
    W=opening*.469
    def at(u,z,r):
        a=angle+u/max(.35,r)
        return sin(a)*r,z+offset,cos(a)*r
    profile=[
        (0,.01,.446),(.119,.04,.58),(.247,.089,.812),(.367,.151,.964),
        (.496,.228,1),(.59,.343,.878),(.674,.496,.708),(.733,.693,.541),
        (.737,.822,.476),(.708,.921,.44),(.661,.968,.395),
        (.602,.957,.301),(.568,.888,.153),(.557,.831,.081)]
    sections=[]
    for j,(z,r,w) in enumerate(profile):
        prev=profile[max(0,j-1)]
        after=profile[min(len(profile)-1,j+1)]
        dz=H*(after[0]-prev[0])
        dr=reach*(after[1]-prev[1])
        inv=1/sqrt(dz*dz+dr*dr)
        ring=[]
        for u,h in ((-1,0),(-.831,.013),(-.566,.026),(-.347,.018),(-.147,.039),
                    (0,.052),(.147,.039),(.347,.018),(.566,.026),(.831,.013),(1,0),
                    (.693,-.021),(.389,-.027),(0,-.031),(-.389,-.027),(-.693,-.021)):
            t=h*min(1,w*1.52)
            diverge=abs(u)**1.53*.021*sin(j*pi/13)
            ring.append(at(u*W*w,H*z-dr*t*inv-diverge,R+reach*r+dz*t*inv))
        sections.append(ring)
    loft('Carved',sections,True,True)
    # Three ascending lobes turn away from the stem on either side.
    for sign in (-1,1):
        for j in range(3):
            base=.073+j*.143
            anchor=R+reach*(.083+.072*j)
            rings=[]
            for u,z,r,w in [(.09,.0,.029,.008),(.341,.063,.071,.023),
                    (.626,.131,.058,.038),(.858,.219,.087,.051),(.912,.277,.118,.049),
                    (.895,.288,.137,.037),(.837,.261,.151,.022),(.801,.229,.161,.006)]:
                q=W*u*(1-.055*j)
                rings.append([at(sign*(q+w*v),H*(z+base)-w*v*.484,anchor+reach*r+w*b)
                      for v,b in ((-1,.04),(-.473,.572),(0,.676),(.34,.37),(.686,.523),
                                  (1,0),(.677,-.601),(.04,-.846),(-.727,-.493))])
            loft('Cream',rings,True,True)

def capital():
    global region
    region='Capital'
    # Repeated as linked geometry. The kalathos widens under the abacus.
    lathe('Cream',0,0,0,[(0,.499),(.023,.538),(.052,.554),(.079,.554),(.104,.527),
        (.13,.496),(.436,.509),(.624,.54),(.747,.576),(.842,.646),(.896,.688),
        (.933,.707),(.969,.702)],56)
    for j in range(8):
        leaf(j*tau/8,.105,.438,.191,.344)
        leaf((j+.5)*tau/8,.246,.558,.261,.386)
    for j in range(4):
        a=pi*.25+j*pi*.5
        def pos(y,r,o):
            return (sin(a)*r+cos(a)*o,y,cos(a)*r-sin(a)*o)
        # Helices contain broad fascias with an independent raised bead, curling
        # past one turn into the centre of the volute. Each roll has two faces.
        path=[(.395,.495,.116),(.519,.584,.112),(.707,.65,.118),(.84,.725,.123)]
        for i in range(41):
            t=2.18-i*.201
            r=.174-i*.0036
            path.append((.823+sin(t)*r,.894+cos(t)*r,.108-.037*i/40))
        rings=[]
        for i,(y,r,w) in enumerate(path):
            q=path[max(0,i-1)]
            p=path[min(len(path)-1,i+1)]
            a1,b1=p[0]-q[0],p[1]-q[1]
            n=.051/sqrt(a1*a1+b1*b1)*(1-.59*i/len(path))
            rings.append([pos(y+b1*n*v,r-a1*n*v,w*u) for u,v in
                 ((-.82,-1),(.82,-1),(1,-.77),(1,.71),(.8,1),(-.8,1),(-1,.71),(-1,-.77))])
        loft('Carved',rings,True,True)
        for s in (-1,1):
            tube('Carved',[pos(y,r,w*s) for y,r,w in path],
                 [.031-.018*i/len(path) for i in range(len(path))],8)
            path2=[pos(.454,.506,s*.181),pos(.545,.592,s*.179),
                   pos(.621,.699,s*.15),pos(.654,.833,s*.116),pos(.607,.873,s*.11)]
            tube('Cream',path2,[.041,.055,.061,.047,.015],8)
        # Bell flower beneath the centre of each abacus face.
        a=j*pi*.5
        for sign in (-1,1):
            path2=[]
            for i in range(25):
                t=-.89+i*.31
                r=.114*(1-i/27)
                path2.append(pos(.852+sin(t)*r,.645,sign*(.155+cos(t)*r)))
            tube('Carved',[pos(.49,.542,sign*.282),pos(.617,.577,sign*.23)]+path2,
                 [.044,.039]+[.036-.018*i/25 for i in range(25)],8)
        tube('Carved',[pos(.56,.533,0),pos(.786,.622,0),pos(.966,.691,0),
                     pos(1.021,.76,0),pos(.999,.815,0)],[.028,.051,.082,.084,.014],10)
    abacus=[]
    for y,r in [(.928,.721),(.957,.758),(.988,.759),(1.003,.726),(1.039,.739),
                (1.052,.779),(1.069,.823),(1.102,.829),(1.121,.816)]:
        row=[]
        for j in range(4):
            a=pi*.5*j
            for i in range(14):
                u=i/7-1
                b=r*(.815+u*u*.185)
                row.append((b*cos(a)+u*r*sin(a),y,b*sin(a)-u*r*cos(a)))
        abacus.append(row)
    loft('Carved',abacus)

def colonnade():
    global region
    region='Colonnade'
    for i in range(6):
        x=(i-2.5)*4.8
        d=-.433
        block('Cream',x,9.47,-.639,.945,9.46,2.77,.018)
        block('Carved',x,4.899,.277,1.492,.217,1.466,.018)
        belt('Cream',x,4.988,.211,1.232,[(0,.047),(.041,.062),(.075,.054),(.092,.04)],1.301)
        # Broad torus and undercut scotia, a very slight entasis on the
        # otherwise plain shafts seen on the theatre's principal elevation.
        lathe('Carved',x,5.04,d,[(0,.643),(.011,.681),(.037,.706),(.079,.712),(.104,.701),
            (.132,.654),(.137,.608),(.15,.598),(.17,.587),(.192,.588),(.213,.604),(.222,.631),
            (.239,.641),(.268,.635),(.291,.6),(.297,.579),(.318,.576),(.336,.561),
            (1.782,.563),(3.345,.551),(5.631,.523),(7.783,.496),(7.812,.526),
            (7.842,.533),(7.857,.511),(7.889,.514),(7.913,.553),(7.949,.56),
            (7.991,.532),(8.012,.517)],56)
        for j in range(5):
            z=4.97+1.692*j
            for u in (-.449,.449):
                block('Cream',x+u,z+.843,-.545,.112,1.67,1.794,.007)
        for s in (-1,1):
            snow(x+s*.531,5.009,.276,.37,.31,.051,9)
        # Impost continuing into the vault just behind each capital.
        belt('Carved',x,14.052,-.596,.869,[(0,.047),(.043,.079),(.073,.073),
                 (.097,.101),(.153,.145)],2.721)
    capital()


def loggia():
    """Five barrel-vaulted bays. Four lights per opening, a low transom in
    the arched fanlight and paired recessed panels between floors."""
    global region
    region='Arcade'
    for i in range(-2,3):
        x=i*4.8
        z=14.16
        # Ring in the spandrel. Make a single watertight reveal instead
        # of stacking flat boxes over the curved underside of the vault.
        section=[]
        for j in range(41):
            a=pi*(1.-j/40.)
            section.append((x+1.904*cos(a),z+1.904*sin(a)))
        section.extend([(x+2.4,z),(x+2.4,16.187),(x-2.4,16.187),(x-2.4,z)])
        loft('Lime',[[(a,b,q) for a,b in section] for q in (-3.46,-.005)])
        arch('Carved',x,z,[(1.788,-.222),(1.788,.027),(1.811,.063),(1.827,.073),
            (1.858,.073),(1.876,.051),(1.884,.039),(1.946,.042),(1.963,.069),
            (1.971,.108),(1.986,.117),(2.012,.121),(2.034,.112),(2.04,.086),
            (2.064,.083),(2.074,.042),(2.074,-.134)],52)
        arch('Cream',x,z,[(1.817,-3.436),(1.817,-.166),(1.928,-.166),(1.928,-3.436)],42)
        for q,r in [(-.434,1.759),(-1.854,1.773),(-2.31,1.692)]:
            arch('Carved',x,z,[(r,q),(r,q+.058),(r+.039,q+.071),(r+.039,q+.139),
                (r+.071,q+.151),(r+.103,q+.171),(1.86,q+.173),(1.86,q)],36)
        for j in range(13):
            arch('Lime',x,z,[(1.404,-2.82),(1.404,-2.363),(1.754,-2.363),
                (1.754,-2.82)],5,pi*j/13+.004,pi*(j+1)/13-.004)
        arch('Carved',x,z,[(1.263,-2.953),(1.263,-2.371),(1.291,-2.363),
             (1.324,-2.305),(1.357,-2.297),(1.375,-2.316),(1.391,-2.337),
             (1.414,-2.337),(1.421,-2.369),(1.484,-2.393),(1.484,-2.923)],36)
        # Fanlight with a full-width lintel below. Pane edges are captive
        # in two stepped wooden glazing beads. Glass is deeply recessed.
        shade='Glaze' if i in (-1,2) else 'Tea' if i==0 else 'Cold'
        arch(shade,x,z,[(.001,-2.782),(.001,-2.738),(1.272,-2.738),(1.272,-2.782)],36)
        arch('Walnut',x,z,[(1.177,-2.772),(1.177,-2.659),(1.205,-2.651),
            (1.216,-2.613),(1.263,-2.601),(1.289,-2.614),(1.289,-2.772)],34)
        for j in (-1,0,1):
            u=x+.592*j
            h=sqrt(1.235**2-(.592*j)**2)
            block('Walnut',u,z+h*.5,-2.584,.108 if not j else .065,h,.187,.008)
        block('Walnut',x,z,-2.547,2.582,.105,.227,.009)
        block('Walnut',x,z+.294,-2.619,2.401,.048,.161,.006)
        for s in (-1,1):
            # Two-stage deep reveal and side piers picked out by the bay light.
            u=x+s*1.72
            block('Cream',u,9.493,-2.342,.689,9.435,.83,.021)
            pilaster('Carved',x+s*1.396,9.446,-2.281,.154,9.445,
                [(0,-.469),(0,.012),(.021,.058),(.039,.064),(.057,.048)])
            for j in range(6):
                block('Lime',x+1.801*s,5.509+j*1.571,-2.274,.367,1.556,.16,.012)
        for level,(bottom,top) in enumerate(((4.815,7.867),(9.210,11.027))):
            y=(top+bottom)/2
            h=top-bottom
            d=-2.673
            # Individual lower quarters of the French windows and a fixed
            # row of transom panes are separated by a projecting meeting rail.
            block('Inner',x,y,d-.082,2.823,h+.04,.139,.009)
            frame('Walnut',x,y,d+.067,2.54,h-.182,1.34,ovolo)
            cross=top-(.732 if level else .891)
            for cell in range(4):
                u=x+.636*(cell-1.5)
                for row,(low,high) in enumerate(((bottom+.038,cross),(cross,top-.046))):
                    gr='Tea' if (cell+level+i)%5==0 else 'Honey' if not level else 'Amber'
                    if i==-1: gr='Glaze'
                    block(gr,u,(high+low)*.5,d,.637,high-low,.027,0.)
                    frame('Walnut',u,(high+low)*.5,d+.035,.572,high-low-.072,.58,
                          [(0,-.055),(0,.014),(.017,.026),(.035,.026),(.067,.043),(.073,-.055)])
            for j in (-1,0,1):
                u=x+j*.636
                block('Walnut',u,y,d+.119,.107 if j==0 else .069,h-.086,.156,.01)
            block('Walnut',x,cross,d+.122,2.69,.105,.191,.011)
            block('Bronze',x,cross+.044,d+.133,2.624,.012,.042,.003)
            if not level:
                block('Walnut',x,6.451,d+.092,2.69,.058,.103,.006)
            belt('Carved',x,bottom-.035,-2.504,2.747,
                [(0,.028),(.033,.15),(.062,.204),(.114,.205),(.124,.109)],.259)
        # A low course below the fan joins the three mullions. It is
        # visible between the outside columns above the banner tie-rods.
        for cell in range(4):
            u=x+.592*(cell-1.5)
            block('Tea' if (i+cell)%7==1 else shade,u,13.512,-2.738,.591,1.307,.06,0.)
        frame('Walnut',x,13.512,-2.607,2.351,1.214,1.13,ovolo)
        for j in (-1,0,1):
            block('Walnut',x+.592*j,13.512,-2.584,.108 if not j else .065,1.303,.187,.008)
        for j in (-1,1):
            block('Lime',x+j*1.319,13.512,-2.443,.154,1.316,.362,.014)
        for low,high in ((7.861,9.214),(11.023,12.868)):
            # The panel below the lunette is shallow on the real façade.
            # Set its transom at the same height as the low return on the pier.
            for lower,upper in [(low,high)]:
                y=(lower+upper)/2
                h=upper-lower
                block('Lime',x,y,-2.503,2.847,h,.333,.013)
                for s in (-1,1):
                    u=x+s*.65
                    block('Pale',u,y,-2.462,1.072,h-.234,.078,.019)
                    frame('Cream',u,y,-2.441,1.03,h-.274,.704,step)
                belt('Carved',x,upper-.106,-2.411,2.711,
                    [(0,.002),(.035,.052),(.056,.097),(.096,.096)],.167)
        # Pendant globes are hung from the vault return by covered brass stems.
        for s in (-1,1):
            u=x+1.462*s
            tube('Bronze',[(u,15.221,-1.62),(u,13.486,-1.62)],.018,6)
            lathe('Bronze',u,13.437,-1.62,[(0,.079),(.021,.087),(.061,.053),(.137,.024)],10)
            lathe('Opal',u,13.236,-1.62,[(0,.031),(.047,.079),(.113,.091),(.197,.057),(.222,.043)],12)
        # Feet of the poster rails with real bronze clevises, no floating ends.
        if abs(i)<2:
            for s in (-1,1):
                u=x+s*1.935
                tube('Iron',[(u,13.4,-.79),(u,13.98,-.705)],.023,7)
                block('Bronze',u,13.43,-.729,.121,.156,.134,.016)
                disc('Satin',u,13.416,-.724,[(0,.036),(.031,.029)],9)


def clerestory():
    # A continuous plaster wall closes the spandrels above the arcade.
    # Fine stepped mouldings at the returns catch the low raking light.
    block('Lime',0,17.052,.026,28.137,1.792,.221,.008)
    belt('Cream',0,17.568,.023,28.103,[(0,.001),(.016,.039),(.047,.043),
         (.072,.031),(.119,.048),(.152,.091),(.18,.101),(.24,.102)])
    belt('Carved',0,16.347,.022,28.019,[(0,.002),(.023,.037),(.048,.051),
         (.063,.048),(.092,.014)])
    for s in (-1,1):
        pilaster('Cream',s*13.889,16.962,.083,.349,1.998,
                 [(0,-.093),(0,.061),(.052,.098),(.083,.099),(.122,.091)])
        belt('Carved',s*13.889,17.519,.137,.351,[(0,.006),(.046,.044),
             (.087,.057),(.175,.062),(.238,.112),(.303,.121)])

def building():
    global region
    region='House'
    block('Lime',0,9.3,-3.48,42.966,18.6,31.52,.012)
    block('Lime',0,6.12,-35,41.751,12.24,16)
    block('Ice',0,12.31,-34.96,43.,.14,16.3)
    block('Joint',0,2.36,-.415,43.,4.72,3.291)
    block('Lime',0,17.355,0,42.945,2.436,3.52)
    for s in (-1,1):
        block('Lime',s*17.754,10.48,-.01,7.48,11.467,3.499)
        block('Lime',s*13.046,15.151,-.002,2.104,2.006,3.518)
        block('Lime',s*13.425,9.43,-.002,1.27,9.5,3.517)
        block('Carved',s*12.702,9.422,-.078,.21,9.5,1.193)
        block('Cream',s*12.584,9.41,-.245,.19,9.497,1.128)
        block('Lime',s*12.23,9.41,-.625,1.97,9.40,2.9)
        for a in range(6):
            y=4.926+1.51*a
            pilaster('Cream',s*12.969,y+.759,.012,.208,1.491,
                     [(0,-.083),(0,.047),(.014,.064),(.033,.064),(.057,.039)])
    # Folded metal band and double row of dentils below the main cornice.
    belt('Cream',0,17.791,-.008,28.318,[(0,.008),(.067,.041),(.093,.071),(.118,.058),
                               (.149,.055),(.172,.092),(.201,.092)])
    clerestory()
    for i in range(5):
        x=(i-2)*4.8
        # The chalk archivolts in the historic arcade have no projecting keystone.
        # Narrow radial soffit joints divide the barrel behind the outer moulding.
        for j in range(17):
            t0=pi*j/17+.0012
            t1=pi*(j+1)/17-.0012
            arch('Cream',x,14.16,[(1.789,-1.69),(1.789,-.463),(1.827,-.463),(1.827,-1.69)],4,t0,t1)
        for q in (-1.303,):
            arch('Carved',x,14.16,[(1.764,q),(1.757,q+.049),(1.766,q+.067),
                         (1.777,q+.072),(1.803,q+.064),(1.803,q)])


def cartouche(x,y,d):
    # Sunken tablet on the two lateral projections. The palm under the
    # lower rail is inverted, with a pair of flanking incised spirals.
    block('Cream',x,y,d+.02,1.278,1.322,.097,.012)
    casing('Carved',x,y,d,1.281,1.337,[(0,-.078),(0,.105),(.017,.136),(.039,.145),
        (.057,.139),(.064,.101),(.094,.087),(.124,.114),(.141,.159),(.161,.176),
        (.177,.188),(.201,.188),(.223,.173),(.229,-.058)])
    belt('Carved',x,y-.922,d,1.547,[(0,.097),(.04,.157),(.079,.193),(.113,.201),(.149,.154)])
    snow(x,y+.9,d+.187,1.67,.169,.054,19)
    for s in (-1,1):
        scroll(x+s*.348,y-1.024,d+.164,.126,s,.91)
        foliate(x+s*.082,y-1.164,d+.131,.478,.104,s*1.22)
        tube('Cream',[(x+s*.083,y-1.302,d+.212),(x+s*.238,y-1.242,d+.217),
                       (x+s*.345,y-.969,d+.197)],[.028,.051,.041],9)
    for i in range(-2,3):
        foliate(x,y-.897,d+.231,.531-.087*abs(i),.082,pi+.318*i)
    petals(x,y-.985,d+.317,.169,8)
    block('Carved',x,y+.824,d+.213,.317,.164,.25,.016)
    urn(x,y+.899,d+.239,.194,'Cream',20)
    anthemion(x,y+.747,d+.326,.298)
    snow(x,y+1.092,d+.311,.279,.237,.065,10)

def risalti():
    global region
    region='Pavilion'
    for sign in (-1,1):
        x=sign*18.
        block('Joint',x,9.999,.214,7.912,10.795,.432,.014)
        stone_wall('Lime',x-3.029,x+3.029,4.746,15.302,.316,20,1.184,(),.18,.023,.015)
        for offset in (-3.421,3.421):
            u=x+offset
            for j in range(5):
                y=4.771+j*2.102
                stone_wall('Cream',u-.417,u+.417,y,y+2.106,.439,4,.912,(),.398,.013,.012)
                belt('Carved',u,y-.022,.391,.788,[(0,.024),(.036,.103),(.067,.141),
                     (.092,.17),(.115,.188),(.156,.188),(.169,.171)])
                snow(u,y+.147,.557,.883,.138,.047)
            pilaster('Carved',u-.361*(1 if offset>0 else -1),10.055,.416,.197,10.497,
                     [(0,-.117),(0,.052),(.017,.078),(.053,.081),(.068,.067),(.072,.048)])
            for j in (-1,1):
                u1=u+j*.461
                block('Cream',u1,10.062,.314,.103,10.598,.297,.008)
        block('Lime',x,16.75,.282,7.814,2.973,.47,.007)
        # The shallow setback makes a second return against the outer frame.
        block('Cream',x,16.71,.331,5.537,1.966,.118,.023)
        frame('Carved',x,16.71,.327,5.477,1.908,1.612,architrave)
        frame('Cream',x,16.71,.328,5.164,1.596,.627,step)
        belt('Carved',x,15.542,.371,6.113,[(0,.046),(.039,.112),(.128,.187),(.168,.187),
             (.19,.166),(.216,.119)],.274)
        belt('Carved',x,17.742,.371,6.252,[(0,.02),(.032,.077),(.066,.121),
             (.131,.126),(.172,.159),(.216,.173)])
        for u in (-3.344,3.344):
            pilaster('Cream',x+u,16.772,.292,.697,2.791,[(0,-.2),(0,.067),(.038,.106),
                       (.079,.118),(.168,.12),(.191,.096),(.222,.087)])
        cartouche(x,12.827,.322)
        belt('Carved',x,15.187,.371,7.779,[(0,0),(.043,.061),(.07,.103),(.091,.123),(.113,.115),
             (.13,.087),(.151,.123),(.18,.172),(.207,.24),(.238,.263),(.324,.267)])
        block('Slate',x,15.526,.68,8.231,.043,.661)
        snow(x,15.546,.694,8.267,.397,.077,51)
        # Recessed street-level lights. Break the horizontal joint at the corners.
        block('Joint',x,2.183,-.118,7.943,4.319,.462,.014)
        holes=[opening(x+u,2.844,1.447,1.693) for u in (-1.194,1.194)]
        a,b=sorted((x-3.984*sign,x+3.62*sign))
        stone_wall('Pale',a,b,.587,4.192,.136,7,1.339,holes,.26,.012,.015)
        block('Pale',x,4.237,.125,7.74,.117,.326,.006)
        quoin(sign)
        for u in (-1.194,1.194):
            window(x+u,2.844,.142,1.443,1.689,'Honey' if u>0 else 'Tea',1,True)
            crown(x+u,3.807,.151,1.87,.881)
        stone_wall('Granite',a,b,.032,1.247,.199,1,1.316,(),.31,.016,.014)
        belt('Carved',(a+b)/2,1.236,.134,7.518,[(0,.037),(.054,.132),(.081,.161),(.115,.144),(.164,.099)])
        snow((a+b)/2,1.399,.296,7.599,.118,.053,64)
        # Wrap to the granite foundation below at the exposed end, where the cat turns.
        # The pilaster marks the stop before the return to the lower course.
        block('Cream',sign*21.621,1.316,.234,.083,.162,.126,.008)
        for z in (4.208,4.457):
            belt('Cream',x,z,.022,7.845,[(0,.14),(.039,.223),(.091,.313),(.114,.351),(.231,.393)])
        # Snow catches the return below the poster cases. Keep the lower
        # window clear so light reads behind the guard, even at grazing angles.
        for u in (-3.277,3.277):
            pilaster('Cream',x+u,2.837,.14,.369,2.848,[(0,-.106),(0,.027),
                     (.021,.061),(.067,.072),(.089,.035),(.138,.049)])
            belt('Carved',x+u,1.367,.139,.419,[(0,.09),(.062,.127),(.135,.076),(.172,.062)])

def door(x):
    # Glazed upper leaves, recessed lower raised panels, brass kick plates
    # and cast handles held proud of the stile by two turned stand-offs.
    block('Inner',x,2.383,-.157,2.696,3.154,.154)
    casing('Cream',x,2.399,-.021,2.595,3.151,[(0,-.174),(0,.006),(.057,.061),
           (.121,.071),(.174,.057),(.201,-.243)])
    frame('Carved',x,2.399,.023,2.647,3.151,1.136,architrave)
    frame('Walnut',x,2.399,-.082,2.435,3.021,1.318,ovolo)
    for s in (-1,1):
        u=x+s*.606
        for y,h in ((.991,.234),(2.397,.192),(3.796,.19)):
            block('Walnut',u,y,.009,1.201,h,.147,.009)
            for k in (-1,1):
                block('Satin',u,y+k*h*.351,.016,1.189,.012,.021,.003)
        for j in (-1,1):
            block('Walnut',u+j*.536,2.396,.023,.127,2.996,.172,.012)
            block('Satin',u+j*.522,2.405,.027,.014,2.993,.027,.005)
        for j in (0,1):
            y=1.711+1.394*j
            if j:
                block('Honey',u,y,-.089,.98,1.226,.054,.003)
                block('Walnut',u,y+.317,-.008,.946,.054,.093,.006)
                for dx in (-.175,.175):
                    block('Walnut',u+dx,y,-.017,.041,1.213,.081,.005)
            else:
                block('Walnut',u,y,-.058,.98,1.228,.071,.003)
                block('Walnut',u,y,.012,.73,.975,.123,.021)
                frame('Walnut',u,y,.018,.583,.82,.824,ovolo)
                frame('Satin',u,y,.022,.539,.776,.31,ovolo)
                for sign in (-1,1):
                    foliate(u,y,.037,.307,.056,(1-sign)*pi*.5,'Satin',7)
                petals(u,y,.085,.112,8,'Bronze')
            frame('Walnut',u,y,-.011,.86,1.103,.998,ovolo)
            frame('Bronze',u,y,.004,.849,1.092,.433,ovolo)
        for y in (1.214,2.271,3.597):
            pivot(u+.582*s,y,.059,-s)
        a=u-.529*s
        block('Satin',a,2.352,.058,.094,.711,.062,.01)
        for y in (2.062,2.624):
            disc('Bronze',a,y,.059,[(-.011,.049),(.014,.053),(.018,.049),
                 (.029,.027),(.073,.021)],16)
            urn(a,y,.131,.039,'Bronze',12)
        lathe('Bronze',a,2.036,.138,[(0,.027),(.032,.038),(.091,.032),
              (.124,.021),(.494,.022),(.528,.036),(.592,.036),(.633,.021)],12)
        block('Bronze',u,.963,.035,1.181,.153,.045,.009)
        for i in range(7):
            urn(u+(i-3)*.177,.973,.036,.009,'Satin',8)
    crown(x,4.016,.031,3.071,.846,True)
    block('Opal',x,4.014,.166,1.571,.035,.149,.007)
    for j in (-1,1):
        u=x+j*1.869
        block('Pale',u,2.593,.042,.82,3.443,.578,.014)
        block('Granite',u,1.074,.133,.882,.551,.314,.016)
        frame('Carved',u,2.969,.057,.669,1.506,.486,architrave)
        block('Bronze',u,2.969,.116,.649,1.507,.136,.013)
        block('Slate',u,2.969,.126,.583,1.416,.041,.013)
        for v in (-.489,.489):
            for i in range(-2,3):
                block('Satin',u,2.969+v+i*.044,.134,.427-.026*abs(i),.008,.017,.002)
        anthemion(u,2.857,.143,.307,'Bronze')
        frame('Carved',u,1.791,.051,.641,.421,.392)
        belt('Cream',u,1.367,.061,.858,[(0,.058),(.056,.123),(.122,.108)])

def vestibule():
    global region
    region='Entrance'
    for i in (-1,0,1):
        door(i*4.8)
    for s in (-1,1):
        x=s*10.639
        stone_wall('Pale',x-3.546,x+3.546,.809,4.278,.036,7,1.37,(),.492,.014,.011)
        for u in (-3.108,3.108):
            block('Cream',x+u,2.612,.114,.419,3.841,.379,.014)
            belt('Carved',x+u,1.194,.118,.419,[(0,.088),(.112,.097),(.21,.024)])
        stone_wall('Granite',x-3.537,x+3.537,.18,1.274,.135,1,1.412,(),.321,.012)
    for x,w in ((-8.66,1.47),(-10.52,1.469),(8.1,1.46)):
        frame('Slate',x,2.576,.139,w+.027,w*1.75+.035,1.176,ovolo)
        frame('Bronze',x,2.576,.152,w+.011,w*1.75+.021,.493,ovolo)
        crown(x,3.955,.103,w+.21,.623)
    belt('Carved',0,4.293,.001,44.035,[(0,.013),(.047,.16),(.079,.193),(.126,.198),
        (.155,.19),(.217,.274),(.254,.32),(.317,.38),(.404,.387)])
    block('Slate',0,4.718,.457,44.837,.052,3.949)
    block('Ice',0,4.763,.47,44.865,.054,3.96)
    snow(0,4.776,.49,44.859,.387,.058,166)



def frieze():
    global region
    region='Title'
    palette['Letter']='fce2a4'
    # Winter nameboard on the removable rail above the entrances.
    block('Slate',0,4.729,.577,14.578,1.017,.15,.018)
    frame('Bronze',0,4.729,.583,14.403,.872,.798,ovolo)
    frame('Satin',0,4.729,.597,14.281,.783,.42,ovolo)
    for s in (-1,1):
        u=6.158*s
        # Foliated metalwork on the end caps, clipped behind the return.
        for j in range(5):
            a=u-s*(.752-j*.343)
            block('Satin',a,4.721,.609,.254,.017,.024,.004)
        for q in (-1,1):
            scroll(u+s*.451,4.721,.61,.143,q,.91+pi*(1-q)/2,'Bronze')
            foliate(u,4.721,.602,.634,.047,q*pi/2,'Bronze')
            for n in (1,2,3):
                foliate(u+q*.029,4.721,.604,.473-n*.054,.048,q*(1.569+.34*n),'Bronze')
                foliate(u+q*.029,4.721,.604,.473-n*.054,.048,q*(1.569-.34*n),'Bronze')
        petals(u,4.721,.646,.144,7,'Letter')
        for q in (-1,1):
            urn(s*7.032,4.721+q*.29,.612,.059,'Bronze')
    snow(0,5.232,.595,14.586,.136,.075,63)
    import json
    rings=json.loads((out/'lettering.json').read_text())
    data=bpy.data.curves.new('Brass display lettering','CURVE')
    data.dimensions='2D'
    data.fill_mode='BOTH'
    data.extrude=.023
    data.bevel_depth=.003
    data.bevel_resolution=1
    data.resolution_u=1
    left=min(p[0] for ring in rings for p in ring)
    base=min(p[1] for ring in rings for p in ring)
    width=max(p[0] for ring in rings for p in ring)-left
    height=max(p[1] for ring in rings for p in ring)-base
    for ring in rings:
        spline=data.splines.new('POLY')
        spline.points.add(len(ring)-1)
        for v,(x,y) in zip(spline.points,ring):
            v.co=(((x-left)/width-.5)*9.63,((y-base)/height-.5)*.566,0,1)
        spline.use_cyclic_u=True
    text=bpy.data.objects.new('Frieze_Letter',data)
    sc.collection.objects.link(text)
    text.rotation_euler=(pi*.5,0,0)
    text.location=(0,-.619,4.719)
    bpy.context.view_layer.update()
    me=bpy.data.meshes.new_from_object(text.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    obj=bpy.data.objects.new('Letter_Letter',me)
    me.materials.append(tint('Letter'))
    sc.collection.objects.link(obj)
    obj.matrix_world=text.matrix_world
    bpy.data.objects.remove(text,do_unlink=True)

def tint(k):
    m=bpy.data.materials.get(k)
    if m: return m
    m=bpy.data.materials.new(k)
    col=[(int(palette[k][j:j+2],16)/255)**2.2 for j in (0,2,4)]+[1]
    m.use_nodes=True
    m.diffuse_color=col
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=col
    p.inputs['Roughness'].default_value=.31 if k in ('Satin','Bronze','Slate','Glaze') else .78
    p.inputs['Metallic'].default_value=.87 if k in ('Satin','Bronze') else .03
    return m

def restore():
    # Keep the original terrace and upper cornice.
    bpy.ops.import_scene.gltf(filepath=str(root/'memory/opera/portico.glb'))
    for o in list(sc.objects):
        if not o.name.startswith(('Entablature_','Terrace_')):
            bpy.data.objects.remove(o,do_unlink=True)

def assemble():
    collections={}
    lines=[]
    for (name,k),(vs,fs,smooth) in blocks.items():
        if name not in collections:
            c=bpy.data.collections.new(name)
            sc.collection.children.link(c)
            collections[name]=c
        m=bpy.data.meshes.new(name+'_'+k)
        m.from_pydata(vs,[],fs)
        m.materials.append(tint(k))
        for i in smooth: m.polygons[i].use_smooth=True
        if m.validate(verbose=True): print('Repaired geometry',m.name)
        bm=bmesh.new()
        bm.from_mesh(m)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        for e in bm.edges:
            if e.is_manifold and e.calc_face_angle(0)>1.21:
                e.smooth=False
        bm.to_mesh(m)
        bm.free()
        lines.append((name,k,len(vs),len(fs),len(m.loop_triangles)))
        for j in range(6 if name=='Capital' else 1):
            o=bpy.data.objects.new(m.name,m)
            collections[name].objects.link(o)
            if name=='Capital':
                o.location=((j-2.5)*4.8,.433,13.039)
    bpy.context.view_layer.update()
    lines.append(('Total triangles',sum(len(o.data.loop_triangles) for o in sc.objects)))
    (out/'stats.log').write_text('\n'.join(' '.join(map(str,row)) for row in lines))
    print('Meshes prepared',lines[-1],flush=True)

def bake():
    # Local hemispherical occlusion is written once into the mesh, never
    # evaluated as a screen-space filter. It stays fixed to each carving.
    positions=[]
    polygons=[]
    seen=set()
    for o in sc.objects:
        if o.data in seen: continue
        seen.add(o.data)
        m=o.data
        start=len(positions)
        positions.extend([o.matrix_world@v.co for v in m.vertices])
        polygons.extend([(a+start,b+start,c+start) for a,b,c in
                         (f.vertices for f in m.loop_triangles)])
    tree=BVHTree.FromPolygons(positions,polygons,all_triangles=True)
    samples=18
    rays=[]
    for j in range(samples):
        t=(j+.5)/samples
        rays.append((cos(j*2.39996323)*sqrt(t),sin(j*2.39996323)*sqrt(t),sqrt(1-t)))
    seen.clear()
    for o in sc.objects:
        m=o.data
        if m in seen: continue
        seen.add(m)
        if m.materials[0].name not in ('Lime','Pale','Carved','Cream','Shade','Recess','Joint','Walnut'):
            continue
        if o.name.startswith(('Entablature_','Terrace_')): continue
        layer=m.color_attributes.new(name='Occlusion',type='FLOAT_COLOR',domain='POINT')
        m.color_attributes.active_color=layer
        m.color_attributes.render_color_index=0
        data=layer.data
        material=m.materials[0].name
        stone=variation.get((o.name.split('_')[0],material))
        trans=o.matrix_world
        to_world=trans.to_3x3()
        r=.259 if o.name.startswith(('Gallery_','Annexe_')) else .559
        for v in m.vertices:
            n=to_world@v.normal
            u=n.orthogonal().normalized()
            b=n.cross(u)
            p=trans@v.co+.001*n
            occ=0.
            for x,y,z in rays:
                hit=tree.ray_cast(p,u*x+b*y+n*z,r)
                if hit[0] is not None:
                    occ+=1-sqrt(hit[3]/r)
            # Vertices of large ashlar faces often lie wholly under a frame.
            # Do not project their four shadowed corners over the exposed centre.
            floor=.918 if material in ('Lime','Pale','Joint') else (.465 if material=='Walnut' else .524)
            a=floor+(1.-floor)*max(.0,1-1.24*occ/samples)
            data[v.index].color=(a,stone[v.index],0.,1.) if stone else (a,1.,1.,1.)
        print('Baked',o.name,len(m.vertices),flush=True)

def clay():
    sc.render.engine='CYCLES'
    sc.cycles.device='CPU'
    sc.cycles.samples=4
    sc.cycles.max_bounces=2
    sc.cycles.use_denoising=True
    sc.render.resolution_percentage=100
    sc.render.resolution_x=1440
    sc.render.resolution_y=900
    sc.render.image_settings.file_format='PNG'
    sc.world=bpy.data.worlds.new('Cool studio')
    sc.world.use_nodes=True
    sc.world.node_tree.nodes['Background'].inputs[0].default_value=(.51,.56,.63,1)
    sc.world.node_tree.nodes['Background'].inputs[1].default_value=.728
    light=bpy.data.lights.new('High key','SUN')
    light.energy=3.12
    light.angle=.143
    source=bpy.data.objects.new('High key',light)
    sc.collection.objects.link(source)
    source.rotation_euler=Vector((-.57,.63,-.82)).to_track_quat('-Z','Y').to_euler()
    material=bpy.data.materials.new('Clay')
    material.use_nodes=True
    material.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.63,.623,.601,1)
    sc.view_layers[0].material_override=material
    cam=bpy.data.cameras.new('Studies')
    camera=bpy.data.objects.new('Studies',cam)
    sc.collection.objects.link(camera)
    sc.camera=camera
    for name,p,q,lens in (
        ('window',(25.81,5.72,4.193),(22,7.371,4.887),34),
        ('column',(4.013,-3.891,12.208),(2.4,.433,13.578),47),
        ('angle',(24.65,1.23,1.549),(22,2.16,1.774),25),
        ('corner',(23.04,-1.69,1.364),(21.885,.19,1.527),28),
        ('turn',(22.65,-1.429,1.664),(22.65,.3,1.458),19.7),
        ('ledger',(22.65,5.484,4.137),(22.47,6.949,3.8),22),
        ('portal',(3.527,-6.257,1.416),(0,0,2.482),42),
        ('theatre',(9.86,-28.5,3.55),(2.04,1,9.67),23)):
        if 'all' not in sys.argv and name not in sys.argv: continue
        cam.lens=lens
        camera.location=p
        camera.rotation_euler=(Vector(q)-Vector(p)).to_track_quat('-Z','Y').to_euler()
        sc.render.filepath=str(out/(name+'.png'))
        bpy.ops.render.render(write_still=True)

if __name__=='__main__':
    restore()
    building()
    loggia()
    colonnade()
    risalti()
    vestibule()
    frieze()
    wing(1)
    wing(-1)
    assemble()
    if 'draft' not in sys.argv:
        bake()
        bpy.context.preferences.filepaths.save_version=0
        bpy.ops.wm.save_as_mainfile(filepath=str(out/'Donbass Opera.blend'),compress=True)
        bpy.ops.export_scene.gltf(filepath=str(out/'facade.glb'),export_format='GLB',export_animations=False,
            export_yup=True,export_cameras=False,export_vertex_color='ACTIVE')
        if 'install' in sys.argv:
            os.replace(out/'facade.glb',target/'facade.glb')
    if 'clay' in sys.argv: clay()
