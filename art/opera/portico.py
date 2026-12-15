"""Donbass Opera. Rebuild the portico in Blender 4.5 LTS from the photo elevations.
Run with blender -b --factory-startup --python-exit-code 1 -P art/opera/portico.py
Dimensions in metres. Drawing coordinates (across, elevation, projection).
"""
from pathlib import Path
from math import sin,cos,pi,sqrt,tau
import bpy, bmesh
from mathutils import Vector
from collections import defaultdict

root=Path(__file__).resolve().parents[2]
(root/'build').mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.unit_settings.system='METRIC'
palette={'Lime':'d8c6a9','Carved':'fff8e9','Cream':'eddcbe','Pale':'c0c6b8','Recess':'968370',
         'Glaze':'4f5b69','Amber':'e9b468','Walnut':'51332b','Slate':'34514d','Bronze':'c0985b',
         'Granite':'78534d','Ice':'edf6ff','Opal':'ffecbc','Joint':'887967','Shade':'a09282'}
mats={}
for k,s in palette.items():
    c=[(int(s[i:i+2],16)/255)**2.2 for i in (0,2,4)]+[1]
    m=bpy.data.materials.new(k)
    m.diffuse_color=c
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=c
    p.inputs['Metallic'].default_value=.69 if k in ['Bronze','Slate'] else 0
    p.inputs['Roughness'].default_value=.22 if k in ['Glaze','Amber','Bronze'] else .7
    mats[k]=m

pieces=defaultdict(lambda:[[],[],[]])
group='Building'
def add(k,v,f,smooth=False):
    vs,fs,ss=pieces[group,k]
    n=len(vs)
    vs.extend((x,-d,z) for x,z,d in v)
    fs.extend([[n+i for i in face] for face in f])
    if smooth:ss.extend(range(len(fs)-len(f),len(fs)))

def loft(k,sections,closed=True,smooth=False):
    n=len(sections[0])
    faces=[]
    for j in range(len(sections)-1):
        for i in range(n):
            a=n*j+i
            b=n*j+(i+1)%n
            faces.append((a,b,b+n,a+n))
    if closed:
        a=(len(sections)-1)*n
        faces.extend([tuple(reversed(range(n))),tuple(range(a,a+n))])
    add(k,sum(sections,[]),faces,smooth)

def rect(x,z,d,w,h,b=0):
    a=w*.5
    c=h*.5
    u=min(a*.6,c*.6,b)
    if not u:return [(x-a,z-c,d),(x+a,z-c,d),(x+a,z+c,d),(x-a,z+c,d)]
    return [(x+dx,z+dz,d) for dx,dz in [(-a+u,-c),(a-u,-c),(a,-c+u),(a,c-u),(a-u,c),(-a+u,c),(-a,c-u),(-a,-c+u)]]

def panel(k,x,z,d,w,h,t=.14,b=.012):
    # d is the outside plane. Chamfer the face and both arrises in section.
    b=min(b,h*.17,w*.17,t*.34)
    rings=[rect(x,z,d-t,w,h,b),rect(x,z,d-b,w,h,b)]
    if b:rings.append(rect(x,z,d,w-1.6*b,h-1.6*b,b*.52))
    loft(k,rings)

def mould(k,x,z,d,w,h,profile):
    rings=[rect(x,z,d+out,w+2*inc,h+2*inc) for inc,out in profile]
    loft(k,rings+[rings[0]],False)

def border(x,z,d,w,h,s=1,k='Carved'):
    mould(k,x,z,d,w,h,[(i*s,e*s) for i,e in [(0,-.045),(0,.047),(.029,.073),(.055,.073),(.055,.043),(.099,.047),(.139,.102),(.164,.102),(.18,.087),(.18,-.045)]])

def course(x,z,d,w,profile,k='Carved'):
    rings=[]
    for h,e in profile:
        rings.append([(x-w*.5-e,z+h,d-.72),(x+w*.5+e,z+h,d-.72),(x+w*.5+e,z+h,d+e),(x-w*.5-e,z+h,d+e)])
    loft(k,rings)

