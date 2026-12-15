"""Matchday athletes. Blender 4.5, Y up, Z forward, measurements in metres.

Stage inputs with squad_assets.py. Pass -- Hero0 Keeper to produce two editable
rigs in build/athletes, -- all for the complete squad or -- Stride for the
separate motion resource. The optional ship flag copies GLBs to memory/arena/squad.
Every exported mesh is unbranded. match.gdshader owns runtime surface appearance.
"""

from pathlib import Path
import math
import json
import re
import sys
import bpy
import bmesh
import numpy as np
from mathutils.kdtree import KDTree

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'art/stands'))
import mh_mesh

WORK = ROOT / 'build/athletes'
if (WORK / 'mh/base.obj').is_file():
    mh_mesh.CACHE = WORK / 'mh'
    mh_mesh.PACK = mh_mesh.CACHE / 'makehuman_system_assets'
from mh_mesh import BASE, CACHE, PACK, asset, sculpt

sys.path.insert(0, str(Path(__file__).parent))
bpy.context.preferences.filepaths.save_version = 0

bpy.ops.wm.read_factory_settings(use_empty=True)

WORK.mkdir(exist_ok=True, parents=True)
DEST = ROOT / 'memory/arena/squad'
DEST.mkdir(exist_ok=True, parents=True)
A = np.asarray
model = sculpt(
    **{
        'caucasian-male-young': 1.0,
        'universal-male-young-maxmuscle-averageweight': 0.776,
        'male-young-maxmuscle-averageweight-idealproportions': 0.516,
        'mouth-open': 0.178,
        'mouth-corner-puller': 0.555,
        'mouth-upward-retraction': 0.432,
        'eye-left-slit': 0.151,
        'eye-right-slit': 0.151,
        'eyebrows-left-up': 0.142,
        'eyebrows-right-up': 0.181,
    }
)
skin_faces = BASE.f[BASE.groups['body']]
body_index = np.unique(skin_faces)
shoe = asset('clothes/shoes06/shoes06.obj')
raw_shoe = shoe.fit(model)
floor = raw_shoe[:, 1].min()
sole_gap = 0.009
unit = 1.778 / (model[body_index, 1].max() - floor)


def position(v):
    x, y, z = (v * unit).T
    y = y - floor * unit + sole_gap
    return np.c_[x, y, z]


def blender(v):
    return A(v)[..., [0, 2, 1]] * [1.0, -1.0, 1.0]


body = position(model)
raw = json.loads((CACHE / 'rig.default.json').read_text())
weight_file = json.loads((CACHE / 'weights.default.json').read_text())
assert weight_file['license'] == 'CC0'
bones = list(raw)
weights = np.zeros((len(body), len(raw)), dtype=np.float32)
for k, name in enumerate(bones):
    for i, w in weight_file['weights'].get(name, []):
        weights[i, k] = max(0.0, w)


def point(item):
    if item['strategy'] == 'VERTEX':
        return body[item['vertex_index']]
    if item['strategy'] == 'MEAN':
        return body[item['vertex_indices']].mean(axis=0)
    return body[np.unique(BASE.f[BASE.groups[item['cube_name']]])].mean(axis=0)


joints = {k: point(v['head']) for k, v in raw.items()}
tails = {k: point(v['tail']) for k, v in raw.items()}
armature = bpy.data.armatures.new('HM08')
rig = bpy.data.objects.new('Athlete', armature)
bpy.context.scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
for k, b in raw.items():
    bone = armature.edit_bones.new(k)
    bone.head = blender(joints[k])
    bone.tail = blender(tails[k])
    bone.roll = b['roll']
    bone.use_deform = True
for k, b in raw.items():
    if b['parent']:
        armature.edit_bones[k].parent = armature.edit_bones[b['parent']]
bpy.ops.object.mode_set(mode='OBJECT')
assert len(armature.bones) == 163
armature.display_type = 'STICK'


def fixed(name, n):
    w = np.zeros((n, len(bones)), np.float32)
    w[:, bones.index(name)] = 1.0
    return w


tree = KDTree(len(body_index))
for idx in body_index:
    tree.insert(body[idx], int(idx))
tree.balance()


def nearest(p):
    rows = []
    for q in p:
        matches = tree.find_n(q, 5)
        score = A([1.0 / (0.0001 + d * d) for co, idx, d in matches])
        rows.append(np.average(weights[[idx for co, idx, d in matches]], axis=0, weights=score))
    return A(rows)


def hm(p):
    return np.asarray(p)[..., [0, 2, 1]] * [1.0, 1.0, -1.0]


cut = asset('clothes/male_casualsuit04/male_casualsuit04.obj')


def s(a, b, t):
    v = np.clip((t - a) / (b - a), 0.0, 1.0)
    return v * v * (3.0 - 2.0 * v)


def bump(t):
    return np.exp(-t * t)


def axis(p, a, b):
    v = b - a
    u = v / np.linalg.norm(v)
    t = (p - a) @ u
    return t, a + t[:, None] * u


def get(rig, bone):
    return hm(rig.data.bones[bone].head_local)


def closest(p, q):
    kd = KDTree(len(q))
    for j, c in enumerate(q):
        kd.insert(c, j)
    kd.balance()
    return np.array([kd.find(c)[2] for c in p])


def skin_mask(source):
    text = source.path.with_suffix('.mhclo').read_text('utf8').split('delete_verts')[-1]
    result = np.zeros(len(body), dtype=bool)
    for a, b in re.findall(r'(\d+)(?:\s+-\s+(\d+))?', text):
        result[int(a) : int(b or a) + 1] = True
    return result


def bindings():
    text = cut.path.with_suffix('.mhclo').read_text('utf8').split('verts 0', 1)[1]
    table = np.array(
        [ln.split() for ln in text.strip().splitlines() if ln.strip() and ln.strip()[0].isdigit()][: len(cut.v)],
        dtype=float,
    )
    return np.maximum(0, np.sum(weights[table[:, :3].astype(int)] * table[:, 3:6, None], axis=1))


def near_skin(p):
    kd = KDTree(13380)
    for j, c in enumerate(body[:13380]):
        kd.insert(c, j)
    kd.balance()
    result = []
    for c in p:
        nbr = kd.find_n(c, 6)
        result.append(
            np.average(weights[[i for v, i, d in nbr]], axis=0, weights=[1 / (d * d + 0.00007) for v, i, d in nbr])
        )
    return np.array(result)


def diffuse(w, f, t, passes):
    # Keep the armholes continuous across the front, back and sleeve panels.
    edge = np.stack([np.roll(f, -1, 1), np.roll(f, 1, 1)], axis=2)
    for i in range(passes):
        ring = np.zeros_like(w)
        count = np.zeros(len(w))
        np.add.at(ring, f, w[edge].sum(axis=2))
        np.add.at(count, f, 2)
        w = (1.0 - t[:, None]) * w + t[:, None] * ring / np.maximum(count[:, None], 1.0)
    return w


def fit(rig):
    p = position(cut.fit(model))
    w = bindings()
    x, y, z = p.T
    a = np.abs(x)
    top = np.arange(len(p)) < 810
    waist = s(1.295, 1.065, y[top])
    cx = s(1.50, 1.28, y[top])
    # Ease the knit over the shoulder and flare at the waistband.
    x[top] *= 1.0 + 0.024 * cx + 0.075 * waist
    z[top] = 0.026 + (z[top] - 0.026) * (1.0 + 0.085 * cx + 0.121 * waist)
    y[top] -= waist * (0.05 + 0.016 * s(0.073, -0.049, z[top]))
    y[top] += waist * (0.006 * np.cos(x[top] * 32 + z[top] * 12) + 0.004 * np.cos(45.0 * z[top] + 12 * x[top]))
    # Open a shallow V into the front ribbing.
    neck = top & (y > 1.46) & (a < 0.106)
    t = s(0.106, 0.022, a[neck]) * s(1.46, 1.525, y[neck]) * s(0.036, 0.073, z[neck])
    y[neck] -= 0.025 * t
    z[neck] += 0.010 * t
    # The shoulder pattern is extended along the actual arm axis, with
    # the sleeve recut perpendicular to the bicep and slightly flared.
    edge = set(zip(cut.f.ravel(), np.roll(cut.f, -1, 1).ravel()))
    border = np.array(sorted({i for i, j in edge if (j, i) not in edge}))
    for sign, side in [(1, '.L'), (-1, '.R')]:
        shoulder = get(rig, 'upperarm01' + side)
        elbow = get(rig, 'lowerarm01' + side)
        d, center = axis(p, shoulder, elbow)
        direction = (elbow - shoulder) / np.linalg.norm(elbow - shoulder)
        cuff = border[(x[border] * sign > 0.242) & (y[border] > 1.22)]
        r = p - center
        radius = np.linalg.norm(r, axis=1)
        pick = top & (x * sign > 0.183) & (radius < 0.143)
        blend = s(0.159, 0.002, closest(p[pick], p[cuff])) * s(0.183, 0.242, x[pick] * sign)
        target = (0.188 if away else 0.202) + 0.003 * np.sin(26.0 * z[pick])
        along = d[pick] + blend * (target - d[pick]) * 0.86
        along[np.isin(np.flatnonzero(pick), cuff)] = target[np.isin(np.flatnonzero(pick), cuff)]
        taper = (1.0 - blend) * radius[pick] + blend * ((0.063 if away else 0.0697) + 0.0017 * np.cos(20.0 * z[pick]))
        p[pick] = shoulder + along[:, None] * direction + r[pick] * (taper / radius[pick])[:, None]
    # Give the shorts independent room around the quads and narrow the
    # elastic hidden beneath the hanging jersey to avoid interpenetration.
    c = ~top
    taper = s(0.901, 1.052, y[c])
    flare = s(0.90, 0.681, y[c])
    x[c] = (x[c] - 0.112 * np.sign(x[c])) * (1.027 + 0.138 * flare) + 0.112 * np.sign(x[c])
    x[c] *= 1.0 - 0.104 * taper
    z[c] = 0.020 + (z[c] - 0.020) * (1.032 + 0.112 * flare - 0.122 * taper)
    # Transfer weights from the fitted rest body and diffuse in the cloth.
    transfer = near_skin(p)
    w[top] = 0.36 * w[top] + 0.64 * transfer[top]
    w[c] = 0.63 * w[c] + 0.37 * transfer[c]
    w = diffuse(w, cut.f, 0.15 + 0.21 * s(1.18, 1.40, y) + 0.13 * s(0.89, 0.68, y), 3)
    # Anchor cuff and leg hems to the correct limb.
    for sign, side in [(1, '.L'), (-1, '.R')]:
        region = top & (x * sign > 0.244)
        t = s(0.244, 0.313, x[region] * sign)
        armweights = np.zeros_like(w[region])
        armweights[:, bones.index('upperarm02' + side)] = 0.91
        armweights[:, bones.index('upperarm01' + side)] = 0.09
        w[region] = (1.0 - t[:, None]) * w[region] + t[:, None] * armweights
        region = c & (x * sign > 0.0)
        t = s(0.863, 0.724, y[region])
        legweights = np.zeros_like(w[region])
        legweights[:, bones.index('upperleg02' + side)] = 1.0
        w[region] = (1.0 - t[:, None]) * w[region] + t[:, None] * legweights
    return p, w


def export_action():
    import stride

    stride.animate(rig)
    directory = DEST if 'ship' in sys.argv else WORK
    bpy.ops.export_scene.gltf(
        filepath=str(directory / 'Stride.glb'),
        export_format='GLB',
        export_animations=True,
        export_animation_mode='ACTIONS',
        export_frame_range=False,
        export_force_sampling=True,
        export_anim_slide_to_zero=True,
        export_rest_position_armature=True,
        export_optimize_animation_size=True,
        export_skins=True,
        export_yup=True,
        export_def_bones=False,
    )
    print('Stride', len(armature.bones), 'bones')


