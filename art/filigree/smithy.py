"""Blender 4.5 background generator for the two winter alley ornaments.

Run from the project root:
  blender -b --factory-startup -noaudio -t 3 --python art/filigree/smithy.py -- all export
Use 'Peafowl' or 'Roseheart' instead of 'all' for one piece. 'proof' adds
neutral studies. Without 'export' all output remains in build/filigree.
"""
from pathlib import Path
import sys
import math
import bpy
import numpy as np
from math import sin, cos, pi, tau
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = ROOT / 'build/filigree'
DEST = ROOT / 'memory/winter/filigree'
sys.dont_write_bytecode = True
sys.path[:0] = [str(HERE), str(HERE.parent / "soloist")]
import studio
from studio import A, X, Y, Z, O, unit, steps, xyz, angles, rot, spline, rail, ring, surface, jewel, stud
from rime import drift

studio.WORK = OUT
OUT.mkdir(exist_ok=True, parents=True)
DEST.mkdir(exist_ok=True, parents=True)


def plate(m, line, widths, normal=Z, depth=.005, k=2, roll=0., spine=None):
    """Fold a strip around the midrib and draw out its edges at the anvil."""
    p = spline(np.column_stack((line, widths)), k)
    direction = unit(np.gradient(p[:,:3], axis=0))
    left = unit(np.cross(normal, direction))
    face = np.cross(direction, left)
    height = np.maximum(.001, np.minimum(depth, p[:,3]*.54))
    offset = np.linspace(0, roll, len(p))[:,None]
    left, face = left*np.cos(offset)+face*np.sin(offset), face*np.cos(offset)-left*np.sin(offset)
    pattern = [(-1.,-.53),(-.74,.19),(-.21,.43),(0.,1.02),(.22,.38),
               (.8,.16),(1.,-.46),(.8,-.52),(.0,-.1),(-.75,-.53)]
    rows = [c[:3] + A([a*c[3]*u+b*h*v for a, b in pattern])
            for c, u, v, h in zip(p, left, face, height)]
    surface(m, rows, cap=True)
    if spine:
        rail(spine, p[:,:3]+height[:,None]*face, np.minimum(.0024, height*.44), 5)
    return A(rows)


def brim(m, base, sections, ratio=1., segments=32):
    """Chased elliptical foot, sections given as (height, half length)."""
    surface(m, [[base+Y*h+(X*cos(a)+Z*ratio*sin(a))*r for a in angles(segments)]
                for h, r in sections], cap=True)


def shade(pieces):
    """Store indirect visibility and snowfall exposure for the winter forge."""
    vertices, faces = [], []
    for ob in pieces:
        mesh = ob.data
        start = len(vertices)
        vertices.extend(v.co.copy() for v in mesh.vertices)
        faces.extend([i+start for i in p.vertices] for p in mesh.polygons)
    bvh = BVHTree.FromPolygons(vertices, faces)
    directions = []
    for i in range(24):
        z = (i+.5)/12 - 1
        a = i * 2.39996323
        directions.append(Vector((math.sqrt(1-z*z)*cos(a), math.sqrt(1-z*z)*sin(a), z)))
    snow = [Vector((0.,0.,1.))] + [Vector((.25*cos(a),.25*sin(a),1.)).normalized() for a in angles(6)]
    for ob in pieces:
        mesh = ob.data
        light = []
        for v in mesh.vertices:
            p = v.co + .0007*v.normal
            ao, weight = 0., 0.
            for d in directions:
                facing = d.dot(v.normal)
                if facing > 0.:
                    weight += facing
                    hit = bvh.ray_cast(p, d, .135)[3]
                    ao += facing * (1. if hit is None else hit/.135)
            dry = 1.
            if v.normal.z > .15:
                dry = sum(bvh.ray_cast(p, d, 2.)[3] is not None for d in snow)/len(snow)
            # Blender glTF export flips the V coordinate.
            light.append((min(1., ao/weight), dry))
        uv = mesh.uv_layers.new(name='Shelter')
        for corner in mesh.loops:
            uv.data[corner.index].uv = light[corner.vertex_index]


def save(name, pieces, args):
    total = 0
    for ob in pieces:
        tris = sum(len(p.vertices)-2 for p in ob.data.polygons)
        print(name, ob.name, tris, 'triangles', flush=True)
        total += tris
    print(name, total, 'triangles overall', flush=True)
    if "quick" not in args:
        shade(pieces)
        target = DEST if 'export' in args else OUT
        bpy.ops.export_scene.gltf(filepath=str(target/(name+'.glb')), export_format='GLB',
            export_animations=False, export_texcoords=True, export_normals=True,
            export_yup=True, export_materials='NONE')
    if "proof" in args or "quick" in args:
        studio.grey()
        shots = {
            'Peafowl': [
                ((-1.10,.66,3.98),(.144,.626,.015),1.54,(1160,1040)),
                ((1.38,1.52,2.52),(.15,.60,.0),1.88,(1160,1040)),
                ((-.62,.95,-3.08),(.175,.6,.03),1.81,(1160,1040))],
            'Roseheart': [
                ((-.5,1.03,4.14),(0.,1.00,0.),2.53,(1040,1160)),
                ((1.72,.74,2.26),(0.,1.02,0.),2.91,(1040,1160)),
                ((-.47,1.35,-3.33),(0.,1.,0.),2.5,(1040,1160))]
        }
        for i, (eye, center, span, dims) in enumerate(shots[name]):
            if 'quick' in args:
                dims = tuple(round(v*.76) for v in dims)
            studio.shot(name+str(i), eye, center, span, dims, 4 if 'quick' in args else 12)
            if 'quick' in args:
                break


def main():
    args = sys.argv[sys.argv.index('--')+1:]
    for name in ['Peafowl','Roseheart']:
        if name in args or 'all' in args:
            studio.reset()
            if name == 'Peafowl':
                from peafowl import form
            else:
                from roseheart import form
            form()
            save(name, studio.flush(), args)


if __name__ == "__main__":
    sys.modules['smithy'] = sys.modules[__name__]
    main()
