"""Two linen leaves share one fitted panel. Geometry in local metres.
Blender 4.5: -b --factory-startup -noaudio -t 3 -P art/architecture/voile.py
The lace repeats over eight arches, with the braid secured at each peak.
"""
from pathlib import Path
from math import sin,cos,pi,tau
import bpy
from mathutils import Vector

BASE = Path(__file__).resolve().parents[2]
TARGET = BASE/'memory/opera/architecture'
WORK = BASE/'build/architecture'
WORK.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
W,H=.719,2.85
points,faces,yarn=[],[],[]


def vertex(x,dy,depth,dye):
    # Centre of gathering tape at the top. Broader waves at the free edge.
    u=x/W+.5
    v=1.-dy/H
    phase=u*33.38+.96*sin(10.6*u+2.6*v)+.41*sin(u*23.4)
    ripple=(.022+.013*v)*(sin(phase)+.27*cos(phase*1.93))
    y=dy-H*.5+.011*v*v*sin(phase-.76)
    points.append((x,-(ripple+depth),y))
    yarn.append(dye)


def sheet(z,tag):
    n=160
    at=len(points)
    heights=[-.0007,.001,.005,.009,.014,.028,.044,.052,.059,.069,.083,.101,.12,.143,.152,.166,.18,.194,.211,.234,.26,.283,.306]
    heights+=[.308+(H-.308)*j/38. for j in range(39)]
    for j,y in enumerate(heights):
        for i in range(n+1):
            u=i/n
            # A double turned bottom hem. The seam casts into the weave.
            lip=.0017*(1.-min(1.,abs(y-.009)/.008))+.0012*(1.-min(1.,abs(y-.053)/.008))
            vertex(W*(u-.5),y,z+lip,tag)
            if i*j:
                a=at+j*(n+1)+i
                faces.append((a-n-2,a-n-1,a,a-1))


def braid(path,r=.0016,dye=.64,n=6):
    """Raised soutache laid on the fitted pleats, independent of the weave."""
    at=len(points)
    for i,(x,y,z) in enumerate(path):
        direction=Vector(path[min(len(path)-1,i+1)])-Vector(path[max(0,i-1)])
        nx,ny=Vector((-direction.y,direction.x)).normalized()
        for k in range(n):
            angle=k*tau/n
            v=cos(angle)*r
            vertex(x+v*nx,y+v*ny,z+r*sin(angle),dye)
            if i:
                a=at+i*n+k
                b=at+i*n+(k+1)%n
                faces.append((a-n,b-n,b,a))
    faces.append(tuple(reversed(range(at,at+n))))
    faces.append(tuple(range(len(points)-n,len(points))))


sheet(0.,0.)
for sign in (-1,1):
    for x,r,kind in [(.359,.0028,.31),(.354,.00167,.62),(.349,.001,.41)]:
        braid([(x*sign,H*j/69.,.001) for j in range(70)],r,kind)
for y,r,kind in [(0.,.0028,.34),(.012,.00174,.72),(.051,.0022,.63),
                 (.057,.00153,.32),(.151,.00158,.55),(.159,.0019,.32)]:
    braid([((u/160.-.5)*W,y,.0019) for u in range(161)],r,kind)
# The outer scallop, the small loop under it and the drop are real holes.
for j in range(8):
    w=W/8
    cx=-W/2+(j+.5)*w
    arc=[(cx+w*(t-.5),-.002-.031*sin(t*pi),.0014) for t in (i/20 for i in range(21))]
    braid(arc,.0021,.64)
    braid([(x,.75*y-.0002,z) for x,y,z in arc],.00116,.32,5)
    for k in range(1,8):
        t=k*pi/8.
        x=cx-w*.5*cos(t)
        y=-.002-.03*cos(.5*pi*cos(t))
        braid([(x+.0026*sin(a*tau/10),y-.0036+.0047*cos(a*tau/10),.002) for a in range(11)],.00093,.34,4)
    for sign in (-1,1):
        braid([(cx+sign*.0182*sin(i*pi/13),-.001-.0231*i/13,.0021) for i in range(14)],.00151,.34,5)
    braid([(cx+.0082*sin(i*pi/9),-.011+.0117*cos(i*pi/9),.0017) for i in range(19)],.00135,.66)
    # A teardrop and two feather stitches over the upper band.
    for sign in (-1,1):
        braid([(cx+sign*(.013+.026*i/18.),.093+.01*cos(i*pi/18.),.0015) for i in range(19)],.00122,.54,4)
    braid([(cx+.022*sin(i*pi/14),.101+.035*cos(i*pi/14),.0011) for i in range(29)],.00114,.74,5)

mesh=bpy.data.meshes.new("EmbroideredLinen")
mesh.from_pydata(points,[],faces)
mesh.validate(verbose=True)
ink=mesh.color_attributes.new(name="Stitch",domain='POINT',type='BYTE_COLOR')
ink.data.foreach_set('color_srgb',[z for p in yarn for z in (p,p,p,1.)])
mesh.color_attributes.active_color=ink
for f in mesh.polygons:
    f.use_smooth=True
uv=mesh.uv_layers.new(name='Warp')
for i,loop in enumerate(mesh.loops):
    x,d,y=points[loop.vertex_index]
    uv.data[i].uv=(x/W+.5,y/H+.5)
o=bpy.data.objects.new('Voile',mesh)
bpy.context.scene.collection.objects.link(o)
bpy.context.view_layer.objects.active=o
o.select_set(True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(WORK/'Voile.blend'),compress=True)
bpy.ops.export_scene.gltf(filepath=str(TARGET/'voile.glb'),export_format='GLB',export_animations=False,
    export_yup=True,export_vertex_color='ACTIVE',export_materials='NONE')
print(len(points),len(mesh.loop_triangles))

