"""Blender 4.5 source mesh shop. Coordinates are X, up, Z in metres of the live scene."""
import bpy, bmesh, sys, os, math
from math import sin, cos, pi, tau, sqrt
from mathutils import Vector as V, Matrix
from pathlib import Path
from collections import defaultdict

ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'memory'/'arena'/'structure'
WORK=ROOT/'build'/'assembly'
OUT.mkdir(exist_ok=True,parents=True)
WORK.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
X,Y,Z=[V(a) for a in ((1,0,0),(0,1,0),(0,0,1))]
I=Matrix.Identity(3)
def blender(v):return (v[0],-v[2],v[1])
def color(hex):
    return (*tuple((int(hex[i:i+2],16)/255.)**2.16 for i in (0,2,4)),1.)
def proj(a,n):
    if abs(n.dot(a))>.997:
        a=(Z if abs(n.dot(Z))<.95 else Y)
    return (a-a.dot(n)*n).normalized()
def signed(x,e):
    return math.copysign(abs(x)**e,x)

class Fabricate:
    """Profile sweeps. One continuous outer loop across every rounded shell edge."""
    def __init__(self):
        self.v=[];self.f=[];self.colors=[];self.uvs=[]
    def vertex(self,p,m,shade=1.):
        self.v.append(blender(p))
        self.uvs.append((m[1]/8.,1.-shade))
        self.colors.append(color(m[0]))
        return len(self.v)-1
    def stitch(self,a,b):
        for i in range(len(a)):
            self.f.append((a[i-1],a[i],b[i],b[i-1]))
    def rings(self,loops,cap=True):
        if cap:self.f.append(tuple(reversed(loops[0])))
        for a,b in zip(loops,loops[1:]):self.stitch(a,b)
        if cap:self.f.append(tuple(loops[-1]))
    def lathe(self,p,axis,profile,m,n=12,dot=X,cap=True):
        p=V(p);e=V(axis).normalized();a=proj(dot,e);b=e.cross(a)
        rays=[a*cos(i*tau/n)+b*sin(i*tau/n) for i in range(n)]
        loops=[]
        for h,r,*value in profile:
            loops.append([self.vertex(p+e*h+q*r,m,*value) for q in rays])
        self.rings(loops,cap)
    def rod(self,a,b,r,m,n=8,edge=0.):
        delta=V(b)-V(a);d=delta.length
        profile=[(0,r-edge),(edge,r),(d-edge,r),(d,r-edge)] if edge else [(0,r),(d,r)]
        self.lathe(a,delta,profile,m,n)
    def bend(self,path,r,m,n=8,dot=X):
        path=list(map(V,path))
        a=dot;loops=[]
        for i,p in enumerate(path):
            e=(path[min(len(path)-1,i+1)]-path[max(0,i-1)]).normalized()
            a=proj(a,e);b=e.cross(a)
            radius=r[i] if isinstance(r,(tuple,list)) else r
            loops.append([self.vertex(p+radius*(a*cos(j*tau/n)+b*sin(j*tau/n)),m) for j in range(n)])
        self.rings(loops)
    def plate(self,p,u,v,a,b,h,m,radius=0.,bevel=0.,corners=2):
        """Extrude a rounded rectangle of size a by b along its normal."""
        p,u,v=V(p),V(u).normalized(),V(v).normalized()
        n=u.cross(v).normalized()
        assert abs(u.dot(v))<.001
        radius=min(radius,min(a,b)*.494)
        bevel=min(radius*.88,bevel,h*.45)
        loops=[]
        for z,k in ([(-h*.5,bevel),(-h*.5+bevel,0),(h*.5-bevel,0),(h*.5,bevel)] if bevel else [(-h*.5,0),(h*.5,0)]):
            row=[]
            for j,(sx,sy) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1))):
                ctr=p+n*z+sx*u*(a*.5-radius)+sy*v*(b*.5-radius)
                if radius:
                    for i in range(corners+1):
                        angle=(j+i/corners)*pi/2.
                        row.append(self.vertex(ctr+(radius-k)*(u*cos(angle)+v*sin(angle)),m))
                else:row.append(self.vertex(ctr,m))
            loops.append(row)
        self.rings(loops)
    def box(self,p,size,m,r=0.,bevel=0.,c=2,rot=I):
        self.plate(p,rot@X,rot@Y,*size,m,r,bevel,c)
    def beam(self,a,b,w,h,m,axis=Y,r=0.):
        delta=V(b)-V(a)
        e=delta.normalized()
        up=proj(axis,e)
        self.plate(V(a)+delta*.5,up.cross(e),up,w,h,delta.length,m,r,0.,1)
    def bolt(self,p,n,r,m,washer=True):
        p=V(p);n=V(n).normalized()
        if washer:
            self.lathe(p,n,[(0.,r*1.52,.68),(.215*r,1.52*r),(.26*r,1.44*r)],m,10)
        self.lathe(p,n,[(.225*r if washer else -.05*r,r),(.833*r,r),(.946*r,r*.871)],m,6)
    def mesh(self,name,ao=0,smooth=.719):
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata(self.v,[],self.f)
        assert not mesh.validate(),name
        mesh.update()
        bm=bmesh.new()
        bm.from_mesh(mesh)
        for e in bm.edges:
            e.smooth=e.calc_face_angle(0.)<smooth
        for f in bm.faces:
            f.smooth=True
        bm.to_mesh(mesh)
        bm.free()
        if ao:
            from mathutils.bvhtree import BVHTree
            tree=BVHTree.FromPolygons([v.co.copy() for v in mesh.vertices],[tuple(f.vertices) for f in mesh.polygons],epsilon=.000007)
            rays=[]
            for s in range(ao):
                z=s/ao*1.9-.95
                a=s*2.39996323
                rays.append(V((cos(a)*sqrt(1-z*z),sin(a)*sqrt(1-z*z),z)))
            for i,v in enumerate(mesh.vertices):
                origin=v.co+v.normal*.00079
                occ,weight=0.,0.
                for ray in rays:
                    scale=v.normal.dot(ray)
                    if scale<.05:continue
                    weight+=scale
                    hit=tree.ray_cast(origin,ray,.187)[3]
                    if hit:occ+=scale*(1.-hit/.187)**1.4
                u,v=self.uvs[i]
                self.uvs[i]=(u,min(.65,v+.604*occ/max(.05,weight)))
        attr=mesh.color_attributes.new(name="Finish",type="FLOAT_COLOR",domain="POINT")
        attr.data.foreach_set("color",[k for c in self.colors for k in c])
        layer=mesh.uv_layers.new(name="Paint")
        layer.data.foreach_set("uv",[k for loop in mesh.loops for k in self.uvs[loop.vertex_index]])
        ob=bpy.data.objects.new(name,mesh)
        bpy.context.collection.objects.link(ob)
        print(name,len(mesh.vertices),sum(len(f.vertices)-2 for f in mesh.polygons),"triangles",flush=True)
        return ob

