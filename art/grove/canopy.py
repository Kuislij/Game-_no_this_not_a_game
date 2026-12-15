"""Build the leafless park plant library in Blender 4.5.

blender -b --factory-startup -noaudio -t 3 --python art/grove/canopy.py
Append -- --study for a neutral, side by side silhouette proof under build/grove.
The garden is laid out in orchard.gd. Nothing in this script changes the scene.
"""
from pathlib import Path
from dataclasses import dataclass
from math import sin, cos, pi, tau, sqrt
from random import Random
import sys
import bpy
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree

BASE = Path(__file__).resolve().parents[2]
ART = BASE / 'memory' / 'winter' / 'grove'
STUDY = BASE / 'build' / 'grove'
STUDY.mkdir(parents=True, exist_ok=True)
(STUDY / '.gdignore').touch()
STUDY_ONLY = '--study' in sys.argv
bpy.ops.wm.read_factory_settings(use_empty=True)
X, Y, Z, O = [V(t) for t in ((1,0,0), (0,1,0), (0,0,1), (0,0,0))]
GOLDEN = 2.39996323


def unit(angle):
    return X * cos(angle) + Y * sin(angle)


def basis(t):
    x = (Z if abs(t.z) < .84 else Y).cross(t).normalized()
    return x, t.cross(x)


def ease(a, b, x):
    u = min(1., max(0., (x-a)/(b-a)))
    return u*u*(3.-2.*u)


def spline(values, samples):
    out = []
    for i, (q,r) in enumerate(zip(values, values[1:])):
        p = values[max(0, i-1)]
        s = values[min(i+2, len(values)-1)]
        for j in range(samples):
            t = j/samples
            out.append(q+.5*t*(r-p+t*(2*p-5*q+4*r-s+t*(-p+3*q-3*r+s))))
    return out+[values[-1]]


def interpolate(values, u):
    x = u * (len(values)-1)
    i = max(0, min(len(values)-2, int(x)))
    return values[i]+(x-i)*(values[i+1]-values[i])


def tangent(pts, i):
    return (pts[min(len(pts)-1,i+1)]-pts[max(i-1,0)]).normalized()


@dataclass
class Limb:
    points: list
    radii: list
    order: int
    seed: int
    skin: str = 'bark'
    depth: float = 1.

    def sample(self,u):
        step = .5/(len(self.points)-1)
        p = interpolate(self.points, u)
        t = interpolate(self.points, min(1.,u+step))-interpolate(self.points,max(0.,u-step))
        return p, t.normalized(), interpolate(self.radii,u)


