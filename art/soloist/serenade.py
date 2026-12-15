"""Skrypachka, the forged violinist.

Control nets, stock dimensions, transforms and marker locations are those from
d5eaf03a35, memory/winter/sculptures.gd, _pleat, _instrument and _violin.
Work in the original Y-up frame. Bow must be exported about the model origin.
"""
from pathlib import Path
import sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).parent))
import studio
from studio import (A, X, Y, Z, np, pi, cos, sin, rot, unit, steps,
                    reset, surface, ring, jewel, lathe, rail, lerp, spline, angles,
                    flush, export, grey, shot)
from rime import drift

studio.WORK=studio.HOME/'build/violin_original'
IRON="Patina"
RIBBON="Ribbons"
WIRE="Strings"
NOTES="Notation"
BOW="Bow"


def section(center,u,v,w,h,r):
    # Tangencies and the bisector of each rounded corner. The long flat
    # patches between them are important on the forged skirt and the desk.
    edges=[]
    for i,(sx,sy) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
        corner=center+sx*u*(w-r)+sy*v*(h-r)
        a,b=sx*u,sy*v
        if i%2:a,b=b,a
        edges.extend([corner+a*r,corner+(a+b)*(.70710678*r),corner+b*r])
    return A(edges)


def bar(points,radii,n=16,k=8,flat=1.,metal=IRON):
    # Same Catmull-Rom spine, BACK seed and linear taper as forge.gd.
    centers=spline(points,k)
    r=np.interp(np.arange(len(centers))/k,np.arange(len(points)),
                np.broadcast_to(radii,len(points)))
    tangent=unit(np.gradient(centers,axis=0))
    axis=Z
    frame=[]
    for t in tangent:
        if abs(axis@t)>.996:
            axis=X if abs(t[0])<.8 else Y
        axis=unit(axis-t*(axis@t))
        frame.append(axis)
    axis=A(frame)
    side=np.cross(tangent,axis)
    if n==6:
        # The legs and lectern feet were originally wrought hexagonal bars.
        # Retain all six flats, soften each arris and keep the original width.
        hexagon=A([[cos(a)*flat,sin(a)] for a in angles(6)])
        profile=[]
        for i,p in enumerate(hexagon):
            profile.extend([lerp(p,hexagon[i-1],.12),.993*p,lerp(p,hexagon[(i+1)%6],.12)])
        u,v=A(profile).T
    else:
        u,v=np.cos(angles(n))*flat,np.sin(angles(n))
    perimeter=axis[:,None,:]*u[None,:,None]+side[:,None,:]*v[None,:,None]
    rows=centers[:,None,:]+perimeter*r[:,None,None]
    # Closed, rolled-over ends. End faces sit on the control points.
    for i,sign in ((0,1),(-1,-1)):
        roundover=min(.00125,.18*r[i],.22*np.linalg.norm(centers[i]-centers[i+sign]))
        lip=centers[i]+perimeter[i]*(r[i]-roundover)
        rows[i]+=sign*roundover*tangent[i]
        mid=rows[i]*.72+lip*.28-sign*.43*roundover*tangent[i]
        if i==0:rows=np.vstack(([lip,mid],rows))
        else:rows=np.vstack((rows,[mid,lip]))
    surface(metal,rows,cap=True)
    return centers


def weld(a,b,r):
    # Narrow weld running between the ends of the original stock. Only the
    # centre is exposed. The overlap at both ends buries the cut faces.
    d=unit(A(b)-a)
    u=unit(np.cross(d,X if abs(d@X)<.85 else Z))
    v=np.cross(d,u)
    rows=[]
    for j,t in enumerate(steps(7)):
        radius=r*(.84+.16*sin(pi*t)+.06*cos(2.4*j))
        rows.append([lerp(a,b,t)+(u*cos(g)+v*sin(g))*radius*(1+.043*sin(4*g+1.6*j))
                     for g in angles(12)])
    surface(IRON,rows,cap=True)


def hem(a):
    return .46+.09*cos(a+.5)+.016*sin(3*a)


def pleat(a):
    out=X*cos(a)+Z*sin(a)
    tangent=-X*sin(a)+Z*cos(a)
    path=spline([(.009,1.04),(.126,.951),(.157,.78),(.225,.66),(.425,hem(a))],8)
    breadth=np.interp(np.arange(33)/8.,np.arange(5),[.009,.012,.014,.013,.008])
    centers=[]
    for i,(radius,height) in enumerate(path):
        t=np.clip((1.-height*.18-.72)/.27,0.,1.)
        wave=.0026*sin(i*.36+a*7.)*t*t*(3.-2.*t)
        centers.append(Y*height+out*(radius+wave)+tangent*(.008*sin(i*.23)*cos(a*3.)))
    rows=[]
    crest=[]
    for i,axis in enumerate(unit(np.gradient(centers,axis=0))):
        lateral=rot(axis,.11*cos(a*3.+i*.16))@unit(tangent-axis*(tangent@axis))
        face=np.cross(axis,lateral)
        width=min(breadth[i],.077*path[i,0])
        rows.append(section(centers[i],lateral,face,width,.00355,min(width*.32,.00165)))
        crest.append(centers[i]-face*.0034)
    surface(RIBBON,rows,cap=True)
    return A(crest)


