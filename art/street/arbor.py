"""Blender 4.5: three winter crowns and the berries behind the theatre rail."""
import sys
import random
from pathlib import Path
from math import sin, cos, pi, tau
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).parent))
from foundry import (bpy, V, X, Y, Z, O, unit, basis, Foundry, knots, smooth,
                     IRON, GOLD, MATERIALS, REV, ART)

def point_on(path,t):
    f=t*(len(path)-1)
    i=min(int(f),len(path)-2)
    return path[i].lerp(path[i+1],f-i)

def resample(sizes,steps):
    return [p.x for p in knots([(s,0,0) for s in sizes],steps)]

class Tree(Foundry):
    """The red channel holds ray visibility, green snow, blue berries.
    Branch UVs turn with the grain. Snow lies on the upper surface as a separate sweep.
    """
    def __init__(self,name,seed):
        super().__init__(name)
        self.rng=random.Random(seed)
        self.r=self.rng.uniform
        self.clusters=0

    def tube(self,pts,radii,n,berry=False,flare=False):
        rows=[]
        v_start=self.r(.1,.76)
        u_start=self.r(.03,.93)
        v=v_start
        u_span=min(1.,max(.038,6.32*radii[0]))
        if u_span>.54:u_span=1.
        length=0
        axis=None
        for i,(p,r) in enumerate(zip(pts,radii)):
            t=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
            a=(axis-t*axis.dot(t)).normalized() if axis is not None else basis(t)[0]
            b=t.cross(a)
            axis=a
            row=[]
            for j in range(n):
                theta=tau*j/n
                k=1.
                if flare:
                    root=1.-smooth(.17,1.1,p.z)
                    k+=.042*sin(3*theta+p.z*.6)+.056*sin(7*theta-p.z*.44)
                    k+=root*(.105*cos(5*theta-p.z)+.066*cos(9*theta))
                else:
                    k+=.035*cos(3*theta+p.z*.7)
                row.append(self.add(p+(a*cos(theta)+b*sin(theta))*r*k,GOLD if berry else IRON,.0))
            if i:
                length+=(pts[i]-pts[i-1]).length
                new_v=v_start+length*.714
                last=rows[-1]
                for j in range(n):
                    u1=u_start+u_span*j/n
                    u2=u_start+u_span*(j+1)/n
                    k=(j+1)%n
                    self.face([last[j],last[k],row[k],row[j]],IRON,[(u1,v),(u2,v),(u2,new_v),(u1,new_v)])
                v=new_v
            rows.append(row)
        if berry:self.face(rows[0][::-1],IRON)
        if radii[-1]>.004:self.face(rows[-1],IRON)

    def snowfall(self,pts,radius,thick):
        n=5 if thick else 3
        start=self.r(-.4,.4)
        scale=self.r(.43,.83)
        rows=[]
        for i,(p,r) in enumerate(zip(pts,radius)):
            tangent=(pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
            exposure=1.-smooth(.55,.995,abs(tangent.z))
            up=(Z-tangent*tangent.z).normalized()
            side=up.cross(tangent)
            arc=i/(len(pts)-1)
            wind=.3+.65*sin(arc*pi)**.38
            depth=max(-.21,min(.031/r,scale))*(.34+.66*exposure)*wind
            row=[]
            for j in range(n+1):
                k=j/n
                phi=.53+(pi-1.06)*k+start*(.6+.34*sin(arc*6.4))
                flank=sin(k*pi)**.49
                cover=.761+flank*(.244+depth+self.r(-.065,.086))
                cover*=.81+.19*smooth(.0,.13,arc)*smooth(1.,.92,arc)
                local=(up*sin(phi)+side*cos(phi))*r*cover
                row.append(self.add(p+local,IRON,1.))
            if i:
                last=rows[-1]
                for j in range(n):
                    self.face([last[j],last[j+1],row[j+1],row[j]],IRON)
            rows.append(row)

    def bunch(self,p,d,count):
        neck=p+d*.023-Z*.054
        self.tube([p,p+d*.022-Z*.012,neck],[.004,.003,.0025],4)
        for i in range(count):
            angle=i*2.39996323
            r=self.r(.011,.016)
            berry=neck+unit(angle)*(.012+.048*i/count)-Z*self.r(.025,.069)
            self.tube([neck,berry],[.0023,.0015],3)
            self.tube([berry+Z*r*h for h in (-.88,-.36,.41,.88)],[r*.45,r,r*.99,r*.47],5,berry=True)

    def shoot(self,p,t,length,radius,order,bearing,young=False):
        # The parent ends continue apically while alternating lateral growth
        # curves towards the light. The short approach tangent swells into a collar.
        side=unit(bearing+pi*.5)
        step=(t*.83+Z*self.r(-.16,.22)).normalized()
        gravity=(.13 if order>=2 else .035)*length
        light=Z*self.r(-.13,.37)
        pts=[p-step*radius*.39]
        radius0=radius
        n=(4,5,7,10)[order]
        if order==0:
            end=p+length*(step+light).normalized()
            pts+=[p+step*(length*.49)+side*self.r(-.059,.059)*length,end]
            self.tube(pts,[radius*1.12,radius*.79,.0013],n)
            if self.rng.random()<.54:
                bud=pts[1]
                growth=(step*.4+unit(bearing+self.r(.7,1.7))*.84+Z*self.r(-.18,.72)).normalized()
                self.tube([bud,bud+growth*length*.44],[radius*.62,.0009],3)
            if young and self.rng.random()<.134 and self.clusters<11:
                self.bunch(end,step,self.rng.randint(6,10))
                self.clusters+=1
            return
        cycles=6 if order==3 else (5 if order==2 else 4)
        sway=self.r(-.143,.143)
        rise=self.r(.13,.25)
        for j in range(1,cycles+1):
            u=j/cycles
            bend=side*(sway*u+.062*sin(u*pi))+Z*(rise*u*u)
            settle=-Z*gravity*sin(pi*u)
            jitter=(side*self.r(-.034,.034)+Z*self.r(-.027,.027))*length
            q=p+step*length*u+length*bend+settle+jitter
            pts.append(q)
        radii=[radius0*(1.-.77*i/cycles)**.9 for i in range(cycles+1)]
        radii[0]*=1.28
        if order>=2:
            # Rounded bark ridge on the branch shoulder.
            collar=pts[0].lerp(pts[1],.39)
            pts.insert(1,collar)
            radii.insert(1,radius0*1.05)
            pts=knots(pts,2)
            radii=resample(radii,2)
        self.tube(pts,radii,n)
        if order>=2 or (abs(step.z)<.83 and self.rng.random()<.39):
            self.snowfall(pts,radii,order>=2)
        count=5 if order==3 else (4 if order==2 else self.rng.randint(3,4))
        parity=self.rng.choice((-1,1))
        for j in range(count):
            u=1. if j==count-1 else self.r(.22,.31)+j*(.68/(count-1))
            q=point_on(pts,u)
            tangent=(point_on(pts,u)-point_on(pts,max(.0,u-.1))).normalized()
            yaw=self.r(.51,1.42)*parity if j!=count-1 else self.r(-.44,.44)
            parity*=-1
            az=bearing+yaw
            lateral=unit(az)
            lean=self.r(-.14,.91)
            fraction=.27 if j==count-1 else self.r(.52,.89)
            shoot=(tangent*(1.-fraction)+(lateral+Z*lean).normalized()*fraction+Z*self.r(-.21,.34)).normalized()
            size=(.63 if j==count-1 else .42)*self.r(.8,1.14)
            branch_r=max(.0039,radius0*size*(1.-.46*u))
            scale=self.r(.42,.69) if order>1 else self.r(.37,.63)
            self.shoot(q,shoot,length*scale,branch_r,order-1,az,young)

    def build(self,index):
        seed=self.r(.0,tau)
        plane=unit(seed)
        lean=unit(seed+1.17)
        levels=[-.084,.063,.193,.392,.715,1.24,1.64,1.91,2.14,2.42,2.75,3.06]
        radii=[.247,.228,.201,.166,.152,.151,.146,.164,.147,.122,.098,.082]
        curve=[Z*h+plane*(.13*sin(h*.98)+.05*sin(h*3.1))+lean*(.041*sin(h*2.49)+.04*h) for h in levels]
        # Hold the trunk near its collision centre at cat height. The crown can lean.
        for j,(p,h) in enumerate(zip(curve,levels)):
            curve[j]=Z*h+(p-Z*h)*smooth(.0,2.59,h)
        self.tube(knots(curve,2),resample(radii,2),18,flare=True)
        for i in range(6):
            d=unit(i*tau/6+self.r(-.19,.17))
            points=[Z*.61+d*.105,Z*.24+d*.17,Z*.128+d*.277,-Z*.071+d*self.r(.48,.72)]
            path=knots(points,2)
            self.tube(path,resample([.041,.083,.086,.061],2),7)
        for j,(u,width) in enumerate(((.615,.065),(.712,.089),(.784,.068),(.861,.064),(.927,.05),(1.,.079))):
            direction=seed+2.39996*j+index*.255
            root=point_on(curve,u)
            elev=self.r(.42,.84) if j==0 else (.9 if j<4 else 1.63)
            t=(unit(direction)+Z*elev).normalized()
            span=self.r(1.35,1.85) if j<5 else 1.83
            if j==5:t=(Z+plane*.19).normalized()
            self.shoot(root,t,span,width,3,direction)
        for i in range(2):
            angle=seed+3.033*i+1.93
            p=point_on(curve,.69+.133*i)
            bough=(unit(angle)+Z*self.r(.08,.29)).normalized()
            self.shoot(p,bough,self.r(.83,1.08),.046,2,angle)
        # Healed cuts and two small shoots on the lower bole.
        for i in range(2):
            angle=seed+i*3.41
            d=unit(angle)
            p=point_on(curve,.51+.11*i)
            end=p+d*.233+Z*.15
            self.tube([p,p+d*.15+Z*.06,end-Z*.013,end],[.057,.052,.045,.039],9)
            self.shoot(end-Z*.024,(d+Z*.77).normalized(),.4,.014,1,angle)
        return self.finish()

    def hedge(self):
        for i in range(7):
            a=i*2.39996323
            p=unit(a)*self.r(.065,.236)-Z*.08
            t=(unit(a)*self.r(.089,.96)+Z).normalized()
            self.shoot(p,t,self.r(.46,.79),.019,2,a,True)
        return self.finish()

def preview(items):
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.device='CPU'
    scene.cycles.samples=4
    scene.cycles.max_bounces=2
    scene.cycles.use_denoising=True
    scene.render.resolution_x=1366
    scene.render.resolution_y=768
    scene.render.resolution_percentage=100
    scene.world=bpy.data.worlds.new("Winter")
    scene.world.color=(.51,.51,.51)
    for i,obj in enumerate(items[:-1]):obj.location=X*(5.*(i-1))
    items[-1].location=V((1,-1.7,0))
    bpy.ops.mesh.primitive_plane_add(size=70,location=(0,0,-.01))
    bpy.ops.object.light_add(type='SUN')
    sun=bpy.context.object
    sun.data.energy=3.
    sun.rotation_euler=(.44,-.64,-.15)
    bpy.ops.object.camera_add()
    cam=bpy.context.object
    scene.camera=cam
    cam.location=V((.18,-19,2.1))
    cam.data.lens=42.
    cam.rotation_euler=(Z*3.48-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath=str(REV/'arbor.png')
    bpy.ops.render.render(write_still=True)

if __name__=="__main__":
    MATERIALS[IRON].name='Bark'
    items=[Tree('Avenue'+letter,seed).build(i) for i,(letter,seed) in enumerate(zip('ABC',(321,123,619)))]
    items.append(Tree('Coppice',173).hedge())
    for item in items:print(item.name,tuple(round(d,2) for d in item.dimensions))
    path=REV/'trees.glb'
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_animations=False,
        export_normals=True,export_yup=True,export_texcoords=True,
        export_vertex_color='ACTIVE',export_materials='EXPORT')
    if '--draft' not in sys.argv:path.replace(ART/path.name)
    if '--clay' in sys.argv:preview(items)