class Crown:
    """Grow one centreline hierarchy. Both mesh resolutions use these same curves."""
    def __init__(self,seed):
        self.rng = Random(seed)
        self.r = self.rng.uniform
        self.limbs = []
        self.berries = 0

    def add(self, pts, radii, order, skin='bark', depth=1., samples=1):
        limb = Limb(spline(pts, samples), spline(radii, samples), order,
                    self.rng.getrandbits(30), skin, depth)
        self.limbs.append(limb)
        return limb

    def extend(self,p,d,length,radius,order,depth=1.):
        # The longer limbs bow under their own weight, then turn up into the light.
        # Smaller spurs break the outline in short, increasingly abrupt steps.
        rng, r = self.rng, self.r
        d = d.normalized()
        side, vertical = basis(d)
        if vertical.z < 0:
            vertical.negate()
        n = (1, 2, 3, 5, 7)[order]
        turn = r(-.125,.125)
        droop = r(.016,.14) * (1.-.7*abs(d.z))
        lift = r(-.055,.23)
        twist = r(.03,.11)
        pts = [p-d*min(radius*.57,length*.08)]
        rad = [radius*(1.31 if order>=3 else 1.07)]
        for i in range(1,n+1):
            u = i/n
            step = side*(turn*sin(u*pi)+twist*u*sin(u*tau)) + Z*(lift*u*u-droop*sin(pi*u))
            jitter = side*r(-.134,.134)+vertical*r(-.132,.132)
            pts.append(p+length*(d*u+step+jitter/n))
            rad.append(radius*(1.-.67*u)**.91)
        if order<=1:
            rad[-1] = min(r(.00072,.00132),radius*.73)
        if order>=3:
            pts.insert(1,pts[0].lerp(pts[1],.38))
            rad.insert(1,radius*1.04)
        return self.add(pts,rad,order,depth=depth,samples=(2 if order>=3 else 1))

    def flower(self,p,d):
        # Clusters of small, pendent red hips with a dark remnant of each calyx.
        self.berries += 1
        stem = p+d*.022-Z*.016
        self.add([p,stem],[.0024,.0016],0)
        for i in range(self.rng.randint(2,5)):
            spread = unit(i*GOLDEN+self.r(-.4,.4))*self.r(.009,.031)
            axis = (spread*.61-Z*.028).normalized()
            hip = stem+spread-Z*self.r(.012,.036)
            r = self.r(.0078,.0114)
            self.add([stem,hip],[.0016,.001],0)
            self.add([hip+axis*h*r for h in (-.12,.56,1.52,2.2,2.43)],
                     [r*.26,r*.92,r,r*.49,r*.16],1,'fruit',0.)
            self.add([hip+axis*h*r for h in (2.,2.46,2.61)],
                     [r*.19,r*.37,r*.2],0,'bud',0.)

    def sprout(self,parent,length,bearing,dogrose=False):
        order = parent.order-1
        r = self.r
        amount = self.rng.randint(*((1,2),(2,4),(3,5),(5,7))[order])
        phase = self.rng.choice((-1,1))
        for i in range(amount):
            tip = i == amount-1
            u = 1. if tip else (r(.24,.34)+.65*i/(amount-1))
            p,t,radius = parent.sample(u)
            yaw = bearing + phase*r(.55,1.67)
            if tip:
                yaw = bearing + r(-.46,.46)
            phase *= -1
            # Keep some downward growth and bare air around old scaffold limbs.
            up = r(-.54,.87) + (.16 if order==1 else 0.)
            target = (unit(yaw)+Z*up).normalized()
            fraction = r(.21,.41) if tip else r(.49,.91)
            shoot = (t.lerp(target,fraction)+Z*r(-.08,.24)).normalized()
            scale = r(.46,.79) if not tip else r(.84,1.07)
            width = radius * (scale if tip else (.53 if order>=2 else .65))
            width = max((.0023,.0036,.007,.012)[order],width)
            if order==0:
                width = max(.00169,width*.68)
            width = min(width, radius*(.98 if tip else .81))
            child = self.extend(p,shoot,length*scale,width,order,depth=r(.55,1.17))
            if order>0:
                self.sprout(child,length*r(.45,.63),yaw,dogrose)
            elif dogrose and self.berries<8 and self.rng.random()<.067:
                self.flower(child.points[-1],shoot)

    def trunk(self,seed,spread,height,first):
        r = self.r
        a, b = unit(seed), unit(seed+.5*pi)
        zs = [-.141,.007,.084,.162,.26,.45,.69,1.,1.29,1.49]
        zs += [1.49+(height-1.49)*i/10 for i in range(1,11)]
        pts,rad = [],[]
        for z in zs:
            t = ease(.05,height,z)
            bend = a*(spread*(.79*t+.116*sin(z*2.7))) + b*(.09*sin(z*2.04)+.063*t)
            pts.append(Z*z+bend*ease(.08,1.67,z))
            radius = .159 + .065*(1.-ease(-.12,.43,z))-.014*t
            radius += .014*ease(.22,.0,abs(z-first))
            radius *= 1.-.49*ease(first,height,z)
            rad.append(radius)
        trunk = self.add(pts,rad,5,'trunk',samples=2)
        for i in range(self.rng.randint(5,8)):
            theta = seed+i*.936+r(-.17,.17)
            d = unit(theta)
            side = Z.cross(d)*r(-.148,.148)
            lead = r(.064,.099)
            pts = [Z*r(.386,.609)+d*.091,Z*.256+d*.137,Z*.141+d*.209+side*.11,
                   Z*.058+d*.314+side*.31,Z*r(-.067,-.023)+d*r(.418,.569)+side,Z*(-.13)+d*.646+side]
            self.add(pts,[.037,lead*.83,lead,lead*.72,lead*.49,.025],3,'root',.48,2)
        return trunk

    def tree(self,seed,spread,height,first,scaffold):
        trunk = self.trunk(seed,spread,height,first)
        # Scars where a branch was lost. Subtle asymmetric collar followed by
        # a sunken, healed cut. The lower stem stays inside the original walk volume.
        for i in range(3):
            p,_,radius = trunk.sample(self.r(.386,.526))
            d = unit(seed+i*GOLDEN)
            t = (d+Z*self.r(.18,.72)).normalized()
            size = self.r(.032,.071)
            start = p+d*(radius*.71)
            end = start+t*self.r(.071,.109)
            self.add([start,start.lerp(end,.36),end-t*.015,end,end+t*.002],
                     [size*1.42,size*1.23,size,size*.84,size*.41],3,'scar',.91)
        for yaw,root,sweep,rise,girth,length in scaffold:
            azimuth = seed+yaw
            d = unit(azimuth)*sweep+Z*rise
            side = Z.cross(unit(azimuth))
            # Heights are specified in metres for side by side art direction.
            z_curve = [v.z for v in trunk.points]
            index = next((i for i,z in enumerate(z_curve) if z>=root),len(z_curve)-1)
            u = (index-1+(root-z_curve[index-1])/(z_curve[index]-z_curve[index-1]))/(len(z_curve)-1)
            base = trunk.sample(min(1.,u))[0]
            lift = self.r(.09,.27)
            curve = self.r(-.23,.23)
            knots, sizes = [], []
            for t in (0.,.047,.14,.275,.422,.561,.744,.864,1.):
                hook = (unit(azimuth)*.149-Z*lift)*sin(pi*t)
                wander = (self.r(-.087,.087)+curve*sin(t*4.))*side + Z*self.r(-.072,.072)
                knots.append(base+d*t+hook+wander*ease(.035,.307,t))
                sizes.append(girth*(1.-.75*t)**.86*(1.+.27*(1.-ease(0.,.094,t))))
            primary = self.add(knots,sizes,4,depth=self.r(.76,1.22),samples=2)
            self.sprout(primary,length,azimuth)
        return self

    def bush(self,count,wide,hips):
        r = self.r
        for i in range(count):
            angle = GOLDEN*i+r(-.39,.39)
            d = unit(angle)
            root = d*r(.011,.136)-Z*r(.047,.105)
            t = (Z+d*r(.11,wide)).normalized()
            length = r(.386,.73)
            shoot = self.extend(root,t,length,r(.009,.019),3)
            self.sprout(shoot,length*r(.36,.58),angle,hips)
        return self


    def sprigs(self):
        r = self.r
        for i in range(13):
            yaw = i*GOLDEN+r(-.37,.37)
            d = unit(yaw)
            root = d*r(0.,.144) - Z*.054
            step = (Z+d*r(.11,1.58)).normalized()
            stem = self.extend(root,step,r(.12,.42),r(.0024,.0057),2)
            if i%2:
                self.sprout(stem,r(.06,.144),yaw)
        return self


