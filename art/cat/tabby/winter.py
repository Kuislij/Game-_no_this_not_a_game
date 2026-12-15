"""Blender 4.5. Run on a fresh art/cat/tabby/Ember.blend from project root.
The original rig and UVs stay editable. Only the selected skinned meshes go to GLB.
"""
import sys
import bpy
import numpy as np
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
BASE = ROOT / 'art/cat/tabby/Ember.blend'
assert Path(bpy.data.filepath).resolve() == BASE.resolve()
sys.dont_write_bytecode = True
sys.path.insert(0,str(BASE.parent))
from folds import settle
bpy.context.preferences.filepaths.save_version = 0


def fade(a, b, x):
    t = np.clip((x-a)/(b-a), 0., 1.)
    return t*t*(3.-2.*t)


def unit(x):
    return x/np.maximum(np.linalg.norm(x, axis=-1, keepdims=True), 1.e-10)


def vertices(m):
    p = np.empty(len(m.vertices)*3, dtype='f')
    m.vertices.foreach_get("co", p)
    return p.reshape(-1, 3)*1000.


def put(m, values):
    m.vertices.foreach_set('co', np.ascontiguousarray(values*.001, dtype='f').ravel())
    m.update()


def coat(m):
    p = vertices(m)
    x, y, z = p.T
    normal = np.array([v.normal[:] for v in m.vertices])
    # Four toe beans and the three lobes of the central pad on each sole.
    # Sculpt into the existing connected skin. The lowest points are still
    # at z=0. Keep the metacarpal folds away from the contact plane.
    front = y > 0.
    u = np.abs(x)-np.where(front, 42.6, 44.6)
    v = y-np.where(front, 157.5, -127.8)
    d = np.full(len(x), 100.)
    for xx, yy, a, b in [(-11.4,8.7,3.8,5.6),(-3.9,14.4,3.8,5.8),
                         (3.9,14.4,3.8,5.8),(11.4,8.7,3.8,5.6),
                         (0.,-4.9,7.8,7.2),(-5.4,-9.6,5.5,5.2),(5.4,-9.6,5.5,5.2)]:
        d = np.minimum(d, np.hypot((u-xx)/a, (v-yy)/b))
    sole = fade(8.5, 2.4, z)*fade(.1, -.62, normal[:, 2])
    pad = fade(1.13, .52, d)*sole
    z += 1.24*sole*fade(.33, 1.14, d)
    z *= 1.-.52*pad
    for gap in (-8., 0., 8.):
        # A shallow groove at the leading edge of each interdigital fold.
        crease = np.exp(-((u-gap)/1.69)**2)*fade(9,19,v)*fade(18.,7.,z)
        y -= 1.35*crease
        z -= .85*crease*fade(3.,7.,z)
    # Store anatomical areas in a linear colour attribute independent of the atlas.
    # In the shader unmarked vertices have all channels equal to 1.
    bib = fade(140,224,y)*fade(126,176,z)*fade(279,248,z)*fade(52,21,np.abs(x))
    ear = fade(326,355,z)*fade(22,39,np.abs(x))
    color = m.color_attributes.new(name="Skin", type='FLOAT_COLOR', domain='POINT')
    color.data.foreach_set("color", np.stack([1.-pad,1.-bib,1.-ear,np.ones_like(pad)], axis=1).astype('f').ravel())
    put(m,p)
    print("Sole pad vertices", int((pad>.4).sum()), "height", z.min())


def winter(m):
    # Lengthen the existing guard hairs. A short combed perimeter keeps the
    # finer coat visible against the snow without transparent shells.
    pts = vertices(m).reshape(-1,3,3)
    normals = np.empty((len(m.vertices), 3),dtype='f')
    for corner in m.loops:
        normals[corner.vertex_index] = m.corner_normals[corner.index].vector
    n = unit(normals[::3].copy())
    roots = (pts[:,0]+pts[:,1])*.5
    width = (pts[:,1]-pts[:,0])*.5
    delta = pts[:,2]-roots
    lift = (delta*n).sum(1,keepdims=True)
    along = delta-lift*n
    x,y,z = roots.T
    ear = fade(319.,351.,z)
    cheek = fade(206,265,y)*fade(16,49,abs(x))*fade(338,307,z)
    tail = fade(-176,-243,y)
    bib = fade(118,181,y)*fade(126,198,z)*fade(277,235,z)
    limb = fade(160,84,z)
    guard = 1.-.63*ear-.47*limb
    rng = np.random.default_rng(72126)
    fringe = guard*rng.uniform(.64,1.10,len(x))
    direction = unit(along + width*(rng.normal(0.,.42,len(x))[:,None]))
    length = np.linalg.norm(along,axis=1)
    length *= 1.+(.92+.36*cheek+.37*bib+.22*tail)*fringe
    rise = lift[:,0]*(1.+(.63+.48*cheek+.34*tail)*fringe)
    half = width*(1.+.34*fringe[:,None])
    pts[:,0] = roots-half
    pts[:,1] = roots+half
    pts[:,2] = roots+length[:,None]*direction+rise[:,None]*n
    put(m,pts)
    # Blender CCW, matched to the normals inherited from the follicles.
    orient = (np.cross(pts[:,1]-pts[:,0],pts[:,2]-pts[:,0])*n).sum(1)
    if np.median(orient)<0:
        m.flip_normals()
        m.update()
    m.normals_split_custom_set_from_vertices(normals.tolist())
    print('Fibre length, width (mm)', np.percentile(np.hypot(length,rise),[10,50,90]),np.median(np.linalg.norm(half,axis=1))*2)


settle(bpy.data.objects['Coat'], bpy.data.objects['Fringe'])
coat(bpy.data.objects['Coat'].data)
winter(bpy.data.objects['Fringe'].data)
bpy.ops.object.select_all(action='DESELECT')
for key in ['EmberRig','Coat','Fringe','Vibrissae','Cord']:
    ob=bpy.data.objects[key]
    ob.select_set(True)
    if ob.type=='MESH':
        assert not ob.data.validate(verbose=True), key
bpy.context.view_layer.objects.active=bpy.data.objects['EmberRig']
assert 'FINISHED' in bpy.ops.export_scene.gltf(
    filepath=str(ROOT/'memory/cat/tabby/Ember.glb'), export_format='GLB', use_selection=True,
    export_yup=True,export_animations=False,export_texcoords=True,export_skins=True,
    export_normals=True,export_materials='NONE',export_vertex_color='ACTIVE',
    export_leaf_bone=False,export_all_influences=False,export_def_bones=False,export_extras=False)
bpy.ops.wm.save_as_mainfile(filepath=str(BASE.with_name('EmberWinter.blend')),compress=True)
