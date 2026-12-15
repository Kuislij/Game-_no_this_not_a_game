"""Donbass Arena canopy for the existing bowl, in live scene coordinates.
8 independently culled radial sectors, 88 paired primary trusses, 176 bays.
Mount locators drive two MultiMeshes. Never duplicate the lamp housings in glTF.
"""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).parent))
from fabricate import *
from functools import lru_cache

C=V((0.,0.,-87.5))
steel=('8998af',1)
zinc=('c4cbd2',1)
flange=('aab2c4',1)
shadow=('556078',1)
girder=('6c7788',1)
grating=('42495b',1)
aluminium=('adb8be',1)
harness=('39465c',1)
grey=('434e61',1)
grille=('161c26',2)
black=('21242e',2)
cold=('a0c1fb',3)
led=('f3fbff',3)
marker=('eeb165',3)
safety=('cb7841',1)
acrylic=('7e8d9f',4)
top=('363f52',4)
wall=('25324b',5)
tint=('172540',5)
edge=('495b75',5)
blue=('527fea',6)
gold=('b6874e',6)

@lru_cache(None)
def rim(i,r,h):
    s=-1. if i%176>=88 else 1.
    t=i%88
    if t<24:
        x,z=56.*t/24.-28.,46.+r
    elif t<38:
        angle=.5*pi*(38-t)/14.
        x,z=28.+cos(angle)*r,46.+sin(angle)*r
    elif t<74:
        x,z=28.+r,46.-92.*(t-38.)/36.
    else:
        angle=.5*pi*(74-t)/14.
        x,z=28.+cos(angle)*r,-46.+sin(angle)*r
    return C+V((x*s,h,z*s))
@lru_cache(None)
def roof(i,j):
    t=j*.1
    d=rim(i,48.,0.)-C
    n=V((d.x/76.,0.,d.z/94.)).normalized()
    p=V((n.x*(57.+49.*t),0.,n.z*(77.+49.*t)))
    # Inner edge is elliptical. Reconcile with the seat-row geometry farther out.
    p=p.lerp(rim(i,71.,0.)-C,max(0.,(t-.43)/.57)**2)
    p.y=27.7-.048*p.z+.023*p.x+3.1*sin(t*pi)+2.05*t**2.
    return p+C
def web(j):
    return 2.44+2.67*sin(j*.1*pi)-.92*(j*.1)**3
def low(i,j):
    return roof(i,j)-Y*web(j)

def sheet(a,p,q,r,s,m,v=(1.,1.,1.,1.)):
    a.f.append(tuple(a.vertex(p0,m,v0) for p0,v0 in zip((p,q,r,s),v)))
def tube(a,p,q,r,m,n=5):
    # Uncapped only at intersections concealed inside sockets or adjacent chords.
    d=q-p
    a.lathe(p,d,[(0.,r,.87),(d.length,r,1.)],m,n,cap=False)
def box(a,p,q,w,h,m):
    delta=q-p
    up=proj(Y,delta.normalized())
    side=up.cross(delta).normalized()
    rays=[side*sx*w*.5+up*sy*h*.5 for sx,sy in ((1,1),(-1,1),(-1,-1),(1,-1))]
    a.rings([[a.vertex(x+c,m,.75 if c.dot(up)>0 else 1.) for c in rays] for x in (p,q)],False)
def joint(a,p,q,r,m):
    d=(q-p).normalized()
    tube(a,p-d*(1.63*r),p+d*(1.63*r),1.25*r,m,8)
    tube(a,p-d*(.28*r),p+d*(.28*r),1.42*r,shadow,8)
def marker_node(name,p):
    node=bpy.data.objects.new(name,None)
    node.location=blender(p)
    bpy.context.collection.objects.link(node)
    return node