class Skin:
    def __init__(self,name,low):
        self.name = name
        self.low = low
        self.vertices = []
        self.labels = []
        self.faces = []
        self.uv = []

    def vertex(self,p,coat,tone):
        self.vertices.append(p)
        self.labels.append((coat,tone))
        return len(self.vertices)-1

    def strip(self,row1,row2,u0,v0,v1,span,closed):
        n = len(row1)-(0 if closed else 1)
        for j in range(n):
            k = (j+1)%len(row1)
            u1 = u0+span*j/n
            u2 = u0+span*(j+1)/n
            self.faces.append((row1[j],row1[k],row2[k],row2[j]))
            self.uv.extend([(u1,v0),(u2,v0),(u2,v1),(u1,v1)])

    def close(self,row,radius,reverse=False):
        if reverse:
            row = row[::-1]
        self.faces.append(row)
        self.uv.extend((.5+radius*cos(tau*j/len(row)),.5+radius*sin(tau*j/len(row)))
                       for j in range(len(row)))

    def bark(self,limb,pts,radii,n):
        rng = Random(limb.seed)
        phase,grain,v = rng.uniform(-pi,pi),rng.random(),rng.random()
        span = min(1.,max(.016,radii[0]*tau*1.14))
        if span > .7:
            span = 1.
        trunk = limb.skin=='trunk'
        ring = axis = None
        for i,(p,r) in enumerate(zip(pts,radii)):
            t = tangent(pts,i)
            a = (axis-t*axis.dot(t)).normalized() if axis is not None else basis(t)[0]
            axis,b = a,t.cross(a)
            # Submillimetre tips close to a single vertex. Retain the width
            # of the preceding ring and every alternating fork in silhouette.
            taper = limb.order<=1 and limb.skin=='bark' and pts[-1].z>1.16
            if taper and i==len(pts)-1:
                tip = self.vertex(p+t*(p-pts[i-1]).length*.054,0.,.45)
                end_v = v+(p-pts[i-1]).length*.94
                for j in range(n):
                    k = (j+1)%n
                    self.faces.append((ring[j],ring[k],tip))
                    self.uv.extend([(grain+span*j/n,v),(grain+span*(j+1)/n,v),(grain+span*(j+.5)/n,end_v)])
                return
            row = []
            for j in range(n):
                theta = tau*j/n
                k = theta+phase
                width = (1.+.046*sin(3*k+p.z*.96))*(1.15 if taper else 1.)
                if trunk:
                    # Flutes milled into the profile, irregular root flare at snow level.
                    width += .046*cos(6*k+p.z*1.33)+.037*cos(11*k-p.z*1.21)
                    width += (.116*cos(5*k-p.z)+.058*sin(9*k+p.z))*(1.-ease(.08,1.03,p.z))
                    width += .023*sin(16*k+2.*p.z)*cos(3.*p.z)
                tone = .0
                if limb.skin=='fruit':
                    tone = 1.
                elif limb.skin=='bud' or (limb.skin=='scar' and i>=len(pts)-2):
                    tone = .65
                else:
                    tone = .45*(1.-ease(.002,.021,r))
                vertex = p+(a*cos(theta)+b*sin(theta))*r*width
                row.append(self.vertex(vertex,0.,tone))
            if ring is not None:
                end_v = v+(p-pts[i-1]).length*.94
                self.strip(ring,row,grain,v,end_v,span,True)
                v = end_v
            elif limb.skin=='fruit':
                self.close(row,r,True)
            ring = row
        if limb.skin in ('scar','fruit','bud') or radii[-1]>.002:
            self.close(ring,radii[-1])

    def snow(self,limb,pts,radii,n):
        # A rounded ridge, not a second cylinder. Each lip disappears inside
        # the bark at the windward edge and where the branch gets too steep.
        rng = Random(limb.seed)
        bias = rng.uniform(-.35,.35)
        phase = rng.uniform(0.,tau)
        row = None
        last = None
        v = 0.
        for i,(p,r) in enumerate(zip(pts,radii)):
            t = tangent(pts,i)
            slope = abs(t.z)
            if slope>.969:
                row = last = None
                continue
            up = (Z-t*t.z).normalized()
            across = up.cross(t)
            q = i/(len(pts)-1)
            lip = ease(.97,.58,slope)*(.94+.146*cos(phase+q*tau))
            ramp = ease(0.,.125,q)*ease(1.,.844,q)
            height = min(.053,r*.61+.007)*limb.depth*lip*ramp
            if last is not None and last.dot(up)<.21:
                row = None
            previous = row
            row = []
            for j in range(n+1):
                u = j/n
                angle = .5*pi+(u-.5)*(1.36+.99*lip)+bias+.097*sin(q*9.+phase)
                flank = sin(pi*u)**.43
                envelope = (.72+.27*flank)*r + height*flank*(.96+rng.uniform(-.074,.095))
                pos = p+(across*cos(angle)+up*sin(angle))*envelope
                row.append(self.vertex(pos,1.,0.))
            if previous is not None:
                end_v = v+(p-pts[i-1]).length
                self.strip(previous,row,.07,v,end_v,radii[0]*2.,False)
                v = end_v
            last = up

    def mantle(self,centre,axis,length,width,depth,seed):
        # Flattened scalloped snow overhanging a collar, or caught in a thorn fork.
        a = V((axis.x,axis.y,0.)).normalized()
        b = Z.cross(a)
        rng = Random(seed)
        start = rng.uniform(-pi,pi)
        n = 9 if width>.042 else 7
        row = None
        for z,r in ((-.62,.49),(-.28,.88),(.08,1.),(.52,.77),(.82,.36)):
            old = row
            row = []
            for j in range(n):
                theta = tau*j/n
                k = r*(1.+.12*sin(3*theta+start))
                p = a*length*(k*cos(theta)+.14*z)+b*width*k*sin(theta)
                dz = depth*(z+.13*cos(theta*2.-start)+rng.uniform(-.082,.082))
                row.append(self.vertex(centre+p+Z*dz,1.,0.))
            if old is not None:
                self.strip(old,row,.2,last,z*depth,width*tau,True)
            else:
                self.close(row,width,True)
            last = z*depth
        self.close(row,width)

    def surface(self,limb):
        order,kind = limb.order,limb.skin
        if self.low:
            if order<=1 or kind in ('root','scar'):
                return
            n = {2:3,3:3,4:5,5:10}[order]
            step = 3 if order<=3 else 2
        else:
            n = (3,3,4,5,9,28)[order]
            n = {'fruit':6,'scar':11,'root':9}.get(kind,n)
            step = 1
        pts,radii = limb.points,limb.radii
        if step>1:
            pts = pts[:-1:step]+[pts[-1]]
            radii = radii[:-1:step]+[radii[-1]]
        self.bark(limb,pts,radii,n)
        if order in (3,4) and kind!='scar' and (order==4 or not self.low):
            size = 3 if self.low or order==3 else 6
            self.snow(limb,pts,radii,size)
        if self.low:
            return
        if kind=='scar':
            p = pts[-2].lerp(pts[1],.41)+Z*radii[2]*.94
            self.mantle(p,pts[-2]-pts[1],.049,radii[2]*.83,.022,limb.seed)
        elif order==4:
            p,d,r = limb.sample(.115)
            step = V((d.x,d.y,0.)).normalized()
            up = (Z-d*d.z).normalized()
            self.mantle(p+up*r*.97-step*.036,d,r*1.63,r*.82,r*.88,limb.seed)
        elif order==3 and kind=='bark' and radii[0]<.024 and limb.seed%4!=3:
            p,d,r = limb.sample(.67)
            if abs(d.z)<.88:
                self.mantle(p+Z*r,d,.055,.024,.021,limb.seed)
        elif order==2 and limb.seed%5==1:
            p,d,r = limb.sample(.34)
            if abs(d.z)<.62 and r>.004:
                self.mantle(p+Z*r,d,.066,.018,.016,limb.seed)

    def finish(self,crown):
        for limb in crown.limbs:
            self.surface(limb)
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.vertices,[],self.faces)
        mesh.update()
        mesh.materials.append(MATERIAL)
        mesh.polygons.foreach_set('use_smooth',[True]*len(mesh.polygons))
        layer = mesh.uv_layers.new(name='Grain')
        layer.data.foreach_set('uv',[x for texel in self.uv for x in texel])
        mask = mesh.color_attributes.new(name='Rime',type='BYTE_COLOR',domain='POINT')
        mesh.color_attributes.active_color = mask
        # Local ambient occlusion under the snow, at scars and in branch crotches.
        # Avoid storing high frequency noise on subpixel twigs.
        count = 0 if self.low or STUDY_ONLY else 10
        bvh = BVHTree.FromPolygons(self.vertices,self.faces) if count else None
        rays = []
        for j in range(count):
            z = sqrt((j+.5)/count)
            rays.append((sqrt(1-z*z)*cos(GOLDEN*j),sqrt(1-z*z)*sin(GOLDEN*j),z))
        colors = []
        for i,(p,(coat,tone)) in enumerate(zip(self.vertices,self.labels)):
            exposure = 1.
            if bvh and (tone<.3 or tone>.56):
                n = mesh.vertices[i].normal
                a,b = basis(n)
                for x,y,z in rays:
                    distance = bvh.ray_cast(p+n*.0009,a*x+b*y+n*z,.185)[3]
                    if distance is not None:
                        exposure -= (1.-distance/.185)**1.5/count
            colors.extend((max(.0,exposure),coat,tone,1.))
        mask.data.foreach_set('color',colors)
        obj = bpy.data.objects.new(self.name,mesh)
        bpy.context.scene.collection.objects.link(obj)
        print(self.name, len(crown.limbs), 'limbs,', len(mesh.loop_triangles),
              'triangles, bounds',tuple(round(q,2) for q in obj.dimensions),flush=True)
        return obj