def hub(k,x,z,d,prof,n=56):
    loft(k,[[(x+r*cos(a*tau/n),z+y,d+r*sin(a*tau/n)) for a in range(n)] for y,r in prof],True,True)

def archivolt(k,x,z,prof,n=52,a=0,b=pi):
    loft(k,[[(x+r*cos(v),z+r*sin(v),q) for r,q in prof] for v in (a+(b-a)*j/n for j in range(n+1))])

def tube(k,points,r,n=7):
    points=list(map(Vector,points))
    w=Vector((.12,.11,1))
    rings=[]
    for i,p in enumerate(points):
        tangent=(points[min(i+1,len(points)-1)]-points[max(i-1,0)]).normalized()
        u=tangent.cross(w).normalized()
        w=u.cross(tangent).normalized()
        t=r[i] if isinstance(r,list) else r
        rings.append([p+t*(cos(j*tau/n)*u+sin(j*tau/n)*w) for j in range(n)])
    loft(k,rings,True,True)

def acanthus(x,z,d,turn,level):
    # Sculpted folded blades with rolled tips, cleft lobes and a raised central vein.
    def at(u,v):
        b=abs(u)
        a=turn+u*(.21+.171*sin(pi*v))*(.98-.93*v**10)
        tooth=(.5+.5*cos(9*pi*v))**.45
        r=.505+.06*level+.088*v+.143*v**4+.051*(1-b)**3+.055*tooth*b
        y=v*(.57-.045*level)-.184*v**9-.105*b*b*tooth*sin(pi*v)+.245*level
        return (x+cos(a)*r,z+y,d+sin(a)*r)
    vs=[at(i/4-1,j/17) for j in range(18) for i in range(9)]
    add('Carved',vs,[(a,a+1,a+10,a+9) for a in range(17*9) if a%9<8],True)
    tube('Cream',[at(0,i/11) for i in range(12)],[.018-.009*i/11 for i in range(12)],6)

def capital(x,z,d):
    hub('Cream',x,z,d,[(0,.51),(.04,.55),(.072,.55),(.1,.51),(.49,.54),(.71,.594),(.796,.69),(.828,.705),(.892,.69)])
    for i in range(8):
        acanthus(x,z+.075,d,tau*i/8,0)
        acanthus(x,z+.075,d,tau*(i+.5)/8,1)
    for i in range(4):
        a=pi*.25+i*pi*.5
        for sign in [-1,1]:
            def pos(y,r,o):
                return x+cos(a)*r+sin(a)*o*sign,z+y,d+sin(a)*r-cos(a)*o*sign
            path=[pos(.29,.49,.28),pos(.402,.577,.205),pos(.48,.63,.162),pos(.583,.706,.124),pos(.62,.752,.116)]
            for j in range(39):
                t=-.78+j*.213
                r=.159-j*.0036
                path.append(pos(.703+r*sin(t),.824+r*cos(t),.107))
            tube('Carved',path,[.068-.038*j/(len(path)-1) for j in range(len(path))],10)
            tube('Cream',[(p[0]+sin(a)*sign*.06,p[1],p[2]-cos(a)*sign*.06) for p in path],.013)
    # Real concave abacus, curved faces between its horns.
    sections=[]
    for h,r in [(.856,.708),(.894,.744),(.932,.748),(.951,.725),(.997,.781),(1.073,.788)]:
        row=[]
        for j in range(4):
            t=pi*.5*j
            for i in range(12):
                u=i/6-1
                b=r*(.804+u*u*.196)
                row.append((x+b*cos(t)+u*r*sin(t),z+h,d+b*sin(t)-u*r*cos(t)))
        sections.append(row)
    loft('Carved',sections)