def trimmed_skin():
    count = len(body)
    p = body[:count].copy()
    x, y, z = p.T
    a = np.abs(x)
    hidden = skin_mask(shoe)[:count] & (y < 0.113)
    hidden |= y < 0.458
    hidden |= (y > 0.705) & (y < 1.38) & (a < 0.222)
    hidden |= (y > 1.31) & (y < 1.455) & (a < 0.183)
    hidden |= skin_mask(cut)[:count] & (y > 0.734) & (y < 1.496)
    hidden |= (y > 1.39) & (y < 1.51) & (a > 0.108) & (a < 0.237)
    for sign, side in [(1, '.L'), (-1, '.R')]:
        shoulder = get(rig, 'upperarm01' + side)
        t, q = axis(p, shoulder, get(rig, 'lowerarm01' + side))
        r = p - q
        limb = (x * sign > 0.135) & (np.linalg.norm(r, axis=1) < 0.127)
        hidden |= limb & (t < 0.109)
        under = limb & (t < 0.18)
        p[under] -= r[under] * (0.34 * s(0.18, 0.071, t[under]))[:, None]
        calf = (y < 0.49) & (x * sign > 0.091)
        _, mid = axis(p, get(rig, 'foot' + side), get(rig, 'lowerleg01' + side))
        p[calf] += (mid[calf] - p[calf]) * (0.163 * s(0.491, 0.455, y[calf]))[:, None]
    # Keep the neckline in continuous contact with the tapered collar.
    zone = (y > 1.38) & (y < 1.566)
    b = 0.041 * s(1.566, 1.505, y[zone]) * s(1.38, 1.428, y[zone])
    b += 0.072 * s(0.054, 0.084, a[zone]) * s(1.566, 1.539, y[zone])
    # The upper trapezius is covered by the shoulder yoke. Seat the
    # cloth over that edge with a local ease under the collar binding.
    covered = s(0.063, 0.092, a) * s(0.171, 0.119, a) * s(1.490, 1.536, y) * s(1.589, 1.561, y)
    y -= 0.0105 * covered
    x[zone] *= 1.0 - b
    z[zone] = 0.027 + (z[zone] - 0.027) * (1.0 - b)
    return p, ~hidden[skin_faces].all(axis=1)


def gather(data):
    p = np.empty((len(data.vertices), 3), 'f')
    n = np.empty_like(p)
    data.vertices.foreach_get('co', p.ravel())
    data.vertices.foreach_get('normal', n.ravel())
    bm = bmesh.new()
    bm.from_mesh(data)
    border = np.array(sorted({v.index for e in bm.edges if e.is_boundary for v in e.verts}))
    bm.free()
    return hm(p), hm(n), border


def fold(p, a, b, height, width, curve=0.0):
    # A tapered ridge pulled between two tailoring landmarks with falloff
    # either side. Positive displacement follows the cloth normals.
    x, y = p[:, 0], p[:, 1]
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dy)
    t = ((x - a[0]) * dx + (y - a[1]) * dy) / length**2
    v = ((y - a[1]) * dx - (x - a[0]) * dy) / length
    v += 4 * t * (1.0 - t) * curve
    ease = bump(((t - 0.50) / 0.51) ** 2)
    u = v / width
    return height * ease * (bump(u) - 0.44 * bump((u - 1.42) * 0.74) - 0.23 * bump((u + 1.79) * 0.71))


def shirt_shape(p, n, border):
    x, y, z = p.T
    a = np.abs(x)
    front = s(-0.012, 0.075, z)
    q = p[border]
    collar = closest(p, q[(q[:, 1] > 1.46) & (np.abs(q[:, 0]) < 0.115)])
    sleeve = closest(p, q[(q[:, 1] > 1.21) & (np.abs(q[:, 0]) > 0.20)])
    hem = closest(p, q[q[:, 1] < 1.097])
    # Tension folds radiating from armpits and the tucked side.
    w = np.zeros(len(x))
    for L, R, h, r, b in [
        ((-0.199, 1.35), (-0.052, 1.259), 0.0065, 0.011, 0.016),
        ((-0.194, 1.355), (-0.111, 1.211), 0.0035, 0.007, -0.009),
        ((0.103, 1.212), (0.207, 1.34), 0.0064, 0.011, 0.012),
        ((0.065, 1.275), (0.202, 1.335), 0.0042, 0.008, 0.003),
        ((-0.167, 1.188), (0.119, 1.219), 0.004, 0.012, 0.017),
        ((-0.145, 1.263), (-0.091, 1.064), 0.0032, 0.012, -0.007),
        ((-0.196, 1.119), (0.034, 1.163), 0.008, 0.012, 0.013),
        ((0.022, 1.142), (0.193, 1.069), 0.007, 0.010, 0.008),
        ((-0.161, 1.086), (0.064, 1.126), 0.006, 0.010, 0.012),
        ((-0.074, 1.016), (0.132, 1.095), 0.005, 0.009, 0.014),
        ((-0.204, 1.017), (-0.044, 1.06), 0.005, 0.009, 0.009),
        ((0.059, 0.986), (0.207, 1.027), 0.005, 0.009, 0.006),
    ]:
        w += front * fold(p, L, R, h, r, b)
    for L, R, h, r, b in [
        ((-0.165, 1.329), (0.162, 1.383), 0.0035, 0.014, 0.025),
        ((-0.21, 1.36), (-0.103, 1.263), 0.007, 0.011, 0.021),
        ((0.078, 1.236), (0.22, 1.349), 0.0065, 0.012, 0.025),
        ((0.076, 1.25), (0.128, 1.022), 0.005, 0.010, 0.022),
        ((-0.122, 1.213), (-0.098, 1.014), 0.0055, 0.009, -0.021),
        ((-0.189, 1.151), (0.104, 1.073), 0.006, 0.010, 0.043),
        ((-0.178, 1.071), (0.174, 1.061), 0.009, 0.013, 0.024),
        ((-0.121, 1.026), (0.183, 1.037), 0.005, 0.010, 0.024),
    ]:
        w += (1.0 - front) * fold(p, L, R, h, r, b)
    diag = x + 0.071 * np.sin(y * 7.0) + 0.018 * np.sin(23.0 * z) + 0.028 * np.cos(y * 13.0 + z * 4.4)
    w += (0.0023 * np.cos(diag * 69.7) + 0.0011 * np.sin(diag * 154.0 + 0.61)) * s(1.39, 1.14, y) * s(0.008, 0.102, a)
    side = s(0.112, 0.182, a)
    w += (
        side
        * (0.0038 * np.sin(74.0 * z + 33.0 * y + x * 37.0) + 0.0023 * np.sin(133.0 * z + 42.0 * x + 7.0 * y))
        * s(1.34, 1.133, y)
    )
    shoulder = s(0.164, 0.251, a)
    w += shoulder * (
        0.0032 * np.cos(113.0 * z + 13.0 * y + a * 47.0) + 0.0026 * np.sin(a * 83.0 + y * 49.0 + z * 51.0)
    )
    w += shoulder * 0.004 * bump((sleeve - 0.056 - 0.011 * np.sin(z * 30.0)) / 0.009)
    # Rib collar, sleeve binding and waist stitching have physical height.
    # Pull from the deltoid toward the raglan under tension. Raised seams
    # run along the neck inset; taper the fold away toward the chest badge.
    side_p = np.c_[a, y, z]
    w += front * fold(side_p, (0.171, 1.343), (0.237, 1.478), 0.0055, 0.009, 0.009)
    w += front * fold(side_p, (0.197, 1.356), (0.314, 1.457), 0.0042, 0.009, 0.006)
    w += front * fold(side_p, (0.197, 1.351), (0.317, 1.386), 0.0032, 0.009, -0.008)
    w += front * fold(side_p, (0.118, 1.487), (0.182, 1.511), 0.003, 0.009, 0.003)
    w += front * fold(side_p, (0.041, 1.239), (0.183, 1.342), 0.0057, 0.010, 0.008)
    w += front * fold(side_p, (0.081, 1.226), (0.174, 1.297), 0.0049, 0.009, 0.011)
    w += front * fold(p, (-0.138, 1.191), (0.059, 1.133), 0.0054, 0.011, 0.008)
    w += front * fold(p, (-0.157, 1.153), (0.009, 1.104), 0.0044, 0.009, 0.009)
    w *= 0.969 + 0.035 * s(1.075, 1.255, y)
    span = a - 0.074
    piping = y - (1.524 - 0.358 * span - 1.026 * span * span) + 0.012 * s(0.113, 0.029, abs(z - 0.021))
    piping -= 0.056 * s(0.119, 0.038, a) * s(0.038, -0.012, z)
    w += 0.00172 * bump((piping - 0.002) / 0.0058) - 0.00063 * bump((piping - 0.010) / 0.004)

    w *= s(0.013, 0.052, sleeve) * s(0.018, 0.064, collar) * (0.39 + 0.61 * s(0.003, 0.019, hem))
    w += (
        0.0031 * s(0.023, 0.018, collar)
        + 0.0016 * bump((collar - 0.021) / 0.0038)
        - 0.0008 * bump((collar - 0.027) / 0.004)
    )
    w += (
        0.0027 * s(0.037, 0.032, sleeve)
        + 0.0018 * bump((sleeve - 0.034) / 0.004)
        - 0.0009 * bump((sleeve - 0.041) / 0.0045)
    )
    w += 0.0023 * s(0.015, 0.011, hem) + 0.0016 * bump((hem - 0.0134) / 0.0036)
    w += 0.0013 * bump((sleeve - 0.004) / 0.0031) + 0.0014 * bump((collar - 0.004) / 0.003)
    return w, np.stack([collar, sleeve, hem], axis=1)


def shorts_shape(p, n, border):
    x, y, z = p.T
    a = np.abs(x)
    front = s(-0.022, 0.088, z)
    pos = np.c_[a, y, z]
    h = y - 0.628
    band = s(0.979, 1.039, y)
    w = band * 0.0028 * np.cos(260.0 * x + 125.0 * z)
    for L, R, d, r, b in [
        ((0.022, 0.888), (0.201, 0.798), 0.008, 0.012, 0.011),
        ((0.0, 0.858), (0.157, 0.721), 0.006, 0.012, -0.006),
        ((0.061, 0.912), (0.158, 0.629), 0.007, 0.012, 0.011),
        ((0.132, 0.862), (0.195, 0.645), 0.005, 0.013, -0.012),
        ((0.116, 0.773), (0.211, 0.854), 0.004, 0.009, -0.01),
        ((0.028, 0.667), (0.095, 0.760), 0.005, 0.010, 0.002),
    ]:
        w += front * fold(pos, L, R, d, r, b)
    w += (1.0 - front) * fold(pos, (0.022, 0.782), (0.208, 0.838), 0.006, 0.013, 0.036)
    w += (1.0 - front) * fold(pos, (0.013, 0.823), (0.215, 0.841), 0.004, 0.012, 0.016)
    w += s(0.902, 0.712, y) * (
        0.0038 * np.cos(81.0 * z + 43.0 * x + 11.0 * y) + 0.0023 * np.sin(109.0 * x + 24.0 * y + 5.0 * z)
    )
    w += 0.0024 * bump((np.abs(z - 0.025) - 0.031) / 0.008) * s(0.14, 0.20, a)
    w *= s(0.0, 0.034, h) * 0.61 + 0.39
    w += 0.0023 * s(0.022, 0.016, h) + 0.0014 * bump((h - 0.018) / 0.004)
    return w, np.stack([h, band, front], axis=1)


def sock_shape(p, n, border):
    x, y, z = p.T
    front = s(0.024, 0.076, z)
    top = 0.486 - y
    v = s(0.11, 0.338, y) * s(0.438, 0.329, y)
    w = 0.0021 + 0.0017 * v
    w += front * 0.0046 * v
    w += 0.0021 * bump((top - 0.053) / 0.005) + 0.0032 * s(0.052, 0.046, top) + 0.0014 * bump((top - 0.007) / 0.004)
    for j in range(5):
        h = 0.118 + 0.021 * j + 0.008 * np.sin(27.0 * z + 2.55 * j + x * 13.0)
        w += 0.0028 * bump((h - y) / 0.0068)
    w *= s(0.076, 0.124, y)
    return w, np.stack([top, v, front], axis=1)