MATERIAL = bpy.data.materials.new(name='Sapwood')
MATERIAL.diffuse_color = (.13,.103,.08,1)
MATERIAL.use_nodes = True
nodes = MATERIAL.node_tree.nodes
links = MATERIAL.node_tree.links
color = nodes.new('ShaderNodeVertexColor')
color.layer_name = 'Rime'
separate = nodes.new('ShaderNodeSeparateColor')
links.new(color.outputs[0],separate.inputs[0])
snow = nodes.new('ShaderNodeMixRGB')
snow.inputs[1].default_value = (.085,.067,.05,1)
snow.inputs[2].default_value = (.91,.946,1.,1)
links.new(separate.outputs[1],snow.inputs[0])
links.new(snow.outputs[0],nodes['Principled BSDF'].inputs['Base Color'])


def specimens():
    # Azimuth, fork height, radial spread, rise, shoulder radius, side shoot reach.
    # A low open crown, one with paired leaders, a young upright tree and a
    # wind-shaped tree with a long outer limb. All dimensions in metres.
    yield 'Linden', Crown(157).tree(.03,.31,3.54,1.9,[
        (.4,1.90,1.69,.83,.069,1.19),
        (3.15,2.14,1.87,1.15,.087,1.33),
        (1.84,2.26,1.34,1.58,.068,1.42),
        (4.85,2.72,1.68,1.85,.083,1.33),
        (.22,2.91,1.32,2.08,.079,1.45),
        (2.65,3.21,1.17,2.24,.058,1.32),
        (4.37,3.54,.35,2.45,.064,1.18)])
    yield 'Elm', Crown(712).tree(.76,-.28,2.79,1.62,[
        (3.73,1.62,1.42,1.26,.051,.96),
        (1.08,1.81,1.89,2.33,.102,1.32),
        (5.72,2.09,1.69,1.14,.073,1.19),
        (3.91,2.21,1.41,2.83,.087,1.56),
        (2.53,2.66,1.57,2.56,.075,1.31),
        (5.25,2.79,.61,3.03,.076,1.56)])
    yield 'Ash', Crown(1294).tree(-.86,.31,4.07,2.32,[
        (4.29,2.32,1.38,1.04,.056,1.21),
        (.13,2.46,1.26,2.44,.084,1.46),
        (2.43,2.71,1.67,1.55,.071,1.4),
        (3.82,3.04,1.24,2.25,.076,1.33),
        (1.62,3.87,1.03,1.98,.056,1.11),
        (5.65,4.07,.6,2.54,.072,1.37)])
    yield 'Maple', Crown(2072).tree(.33,-.57,3.23,1.82,[
        (1.92,1.82,1.61,.91,.075,1.08),
        (5.62,1.99,2.23,1.39,.084,1.16),
        (3.73,2.51,1.72,1.88,.085,1.47),
        (.31,2.87,.94,2.21,.074,1.22),
        (2.13,3.11,.99,1.74,.06,1.18),
        (4.29,3.23,.57,2.08,.072,1.13)])