def light(x,z,d,w,h,k='Amber'):
    panel('Recess',x,z,d-.064,w+.28,h+.24,.24)
    border(x,z,d-.078,w+.018,h+.02,.78)
    panel(k,x,z,d,w,h,.083)
    mould('Walnut',x,z,d,w-.174,h-.19,[(0,-.018),(0,.071),(.035,.088),(.094,.088),(.094,-.017)])
    for i in [-1,0,1]:
        panel('Walnut',x+w*.244*i,z,d+.099,.089,h,.146,.008)
    panel('Walnut',x,z+h*.19,d+.112,w,.083,.15)
    panel('Slate',x,z-h*.5-.064,d+.164,w+.36,.052,.333)

# Outer shell behind the recessed loggia. Pilasters are tied into the barrel vault.
panel('Lime',0,9.3,-3.48,44,18.6,31.52)
panel('Lime',0,6.12,-35,42.4,12.24,16)
panel('Ice',0,12.31,-34.96,43, .14,16.3)
panel('Pale',0,2.38,-.245,44,4.76,3.3)
panel('Lime',0,17.355,0,44,2.43,3.52)
for sign in [-1,1]:
    panel('Lime',sign*17.99,10.48,-.01,8.02,11.46,3.49)
    panel('Lime',sign*13.046,15.151,-.002,2.104,2.006,3.518)
    panel('Lime',sign*13.425,9.43,-.002,1.27,9.5,3.517)
    panel('Carved',sign*12.702,9.422,-.078,.21,9.5,1.193)
    panel('Cream',sign*12.584,9.41,-.245,.19,9.497,1.128)
    panel('Lime',sign*12.23,9.41,-.625,1.97,9.40,2.9)
for i in range(-2,3):
    group='Loggia'
    x=i*4.8
    Z=14.16
    for j in range(48):
        l,r=-2.4+j*.1,-2.4+(j+1)*.1
        hl=Z+sqrt(max(0,1.978**2-l*l))
        hr=Z+sqrt(max(0,1.978**2-r*r))
        loft('Lime',[[(x+l,hl,q),(x+r,hr,q),(x+r,16.161,q),(x+l,16.161,q)] for q in (-3.49,-.003)])
    archivolt('Carved',x,Z,[(1.81,-.208),(1.81,.024),(1.847,.066),(1.882,.066),(1.903,.016),(1.936,.016),(1.965,.11),(1.995,.132),(2.035,.13),(2.066,.093),(2.066,-.205)])
    archivolt('Cream',x,Z,[(1.814,-3.45),(1.814,-.184),(1.974,-.184),(1.974,-3.45)])
    for q,r in [(-.43,1.75),(-1.85,1.76),(-2.31,1.69)]:
        archivolt('Carved',x,Z,[(r,q),(r,q+.058),(r+.039,q+.071),(r+.039,q+.139),(r+.1,q+.171),(1.86,q+.173),(1.86,q)])
    for h in range(13):
        archivolt('Lime',x,Z,[(1.41,-2.79),(1.41,-2.36),(1.754,-2.36),(1.754,-2.79)],6,pi*h/13+.004,pi*(h+1)/13-.004)
    archivolt('Carved',x,Z,[(1.26,-2.756),(1.26,-2.371),(1.29,-2.36),(1.327,-2.291),(1.36,-2.307),(1.418,-2.378),(1.48,-2.378),(1.48,-2.75)])
    archivolt('Glaze',x,Z,[(.001,-2.76),(.001,-2.59),(1.275,-2.59),(1.275,-2.76)])
    for j in (-1,0,1):
        h=sqrt(1.28**2-(.62*j)**2)
        panel('Walnut',x+.62*j,Z+h*.5,-2.46,.091,h,.15)
    panel('Walnut',x,Z,-2.469,2.615,.127,.175)
    for s in [-1,1]:
        panel('Cream',x+s*1.751,9.51,-2.36,.74,9.4,.61)
        panel('Lime',x+s*1.616,9.46,-2.267,.067,9.41,.138)
    for j,(z,h) in enumerate([(6.337,2.89),(10.02,1.835)]):
        light(x,z,-2.481,2.724,h,'Glaze' if i==-1 else 'Amber')
    for z,h in [(8.43,1.04),(12.533,2.643)]:
        panel('Lime',x,z,-2.603,2.91,h+.27,.31)
        for j in [-1,1]:
            border(x+j*.665,z,-2.431,1.074,h-.16,.44)
            panel('Cream',x+j*.665,z,-2.426,1.14,h-.1,.21)
    for j in [-1,1]:
        tube('Bronze',[(x+j*1.46,13.933,-1.62),(x+j*1.46,13.391,-1.62)],.017)
        hub('Opal',x+j*1.46,13.35,-1.62,[(-.07,.022),(-.048,.043),(.008,.061),(.04,.053),(.101,.028)],12)