def fitted_weights(ob):
    p = hm([v.co for v in ob.data.vertices])
    x, y, z = p.T
    groups = ob.vertex_groups

    def paint(i, w, blend):
        v = ob.data.vertices[i]
        if blend < 0.0005:
            return
        src = {groups[m.group].name: m.weight for m in v.groups}
        for name in src:
            groups[name].remove([i])
        for name in list(src):
            if name.startswith('breast.'):
                src['spine02'] = src.get('spine02', 0.0) + src.pop(name)
            if name.startswith('upperarm02.') and ob.name == 'Jersey':
                arm = 'upperarm01' + name[-2:]
                src[arm] = src.get(arm, 0.0) + src.pop(name)
        merged = {
            name: w.get(name, 0.0) * blend + src.get(name, 0.0) * (1.0 - blend) for name in sorted(set(src) | set(w))
        }
        values = sorted(((k, v) for k, v in merged.items() if v > 0.0001), key=lambda kv: kv[1], reverse=True)[:4]
        total = sum(v for k, v in values)
        for name, v in values:
            (groups.get(name) or groups.new(name=name)).add([i], float(v / total), 'REPLACE')

    a = np.abs(x)
    if ob.name == 'Jersey':
        t = s(0.086, 0.275, a)
        alpha = s(0.082, 0.154, a) * s(1.192, 1.307, y) * s(1.446, 1.331, y) * s(0.133, 0.063, abs(z - 0.021))
        for j in np.flatnonzero(alpha > 0.0005):
            arm = 'upperarm01' + ('.L' if x[j] > 0 else '.R')
            paint(int(j), {'spine02': 1.0 - t[j], arm: t[j]}, alpha[j])
        # Reinforce the woven front plastron across the pectorals. The crest
        # must retain its outline through a fully elevated overhead pose.
        mask = s(0.185, 0.125, a) * s(0.049, 0.084, z) * s(0.143, 0.052, np.abs(y - 1.376))
        for j in np.flatnonzero(mask > 0.0005):
            paint(int(j), {'spine02': 1.0}, mask[j])
        # Anchor the cuff as a true transverse opening, not a flared skirt.
        for sign, side in [(1, '.L'), (-1, '.R')]:
            arm = joints['upperarm01' + side]
            end = joints['lowerarm01' + side]
            d, mid = axis(p, arm, end)
            alpha = s(0.051, 0.126, d) * s(0.19, 0.254, x * sign) * s(0.132, 0.076, np.linalg.norm(p - mid, axis=1))
            for j in np.flatnonzero(alpha > 0.0005):
                paint(int(j), {'upperarm01' + side: 1.0}, alpha[j])
    else:
        t = s(1.076, 0.766, y)
        radius = 0.016 + 0.075 * s(0.727, 0.902, y)
        side = s(-radius, radius, x)
        for j in np.flatnonzero(y > 0.692):
            paint(
                int(j),
                {'spine05': 1.0 - t[j], 'upperleg02.L': t[j] * side[j], 'upperleg02.R': t[j] * (1.0 - side[j])},
                1.0,
            )


def flexion(ob):
    # Compress only the fabric and tissue on the inside of a bent knee.
    # A small contribution from the opposite segment keeps the posterior
    # edge of the shorts and the stocking welt clear of each other.
    p = hm([v.co for v in ob.data.vertices])
    x, y, z = p.T
    t = s(0.038, -0.049, z) * s(0.335, 0.476, y) * s(0.808, 0.668, y)
    flex = 0.195 * t
    for j in np.flatnonzero(flex > 0.0001):
        i = int(j)
        sign = '.L' if x[i] > 0 else '.R'
        thigh = 'upperleg02' + sign
        tibia = 'lowerleg01' + sign
        groups = ob.vertex_groups
        source = {groups[m.group].name: m.weight for m in ob.data.vertices[i].groups}
        if not any(k in source for k in (thigh, tibia)):
            continue
        target = tibia if y[i] > 0.569 else thigh
        mix = flex[i] * s(0.012, 0.076, abs(y[i] - 0.569))
        for name, value in source.items():
            groups[name].add([i], float(value * (1.0 - mix)), 'REPLACE')
        (groups.get(target) or groups.new(name=target)).add([i], float(mix), 'ADD')


from mathutils.bvhtree import BVHTree
from math import sin, cos, pi, tau

parts = []


def select(o):
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = o
    o.select_set(True)


def modify(obj, kind, **props):
    select(obj)
    modifier = obj.modifiers.new(kind, kind)
    for k, v in props.items():
        setattr(modifier, k, v)
    bpy.ops.object.modifier_apply(modifier=modifier.name)


def rows(obj):
    w = np.zeros((len(obj.data.vertices), len(bones)), 'f')
    group = [bones.index(g.name) for g in obj.vertex_groups]
    for v in obj.data.vertices:
        for e in v.groups:
            w[v.index, group[e.group]] = e.weight
    return w


def coordinates(obj):
    v = np.empty((len(obj.data.vertices), 3), 'f')
    obj.data.vertices.foreach_get('co', v.ravel())
    return hm(v)


def move(obj, p):
    obj.data.vertices.foreach_set('co', blender(p).astype('f').ravel())
    obj.data.update()


def mesh(name, points, faces, weight, slot, tint=(1.0, 1.0, 1.0), crop=(), refine=0):
    """Separate tailored pieces, baked into a single skin when exported."""
    ids, remap = np.unique(A(faces).ravel(), return_inverse=True)
    faces = remap.reshape(A(faces).shape)
    points = A(points)[ids]
    if isinstance(weight, str):
        w = fixed(weight, len(ids))
    else:
        w = A(weight)[ids].copy()
    empty = w.sum(axis=1) < 0.00001
    if empty.any():
        w[empty] = nearest(points[empty])
    w[w < 0.0002] = 0
    top = np.argsort(w, axis=1)[:, -4:]
    w4 = np.take_along_axis(w, top, axis=1)
    w4 /= np.maximum(0.00001, w4.sum(axis=1, keepdims=True))
    data = bpy.data.meshes.new(name)
    data.from_pydata(blender(points).tolist(), [], faces.tolist())
    data.materials.append(surface)
    data.update()
    data.polygons.foreach_set('use_smooth', np.ones(len(faces), dtype=bool))
    colors = data.color_attributes.new(name='Pigment', type='FLOAT_COLOR', domain='POINT')
    data.color_attributes.active_color = colors
    rgb = A(tint)
    if rgb.ndim == 1:
        rgb = np.broadcast_to(rgb, (len(ids), 3))
    else:
        rgb = rgb[ids, :3]
    pigment = np.c_[rgb.clip(0.0, 1.0) ** 2.2, np.ones(len(ids))]
    colors.data.foreach_set('color', pigment.astype('f').ravel())
    obj = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(obj)
    for k in np.unique(top[w4 > 0.0]):
        g = obj.vertex_groups.new(name=bones[k])
        a, b = np.where((top == k) & (w4 > 0.0))
        for i, j in zip(a, b):
            g.add([int(i)], float(w4[i, j]), 'REPLACE')
    for h in crop:
        bm = bmesh.new()
        bm.from_mesh(data)
        bmesh.ops.bisect_plane(
            bm,
            geom=list(bm.verts) + list(bm.edges) + list(bm.faces),
            plane_co=(0.0, 0.0, abs(h)),
            plane_no=(0.0, 0.0, 1.0),
            clear_inner=h > 0,
            clear_outer=h < 0,
        )
        bm.to_mesh(data)
        bm.free()
        data.update()
    if refine:
        modify(obj, 'SUBSURF', levels=refine)
    parts.append((obj, slot))
    return obj


def tailor(obj):
    p, n, border = gather(obj.data)
    guide = p.copy()
    phase = seed * 2.39996323
    if obj.name == 'Jersey':
        flank = s(1.34, 1.08, p[:, 1])
        guide[:, 0] *= 1.0 if seed % 3 != 1 else -1.0
        guide[:, 0] += 0.009 * flank * np.sin(phase + 13.0 * p[:, 1])
        guide[:, 1] += 0.011 * flank * np.sin(phase * 1.35 + 9.0 * p[:, 0])
    elif obj.name == 'Shorts':
        guide[:, 0] += 0.0034 * np.cos(phase + 21.0 * p[:, 1])
    offsets, _ = {'Jersey': shirt_shape, 'Shorts': shorts_shape, 'Socks': sock_shape}[obj.name](guide, n, border)
    v = p + n * offsets[:, None]
    if obj.name == 'Jersey':
        front = s(0.054, 0.086, p[:, 2])
        slit = np.clip(1.0 - abs(p[:, 0]) / 0.035, 0.0, 1.0) * s(1.386, 1.49, p[:, 1]) * front
        if not away:
            v[:, 1] -= 0.045 * slit
            v[:, 2] += 0.023 * slit
        tuck = s(1.151, 0.96, p[:, 1])
        v[:, 1] += tuck * (0.0075 + 0.013 * np.sin(phase + 9.0 * p[:, 0]))
        v[:, 2] += 0.003 * tuck * np.cos(phase + 46.0 * p[:, 0] + 9.0 * p[:, 2])
    if obj.name == 'Shorts':
        v[:, 1] += s(0.861, 0.628, p[:, 1]) * (0.024 * s(0.037, -0.043, p[:, 2]) + 0.010 * sin(phase))
    if obj.name == 'Socks':
        taper = s(0.132, 0.066, v[:, 1])
        mid = np.sign(v[:, 0]) * 0.198
        v[:, 0] = mid + (v[:, 0] - mid) * (1.0 - 0.41 * taper)
        v[:, 2] = 0.024 + (v[:, 2] - 0.024) * (1.0 - 0.26 * taper)
        v[:, 1] += s(0.381, 0.486, p[:, 1]) * (0.009 * cos(phase) - 0.015 * s(0.037, -0.043, p[:, 2]))
    move(obj, v)
    return obj


def dress():
    p, w = fit(rig)
    shirt = cut.f.max(axis=1) < 810
    jersey = tailor(mesh('Jersey', p, cut.f[shirt], w, 4, refine=2 if high else 1))
    pants = tailor(mesh('Shorts', p, cut.f[~shirt], w, 6, crop=(0.628,), refine=2 if high else 1))
    sock_zone = (body[skin_faces, 1].min(axis=1) > 0.021) & (body[skin_faces, 1].mean(axis=1) < 0.568)
    f = skin_faces[sock_zone]
    f = f[body[f, 2].min(axis=1) < 0.118]
    sock = body.copy()
    q = (sock[:, 1] < 0.20) & (sock[:, 2] > 0.065)
    sock[q, 2] = 0.065 + (sock[q, 2] - 0.065) * 0.631
    socks = tailor(mesh('Socks', sock, f, weights, 7, crop=(0.066, -0.486), refine=int(high)))
    fitted_weights(jersey)
    fitted_weights(pants)
    for ob in (pants, socks):
        flexion(ob)
    if high:
        modify(jersey, 'DECIMATE', ratio=0.70)
        modify(pants, 'DECIMATE', ratio=0.61)
    elif medium:
        for obj, target in [(jersey, 0.697), (pants, 0.616)]:
            modify(obj, 'DECIMATE', ratio=target)
    else:
        for obj, target in [(jersey, 0.206), (pants, 0.168), (socks, 0.428)]:
            modify(obj, 'DECIMATE', ratio=target)
    return jersey, pants, socks


def attach():
    for obj, slot in parts:
        data = obj.data
        p = coordinates(obj)
        x, y, z = p.T
        k = (form - 1.0) * s(0.45, 0.22, abs(x)) * s(0.55, 1.10, y) * s(1.59, 1.46, y)
        x *= 1.0 + k
        z += k * (z - 0.022)
        move(obj, p)
        idx = np.empty(len(data.loops), 'i')
        data.loops.foreach_get('vertex_index', idx)
        primary = np.c_[p[:, 0], 1.0 - p[:, 1]]
        if 'chart' in obj:
            primary = np.array(obj['chart']).reshape((-1, 2))
        aux = np.c_[np.full(len(p), slot / 32.0), 0.5 - p[:, 2]]
        data.uv_layers.new(name='Rest').data.foreach_set('uv', primary[idx].astype('f').ravel())
        data.uv_layers.new(name='Kit').data.foreach_set('uv', aux[idx].astype('f').ravel())
        print(obj.name, len(data.vertices), len(data.loop_triangles))
    bpy.ops.object.select_all(action='DESELECT')
    for obj, slot in parts:
        obj.select_set(True)
    player = parts[0][0]
    bpy.context.view_layer.objects.active = player
    bpy.ops.object.join()
    player.name = 'Strip'
    player.data.name = 'Stadium kit'
    player.parent = rig
    mod = player.modifiers.new('HM08', 'ARMATURE')
    mod.object = rig
    mod.use_vertex_groups = True
    bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL', limit=4)
    bpy.ops.object.vertex_group_normalize_all(group_select_mode='ALL', lock_active=False)
    player.data.validate(clean_customdata=False)
    select(rig)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK / (player_name + '.blend')), compress=True)
    import shutil

    glb = WORK / (player_name + '.glb')
    bpy.ops.export_scene.gltf(
        filepath=str(glb),
        export_format='GLB',
        export_animations=False,
        export_vertex_color='ACTIVE',
        export_skins=True,
        export_yup=True,
        export_all_influences=False,
        export_texcoords=True,
        export_normals=True,
        export_materials='EXPORT',
        export_def_bones=False,
    )
    if 'ship' in sys.argv:
        shutil.copyfile(glb, DEST / glb.name)
    print(
        player_name,
        len(player.data.vertices),
        'vertices',
        len(player.data.loop_triangles),
        'tris',
        len(armature.bones),
        'bones',
    )


