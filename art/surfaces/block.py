"""Low draw call, three dimensional street silhouettes visible through the snow.
These distant dwellings are scenery, not part of the footprint of the theatre."""
from pathlib import Path
import math,sys,random
import bpy
sys.path.insert(0,str(Path(__file__).parent))
import carve as c
from carve import pivot,block,tube,turned,OUT
R=random.Random(822)
def wall(p,yaw,count,num=3,stories=3):
    pivot(p,yaw)
    span=count*3.13
    high=stories*3.14+.67
    stone=R.choice(['Sienna','Ochre','Lime'])
    def put(mat,x,y,z,w,h,d):
        block(mat,(x,y,z),(w,h,d),0)
    # Piers and infill panels have distinct returns at the window recesses.
    put(stone,0,high*.5,-4.2,span,high,8.02)
    put('Granite',0,.405,.028,span+.18,.81,.52)
    put('Trim',0,.879,.025,span+.2,.128,.565)
    for i in range(count):
        x=(i+.5-count*.5)*3.13
        put(stone,x-1.17,high*.5,-.064,.79,high,.38)
        put(stone,x+1.17,high*.5,-.064,.79,high,.38)
        if i%num==0:
            put('Trim',x-1.47,high*.5,.135,.32,high,.171)
            for y in (1.,3.57,high-.37):
                put('Trim',x-1.47,y,.134,.411,.22,.291)
        for floor in range(stories):
            y=2.22+floor*3.14
            put(stone,x,y-1.119,-.062,1.56,.629,.38)
            put(stone,x,y+1.22,-.062,1.56,.89,.38)
            for side in (-1,1):
                put('Trim',x+side*.813,y,.114,.117,1.915,.198)
            put('Trim',x,y+.947,.182,1.94,.188,.349)
            put('Dark',x,y,-.133,1.56,1.655,.016)
            lit=R.choice(('Off','Off','Off','Dim','Honey','Lamp','Amber'))
            for side in (-1,1):
                put(lit,x+side*.349,y,-.087,.606,1.55,.088)
                if lit!='Off':
                    put('Shade',x+side*.586,y,-.04,.134,1.54,.054)
                put('Dark',x+side*.349,y+.363,-.024,.701,.056,.053)
            if i%num==1 and floor>0:
                put('Granite',x,y-.849,.46,2.13,.221,1.049)
                put('Iron',x,y-.684,.977,2.13,.251,.075)
                put('Iron',x,y-.021,.977,2.13,.089,.075)
                put('Snow',x,y+.032,.977,2.147,.048,.086)
                for j in range(10):
                    put('Iron',x-.963+j*.214,y-.333,.977,.036,.64,.04)
                for sign in (-1,1):
                    put('Iron',x+sign*1.03,y-.021,.536,.06,.073,.893)
                    put('Iron',x+sign*1.03,y-.427,.951,.085,.822,.085)
            else:
                put('Trim',x,y-.844,.129,1.821,.123,.414)
                put('Snow',x,y-.761,.242,1.787,.054,.224)
        if i%3==0:
            put('Granite',x,high+.698,-1.2,.51,1.32,.886)
            put('Slate',x,high+1.362,-1.2,.669,.125,1.)
            put('Snow',x,high+1.468,-1.2,.64,.086,1.)
    for y,h,dep in ((3.581,.119,.22),(high-.406,.182,.276),(high-.168,.198,.427),(high+.023,.104,.621)):
        put('Trim',0,y,dep*.39,span+.471,h,dep)
    put('Slate',0,high+.143,-1.43,span+.708,.168,4.104)
    put('Snow',0,high+.265,-1.43,span+.736,.14,4.173)
    for x in (-span*.414,span*.412):
        tube('Iron',[(x,.34,.669),(x,.66,.323),(x,1.14,.287),(x,high-.48,.287),(x,high-.2,.478)],.073,7)
        for k in range(stories):
            turned('Iron',(x,2.88+3.14*k,.287),[(0,.097),(.086,.097)],7)
c.region="Across"
wall((36.15,0,-23.85),.045,8,4,3)
wall((38.7,0,-5.7),-math.pi/2,9,3,4)
wall((39.5,0,16.3),-math.pi/2,5,3,3)
# Accumulated snow at the far pavement breaks the straight ground contact.
pivot()
for j in range(25):
    x=23.85+j*.62
    z=-23.09+.19*math.cos(j*.8)
    h=.21+.37*R.random()
    c.bulb("Snow",(x,-.06,z),(.78+.46*R.random(),h,.66+.44*R.random()),10,4)
    if j%5==1:
        for i in range(13):
            bx=x+R.uniform(-.45,.45)
            end=(bx+R.uniform(-.35,.35),R.uniform(.61,1.63),z+1+R.uniform(-.25,.25))
            tube('Iron',[(bx,.04,z+.88),(bx,.37,z+.97),end],[.025,.016,.006],5)
            if i%3==0:
                c.bulb("Snow",(bx,.52,z+1.),(.288,.128,.203),7,3)
# Warm windows are a mesh with baked emission values. Use one draw per batch.
tint={'Trim':'a19889','Sienna':'866955','Ochre':'9a805d','Lime':'7b7f77','Granite':'554a46','Snow':'d8e6f4','Dark':'292931','Iron':'24323b','Slate':'343945','Off':'243954','Honey':'f5b760','Lamp':'ffde9e','Amber':'d98849','Dim':'926b4a','Shade':'532918'}
for glow in (False,True):
    verts=[];faces=[];rgb=[]
    for (_,m),(v,f) in c.groups.items():
        if (m in ('Honey','Lamp','Amber','Dim','Off','Shade'))!=glow:continue
        color=(*((int(tint[m][i:i+2],16)/255)**2.2 for i in (0,2,4)),1.)
        k=len(verts);verts.extend(v);faces.extend([tuple(j+k for j in a) for a in f]);rgb.extend([color]*len(v))
    name='Windows' if glow else 'Terrace'
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.validate()
    mesh.update()
    colors=mesh.color_attributes.new('Paint','BYTE_COLOR','POINT')
    for i,col in enumerate(rgb): colors.data[i].color=col
    mesh.color_attributes.active_color=colors
    mesh.color_attributes.render_color_index=0
    o=bpy.data.objects.new(name,mesh)
    mat=bpy.data.materials.new(name=name)
    mesh.materials.append(mat)
    bpy.context.collection.objects.link(o)
    print(name,len(verts),len(faces))
bpy.ops.export_scene.gltf(filepath=str(OUT/'terrace.glb'),export_format='GLB',export_vertex_color='ACTIVE',export_apply=True,export_yup=True,export_tangents=False,export_animations=False,export_cameras=False,export_lights=False)