for i in range(6):
    x=(i-2.5)*4.8
    d=-.433
    group='Colonnade'
    panel('Cream',x,9.47,-.603,.945,9.46,2.71)
    panel('Carved',x,4.878,.251,1.432,.19,1.437)
    hub('Carved',x,4.96,d,[(0,.691),(.082,.689),(.118,.661),(.134,.616),(.166,.593),(.207,.622),(.242,.622),(.285,.567),(.317,.557),(3.8,.538),(7.941,.506),(8.031,.54),(8.122,.543)])
    group='Capital'
    capital(x,13.08,d)

group='Risali'
for side in [-1,1]:
    x=side*18
    panel('Joint',x,10.03,.236,7.44,10.59,.41)
    for row in range(20):
        n=5+row%2
        w=5.96/n
        for i in range(n):
            panel('Lime',x+w*(i-(n-1)*.5),4.8+.527*(row+.5),.312,w-.016,.51,.115,.011)
    for offset in (-3.384,3.384):
        for j in range(5):
            for i in range(4):
                panel('Cream',x+offset,4.76+.529*(i+4*j+.5),.441,.792,.524,.27)
            course(x+offset,4.766+2.106*j,.438,.805,[(0.,0),(.075,.063),(.13,.085),(.165,.085)])
        panel('Carved',x+offset,10.07,.473,.155,10.6,.083)
    panel('Lime',x,16.75,.287,7.756,2.95,.36)
    border(x,16.75,.283,5.34,1.98,1.54)
    border(x,12.855,.313,1.345,1.403,.93)
    panel('Lime',x,12.855,.355,1.32,1.419,.094)
    for k in range(-4,5):
        a=k*.283
        tip=(x+sin(a)*.31,11.96-.397*cos(a),.487)
        tube('Carved',[(x,11.995,.417),(x+sin(a)*.28,11.877-.1*cos(a),.575),tip],[.024,.07,.009])
    hub('Carved',x,13.688,.476,[(-.23,.049),(-.19,.124),(-.111,.156),(.048,.167),(.115,.111),(.136,.05)],24)
    for sign in (-1,1):
        for k in range(-3,4):
            path=[]
            for j in range(24):
                t=j*.29
                r=.105*(1-j/25)
                path.append((x+k*.095+r*cos(t),12.854+sign*(.886+.023*abs(k)+r*sin(t)),.445+.083*cos(k*.55)))
            tube('Carved',path,.03)
    course(x,15.224,.385,7.764,[(0,0),(.058,.096),(.126,.096),(.151,.184),(.231,.208),(.272,.265),(.327,.265)])
    panel('Ice',x,15.572,.655,8.263,.059,.61)
    for y in [4.231,4.491]:
        course(x,y,0,7.845,[(0,0),(.096,.353),(.231,.388)])
    panel('Shade',x,2.59,.04,7.876,3.427,.682)
    for row in range(6):
        w=7.872/(5+row%2)
        for i in range(5+row%2):
            panel('Pale',x+(i-(4+row%2)*.5)*w,1.192+row*.557,.135,w-.023,.534,.142)
    for u in (-1.194,1.194):
        light(x+u,2.856,.24,1.443,1.682,'Glaze')
    panel('Granite',x,1.047,.212,7.87,.42,.242)
    course(x,1.24,.146,7.78,[(0,.036),(.074,.141),(.103,.14),(.154,.096)])