# Header values follow shape key proportions. All builds share one 163-joint rig.
# Columns: hair pattern, skin blend, age, silhouette preset and strength, hair
# pigment, smile, beard opacity, chest girth, hair height/side fade in mm.
# fmt: off
PROFILES={
    'Hero0': (0,.00,.32,'square',     .35,(.208,.152,.113),.252,.38,1.000,12,4),
    'Hero1': (1,.78,.02,'round',      .52,(.080,.074,.071),.145,.18,1.030, 3,3),
    'Hero2': (2,.38,.09,'oval',       .37,(.117,.089,.073),.224,.33,.946,22,12),
    'Hero3': (3,.00,.05,'rectangular',.54,(.376,.288,.186),.081,.02,.968,23,8),
    'Hero4': (4,.13,.52,'diamond',    .51,(.186,.151,.117),.139,.69,1.066,4,4),
    'Hero5': (5,.92,.05,'square',     .27,(.109,.087,.076),.198,.61,1.019,9,5),
    'Keeper':(6,.02,.24,'round',      .41,(.179,.122,.083),.124,.37,1.069,14,6),
    'Mid0':  (3,.16,.22,'round',      .38,(.173,.132,.089),.094,.62,1.027,10,5),
    'Mid1':  (2,.67,.04,'round',      .41,(.108,.087,.067),.213,.21,.979,22,10),
    'Mid2':  (0,.02,.08,'oval',       .26,(.335,.235,.141),.122,.18,1.034,9,4),
    'Mid3':  (2,.31,.45,'square',     .43,(.166,.149,.112),.187,.69,.958,12,6),
    'Mid4':  (4,.00,.47,'oval',       .39,(.393,.305,.236),.071,.41,1.008,4,3),
    'Mid5':  (6,.12,.19,'square',     .45,(.321,.192,.116),.059,.44,1.055,19,7),
    'Mid6':  (1,.46,.12,'rectangular',.41,(.082,.071,.061),.073,.16,.955,9,4),
    'Mid7':  (0,.04,.48,'diamond',    .43,(.234,.163,.119),.035,.10,1.027,11,7),
    'Far0':  (1,.00,.29,'square',     .35,(.278,.234,.156),.072,.45,.987,7,3),
    'Far1':  (5,.58,.07,'rectangular',.51,(.112,.083,.061),.121,.24,.979,15,7),
    'Far2':  (1,.71,.13,'diamond',    .38,(.091,.072,.062),.063,.45,1.035,5,4),
    'Far3':  (3,.04,.00,'oval',       .53,(.463,.325,.167),.094,.14,.971,20,6),
    'Far4':  (4,.16,.57,'square',     .52,(.161,.123,.119),.056,.58,1.06,5,4),
    'Far5':  (2,.25,.16,'round',      .41,(.165,.107,.081),.12,.33,1.012,18,9),
    'Far6':  (2,.86,.06,'square',     .56,(.095,.084,.071),.151,.18,.981,22,8),
    'Far7':  (6,.07,.29,'oval',       .44,(.235,.163,.118),.071,.69,.973,14,7),
    'Far8':  (4,.44,.28,'round',      .41,(.162,.109,.089),.058,.44,1.034,4,3),
    'FarGK': (3,.06,.22,'diamond',    .39,(.296,.171,.099),.072,.53,1.064,16,6)
}

# Landmark adjustments in millimetres. Columns are jaw span, zygomatic arch,
# temple, crown, chin, nasal width and depth, eye spacing and canthal tilt,
# then brow elevation, arch, smile, lid tension, mouth span and hairline.
# Weight changes never move the wrists, digits or other animation contacts.
LANDMARKS={
    'Hero0': ( 3,  1, 1,  0, 1,  0, 3,-1, 0, 3, 1,.48,.12, 1,  0),
    'Hero1': (-6,  5, 1,  5, 3,  2,-2, 2, 2, 1, 4,.15,.23, 3,  6),
    'Hero2': (-3, -2,-1, -3,-2, -2, 2, 0,-1, 4, 3,.52,.08,-2, -5),
    'Hero3': ( 1,  4, 4, -4,-3, -2,-4, 3, 2, 2, 1,.13,.01, 0, -6),
    'Hero4': ( 7,  1, 1, -2, 5,  2, 5,-2,-2, 1, 1,.04,.32,-1, 12),
    'Hero5': ( 4, -1, 2, -3,-1,  0,-1,-1, 0, 4, 1,.58,.02,-2, -5),
    'Keeper':( 6,  5, 3,  2, 1,  3, 1,-2,-2, 2, 2,.15,.17, 2, -3),
    'Mid0':  (-5, -2,-4,  3, 5, -1, 6, 1, 0, 3, 4,.08,.08,-1,  3),
    'Mid1':  ( 1,  6, 3, -3,-5,  3,-3,-1,-1, 3, 3,.44,.28, 4, -6),
    'Mid2':  (-4, -2, 1,  6, 3, -2,-2,-2, 1, 2, 1,.36,.19,-3, -7),
    'Mid3':  ( 4,  0, 1, -1,-4,  1, 5,-1, 2, 4, 1,.21,.03, 1,  7),
    'Mid4':  ( 1, -4,-3,  6, 3,  1, 4,-2, 0, 2, 2,.00,.12,-2,  9),
    'Mid5':  ( 6,  4, 2, -5,-4,  3, 0, 2,-1, 1, 1,.03,.24, 1, -6),
    'Mid6':  (-4,  1,-2,  0, 4, -2, 2, 3, 2, 3, 3,.01,.09,-2, -1),
    'Mid7':  ( 0,  1, 2, -1, 0,  1, 3,-1,-1, 4, 2,.06,.12, 1,  1),
    'Far0':  ( 3,  4, 1,  2,-1,  2, 0, 1, 2, 2, 1,.03,.10, 0,  3),
    'Far1':  (-3, -3, 2, -5, 2, -1, 4,-2,-1, 4, 3,.35,.04,-1, -8),
    'Far2':  ( 5,  2,-1, -1, 0,  1, 1, 2, 0, 2, 0,.00,.17, 3,  4),
    'Far3':  (-5,  2, 1, -1,-3, -2,-3, 2, 1, 3, 1,.06,.11,-1, -4),
    'Far4':  ( 2,  2, 5,  7, 4, -1, 3,-1,-1, 1, 2,.02,.28, 1, 13),
    'Far5':  ( 0, -2,-3,  2, 1,  0, 2,-2, 1, 2, 3,.07,.07,-3, -5),
    'Far6':  (-4,  5, 3, -4, 0,  2,-2, 0, 2, 1, 2,.00,.11, 4,  0),
    'Far7':  ( 6, -1, 1,  4, 2,  1, 4, 0, 1, 2, 1,.03,.20, 1, -2),
    'Far8':  (-4,  1, 0, -2,-2,  3, 0, 1,-2, 1, 2,.00,.25, 0,  8),
    'FarGK': ( 4, -3,-1,  1, 3, -1, 4, 0, 1, 2, 3,.05,.18, 3, -5)
}
# fmt: on


def cranial(v):
    # Deform both head and fitted parts in rest space. Smooth compact support
    # keeps the eyelids seated on the globe and the lip surface on the teeth.
    q = v.copy()
    pick = q[:, 1] > 1.53
    x, y, z = q[pick].T
    a = np.abs(x)
    sg = np.sign(x)
    jaw, zyg, temple, height, chin, width, tip, gap, tilt, _, _, _, _, span, _ = LANDMARKS[player_name]
    orbit = bump((y - 1.678) / 0.024) * bump(((a - 0.032) / 0.029) ** 2) * s(0.084, 0.131, z)
    nose = s(0.137, 0.157, z) * bump((y - 1.644) / 0.024) * bump((x / 0.020) ** 2)
    mouth = bump(((y - 1.605) / 0.022) ** 2) * s(0.097, 0.133, z) * s(0.059, 0.021, a)
    jaw_mask = bump((y - 1.591) / 0.036) * s(0.018, 0.074, z)
    upper = bump((y - 1.661) / 0.029) * s(0.011, 0.074, z)
    lower = s(1.622, 1.569, y) * s(0.032, 0.119, z)
    dx = x / 0.064 * (jaw * jaw_mask + zyg * upper + temple * s(1.627, 1.728, y))
    dx += mouth * span * x / 0.027
    dx += sg * (gap * orbit + width * nose * s(0.0, 0.012, a))
    dx += nose * 0.87 * sin(seed * 3.23)
    dy = height * s(1.686, 1.786, y) - chin * lower + tilt * orbit * (a - 0.031) / 0.015
    dy += nose * 2.7 * cos(0.24 + seed * 1.95)
    dy += mouth * x / 0.024 * (1.17 * cos(seed * 0.76))
    dz = nose * tip + 1.6 * upper * bump((a - 0.047) / 0.021) + (0.5 * chin + 0.31 * jaw) * lower
    dz += orbit * 1.41 * sin(seed * 2.31)
    dz += nose * 1.7 * sin(seed * 1.77) * bump((y - 1.663) / 0.011)
    dy += s(0.066, 0.077, a) * s(0.074, 0.042, z) * bump((y - 1.659) / 0.043) * 3.0 * cos(seed)
    q[pick] += np.c_[dx, dy, dz] * 0.001 * s(1.534, 1.567, y)[:, None]
    return q


def variant():
    global profile, head_model, body, shade, form, beard, expression, skin_tint, depth, side_fade, seed
    profile, tone, age, shape, intensity, shade, expression, beard, form, top, sides = PROFILES[player_name]
    seed = list(PROFILES).index(player_name)
    depth = top * 0.001
    side_fade = sides * 0.001
    shade = A(shade)
    extent = s(1.528, 1.601, base_body[:, 1])
    up = mh_mesh.morph
    sculpt = tone * (up('african-male-young') - up('caucasian-male-young'))
    sculpt += age * (up('caucasian-male-old') - up('caucasian-male-young'))
    sculpt += intensity * up('head-' + shape)
    smile, slit = LANDMARKS[player_name][11:13]
    opening = expression if smile > 0.22 else (0.076 if smile > 0.1 else 0.002)
    sculpt += (opening - 0.178) * up('mouth-open')
    sculpt += (smile - 0.555) * up('mouth-corner-puller')
    sculpt += (0.648 * smile - 0.404) * up('mouth-upward-retraction')
    sculpt += 0.49 * smile * up('mouth-dimples-in')
    sculpt += (0.31 * sin(seed * 1.77)) * up('chin-width-decr')
    sculpt += (0.29 * sin(seed * 0.84)) * up('nose-curve-concave')
    sculpt += (0.25 * sin(seed * 1.46)) * up('nose-width3-decr')
    sculpt += (0.17 * sin(seed * 2.15)) * up('mouth-scale-horiz-incr')
    sculpt += 0.18 * up('mouth-upperlip-volume-incr')
    for sign, tag in [(1, 'left'), (-1, 'right')]:
        sculpt += (min(0.218, slit) - 0.151) * up('eye-' + tag + '-slit')
        sculpt += (0.078 + sign * 0.058) * up('eyebrows-' + tag + '-up')
        sculpt += 0.214 * up(tag[0] + '-cheek-bones-incr')
    # Ethnicity/age morphs include the height of the whole base mesh.
    # Align to the common head joint before fading into the neck.
    head_model = model + extent[:, None] * sculpt
    body = position(head_model)
    offset = point(raw['head']['head']) - joints['head']
    head_model = model + extent[:, None] * (sculpt - offset / unit)
    body = cranial(position(head_model))
    skin_tint = A((0.999, 0.948, 0.918)) if profile != 3 else A((0.999, 1.0, 1.0))
    skin_tint *= 1.0 - 0.098 * age
    return tone


