"""Raised steel work on the 2.05 m park trophy. Y up, front towards +Z."""
from pathlib import Path
import sys
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).parent))
from studio import *
from rime import drift

IRON='Stand'
PEWTER='Repousse'
RIM='Rim'
SILVER='Panel'
GOLD='Brass'
IVORY='Enamel'
DARK='Oxide'
H=1.106
LOW=.788
HIGH=2.050
FACET=pi/8
R0=.129
R1=.346
RISE=(R1-R0)/(HIGH-H)
PLAYERS=10

def frieze(t,odd):
    # Draw profiles into the metal by distance to a rounded chasing tool.
    # Work in mm on an unrolled sheet then wrap it into the collar.
    x,y=t
    def path(line):
        result=1.e4
        for (u,v,r),(a,b,s) in zip(line,line[1:]):
            dx=a-u
            dy=b-v
            z=np.clip(((x-u)*dx+(y-v)*dy)/(dx*dx+dy*dy),0.,1.)
            result=np.minimum(result,np.hypot(x-u-z*dx,y-v-z*dy)-r-z*(s-r))
        return result

    def union(a,b,k=5.):
        return np.minimum(a,b)-.25/k*np.maximum(k-abs(a-b),0)**2

    def height(d,w=6):
        return np.clip(.5-d/(2*w),0.,1.)

    def relief(line,power):
        d=path(line)
        core=height(d,6)
        swell=np.maximum(0.,-d)
        return core*power+np.minimum(swell,.9*power)*.62+np.minimum(swell,18)*.14

    if odd:
        rear=[(4,132,19),(31,101,16),(39,75,12),(30,62,11),(2,29,8),(-9,20,8),(-5,12,6),(10,9,4)]
        leg=[(-11,133,18),(-14,110,15),(-23,77,13),(-7,60,11),(28,12,8),(41,10,6)]
        arm=[(13,208,15),(35,189,12),(47,168,10),(40,141,8),(35,132,7)]
        other=[(-24,207,14),(-41,194,12),(-44,164,9),(-27,151,7),(-20,156,6)]
        body=[(-6,209,24),(-1,197,26),(1,171,20),(-3,151,19),(-2,135,23)]
        head=[(-12,268,18),(-12,259,22),(-7,246,18),(-5,236,10)]
        neck=[(-9,250,10),(-3,219,13)]
    else:
        rear=[(-9,137,19),(-30,109,16),(-47,95,13),(-47,76,11),(-32,40,9),(-33,27,8),(-48,24,5)]
        leg=[(10,137,19),(17,108,16),(21,78,13),(27,56,12),(36,12,8),(21,8,5)]
        arm=[(19,211,15),(42,191,13),(48,174,11),(29,154,9),(20,154,7)]
        other=[(-20,211,15),(-38,193,12),(-42,157,9),(-55,142,8),(-54,135,6)]
        body=[(-3,210,25),(-2,195,27),(2,169,22),(0,154,21),(0,137,23)]
        head=[(1,270,18),(3,259,22),(8,247,17),(10,239,10)]
        neck=[(3,247,10),(0,224,13)]
    # Undercut following the ball and heel. The upper fold continues into
    # a curling lip and the pointed pieces of polished sheet above.
    border=path([(-65,277,5),(-40,286,6),(-25,301,7),(-4,306,6),(20,299,7),(41,279,6),(64,279,5)])
    d=path(head)
    for curve in (body,rear,leg,neck,arm,other):
        d=union(d,path(curve),7)
    undercut=-1.87*np.exp(-((d-5)/4.)**2)
    high=relief(rear,8.)
    for line,power in [(other,9),(leg,10),(arm,11),(body,13),(neck,10),(head,15)]:
        high=-union(-high,-relief(line,power),2.6)
    high+=np.exp(-((x+1.)/15)**2-((y-189)/36)**2)*1.22
    high+=1.3*np.exp(-((y-144)/5)**2)*height(path(body))
    high+=2.4*np.exp(-((y-265)/5)**2)*height(path(head))
    if not odd:
        ball=np.hypot(x+3,y-38)
        high=np.maximum(high,14*np.sqrt(np.maximum(0,1-(ball/26)**2))+height(ball-26,3)*5)
        high+=.86*np.exp(-((ball-30)/2.8)**2)
    high=np.maximum(high,height(border,6)*6)
    high+=undercut
    high+=.20*np.cos(x*.33+y*.45)*np.cos(y*.28-x*.29)
    return high