def skirt():
    ribbons=[pleat(a) for a in angles(40)]
    bottom=[A([.425*cos(a),hem(a),.425*sin(a)]) for a in angles(80)]
    rail(IRON,bottom,.005,n=10,loop=True,axis=Y)
    for side in (-1,1):
        bar([Y*.91,(.05*side,.61,-.06*side),(.125*side,.26,-.12*side),
             (.22 if side>0 else -.097,0,-.18*side)],[.046,.043,.031,.02],6,12,.71)
    weld(Y*.896,Y*.955,.028)
    # Snow stays on the upward lips, with a windward tongue running lower
    # between the blades as in the park's winter photograph.
    for i,end in [(1,7),(3,6),(10,8),(11,7),(14,6),(17,8),(20,6),(23,11),
                  (24,9),(25,12),(26,16),(27,13),(28,10),(29,8),(32,7),(35,6),(38,5)]:
        path=ribbons[i][1:end+1]
        drift(spline(path,2),.010+(end-6)*.00069,.008+(end-6)*.00053,i*2.7)


def player():
    spine=bar([Y*.93,Y*1.14,(-.08,1.19,.04),(-.02,1.24,.13),(.08,1.26,.1),
               (.106,1.2,0),(.04,1.16,-.05),(-.054,1.26,-.03),
               (-.11,1.42,.01),(-.15,1.53,.022)],.026,n=22,k=10)
    pivot=A([-.15,1.553,.021])
    tilt=rot(Z,.46)
    lathe(IRON,[(-.022,.069),(-.0217,.071),(-.0208,.07235),(-.019,.073),(-.016,.0729),
                (.016,.0704),(.019,.0701),(.0206,.06975),(.02165,.06865),(.022,.067),
                (.022,.061)],72,pivot,tilt@Y)
    ring("Crest",A([-.16,1.573,.021]),tilt@X*.064,Z*.064,.003,64,10)
    bar([(-.09,1.39,.022),(-.082,1.305,.098),(-.235,1.179,.174),
         (-.271,1.168,.181),(-.55,1.218,.067)],[.024,.028,.024,.021,.017],18,12)
    bar([(-.08,1.39,-.02),(-.16,1.27,-.28),(-.42,1.26,-.22)],.022,18,14)
    for i in range(4):
        at=A([-.593+i*.017,1.225+i*.005,.067])
        bar([(-.55,1.218,.067),at+Z*.015,at+Y*.034+Z*.007,
             at+Y*.042-Z*.014,at+Y*.033-Z*.032],[.007,.005,.004,.004,.003],10,5)
        grip=A([-.417,1.274,-.184-i*.017])
        bar([grip+X*.02-Y*.011,grip+Y*.022,grip-X*.013],[.007,.005,.004],10,6)
    bar([(-.43,1.265,.08),(-.58,1.29,.19),(-.72,1.24,.14),(-.73,1.18,.075)],.005,12,10)
    weld((-.413,1.265,-.213),(-.398,1.264,-.184),.008)
    weld((-.541,1.268,.038),(-.542,1.273,.029),.004)
    weld((-.432,1.265,.08),(-.426,1.278,.076),.005)
    weld((-.101,1.372,.021),(-.149,1.365,.037),.013)
    start=A([-.4,1.28,-.35])
    tip=A([-.483,1.261,.45])
    bar([start,(-.393,1.36,.04),tip],.004,14,24,metal=BOW)
    bar([start,tip],.0017,10,1,metal=BOW)
    drift(spine[24:44]+Y*.023,.017,.010,2.1)