def front_eyes(skin):
    eye = asset('eyes/low-poly/low-poly.obj')
    q = cranial(position(eye.fit(head_model)))
    q[:, 2] -= 0.0011
    for side, sign in [('.L', 1), ('.R', -1)]:
        pick = eye.f[q[eye.f, 0].mean(axis=1) * sign > 0.0]
        ob = mesh('Eye' + side, q, pick, 'eye' + side, 2, refine=2 if high else 1)
        p = coordinates(ob)
        cx = p[:, 0].mean() - 0.00055 * sign
        cy = (p[:, 1].min() + p[:, 1].max()) * 0.5
        cx += 0.00134 * sign
        cy -= 0.00031
        x, y, z = p.T
        ob['chart'] = np.c_[x - cx, 1.0 - (y - cy)].ravel().tolist()
        r = np.hypot(x - cx, y - cy)
        sclera = np.outer(s(0.018, 0.006, r), [0.86, 0.836, 0.798]) + 0.045
        iris = A((0.275, 0.183, 0.105)) if profile not in (0, 3) else A((0.161, 0.242, 0.227))
        rgb = sclera.copy()
        rgb[r < 0.00675] = iris * 0.39
        rgb[r < 0.0057] = iris
        rgb[r < 0.0026] = (0.039, 0.039, 0.037)
        dot = (x - cx - 0.0025) ** 2 + (y - cy - 0.0009) ** 2
        rgb[np.argmin(dot + 2.0e-4 * (z.max() - z))] = (0.808, 0.844, 0.881)
        ob.data.color_attributes['Pigment'].data.foreach_set(
            'color', np.c_[rgb.clip(0.0, 1.0) ** 2.2, np.ones(len(p))].astype('f').ravel()
        )
    brow = asset('eyebrows/eyebrow001/eyebrow001.obj')
    q = cranial(position(brow.fit(head_model)))
    feather = brow.dye(PACK / 'eyebrows/eyebrow001/eyebrow001.png')
    x, y, z = q.T
    sides = abs(x)
    elevation, arch = LANDMARKS[player_name][9:11]
    y += 0.001 * (elevation + arch * bump((sides - 0.043) / 0.014) + 0.93 * sin(seed * 1.69) * np.sign(x))
    top = 0.48 + 0.65 * s(0.012, 0.036, sides)
    tint = shade[None, :] * top[:, None] + 0.047
    tint += np.outer(s(0.83, 0.02, feather[:, 3]), A([0.209, 0.151, 0.117]) * (1.0 - 0.52 * PROFILES[player_name][1]))
    forehead = Pattern(skin).bvh
    for i, v in enumerate(q):
        pt, n, j, d = forehead.ray_cast([v[0], v[1], 0.265], [0, 0, -1], 0.218)
        if pt is not None:
            q[i] = A(pt) + 0.00092 * A(n)
    mesh('Brow', q, brow.f, 'head', 1, tint, refine=int(high))
    teeth = asset('teeth/teeth_base/teeth_base.obj')
    q = cranial(position(teeth.fit(head_model)))
    q[:, 2] -= 0.0011
    # Keep upper incisors on the skull, lower teeth follow the animated jaw.
    neighbors = [set() for _ in q]
    for f in teeth.f:
        for i in f:
            neighbors[i].update(f)
    region = np.full(len(q), -1, dtype=int)
    for i in range(len(q)):
        if region[i] >= 0:
            continue
        pending = [i]
        group = set(pending)
        while pending:
            new = neighbors[pending.pop()] - group
            group.update(new)
            pending.extend(new)
        group = list(group)
        region[group] = 0 if len(group) > 100 else (1 if q[group, 1].mean() < 1.604 else 2)
    q[region == 2, 1] -= 0.0030 * min(1.0, LANDMARKS[player_name][11] * 3.8)
    q[region == 1, 1] -= 0.0015
    q[region == 0, 2] -= 0.0042
    idx = (q[teeth.f, 2].min(axis=1) > 0.123) & (abs(q[teeth.f, 0]).max(axis=1) < 0.026)
    for rid, bone, color in [
        (0, 'head', (0.261, 0.093, 0.083)),
        (1, 'jaw', (0.585, 0.558, 0.511)),
        (2, 'head', (0.838, 0.821, 0.784)),
    ]:
        pick = idx & (region[teeth.f[:, 0]] == rid)
        if not np.any(pick):
            continue
        if not high and rid == 0:
            continue
        enamel = mesh('Enamel', q, teeth.f[pick], bone, 3, color)
        modify(enamel, 'DECIMATE', ratio=(0.245 if high else 0.1) if rid else 0.084)


def hair(skin):
    # A continuous tapered hairline including temples and nape. Short waves
    # are swept toward a parting, with the cap anchored inside the skull.
    origin = A([0, 1.68, 0.041])
    buzz = player_name in ('Hero1', 'Mid4', 'Far4')
    if buzz:
        # Pale and dark stubble over an actual anatomical shaved scalp.
        pts = coordinates(skin)
        x, y, z = pts.T
        a = np.arctan2(np.abs(x), z - 0.041)
        arch = np.interp(
            a,
            [0.0, 0.39, 0.68, 0.94, 1.22, 1.65, 2.1, 2.56, pi],
            [1.737, 1.733, 1.730, 1.711, 1.693, 1.696, 1.641, 1.604, 1.594],
        )
        arch += LANDMARKS[player_name][-1] * 0.001 * s(1.33, 0.58, a)
        fade = s(arch - 0.005, arch + 0.018, y) * s(0.084, 0.066, abs(x))
        fade *= 0.37 + 0.54 * s(1.638, 1.760, y)
        d = skin.data.color_attributes['Pigment'].data
        rgb = np.empty((len(x), 4), 'f')
        d.foreach_get('color', rgb.ravel())
        rng = np.random.default_rng(seed)
        dye = shade[None, :] * rng.uniform(0.884, 1.346, len(x))[:, None]
        rgb[:, :3] = np.maximum(rgb[:, :3], 0.0) * (1.0 - fade[:, None]) + dye**2.2 * fade[:, None]
        d.foreach_set('color', rgb.ravel())
        return
    tree = Pattern(skin).bvh
    n, m = (68, 19) if high else ((42, 13) if medium else (33, 11))
    side = side_fade
    phase = 0.57 * seed
    curled = profile == 2
    tail = player_name == 'Far1'
    crest = player_name in ('Hero3', 'Mid5', 'Far3')
    part = player_name in ('Mid0', 'Hero0', 'Far5')
    v = []
    rgb = []
    for j in range(m):
        t = j / (m - 1)
        for i in range(n):
            angle = tau * (i / n - 0.5)
            a = abs(angle)
            start = np.interp(
                a,
                [0, 0.36, 0.57, 0.72, 0.88, 1.017, 1.12, 1.24, 1.35, 1.57, 1.78, 1.97, 2.14, 2.51, pi],
                [
                    0.568,
                    0.535,
                    0.516,
                    0.356,
                    0.249,
                    0.162,
                    -0.307,
                    -0.214,
                    0.172,
                    0.216,
                    0.147,
                    -0.082,
                    -0.464,
                    -0.665,
                    -0.698,
                ],
            )
            start += (0.086 if profile == 4 else 0.012) * cos(3.0 * angle + phase) * s(1.31, 0.61, a)
            start += 0.024 * sin(9 * angle + phase) + 0.014 * sin(22 * angle)
            start += LANDMARKS[player_name][-1] * 0.012 * s(1.32, 0.68, a)
            if crest:
                start += 0.111 * bump((angle + 0.47) / 0.21) - 0.037 * sin(2 * angle) * s(1.34, 0.51, a)
            if part:
                start += 0.104 * bump((angle - 0.37) / 0.16)
            if tail:
                start += 0.069 * s(1.28, 0.6, a)
            b = start + (pi * 0.5 - 0.001 - start) * max(0.0, (j - 1.0) / (m - 2.0))
            radial = A((sin(angle) * cos(b), sin(b), cos(angle) * cos(b)))
            pt, _, _, _ = tree.ray_cast(origin, radial, 0.168)
            dist = np.linalg.norm(A(pt) - origin) if pt is not None else 0.09
            volume = s(0.14, 0.84, b)
            wave = 0.072 * sin(17 * angle + sin(7 * b) + phase) + 0.057 * sin(33 * angle - 4 * b + phase)
            if curled:
                wave += 0.271 * sin(24 * b + 1.72 * sin(8 * angle)) * cos(21 * angle)
            if crest:
                wave -= 0.352 * bump((angle + 0.41 - 0.12 * sin(2 * b)) / 0.129)
            if part:
                wave -= 0.303 * bump((angle - 0.44 + 0.2 * sin(2 * b)) / 0.114)
            length = (side + (depth - side) * volume) * (1.0 + wave * cos(b))
            if not high:
                length = max(length, 0.0048)
            if j == 0:
                length = -0.004
            if j == 1:
                length = 0.0015 if high else 0.0033
            if j == 2:
                length *= 0.79
            pt = origin + radial * (dist + length)
            if crest:
                pt[0] += 0.014 * volume
                pt[1] += 0.008 * volume * bump((b - 0.99) / 0.36) * cos(angle)
            if part:
                pt[0] -= 0.007 * volume
                pt[2] += 0.004 * volume
            if tail:
                drape = s(1.14, 1.84, a) * s(0.76, 0.044, t)
                pt[1] -= drape * (0.071 + 0.011 * cos(14 * angle) + 0.008 * sin(25 * angle))
                pt[0] += 0.015 * drape * sin(angle)
                pt[2] += 0.012 * drape * cos(angle)
            if player_name == 'Hero5':
                pt[1] += 0.011 * volume * s(0.49, 0.18, abs(sin(angle)))
            if player_name == 'Mid1':
                pt += radial * (0.016 * volume + 0.009 * s(0.0, 0.3, t))
            tone = 1.0 + wave + 0.19 * volume + 0.065 * sin(27 * angle + 8 * b)
            v.append(pt)
            rgb.append(shade * tone)
    coif = mesh('Crop', v, grid(n, m, True, True), 'head', 1, rgb)
    if tail:
        modify(coif, 'SOLIDIFY', thickness=0.009, offset=-1.0)
    cap = np.reshape(v, (m, n, 3))
    if tail:
        strip = []
        for t in (1.11, 1.32, 1.81, 2.29, 2.41):
            ring = cap[int(t)] * (1.0 - t % 1) + cap[int(t) + 1] * (t % 1)
            dr = ring - origin
            strip.extend(ring + dr * 0.052)
        mesh('Headband', strip, grid(n, 5, True, True), 'head', 1, (0.126, 0.119, 0.112))
    if not high and not (curled and medium):
        return
    rng = np.random.default_rng(42 + profile)

    def at(x, t):
        i = int(np.floor(x))
        q = x - i
        j = min(int(t), m - 2)
        r = t - j
        row = cap[j] * (1.0 - r) + cap[j + 1] * r
        return row[i % n] * (1.0 - q) + row[(i + 1) % n] * q

    locks = []
    loops = []
    tint = []
    density = (104, 54, 164, 92, 52, 93, 106)[profile] if high else 61
    for k in range(density):
        x = rng.uniform(0.0, n)
        t = rng.uniform(1.2, m - 4)
        if k < 30:
            x = (k - 15) * 0.71 + n / 2.0
            t = rng.uniform(1.04, 1.56)
        rise = depth * rng.uniform(0.126, 0.48) if curled else depth * rng.uniform(0.115, 0.36)
        spread = rng.uniform(0.53, 1.1)
        extent = np.clip(depth * 246.0, 1.4, 6.2)
        sweep = extent * (1.0 if profile in (0, 3) else -0.66)
        if profile in (1, 2, 5):
            sweep = rng.uniform(-2.2, 2.2)
        tint0 = shade * rng.uniform(0.972, 1.395)
        h = 6 if profile in (0, 2, 3, 6) else 4
        loops.extend(grid(4, h, False, True) + len(locks))
        for t0 in np.linspace(0.0, 1.0, h):
            xx = x + (t0 - 0.28) * sweep * 0.74
            tt = min(m - 1.09, t + t0 * extent)
            if profile == 2:
                xx += 0.86 * sin(t0 * 5.0 + 0.3 * k)
            for u in (-1.0, -0.24, 0.19, 1.0):
                q = at(xx + u * spread * (1.0 - 0.65 * t0), tt)
                nrm = unitv(q - origin)
                p = q + nrm * ((1.0 - abs(u) * 0.86) * rise * sin(pi * t0) ** 0.68 - 0.00144)
                locks.append(p)
                tint.append(tint0 * (1.0 - 0.18 * abs(u)))
    mesh('Combed wisps', locks, loops, 'head', 1, tint)