def players():
    rows=[]
    # Shared vertical seams are evaluated on both adjacent panels. A flat collar
    # at each end is welded to the rim and the enamel foot.
    w=58
    a=np.linspace(-.5,.5,w,endpoint=False)[None,:]
    y=np.linspace(0,318,178)[:,None]
    radius=.185-.0002*y
    span=radius*(tau/PLAYERS)*1000
    profiles=[]
    for odd in (False,True):
        high=frieze((a*span,y),odd)
        high*=np.clip((318-y)/9.,0,1)*np.clip(y/8.,0,1)
        high*=np.clip((.50-abs(a))/.064,0,1)
        profiles.append(radius+.001*high)
    for j in range(PLAYERS):
        u=(a+j)*(tau/PLAYERS)
        r=profiles[j%2]
        rows.append(np.stack((r*np.sin(u),np.broadcast_to(y*.001+LOW,r.shape),r*np.cos(u)),axis=-1))
    surface(PEWTER,np.concatenate(rows,axis=1),cap=True)
    obj=flush()[0]
    simplify(obj,30500)

def bowl():
    # Tight bends between flat forged panels, inner lining and folded top lip.
    ring_path=[]
    for j in range(8):
        core=j*pi/4
        for t in (0.,.016,.047,.22,.50,.78,.953,.984):
            left=unit(rim(core-FACET))
            right=unit(rim(core+FACET))
            ring_path.append(lerp(left,right,t)*(.997 if t==0. else 1.))
    path=A(ring_path)
    cross=[
        (H-.011,R0-.016),(H-.011,R0-.002),(H,R0),
        (H+.07,R0+.07*RISE),(HIGH-.04,R1-.04*RISE),
        (HIGH-.008,R1-.008*RISE),(HIGH-.004,R1+.001),(HIGH-.001,R1+.0016),
        (HIGH,R1),(HIGH,R1-.007),(HIGH-.003,R1-.009),
        (HIGH-.016,R1-.011),(H+.024,R0-.006),(H+.013,R0-.020)]
    surface(SILVER,[Y*y+r*path for y,r in cross],cap=True)
    rail(RIM,path*R1+Y*(HIGH-.0015),.0023,n=6,loop=True)
    for j in range(8):
        if j==2:continue
        edge=(j*2-1)*FACET
        a=rim(edge)*(R1-.003)
        b=rim(edge+2*FACET)*(R1-.003)
        drift([lerp(a,b,t)+Y*HIGH for t in np.linspace(.02+.14*cos(j)**2,.9-.18*sin(2*j),23)],
              .008+.003*sin(j),.011+.004*cos(j),j*3.1)
    for i in range(8):
        a=i*pi/4+FACET
        normal=rim(a)
        tangent=rim(a+pi/2)
        rail(SILVER,[Y*H+normal*R0,Y*HIGH+normal*R1],.0018,6)
        # Hammered lance at each fold. A rounded lower shoulder arcs from the
        # next facet and narrows down to a single bright rib under the tip.
        rows=[]
        for y,w,h in spline([(0,.051,.003),(.012,.053,.009),(.024,.037,.016),
            (.045,.028,.021),(.091,.022,.018),(.167,.017,.013),(.24,.009,.008),
            (.286,.005,.004),(.302,.0008,.001)],3):
            loop=[]
            for u in np.linspace(-1,1,13):
                d=(R0+y*RISE)-abs(u*w)*math.tan(FACET)+.001
                edge=np.sqrt(max(0.,1-u*u))
                d+=h*(.41*edge+.41*edge**3+.19*(1-abs(u)))
                p=Y*(H+y)+normal*d+tangent*u*w
                loop.append(p)
            base=Y*(H+y)+normal*(R0+y*RISE-.009)
            rows.append(loop+[base+tangent*.8*w-normal*.8*w*math.tan(FACET),base-tangent*.8*w-normal*.8*w*math.tan(FACET)])
        surface(RIM,rows,cap=True)
        for side in (-1,1):
            rail(RIM,[p[5+side*4] for p in rows],np.linspace(.0028,.00043,len(rows)),6)
    # Front medallion. Simple concentric raised lips echo the park copy.
    up=unit(Y+Z*RISE*cos(FACET))
    front=np.cross(X,up)
    mark=Y*1.921+Z*((R0+RISE*(1.921-H))*cos(FACET))
    lathe(RIM,[(-.001,.064),(.003,.065),(.005,.063),(.005,.041),(.003,.039),(-.001,.039)],56,mark,front,loop=True)
    for r in (.064,.039):
        ring(RIM,mark+front*.004,X*r,up*r,.0022,56)
    for angle in (-.96,-.48,0,.48,.96):
        p=mark+(X*sin(angle)+up*cos(angle))*.051
        stud(RIM,p+front*.005,.0029,front)
    lathe(RIM,[(H-.016,.122),(H-.007,.131),(H,.132),(H+.008,.129),(H+.012,.124)],64)