def outer_skin(a,i):
    # Upper gallery seen behind the scoreboard. Vary the glass tint, model the
    # mullions, exposed cable raceways, and the blue wash reflected on the soffit.
    b,c=rim(i,69.3,19.1),rim(i+1,69.3,19.1)
    p,q=roof(i,10),roof(i+1,10)
    outward=(b-C).normalized()
    inward=-V((outward.x,0.,outward.z)).normalized()
    u,v=b+Y*2.39,c+Y*2.39
    # The long-lens replay views thin vertical mullions from over 200 m.
    # Stand the glass off the columns to keep depth quantisation off the visible steel.
    push=(b-C).normalized()*.761
    next_push=(c-C).normalized()*.761
    push.y=next_push.y=0.
    # The upper and lower panes face the pitch, the soffit faces downward.
    sill=u.lerp(p,.292)
    end=v.lerp(q,.292)
    sheet(a,c+next_push,b+push,u+push,v+next_push,tint if i%5 else wall,(.46,.46,.99,.99))
    sheet(a,v+next_push,u+push,sill+push,end+next_push,wall if i%3 else tint)
    sheet(a,end+next_push,sill+push,p+push,q+next_push,tint if i%4 else wall,(.96,.96,.54,.54))
    sheet(a,p,q,q+next_push,p+push,top)
    tube(a,b,p,.15,shadow)
    for t in (0.,.292,.71):
        tube(a,u.lerp(p,t)+inward*.057,v.lerp(q,t)+inward*.057,.058,girder,5)
    box(a,b+Y*1.299,c+Y*1.299,.29,.26,grating)
    box(a,b+Y*3.144+inward*.11,c+Y*3.144+inward*.11,.271,.124,blue)
    box(a,b+Y*3.012+inward*.08,c+Y*3.012+inward*.08,.352,.171,shadow)
    if i%2==0:
        tube(a,u,roof(i+2,10),.121,steel)
    if i%2:
        # The lower chord lands on a splayed mast immediately behind the last row.
        saddle=low(i,10)
        tube(a,b,saddle,.259,girder,8)
        tube(a,b+Y*1.05,low(i,8),.152,steel)
        joint(a,b+Y*1.05,b+Y*2.1,.235,flange)
        tube(a,b+Y*1.05,low(i+2,10),.09,shadow)
        tube(a,b+Y*.736,rim(i+2,69.3,19.836),.093,aluminium)
        box(a,b+Y*.682,b+Y*.811,.591,.402,girder)
    box(a,p,q,.386,.362,steel)
    # Backlit horizontal louvers occupy the end stand in the long-lens shot.
    if 86<i<114:
        for j in range(7):
            t=.054+.047*j
            box(a,u.lerp(p,t)+inward*.05,v.lerp(q,t)+inward*.05,.29,.069,grating)
        for t in (.25,.5,.75):
            tube(a,u.lerp(v,t),p.lerp(q,t),.035,girder)

def crown(a,i):
    # Member ordering forms triangular space frames. Each apex bears on two
    # adjacent upper chords. No coplanar cards for either ribs or diagonals.
    for j in range(10):
        p,q,r,s=roof(i,j),roof(i+1,j),roof(i+1,j+1),roof(i,j+1)
        if j<3:
            mat=acrylic
        else:
            mat=top
        fade=(.93 if i%2 else .85)*(.92 if j%2 else .99)
        sheet(a,p,q,r,s,mat,(.88*fade,.86*fade,.99*fade,fade))
        box(a,p,q,.149,.209,girder)
        if not i%2:
            tube(a,p,s,.153,aluminium)
            if j in (0,3,7):
                joint(a,p,s,.153,zinc)
        else:
            box(a,p,s,.108,.122,steel)
            left,right=roof(i-1,j),roof(i+1,j)
            lower=low(i,j)
            following=low(i,j+1)
            tube(a,lower,following,.137,aluminium,7)
            for k in (-1,1):
                u=roof(i+k,j)
                v=roof(i+k,j+1)
                tube(a,lower,u,.081,steel)
                tube(a,lower,v,.092,flange)
            if j==9:
                for k in (-1,1):
                    tube(a,following,roof(i+k,j+1),.093,steel)
                tube(a,following,low(i+2,j+1),.129,girder)
            if j%2==0:
                tube(a,lower,low(i+2,j),.096,girder)
                joint(a,lower,following,.137,flange)
            if j in (0,2,6,9):
                tube(a,lower,low(i+2,j+1),.065,steel)
            if j in (2,7):
                # Compression collars and saddle gussets on the service deck.
                tube(a,lower-Y*.239,lower+Y*.274,.176,girder,8)
    # Two narrow edge channels, a lower chord and Warren web, with access lights.
    u,v=roof(i,0),roof(i+1,0)
    p,q=low(i,0),low(i+1,0)
    tube(a,u,v,.178,zinc)
    tube(a,p,q,.147,steel)
    tube(a,p+Y*.33,q+Y*.33,.064,shadow)
    tube(a,u,q,.085,flange)
    tube(a,v,p,.081,steel)
    tube(a,u,p,.068,shadow)
    if i%2==0:
        box(a,u-Y*.228,v-Y*.228,.141,.098,marker)
    # Continuous lamp/service catwalk.
    for level in (2,7):
        a0,a1=low(i,level),low(i+1,level)
        c0=(roof(i,level+1)-roof(i,level)).normalized()
        c1=(roof(i+1,level+1)-roof(i+1,level)).normalized()
        p=a0-Y*.237
        q=a1-Y*.237
        box(a,p,q,1.237,.186,grating)
        tube(a,p+c0*.56,q+c1*.56,.093,harness)
        tube(a,p-c0*.56,q-c1*.56,.079,steel)
        a2,b2=p-c0*.546,q-c1*.546
        tube(a,a2,a2+Y*1.11,.037,aluminium,5)
        for h in (.611,1.11):
            tube(a,a2+Y*h,b2+Y*h,.038,zinc if h>.7 else steel,5)
        if level==2:
            box(a,p-Y*.223,q-Y*.223,.327,.246,shadow)
            if i%2==0:
                # A fixture cluster spans two panels and hangs from the carrier.
                marker_node("Lamp%03d"%i,p-Y*.346)
        elif i%3!=0:
            box(a,p-Y*.118,q-Y*.118,.085,.065,cold)
    if i%12==1:marker_node("Stack%03d"%i,low(i,4))
    outer_skin(a,i)