base_body = body.copy()


def face():
    tone = variant()
    points, visible = trimmed_skin()
    light = BASE.dye(PACK / 'skins/young_caucasian_male/young_lightskinned_male_diffuse.png')[:, :3].copy()
    dark = BASE.dye(PACK / 'skins/young_african_male/young_darkskinned_male_diffuse.png')[:, :3].copy()
    rgb = (light * (1.0 - tone) + dark * tone) * skin_tint
    x, y, z = points.T
    a = abs(x)
    # Light stubble, lip corner occlusion, warm pinnae, cool orbital hollows.
    outer = s(0.021, 0.062, a)
    jaw = s(0.093, 0.119, z + 0.051 * outer) * s(1.542, 1.556, y - 0.027 * outer)
    hairline = s(1.594 + 0.048 * outer, 1.58 + 0.047 * outer, y)
    sideburn = s(0.046, 0.065, a) * s(1.663, 1.638, y) * s(0.038, 0.062, z) * s(0.104, 0.072, z)
    moustache = bump((y - 1.621 + 0.29 * a) / 0.0048) * s(0.031, 0.016, a) * s(0.127, 0.149, z) * s(0.001, 0.006, a)
    growth = np.maximum(moustache * 0.69, np.maximum(hairline, sideburn) * jaw)
    growth *= np.random.default_rng(seed).uniform(0.85, 1.07, len(growth))
    full = player_name in ('Hero4', 'Mid0', 'Far7')
    opacity = growth * (0.816 if full else beard * 0.78)
    rgb = rgb * (1.0 - opacity[:, None]) + shade[None, :] * opacity[:, None] * 1.17
    # Dark roots below the short temple fade prevent distant skinned LODs
    # from flashing a bright scalp between tufts as the head is rotated.
    rear = s(0.051, -0.01, z)
    temple = s(0.055, 0.078, a) * s(0.095, 0.064, z)
    hair_edge = 1.738 + LANDMARKS[player_name][-1] * 0.001
    shade_root = s(hair_edge - 0.094 * rear - 0.036 * temple, hair_edge + 0.032 - 0.094 * rear - 0.036 * temple, y)
    if player_name not in ('Hero1', 'Mid4', 'Far4'):
        rgb = rgb * (1.0 - shade_root[:, None]) + shade[None, :] * shade_root[:, None] * 1.18
    eyes = bump((a - 0.031) / 0.022) * bump((y - 1.682) / 0.016) * s(0.109, 0.143, z)
    rgb *= 1.0 - np.outer(eyes, [0.138, 0.175, 0.186])
    rgb *= 1.0 - np.outer(s(1.621, 1.564, y) * s(1.51, 1.596, y) * s(0.023, 0.08, z), [0.129, 0.15, 0.142])
    if keeper:
        visible &= ~(np.abs(points[skin_faces, 0]).min(axis=1) > 0.282)
    skin = mesh('Skin', points, skin_faces[visible], weights, 0, rgb)
    flexion(skin)
    if full and high:
        q, n, _ = gather(skin.data)
        ids = np.unique(skin_faces[visible])
        q += n * (growth[ids] * 0.0056)[:, None]
        move(skin, q)
    if not high:
        modify(skin, 'DECIMATE', ratio=0.347 if medium else 0.172)
    hair(skin)
    front_eyes(skin)


class Pattern:
    """Sample triangle positions and skin weights on a finished cloth panel."""

    def __init__(self, obj):
        obj.data.calc_loop_triangles()
        self.q = coordinates(obj)
        self.w = rows(obj)
        self.f = A([t.vertices[:] for t in obj.data.loop_triangles])
        self.bvh = BVHTree.FromPolygons(self.q.tolist(), self.f.tolist(), all_triangles=True)

    def sample(self, target, direction=None, raise_by=0.0):
        if direction is not None:
            v, n, j, d = self.bvh.ray_cast(target, direction, 0.32)
        if direction is None or v is None:
            v, n, j, d = self.bvh.find_nearest(target)
        tri = self.f[j]
        a, b, c = self.q[tri]
        u, bw = np.linalg.lstsq(np.c_[b - a, c - a], np.array(v) - a, rcond=None)[0]
        w = A([1.0 - u - bw, u, bw]) @ self.w[tri]
        return A(v) + A(n) * raise_by, w

    def weights(self, q):
        return A([self.sample(v)[1] for v in q])


def finish_edges(ob, slot):
    # For every oriented boundary path, roll the visible thread around the edge
    # and up the garment's interior. Adjacent cuffs retain common skin weights.
    data = ob.data
    q, n, edge = gather(data)
    if not len(edge):
        return
    bm = bmesh.new()
    bm.from_mesh(data)
    walks = {}
    for e in bm.edges:
        if e.is_boundary:
            loop = e.link_loops[0]
            walks[loop.vert.index] = loop.link_loop_next.vert.index
    bm.free()
    w = rows(ob)
    while walks:
        start = next(iter(walks))
        chain = [start]
        while chain[-1] in walks:
            nxt = walks.pop(chain[-1])
            if nxt == start:
                break
            chain.append(nxt)
        L = len(chain)
        if L < 6:
            continue
        pos = q[chain]
        h = pos[:, 1].mean()
        if h > 1.41 and away:
            # Close neck with a stretched, turned binding on the actual
            # shirt neckline. All rings inherit the same seam skinning.
            radial = pos - [0.0, 1.54, 0.028]
            radial[:, 1] = 0.0
            radial /= np.maximum(np.linalg.norm(radial, axis=1, keepdims=True), 0.00001)
            front = s(0.033, 0.081, pos[:, 2])[:, None]
            rise = 0.009 + 0.012 * front
            lift = np.c_[np.zeros(L), rise[:, 0], np.zeros(L)]
            profile = [
                (-0.4, -0.002),
                (-0.32, 0.0035),
                (0.1, 0.0036),
                (0.85, 0.0024),
                (1.0, 0.0011),
                (1.04, -0.002),
                (0.61, -0.016),
                (-0.12, -0.021),
            ]
            if not medium:
                profile = profile[::2] + [profile[-1]]
            ring = np.vstack([pos + lift * f + radial * (r - 0.006 * f) for f, r in profile])
            mesh('Crew neck', ring, grid(L, len(profile), True), np.tile(w[chain], (len(profile), 1)), 5)
            continue
        if h > 1.41 or h < 0.26 or (ob.name == 'Shorts' and h > 0.82):
            continue
        if h > 1.19 and keeper:
            keeper_sleeve(pos, w[chain])
            continue
        tangent = np.roll(pos, -1, 0) - np.roll(pos, 1, 0)
        tangent /= np.maximum(np.linalg.norm(tangent, axis=1, keepdims=True), 0.00001)
        normal = n[chain]
        direction = np.cross(tangent, normal)
        if ob.name == 'Socks':
            trim = [
                (-0.008, -0.0006),
                (-0.003, 0.0024),
                (0.0, 0.0028),
                (0.002, 0.0008),
                (0.002, -0.006),
                (-0.003, -0.012),
            ]
        else:
            trim = [
                (-0.006, -0.0012),
                (-0.0023, 0.0013),
                (0.0006, 0.0012),
                (0.0015, 0.0),
                (0.0011, -0.002),
                (-0.0038, -0.0035),
                (-0.009, -0.007),
            ]
        if away and ob.name == 'Jersey':
            width = 0.016 if h > 1.19 else 0.009
            trim = [
                (-width - 0.003, -0.002),
                (-width, 0.003),
                (-width * 0.78, 0.0033),
                (-0.002, 0.0031),
                (0.001, 0.0014),
                (0.0006, -0.003),
                (-0.005, -0.006),
            ]
        elif not high:
            trim = trim[::2] + [trim[-1]]
        strip = [pos + direction * d + normal * b for d, b in trim]
        pigment = [(0.865 + 0.112 * s(-0.004, 0.0002, b)) * np.ones((L, 3)) for d, b in trim]
        if h > 1.19 or ob.name == 'Shorts':
            # Close the cuff against real skin. Taper the underside gradually
            # so an elevated arm never exposes the inside of a hollow torso.
            side = '.L' if pos[:, 0].mean() > 0.0 else '.R'
            bone, tip = ('upperarm01', 'lowerarm01') if h > 1.19 else ('upperleg01', 'lowerleg01')
            a, b = joints[bone + side], joints[tip + side]
            t, c = axis(pos, a, b)
            r = pos - c
            for height, scale, tone in [(0.024, 0.89, 0.73), (0.051, 0.59, 0.56), (0.057, 0.39, 0.52)]:
                strip.append(c - unitv(b - a) * height + r * scale)
                pigment.append(np.full((L, 3), tone))
        elif h > 0.86:
            inside = pos.copy()
            inside[:, 0] *= 0.89
            inside[:, 2] = 0.024 + (inside[:, 2] - 0.024) * 0.88
            inside[:, 1] += 0.019
            strip.append(inside)
            pigment.append(np.full((L, 3), 0.56))
            if away:
                # A continuous inner return clears the extended outer hip
                # at stride apex, including low-detail long shots.
                lining = inside.copy()
                lining[:, 0] *= 0.68
                lining[:, 1] += 0.017
                lining[:, 2] = 0.024 + (lining[:, 2] - 0.024) * 0.67
                strip.append(lining)
                pigment.append(np.full((L, 3), 0.54))
        mesh(
            'Edge',
            np.vstack(strip),
            grid(L, len(strip), True),
            np.tile(w[chain], (len(strip), 1)),
            slot,
            np.vstack(pigment),
        )