def stand():
    # The original ten pierced football motifs are retained as a separate GLB.
    # New rings and split collars bear on that sheet at .258 m radius.
    lathe(IRON,[(-.042,.239),(-.042,.279),(.032,.279),(.039,.274),(.043,.26),(.046,.248),(.04,.236)],80,loop=True)
    lathe(IRON,[(.578,.245),(.578,.264),(.582,.269),(.592,.269),(.608,.272),
        (.62,.274),(.627,.269),(.629,.254)],80)
    for h,r,k in [(.041,.265,.004),(.588,.267,.0035),(.621,.272,.003),(.784,.202,.0054)]:
        ring(RIM,Y*h,X*r,Z*r,k,88)
    for y,r,w,h in [(.629,.258,.011,.010),(.041,.265,.017,.017)]:
        for i in range(6):
            a=i*pi/3-.5
            drift([Y*y+rim(a+t)*r for t in np.linspace(.07+.14*sin(i)**2,.84+.11*cos(i),19)],w,h,i)
    for j,a in enumerate(angles(5)):
        n=rim(a)
        # Chased pentagonal bosses engaging the centres of the existing cut-outs.
        for h in (.155,.451):
            point=.252*n+Y*h
            b=rim(a+pi/2)
            profile=A([b*sin(t)+Y*cos(t) for t in angles(5)])
            rows=[point+profile*r+n*s for r,s in [(.041,.001),(.043,.007),(.039,.012),(.030,.012),(.028,.009)]]
            surface(IRON,rows,cap=True)
            stud(RIM,point+n*.009,.009,n)
        for h in (.299,):
            stud(IRON,Y*h+n*.254,.012,n)
        side=rim(a+pi/5)
        for h in (.022,.602):
            stud(RIM,Y*h+side*.272,.009,side)
        for h in (.198,.407):
            stud(IRON,Y*h+side*.255,.009,side)
    # Top and bottom lips protect the enamel from the steel.
    lathe(IVORY,[(.628,.221),(.63,.248),(.636,.252),(.652,.25),(.66,.241),
        (.661,.239),(.748,.2129),(.75,.215),(.754,.218),(.774,.213),
        (.781,.208),(.787,.2),(.789,.178)],96)
    for h,r in [(.659,.242),(.752,.215)]:
        ring(GOLD,Y*h,X*r,Z*r,.002,84,5)
    lathe(RIM,[(.784,.181),(.786,.204),(.792,.203),(.796,.196),(.797,.179)],72)
    # Raised donor plate, four countersunk fasteners and a rounded picture rail.
    plate=Y*.576+Z*.277
    rail(DARK,[plate+X*t for t in (-.145,.145)],.046,axis=Y,depth=.006,square=True)
    for sign in (-1,1):
        rail(GOLD,[plate+X*x+Y*(.04*sign)+Z*.006 for x in (-.14,.14)],.0019,5)
        for side in (-1,1):
            stud(RIM,plate+X*(.133*side)+Y*(.031*sign)+Z*.006,.0044,Z)

def lettering():
    # Bake real contour lettering in Blender. Fit each letter to the local
    # normal of the taper; no per-character Label3D nodes or transparency.
    font=bpy.data.fonts.load(str(HOME/'memory/fonts/GolosText.ttf'))
    def line(s,m,origin,width,height,radius=None):
        data=bpy.data.curves.new('Type','FONT')
        data.body=s
        data.font=font
        data.resolution_u=3
        data.extrude=.023
        data.bevel_depth=.006
        data.bevel_resolution=0
        data.space_character=1.12
        ob=bpy.data.objects.new('Type',data)
        bpy.context.collection.objects.link(ob)
        bpy.context.view_layer.objects.active=ob
        bpy.ops.object.select_all(action='DESELECT')
        ob.select_set(True)
        bpy.ops.object.convert(target='MESH')
        mesh=ob.data
        v=A([p.co[:] for p in mesh.vertices])
        x,y,z=((v-(v.max(0)+v.min(0))*.5)/np.ptp(v,axis=0)*[width,height,.0027]).T
        if radius:
            p=[origin+Y*y0+rim(x0/radius)*(radius-.30*y0+z0) for x0,y0,z0 in zip(x,y,z)]
        else:
            p=origin+np.stack((x,y,z),axis=-1)
        add(m,p,[f.vertices[:] for f in mesh.polygons],smooth=False)
        bpy.data.objects.remove(ob,do_unlink=True)
    line("COUPE UEFA",GOLD,Y*.725,.208,.021,.2215)
    line("Подарок",RIM,Y*.594+Z*.284,.105,.021)
    line("Донецку",RIM,Y*.56+Z*.284,.134,.024)

def build(preview):
    reset()
    players()
    bowl()
    stand()
    lettering()
    for ob in flush():
        if ob.name==RIM:
            simplify(ob,21100)
    export("Victory")
    if preview:
        bpy.ops.import_scene.gltf(filepath=str(HOME/'memory/winter/forge/Gefest.glb'))
        grey()
        shot("victory",(.84,1.31,3.8),(0,1.05,0),2.36,(735,1320),7)
        shot("silver",(.22,.62,1.14),(0,.93,0),.834,(1100,1000),8)
        shot("piercing",(.61,.359,.913),(0,.315,0),.81,(758,780),6)
        shot("lining",(-.91,2.85,1.36),(0,1.7,0),1.247,(784,902),5)

if __name__=="__main__":
    build("preview" in sys.argv)