def proof(trees,hedges):
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 4
    scene.cycles.max_bounces = 2
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1900
    scene.render.resolution_y = 760
    scene.render.resolution_percentage = 100
    scene.world = bpy.data.worlds.new("Winter")
    scene.world.color = (.71,.76,.82)
    for i,obj in enumerate(trees):
        obj.location = X*(7.56*(i-1.5))
    for i,obj in enumerate(hedges):
        obj.location = X*(1.71*(i-2.5))-Y*3.1
    bpy.ops.mesh.primitive_plane_add(size=160,location=(0,0,.045))
    bpy.ops.object.light_add(type='SUN')
    sun = bpy.context.object
    sun.data.energy = 2.1
    sun.rotation_euler = (.55,-.67,-.23)
    bpy.ops.object.camera_add()
    cam = bpy.context.object
    scene.camera = cam
    for name,p,target,lens in [('row',V((0,-32,1.4)),Z*3.69,36),
                               ('thicket',V((0,-7.21,.57)),Z*.48,37),
                               ('stem',V((-3.25,-3.04,.53)),-X*3.78+Z*1.14,31)]:
        cam.location = p
        cam.data.lens = lens
        cam.rotation_euler = (target-p).to_track_quat('-Z','Y').to_euler()
        scene.render.filepath = str(STUDY/(name+'.png'))
        bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    trees = []
    border = []
    for name,tree in specimens():
        trees.append(Skin(name,False).finish(tree))
        if not STUDY_ONLY:
            Skin(name+'Far',True).finish(tree)
    for name,plant in [('Rosa',Crown(771).bush(8,1.56,True)),
                       ('Briar',Crown(9901).bush(9,1.29,False)),
                       ('Hips',Crown(1503).bush(7,1.08,True)),
                       ('Osier',Crown(92).bush(6,1.94,False)),
                       ('Weed',Crown(213).sprigs()),('Cane',Crown(169).sprigs())]:
        border.append(Skin(name,False).finish(plant))
        if not STUDY_ONLY and name not in ('Weed','Cane'):
            Skin(name+'Far',True).finish(plant)
    if STUDY_ONLY:
        proof(trees,border)
    else:
        path = STUDY/'canopy.glb'
        bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_animations=False,
            export_normals=True,export_yup=True,export_texcoords=True,
            export_vertex_color='ACTIVE',export_materials='EXPORT')
        path.replace(ART/path.name)