def collar(pattern):
    # Actual cut at centre front, cotton insert underneath, folded pointed collar.
    rate = 18 if high else (12 if medium else 8)
    q = []
    for j in range(4):
        t = j / 3
        for a in np.linspace(-pi, pi, 2 * rate, endpoint=False):
            c = cos(a)
            y = (1.535 + 0.016 * max(-c, 0.0) - 0.029 * max(c, 0.0)) if not keeper else 1.575 - 0.017 * max(c, 0.0)
            y -= t * (0.078 if not keeper else 0.128)
            r = 0.067 + t * 0.016
            z = 0.027 + c * (0.066 + 0.019 * t)
            q.append([r * sin(a), y, z])
    q = A(q)
    q[:, 2] -= s(1.498, 1.444, q[:, 1]) * 0.007
    q[:, 2] += s(0.023, -0.027, q[:, 2]) * 0.028
    q[:, 0] *= 1.0 - 0.137 * s(0.064, 0.014, q[:, 2])
    mesh(
        'Base knit',
        q,
        grid(2 * rate, 4, True),
        pattern.weights(q),
        19,
        (0.104, 0.092, 0.093) if player_name in ('Hero2', 'Mid1', 'Keeper', 'FarGK') else (1.0, 1.0, 1.0),
    )
    # Centre-front to nape rails; extra points describe a rolled lapel edge.
    inside = A(
        [
            [0.022, 1.506, 0.098],
            [0.043, 1.519, 0.094],
            [0.063, 1.535, 0.073],
            [0.073, 1.548, 0.052],
            [0.076, 1.559, 0.025],
            [0.069, 1.568, -0.003],
            [0.051, 1.568, -0.024],
            [0.025, 1.566, -0.033],
            [0.0, 1.565, -0.036],
        ]
    )
    outside = A(
        [
            [0.073, 1.467, 0.118],
            [0.082, 1.476, 0.112],
            [0.094, 1.498, 0.084],
            [0.105, 1.520, 0.057],
            [0.115, 1.532, 0.023],
            [0.103, 1.530, -0.009],
            [0.080, 1.528, -0.046],
            [0.045, 1.523, -0.052],
            [0.0, 1.520, -0.053],
        ]
    )
    if keeper:
        outside = 0.47 * outside + 0.53 * inside

    def path(seq, m):
        out = []
        for t in np.linspace(0.0, len(seq) - 1.0, m):
            u = min(int(t), len(seq) - 2)
            v = t - u
            a, b, c, d = seq[max(u - 1, 0)], seq[u], seq[u + 1], seq[min(u + 2, len(seq) - 1)]
            out.append(
                0.5 * (2 * b + v * (-a + c) + v * v * (2 * a - 5 * b + 4 * c - d) + v**3 * (-a + 3 * b - 3 * c + d))
            )
        return A(out)

    n = 2 * rate - 1
    arc = path(inside, rate)
    drop = path(outside, rate)
    arc = np.vstack((arc, arc[-2::-1] * [-1, 1, 1]))
    drop = np.vstack((drop, drop[-2::-1] * [-1, 1, 1]))
    dr = arc - [0, 1.52, 0.022]
    dr[:, 1] = 0.0
    dr /= np.linalg.norm(dr, axis=1, keepdims=True)
    layers = [
        (0.0, -0.012, -0.027),
        (0.0, -0.006, -0.003),
        (0.0, 0.0, 0.001),
        (0.06, 0.003, 0.001),
        (0.21, 0.005, 0.0004),
        (0.6, 0.006, 0.0),
        (0.926, 0.002, 0.0),
        (0.987, 0.0028, 0.0),
        (1.0, 0.001, -0.0004),
        (1.0, -0.001, -0.0009),
    ]
    if not high:
        layers = layers[::2]
    q = np.vstack([(1.0 - v) * arc + v * drop + dr * e + [0, h, 0] for v, e, h in layers])
    faces = grid(n, len(layers))
    obj = mesh('Collar', q, faces, pattern.weights(q), 5)
    modify(obj, 'SOLIDIFY', thickness=0.0021, offset=-1.0)
    if high or medium:
        for sign in (-1, 1):
            wing = []
            w = []
            for t in np.linspace(0, 1, 10):
                for dx in (0.0, 0.002, 0.010, 0.012):
                    target = [sign * (0.032 * t + dx), 1.444 + 0.069 * t, 0.23]
                    v, weight = pattern.sample(target, (0.0, 0.0, -1.0), 0.0017)
                    if abs(v[1] - target[1]) > 0.014:
                        v, weight = pattern.sample([target[0], target[1], 0.091], None, 0.002)
                    wing.append(v)
                    w.append(weight)
            mesh('Placket', wing, grid(4, 10, False, sign > 0), w, 5, (0.935, 0.931, 0.923))


def arm_panels(jersey):
    for sign, side in [(1, '.L'), (-1, '.R')]:
        if sign > 0 and not captain:
            continue
        a = joints['upperarm01' + side]
        delta = unitv(joints['lowerarm01' + side] - a)
        forward = unitv(np.cross(delta, [sign, 0, 0])) * sign
        up = np.cross(forward, delta) * sign

        def sleeve(d, angle, rise):
            r = forward * sin(angle) + up * cos(angle)
            p, w = jersey.sample(a + delta * d, r, rise)
            if np.linalg.norm(p - a - delta * d) > 0.112:
                p = a + delta * d + (0.086 + rise) * r
                w = fixed('upperarm01' + side, 1)[0]
            return p, w

        if sign > 0:
            # Compression band closes on the inside of the upper arm.
            bands = [
                (0.078, -0.001),
                (0.081, 0.0038),
                (0.085, 0.0045),
                (0.091, 0.0032),
                (0.110, 0.0035),
                (0.124, 0.003),
                (0.142, 0.0034),
                (0.151, 0.0035),
                (0.154, 0.005),
                (0.157, 0.004),
                (0.16, -0.001),
            ]
            n = 44
            v = []
            w = []
            tint = []
            for d, dh in bands:
                for i in range(n):
                    angle = tau * i / n
                    # Clear the curved armpit by dropping the inside edge.
                    lower = 0.103 + 0.035 * s(-0.04, -0.96, cos(angle))
                    along = lower + (0.183 - lower) * (d - 0.078) / 0.082
                    q, g = sleeve(along + 0.0015 * cos(angle), angle, dh + 0.0018 * s(-0.15, -0.92, cos(angle)))
                    v.append(q)
                    w.append(g)
                    tint.append([1.0 if dh > 0.002 else 0.87] * 3)
            mesh('Captain', v, grid(n, len(bands), True, True), w, 16, tint)
        elif high or medium:
            n = 26 if high else 16
            steps = [0.0001, 0.26, 0.54, 0.79, 0.927, 0.981, 1.0, 1.02]
            v = []
            w = []
            chart = []
            for r in steps:
                for t in np.linspace(0, tau, n, endpoint=False):
                    u, h = cos(t) * r, sin(t) * r
                    q, g = sleeve(0.116 - h * 0.043, u * 0.51 + 0.245, 0.0024 if r <= 1.0 else -0.0006)
                    v.append(q)
                    w.append(g)
                    chart.append([0.5 + 0.5 * u, 0.5 - 0.5 * h])
            patch = mesh('Patch', v, grid(n, len(steps), True), w, 18)
            patch['chart'] = np.ravel(chart).tolist()


def piping(shorts):
    for sign in [1, -1]:
        pts = []
        w = []
        n = 34 if high else 18
        for t in np.linspace(0.0, 1.0, n):
            y = 0.645 + t * 0.329
            z = 0.043 - 0.023 * t + 0.008 * cos(pi * t)
            for x in (-0.003, -0.0018, 0.0018, 0.003):
                pos, g = shorts.sample(
                    [0.289 * sign, y, z + x], [-sign, 0.0, 0.0], 0.00145 if abs(x) < 0.002 else -0.00045
                )
                pts.append(pos)
                w.append(g)
        mesh('Shorts piping', pts, grid(4, n, False, sign < 0), w, 12)


def keeper_sleeve(pos, weights_at_seam):
    # Continue the cut armhole around the elbow and into the knitted cuff.
    side = '.L' if pos[:, 0].mean() > 0.0 else '.R'
    a, b, c = [joints[k + side] for k in ('upperarm01', 'lowerarm01', 'wrist')]
    d, e = unitv(b - a), unitv(c - b)
    length = np.linalg.norm(c - b)
    t, center = axis(pos, a, b)
    radial = pos - center
    radial /= np.linalg.norm(radial, axis=1, keepdims=True)
    rings = [pos]
    groups = [weights_at_seam]
    m = 19 if high else 7
    waves = np.linspace(0.0, 2.0 * pi, len(pos), endpoint=False)
    for j in range(1, m + 1):
        u = j / m
        x = -0.053 + (length + 0.043) * u
        blend = s(-0.073, 0.085, x)
        direction = unitv(d * (1.0 - blend) + e * blend)
        axisref = b + (d * (1.0 - blend) + e * blend) * x
        around = radial - (radial @ direction)[:, None] * direction
        around /= np.linalg.norm(around, axis=1, keepdims=True)
        cloth = np.interp(x, [-0.053, 0.0, 0.057, 0.118, 0.185, 0.239], [0.067, 0.064, 0.061, 0.055, 0.048, 0.042])
        ripples = (
            0.0037 * np.sin(7 * waves + 3.0 * u)
            + 0.0023 * np.cos(5 * waves + u)
            + 0.0041 * np.sin(22 * u + np.sin(2 * waves))
        )
        v = axisref + around * (cloth + ripples[:, None])
        w = fixed('lowerarm01' + side, len(v))
        elbow = s(-0.047, 0.052, x)
        w *= elbow
        w[:, bones.index('upperarm01' + side)] = 1.0 - elbow
        fore = s(0.082, 0.201, x)
        w[:, bones.index('lowerarm01' + side)] *= 1.0 - fore
        w[:, bones.index('lowerarm02' + side)] = fore
        rings.append(v)
        groups.append(w)
    mesh('Long sleeve', np.vstack(rings), grid(len(pos), len(rings), True), np.vstack(groups), 4)
    for head, outer, slot, dy in [
        (
            'Storm cuff',
            [(-0.044, 0.045), (-0.040, 0.049), (-0.033, 0.049), (-0.027, 0.046), (-0.014, 0.042), (0.009, 0.039)],
            5,
            0.0,
        ),
        (
            'Lock',
            [
                (-0.028, 0.044),
                (-0.025, 0.049),
                (-0.020, 0.050),
                (0.018, 0.049),
                (0.022, 0.048),
                (0.024, 0.043),
                (0.022, 0.027),
                (0.018, 0.014),
            ],
            14,
            0.0,
        ),
        ('Strap', [(-0.016, 0.049), (-0.012, 0.051), (0.010, 0.051), (0.013, 0.05)], 15, 0.0),
        ('Piping', [(-0.006, 0.051), (0.001, 0.052), (0.005, 0.051)], 15, 0.03),
    ]:
        v = np.vstack([c + e * x + around * r for x, r in outer])
        pigment = (0.873, 0.164, 0.099) if dy else (1.0, 1.0, 1.0)
        w = fixed('wrist' + side, len(v))
        t = s(-0.052, 0.011, (v - c) @ e)
        w *= t[:, None]
        w[:, bones.index('lowerarm02' + side)] = 1.0 - t
        mesh(head, v, grid(len(pos), len(outer), True), w, slot, pigment)


def gloves():
    for sign, side in [(1, '.L'), (-1, '.R')]:
        wrist = joints['wrist' + side]
        palm = unitv(joints['finger3-1' + side] - wrist)
        across = unitv(joints['finger5-1' + side] - joints['finger2-1' + side])
        dorsal = unitv(np.cross(palm, across)) * sign
        across = unitv(np.cross(dorsal, palm)) * sign
        here = body - wrist
        d = here @ palm
        b = here @ across
        zone = (body[:, 0] * sign > 0.39) & (d > -0.016)
        subset = skin_faces[np.all(zone[skin_faces], axis=1)]
        q = body.copy()
        q += across * (0.191 * b)[:, None] + palm * (0.036 * d)[:, None]
        glove = mesh('Gauntlet', q, subset, weights, 15)
        p, n, _ = gather(glove.data)
        t = (p - wrist) @ palm
        h = (p - wrist) @ dorsal
        fax = s(-0.007, 0.011, h)
        p += n * (0.0038 + 0.0027 * fax * s(0.010, 0.059, t))[:, None]
        move(glove, p)
        dye = np.tile([0.904, 0.881, 0.814], (len(p), 1))
        dye[h < -0.007] = [0.74, 0.728, 0.691]
        dye[(t < 0.035) & (h > 0.013)] = [0.163, 0.155, 0.14]
        dye[(t > 0.045) & (t < 0.066) & (h > 0.011)] = [0.701, 0.691, 0.665]
        dye[(t > 0.081) & (t < 0.092) & (h > 0.006)] = [0.518, 0.528, 0.521]
        dye[(t > 0.129) & (t < 0.14) & (h > 0.006)] = [0.608, 0.601, 0.565]
        glove.data.color_attributes['Pigment'].data.foreach_set(
            'color', np.c_[dye.clip(0.0, 1.0) ** 2.2, np.ones(len(p))].astype('f').ravel()
        )
        modify(glove, 'SMOOTH', factor=0.432, iterations=3)
        modify(glove, 'DECIMATE', ratio=0.637 if high else 0.132)
        if not high:
            continue
        mould = Pattern(glove)
        for k in range(2, 6):
            a = joints['finger%d-1%s' % (k, side)]
            b = joints['finger%d-2%s' % (k, side)]
            v = []
            w = []
            rgb = []
            shape = [-0.008, -0.006, 0.0, 0.006, 0.008]
            for j in np.linspace(0.0, 1.0, 13):
                center = (1.0 - j) * (0.69 * wrist + 0.31 * a) + j * (0.61 * a + 0.39 * b)
                center = center + across * 0.163 * np.dot(center - wrist, across)
                for x in shape:
                    f = center + across * (x * (0.79 + 0.21 * sin(pi * j)))
                    height = (
                        (0.0037 - 0.0013 * cos(tau * j * 3))
                        * s(0.008, 0.003, abs(x))
                        * s(0.0, 0.11, j)
                        * s(1.0, 0.91, j)
                    )
                    pos, g = mould.sample(f + dorsal * 0.054, -dorsal, height + 0.00073)
                    v.append(pos)
                    w.append(g)
                    rgb.append(
                        (0.871, 0.173, 0.09)
                        if j < 0.27
                        else ((0.20, 0.188, 0.18) if 0.47 < j < 0.66 else (0.977, 0.952, 0.893))
                    )
            mesh('Finger back', v, grid(len(shape), 13, False, sign < 0), w, 15, rgb)