def save(name):
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK/(name+".blend")),compress=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+".glb")),export_format="GLB",
        export_animations=False,export_cameras=False,export_lights=False,
        export_vertex_color="ACTIVE",export_materials="EXPORT",export_yup=True)

def clay(label,eye,target,fov=40.,width=1360):
    scene=bpy.context.scene
    scene.render.engine='BLENDER_WORKBENCH'
    scene.render.resolution_x=width
    scene.render.resolution_y=int(width*9/16)
    scene.render.resolution_percentage=100
    scene.render.film_transparent=False
    scene.render.image_settings.file_format='PNG'
    scene.render.filepath=str(WORK/(label+'.png'))
    scene.world=bpy.data.worlds.new('Studio')
    scene.world.color=(.063,.079,.095)
    shade=scene.display.shading
    shade.light='STUDIO'
    shade.studio_light='paint.sl'
    shade.color_type='SINGLE'
    shade.single_color=(.63,.63,.63)
    shade.background_type='WORLD'
    shade.show_specular_highlight=True
    shade.show_cavity=True
    shade.cavity_type='BOTH'
    shade.curvature_ridge_factor=.73
    shade.curvature_valley_factor=1.23
    shade.cavity_ridge_factor=.56
    shade.cavity_valley_factor=1.41
    scene.display.render_aa='16'
    camera=bpy.data.objects.new("Inspection",bpy.data.cameras.new("Inspection"))
    bpy.context.collection.objects.link(camera)
    camera.data.clip_start=.015;camera.data.clip_end=450.
    camera.data.angle=math.radians(fov)
    camera.location=V(blender(eye))
    camera.rotation_euler=(V(blender(target))-camera.location).to_track_quat('-Z','Y').to_euler()
    scene.camera=camera
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(camera,do_unlink=True)