group='Vestibule'
for i in [-1,0,1]:
    x=i*4.8
    for s in [-1,1]:
        a=x+s*1.829
        panel('Pale',a,2.579,.032,.88,3.53,.61)
        panel('Granite',a,1.08,.109,.89,.54,.207)
        border(a,2.985,.053,.653,1.55,.47)
        panel('Bronze',a,2.985,.113,.616,1.513,.135)
        border(a,1.773,.043,.661,.441,.445)
        course(a,1.369,.046,.855,[(0,.026),(.058,.11),(.116,.115)])
    panel('Recess',x,2.61,-.222,3.03,3.64,.52)
    border(x,2.402,-.027,2.653,3.191,1.116)
    panel('Walnut',x,2.409,-.11,2.616,3.123,.109)
    for s in [-1,1]:
        a=x+s*.609
        mould('Walnut',a,2.416,-.068,1.008,2.864,[(0,0),(.067,.093),(.087,.09),(.092,.014)])
        for k in range(2):
            z=1.744+1.371*k
            if k:panel('Amber',a,z,-.038,.947,1.172,.092)
            else:panel('Walnut',a,z,-.013,.917,1.158,.085)
            mould('Bronze',a,z,-.024,.897,1.102,[(0,0),(.018,.035),(.035,.035),(.038,0)])
        for y in (1.01,2.397,3.784):
            panel('Walnut',a,y,.037,1.14,.097,.154)
        for y in [1.32,2.116,2.865,3.63]:
            hub('Bronze',a+s*.577,y,.053,[(0,.021),(.121,.021)],12)
        u=a-.405*s
        tube('Bronze',[(u,2.12,-.01),(u,2.12,.071),(u,2.15,.095),(u,2.69,.095),(u,2.72,.071),(u,2.72,-.01)],.023,12)
        panel('Bronze',a,.958,.035,1.116,.132,.045)
    course(x,4.02,-.067,2.87,[(0,0),(.094,.074),(.15,.128),(.225,.179)])
    panel('Opal',x,4.011,.166,1.518,.045,.112)
for s in (-1,1):
    x=10.639*s
    panel('Pale',x,2.616,.023,7.138,3.76,.428)
    for a in [-3.14,3.14]:
        panel('Cream',x+a,2.63,.118,.41,3.82,.33)
        course(x+a,1.18,.117,.412,[(0,.085),(.121,.095),(.21,.02)])
    panel('Granite',x,1.055,.128,6.99,.43,.28)
course(0,4.293,.001,44.035,[(0,0),(.047,.16),(.079,.193),(.126,.198),(.155,.19),(.217,.274),(.254,.32),(.317,.38),(.404,.387)])
panel('Slate',0,4.718,.457,44.837,.052,3.949)
panel('Ice',0,4.763,.47,44.865,.054,3.96)

group='Entablature'
for x,w,d in [(0,28.28,.0),(-18,7.91,.37),(18,7.91,.37)]:
    course(x,17.963,d,w,[(0,0),(.048,.12),(.153,.123),(.188,.154),(.224,.206),(.284,.219),(.351,.192),(.514,.209),(.549,.267),(.612,.261),(.841,.269),(.86,.61),(.922,.63),(.991,.609),(1.037,.604),(1.052,.71),(1.126,.747),(1.225,.845),(1.279,.854)])
    n=round(w/.553)
    for i in range(n):
        xx=x+(i-(n-1)/2)*w/n
        panel('Carved',xx,18.693,d+.554,.211,.299,.399,.025)
        panel('Cream',xx,18.799,d+.607,.283,.094,.418)
        panel('Carved',xx,18.603,d+.581,.138,.093,.173)
        for s in (-1,0,1):
            panel('Carved',xx+.175*s,18.311,d+.276,.111,.154,.189,.023)
    panel('Slate',x,19.273,d+.914,w+1.803,.073,4.78)
    panel('Ice',x,19.344,d+.932,w+1.822,.095,4.79)