def floodlights(far=False):
    a=Fabricate()
    # Reflector geometry remains legible from below even while the lights are off.
    a.beam((-1.164,-.271,0),(1.164,-.271,0),.161,.136,grey)
    for sx in (-1,1):
        a.rod((sx*.722,.161,.0),(sx*.722,-.243,.0),.065,girder,6)
        a.beam((sx*1.098,-.277,0),(sx*1.098,-1.552,-.488),.072,.081,steel,X)
    for h in (0,1):
        tilt=.369+.069*h
        e=V((.0,-sin(tilt),cos(tilt)))
        p=V((.0,-.644-.639*h,-.255*h))
        a.beam(p-X*1.126-e*.161,p+X*1.126-e*.161,.085,.129,grey)
        for i in (-1,0,1):
            o=p+X*(i*.719)
            if far:
                # A head subtends 3–8 px in the wide camera. Retain the three
                # solid rings with an emissive front face and a silver bezel.
                a.lathe(o,e,[(-.277,.19),(.113,.318)],grey,6,cap=False)
                a.lathe(o,e,[(.113,.318),(.173,.276)],zinc,6,cap=False)
                a.f.append(tuple(a.vertex(o+e*.173+X*(.277*cos(tau*j/6))+e.cross(X)*(.277*sin(tau*j/6)),led) for j in range(6)))
                continue
            a.lathe(o,e,[(-.303,.158,.58),(-.176,.252),(.089,.312),(.137,.313)],grey,9)
            a.lathe(o,e,[(.136,.308),(.182,.304),(.187,.252)],zinc,9,cap=False)
            a.lathe(o,e,[(.188,.255),(.142,.217)],cold,9,cap=False)
            a.lathe(o,e,[(.139,.222),(.167,.185)],led,9)
    return a.mesh('Spot' if far else 'Projector',0,1.19)
def sound_stack():
    a=Fabricate()
    for sx in (-1,1):
        a.rod((0,.086,.0),(sx*.49,-.766,.0),.039,aluminium,6)
    a.beam((-.63,-.766,0),(.63,-.766,0),.172,.108,steel)
    p=V((0.,-.987,0.))
    for j in range(7):
        e=Matrix.Rotation(.106+j*.093,3,'X')
        n=e@Z
        u=e@Y
        a.box(p,(1.187,.336,.602),black,.052,0.,1,e)
        a.box(p+n*.303,(1.078,.255,.037),grille,rot=e)
        a.box(p+n*.327-u*.086,(.126,.031,.011),safety,rot=e)
        for sx in (-1,1):
            a.box(p+X*sx*.596,(.034,.261,.266),grating,rot=e)
        p-=u*.374
    return a.mesh('Array',0)

for k in range(8):
    a=Fabricate()
    for i in range(k*22,(k+1)*22):
        crown(a,i)
    a.mesh("Sector%02d"%k,0,1.34)
projector=floodlights()
optic=floodlights(True)
line=sound_stack()
save("Canopy")
# Instance only for Blender's neutral validation. The runtime shares one mesh.
cm=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
for ob in list(bpy.context.collection.objects):
    if ob.type!='EMPTY':continue
    pos=cm.transposed()@ob.location
    n=C-pos
    n.y=0.
    n.normalize()
    basis=Matrix((Y.cross(n),Y,n)).transposed()
    inst=(projector if ob.name.startswith('Lamp') else line).copy()
    inst.location=ob.location
    inst.rotation_euler=(cm@basis@cm.transposed()).to_euler()
    bpy.context.collection.objects.link(inst)
line.hide_render=True
optic.hide_render=True
clay("hood",(2.041,-2.24,2.426),(0.,-.82,0.),55,1260)
projector.hide_render=True
line.hide_render=False
clay("stack",(3.426,-1.685,4.981),(.0,-1.937,.154),58,1240)
line.hide_render=True
clay("canopy",(.0,.82,-.22),(.0,24.,-133.),92.,1920)
clay("web",(-44.,15.,-141.),(.0,27.,-168.),74.,1792)
clay("support",(-6.54,17.41,-180.),(.0,26.,-171.),68.,1540)