def grid(width, height, loop=False, reverse=False):
    i = np.arange(width if loop else width - 1)[None, :]
    j = np.arange(height - 1)[:, None] * width
    a, b = i + j, (i + 1) % width + j
    q = np.stack((a, a + width, b + width, b), axis=-1).reshape((-1, 4))
    return q[:, ::-1] if reverse else q


def unitv(v):
    return v / max(np.linalg.norm(v), 1.0e-9)


def cord(path, radius, steps=6):
    p = A(path)
    f = grid(steps, len(p), True, True)
    out = []
    n = np.identity(3)[np.argmin(abs(p[1] - p[0]))]
    for i, pt in enumerate(p):
        t = unitv(p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)])
        b = unitv(np.cross(t, n))
        n = np.cross(b, t)
        out.extend(pt + radius * (cos(tau * k / steps) * n + sin(tau * k / steps) * b) for k in range(steps))
    return A(out), f


def boots():
    # Longitudinal stations of a left last, heel through tapered big toe.
    # Side offset of the axis, half width, vamp height and sole bend in mm.
    stations = (
        A(
            [
                (-69, 0, 1, 39, 9),
                (-67, 0, 14, 75, 5),
                (-60, 0, 25, 97, 2),
                (-52, 0, 32, 104, 0),
                (-38, 0, 37, 105, 0),
                (-15, 0, 40, 107, 0),
                (10, 0, 41, 108, 0),
                (30, 1, 41, 113, 1),
                (54, 3, 41, 116, 3),
                (74, 5, 43, 107, 4),
                (92, 5, 47, 94, 3),
                (112, 4, 51, 78, 1),
                (136, 3, 54, 64, 0),
                (154, 2, 53, 59, 0),
                (169, 0, 49, 56, 1),
                (182, -2, 43, 53, 2),
                (192, -4, 36, 51, 4),
                (201, -7, 26, 47, 5),
                (207, -9, 16, 45, 8),
                (211, -11, 2, 38, 12),
            ]
        )
        / 1000.0
    )
    base = (0.168, 0.167, 0.178)
    if keeper:
        base = (0.878, 0.855, 0.803)
    base = {
        'Hero1': (0.852, 0.126, 0.041),
        'Hero3': (0.85, 0.839, 0.796),
        'Hero4': (0.152, 0.155, 0.145),
        'Mid1': (0.951, 0.73, 0.079),
        'Mid0': (0.765, 0.204, 0.128),
        'Mid2': (0.905, 0.873, 0.806),
        'Mid4': (0.745, 0.716, 0.655),
        'Far5': (0.791, 0.819, 0.775),
        'Far0': (0.324, 0.302, 0.238),
    }.get(player_name, base)
    plate = (0.12, 0.111, 0.105)
    trim = (0.85, 0.827, 0.757) if np.mean(base) < 0.45 else plate
    for sign, tag in [(1, '.L'), (-1, '.R')]:
        bone = 'foot' + tag
        offset = joints[bone] * [1.0, 0.0, 1.0]

        def place(pt):
            return A(pt) * [sign, 1, 1] + offset

        count = 15 if high else (9 if medium else 6)
        vamp = []
        rim = [[], []]
        for z, c, w, h, d in stations:
            edge = 0.022 + d
            for i, a in enumerate(np.linspace(-pi / 2.0, pi / 2.0, count)):
                x = c + w * sin(a)
                y = edge + (h - edge) * max(cos(a), 0.0) ** 0.71
                y += 0.005 * sin(a) * cos(a) * s(0.042, 0.114, z)
                vamp.append([x, y, z])
            for side, u in enumerate((-1, 1)):
                rim[side].append((c + w * u, edge, z))
        mesh('Vamp' + tag, place(vamp), grid(count, len(stations), False, sign < 0), bone, 8, base)
        for side in (-1, 1):
            end = A(vamp[-count:] if side > 0 else vamp[:count])
            cap = np.vstack((end, (end[0] + end[-1]) * 0.5))
            idx = np.arange(count - 1)
            f = np.c_[idx, idx + 1, np.full(count - 1, count)]
            mesh('Cap', place(cap), f[:, ::-1] if side * sign > 0 else f, bone, 8, base)
        band = rim[0] + rim[1][::-1]
        profile = [(0.93, -0.011), (0.99, -0.007), (1.016, -0.001), (1.014, 0.004), (0.965, 0.006)]
        q = [(x * r, y + h, z) for r, h in profile for x, y, z in band]
        mesh('TPU' + tag, place(q), grid(len(band), len(profile), True, sign > 0), bone, 9, plate)
        underside = [(x * r, y - 0.011, z) for side, seq in enumerate(rim) for x, y, z in seq for r in [0.93]]
        mesh('Footbed' + tag, place(underside), grid(len(stations), 2, False, sign < 0), bone, 9, plate)
        if not high:
            continue
        nails = []
        connections = []
        n = 8 if high else 5
        for x, z in [
            (-0.022, -0.044),
            (0.022, -0.044),
            (-0.024, 0.007),
            (0.024, 0.007),
            (-0.030, 0.110),
            (0.034, 0.110),
            (-0.034, 0.146),
            (0.034, 0.146),
            (-0.023, 0.172),
            (0.023, 0.172),
        ]:
            levels = [(0.0, 0.00005), (0.0003, 0.0068), (0.010, 0.0086), (0.013, 0.012)]
            connections.extend(grid(n, len(levels), True, True) + len(nails))
            nails.extend((x + r * sin(tau * i / n), h, z + r * cos(tau * i / n)) for h, r in levels for i in range(n))
        mesh('Studs' + tag, place(nails), connections, bone, 9, plate)

        def over(x, z, h=0.0021):
            c, w, up, d = [np.interp(z, stations[:, 0], array) for array in stations.T[1:]]
            t = np.clip((x - c) / w, -0.999, 0.999)
            e = (1.0 - t * t) ** 0.5
            return place([x, 0.022 + d + (up - 0.022 - d) * e**0.71 + 0.005 * t * e * s(0.042, 0.114, z) + h, z])

        def section(v, z, h=0.002):
            c, w, up, d = [np.interp(z, stations[:, 0], array) for array in stations.T[1:]]
            t = np.clip(v, -1.55, 1.55)
            r = c + w * sin(t)
            q = over(r, z, 0.0)
            q += unitv(A([sign * sin(t), 0.71 * cos(t), 0.0])) * h
            return q

        # Independently moulded heel counter and tapered throat panels.
        panel = A(base) * (0.78 if np.mean(base) > 0.35 else 1.52)
        seam = A(base) * (0.57 if np.mean(base) > 0.35 else 2.19)
        tongue = []
        for t in np.linspace(0.0, 1.0, 9):
            for x in np.linspace(-1.0, 1.0, 5):
                tongue.append(over(0.024 * x, 0.051 + 0.088 * t, 0.0015 + 0.0014 * (1.0 - abs(x))))
        mesh('Tongue', tongue, grid(5, 9, False, sign < 0), bone, 17, panel)
        ridges = []
        joins = []
        for side in (-1, 1):
            patch = []
            for t in np.linspace(0.0, 1.0, 9):
                z = -0.061 + 0.091 * t
                edge = 0.573 + 0.792 * t**2
                for f in np.linspace(0.0, 1.0, 5):
                    a = edge + (1.51 - edge) * f
                    patch.append(section(side * a, z, 0.0018 + 0.0012 * sin(pi * f)))
            mesh('Heel cup', patch, grid(5, 9, False, sign * side < 0), bone, 17, panel)
            upper = []
            for t in np.linspace(0.0, 1.0, 11):
                z = 0.053 + 0.083 * t
                mid = 0.426 + 0.076 * sin(pi * t)
                for f in np.linspace(0.0, 1.0, 5):
                    a = mid + f * (0.36 - 0.10 * t)
                    upper.append(section(side * a, z, 0.0027 - 0.0008 * f))
            mesh('Facing', upper, grid(5, 11, False, sign * side < 0), bone, 17, panel)
            path = [
                section(side * (0.573 + 0.792 * t * t), -0.061 + 0.091 * t, 0.0025) for t in np.linspace(0.0, 1.0, 10)
            ]
            v, f = cord(path, 0.00076, 4)
            joins.extend(f + len(ridges))
            ridges.extend(v)
            path = [
                section(side * (0.764 + 0.071 * sin(t * pi) - 0.08 * t), 0.054 + 0.079 * t, 0.0025)
                for t in np.linspace(0.0, 1.0, 11)
            ]
            v, f = cord(path, 0.00066, 4)
            joins.extend(f + len(ridges))
            ridges.extend(v)
            path = [
                section(side * (0.42 + 0.088 * sin(pi * t)), 0.053 + 0.083 * t, 0.0031)
                for t in np.linspace(0.0, 1.0, 11)
            ]
            v, f = cord(path, 0.00144, 4)
            joins.extend(f + len(ridges))
            ridges.extend(v)
        for dz in (0.141, 0.151):
            path = [section(a, dz - 0.023 * sin(a) ** 2, 0.0011) for a in np.linspace(-1.39, 1.39, 14)]
            v, f = cord(path, 0.00085, 4)
            joins.extend(f + len(ridges))
            ridges.extend(v)
        mesh('Topstitch', ridges, joins, bone, 17, seam)
        bars = []
        quads = []
        for i in range(6):
            for d in (-1, 1):
                line = [
                    over(
                        d * (u - 0.5) * 0.048,
                        0.061 + 0.0115 * (i + u),
                        0.0052 + d * 0.001 - 0.0048 * (2 * u - 1.0) ** 6,
                    )
                    for u in np.linspace(0.0, 1.0, 6)
                ]
                q, f = cord(line, 0.0017, 5)
                quads.extend(f + len(bars))
                bars.extend(q)
        for sgn in (-1, 1):
            loop = [
                over(sgn * 0.021 * sin(a) ** 2, 0.063 + 0.008 * sin(2 * a), 0.008 + 0.003 * sin(a))
                for a in np.linspace(0.0, pi, 11)
            ]
            v, f = cord(loop, 0.00179, 5)
            quads.extend(f + len(bars))
            bars.extend(v)
        mesh('Laces' + tag, bars, quads, bone, 10, trim)


def generate(name):
    global player_name, surface, high, medium, keeper, captain, away
    player_name = name
    keeper = name in ('Keeper', 'FarGK')
    away = name in ('Mid4', 'Mid5', 'Mid6', 'Far2', 'Far3', 'Far4', 'Far5', 'Far6', 'Far7', 'Far8')
    captain = name == 'Hero0'
    high = name.startswith('Hero') or name == 'Keeper'
    medium = name.startswith('Mid')
    parts.clear()
    surface = bpy.data.materials.new('Sportswear')
    face()
    jersey, pants, socks = dress()
    if keeper:
        gloves()
    if high or medium or keeper or away:
        for obj, slot in [(jersey, 11), (pants, 12 if away else 6), (socks, 13)]:
            finish_edges(obj, slot)
    pat = Pattern(jersey)
    if not away:
        collar(pat)
    if high or medium:
        arm_panels(pat)
        piping(Pattern(pants))
    boots()
    attach()
    for part in list(bpy.context.scene.objects):
        if part.type == 'MESH':
            bpy.data.objects.remove(part, do_unlink=True)


if __name__ == '__main__' and '--' in sys.argv:
    args = sys.argv[sys.argv.index('--') + 1 :]
    names = list(PROFILES) if 'all' in args else [arg for arg in args if arg in PROFILES]
    for name in names:
        generate(name)
    if 'Stride' in args:
        export_action()