panel('Cream',0,20.23,-2.066,30.77,3.715,9.717)
for i in range(-4,5):
    x=i*2.365
    panel('Glaze',x,20.008,-1.992,1.123,1.169,.18)
    border(x,20.008,-1.977,1.112,1.19,.524)
    panel('Carved',x,20.752,-1.823,.125,.297,.3)
for i in range(-5,5):
    x=(i+.5)*2.365
    panel('Carved',x,20.17,-1.848,.526,1.634,.41)
    border(x,20.515,-1.834,.238,.223,.397)
    panel('Cream',x,20.515,-1.757,.151,.152,.173)
for s in (-1,1):
    for i in range(5):
        for j in range(3):
            panel('Lime',s*(11.994+1.133*(j+.5)),19.38+i*.477,-1.85,1.119,.456,.34)
    panel('Carved',s*11.858,20.69,-1.741,.177,2.322,.337)
course(0,20.951,-1.888,30.86,[(0,0),(.063,.129),(.19,.178),(.221,.219),(.259,.355),(.31,.36),(.398,.427),(.486,.511)])
panel('Slate',0,22.017,-1.855,30.954,.078,9.921)
panel('Ice',0,22.092,-1.84,30.998,.094,9.978)
panel('Lime',0,22.299,-26.32,27.5,7.78,11.688)
for y in [21.64,25.89,26.21]:
    panel('Carved',0,y,-26.184,27.894,.224,11.959)
for i in range(-3,4):
    x=i*2.65
    archivolt('Carved',x,24.38,[(1.047,-26.412),(1.047,-26.073),(1.101,-26.009),(1.144,-26.02),(1.205,-26.177),(1.205,-26.411)])
    panel('Cream',x-1.304,23.134,-26.156,.264,2.611,.279)

# Granite revetments. The offset panels and honed coping meet the existing collision strip.
group='Terrace'
for sign in [-1,1]:
    for j in range(11):
        x=sign*(8.49+.982*j)
        panel('Granite',x,.462,4.876,.974,.88,.121,.011)
        panel('Granite',x,.849,4.931,.979,.119,1.006,.014)
        panel('Ice',x,.928,4.946,.984,.053,1.179,.008)
    for j in range(6):
        x=8.097*sign
        panel('Granite',x,.477,5.996-.221*j,.169,.903,.223,.008)
        panel('Ice',x,.941,5.993-.221*j,.18,.059,.224,.011)
for j in range(6):
    for i in range(16):
        panel('Granite',i-7.5,.14*(j+.5),6.144-j*.36,.992,.136,.096,.009)

def assemble():
    collections={}
    for (name,k),(vs,fs,smooth) in pieces.items():
        if name not in collections:
            c=bpy.data.collections.new(name)
            sc.collection.children.link(c)
            collections[name]=c
        m=bpy.data.meshes.new(name+'_'+k)
        m.from_pydata(vs,[],fs)
        m.materials.append(mats[k])
        for i in smooth:m.polygons[i].use_smooth=True
        m.validate()
        bm=bmesh.new()
        bm.from_mesh(m)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        bm.to_mesh(m)
        bm.free()
        o=bpy.data.objects.new(m.name,m)
        collections[name].objects.link(o)
    for area in bpy.context.screen.areas:
        if area.type=='VIEW_3D':
            v=area.spaces.active
            v.shading.color_type='MATERIAL'
            v.clip_end=400
            v.region_3d.view_distance=40
            v.region_3d.view_location=(0,0,10)
            v.region_3d.view_rotation=Vector((-8,37,2)).to_track_quat('-Z','Y')
    print("Portico:",len(pieces),"parts,",sum(len(fs) for vs,fs,ss in pieces.values()),"polygons")
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(root/'build'/'Donbass-Opera.blend'),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(root/'memory/opera/portico.glb'),export_format='GLB',export_animations=False,export_yup=True,export_cameras=False)
assemble()