def instrument():
    pivot=A([-.28,1.325,.048])
    basis=rot(X,.34)@rot(Z,.33)   # Godot YXZ Euler order.
    def local(p):
        return pivot+A(p)@basis.T

    profile=[(-.171,.004),(-.166,.032),(-.143,.064),(-.096,.075),(-.068,.064),
             (-.062,.071),(-.054,.054),(-.025,.043),(-.006,.044),(.009,.062),
             (.012,.077),(.02,.068),(.048,.084),(.087,.091),(.128,.074),
             (.152,.038),(.16,.003)]
    curve=spline(profile,5)
    contour=A([(x,0,z) for x,z in curve]+[(x,0,-z) for x,z in curve[::-1]])
    edge=.023
    # Carry the original .72 / 1.29 / 1.33 arch through the two pressed
    # faces and roll back into the soldered wire at the perimeter.
    rings=[]
    for side in (-1,1):
        half=[local(contour*[.72,1,.005]+Y*(side*edge*1.33)),
              local(contour*[.72,1,.72]+Y*(side*edge*1.29)),
              local(contour*.90+Y*(side*edge*1.17)),
              local(contour*.988+Y*(side*edge*1.045)),
              local(contour+Y*(side*edge*.96)),
              local(contour+Y*(side*edge*.84))]
        rings.extend(half if side<0 else half[::-1])
        rail(WIRE,local(contour+Y*edge*side),.0022,n=9,axis=basis@Y,loop=True)
        arc=[(-.026,.028),(-.021,.031),(-.019,.025),(-.007,.023),
             (.03,.033),(.046,.032),(.046,.026),(.042,.029)]
        bar(local([(x,.032,z*side) for x,z in arc]),.0016,9,5)
    surface(IRON,rings,cap=True)
    bar(local([(.138,.034,0),(.107,.042,0),(.074,.046,0)]),[.007,.016,.019],14,5)
    bar(local([(-.07,.041,0),(-.185,.033,0),(-.36,.017,0),(-.419,.004,0),
               (-.429,.019,0),(-.412,.028,0),(-.405,.018,0)]),
        [.018,.014,.011,.01,.009,.006,.003],14,8)
    for i in range(4):
        z=(i-1.5)*.006
        rail(WIRE,local([(.131,.035,z),(.008,.055,z),(-.12,.052,z),(-.385,.026,z*.63)]),
             .00093,n=8)
        peg=A([-.339-i*.018,.014,0])
        button=peg+Z*.037*(1 if i%2 else -1)
        bar(local([peg,button]),.0036,10,1)
        jewel(IRON,local(button),basis@X*.007,basis@Y*.009,basis@Z*.005,12,8)
    rail(WIRE,local([(.008,.031,-.018),(.008,.053,-.013),(.008,.053,.013),
                     (.008,.031,.018)]),.0025,n=10,axis=basis@X)


def lectern():
    head=A([-.78,.78,0])
    hub=A([-.745,.36,0])
    for a in angles(3):
        foot=A([-.72+cos(a)*.222,0,sin(a)*.24])
        bar([head,foot],[.014,.017],6,1)
        bar([lerp(foot,head,.46),hub],.007,12,1)
    bar([hub,(-.399,.412,.12)],.009,12,1)

    weld((-.399,.412,.12),(-.404,.384,.131),.008)
    base=A([-.78,.858,0])
    u,n,v=rot(Z,-.66).T
    def at(x,y,z):
        return base+x*u+y*n+z*v

    # Seat the original sheet on its tripod. Bevel both the four corners
    # and the thin face edges without changing the extents of the book.
    plates=[]
    for y,shrink in ((-.0125,.003),(-.0117,.0009),(-.0095,0),
                     (.0095,0),(.0117,.0009),(.0125,.003)):
        plates.append(section(base+n*y,u,v,.215-shrink,.21-shrink,.005-shrink))
    surface(IRON,plates,cap=True)
    bar([head-Y*.012,at(.043,-.012,0)],.017,12,1)
    for side in (-1,1):
        bar([at(-.212,.019,.202*side),at(.212,.019,.202*side)],.005,12,1,metal=NOTES)
        bar([at(.202,.012,.206*side),at(.202,.012,0)],.009,12,1,metal=NOTES)

    for page in (-1,1):
        for row in range(4):
            for i in range(5):
                x=row*.088-.163+i*.007
                rail(NOTES,[at(x,.012,.017*page),at(x,.015,.020*page),
                            at(x,.015,.178*page),at(x,.012,.181*page)],.00082,n=7)
            for i in range(6):
                x=row*.088-.163+((page*row+3*i)%7)*.0035
                note=at(x,.017,(.023+i*.026)*page)
                bar([note-v*.003,note+v*.003],.0036,9,1,metal=NOTES)
                rail(NOTES,[note,note-u*.024,note-u*.024-n*.005],.0008,n=7)
    for a,b in [(-.212,-.09),(-.075,.055),(.062,.202)]:
        drift([at(-.212,.013,z) for z in np.linspace(a,b,13)],.008,.009,a*73.)
    drift([at(.205,.019,z) for z in np.linspace(-.19,-.02,18)],.009,.008,2.1)


def build(preview=False,write=True):
    reset()
    skirt()
    player()
    instrument()
    lectern()
    objects=flush()
    for obj in objects:
        if obj.data.validate(verbose=True):
            raise ValueError('Invalid geometry in '+obj.name)
    if write:
        export('Serenade')
    if preview:
        studio.WORK.mkdir(exist_ok=True,parents=True)
        grey()
        shot("summer",(1.75,2.1,6.20),(-.31,.86,0.),2.72,(683,1024),5)
        shot("winter",(1.35,1.77,-4.75),(-.425,.78,0.),2.92,(1200,800),5)
        shot("reverse",(-1.85,1.32,-4.75),(-.49,.805,0.),3.04,(1200,800),5)
        shot("oblique",(-1.95,2.1,6.20),(-.31,.86,0.),2.74,(683,1024),5)
        shot("detail",(-1.12,1.61,1.59),(-.317,1.29,.0),1.32,(1210,809),5)


if __name__=="__main__":
    build("preview" in sys.argv, "preview_only" not in sys.argv)
