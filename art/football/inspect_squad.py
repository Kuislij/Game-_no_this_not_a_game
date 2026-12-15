"""Blender 4.5 grey or unbranded pigment checks, using saved skinned models."""

import sys
import bpy
import numpy as np
from pathlib import Path
from mathutils import Vector
from math import sin, cos, pi

ROOT = Path(__file__).resolve().parents[2]
WORK = ROOT / 'build/athletes'
args = sys.argv[sys.argv.index('--') + 1 :]
sys.path.insert(0, str(Path(__file__).resolve().parent))
import stride


def render(name):
    bpy.ops.wm.open_mainfile(filepath=str(WORK / (name + '.blend')))
    rig = bpy.data.objects['Athlete']
    scene = bpy.context.scene
    o = bpy.data.objects['Strip']
    data = o.data
    u = np.empty((len(data.loops), 2), 'f')
    idx = np.empty(len(u), 'i')
    data.uv_layers['Kit'].data.foreach_get('uv', u.ravel())
    data.loops.foreach_get('vertex_index', idx)
    ids = np.zeros(len(data.vertices), 'i')
    ids[idx] = np.rint(32 * u[:, 0]).astype('i')
    attr = data.color_attributes['Pigment']
    rgb = np.empty((len(ids), 4), 'f')
    attr.data.foreach_get('color', rgb.ravel())
    orange = (0.973, 0.286, 0.061)
    black = (0.105, 0.113, 0.126)
    for slot in (4, 5, 7, 11, 13, 16, 19, 6, 12, 14, 15, 18):
        pigment = {
            6: black,
            12: (0.71, 0.69, 0.65),
            14: black,
            15: (0.96, 0.97, 0.98),
            16: (0.84, 0.93, 0.01),
            18: (0.16, 0.19, 0.25),
            19: (0.887, 0.87, 0.82),
        }.get(slot, orange)
        if name in ('Keeper', 'FarGK') and slot in (4, 5, 7, 11, 13, 19):
            pigment = black
        if name in ('Mid4', 'Mid5', 'Mid6', 'Far2', 'Far3', 'Far4', 'Far5', 'Far6', 'Far7', 'Far8'):
            if slot in (5, 6, 11, 13):
                pigment = (0.092, 0.515, 0.385)
            elif slot in (4, 7):
                pigment = (0.938, 0.949, 0.921)
            elif slot == 12:
                pigment = (0.876, 0.374, 0.134)
        rgb[ids == slot, :3] *= np.array(pigment) ** 2.2
    attr.data.foreach_set('color', rgb.ravel())
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.view_settings.view_transform = 'Standard'
    scene.display.render_aa = '8'
    scene.display.shading.light = 'STUDIO'
    scene.display.shading.studio_light = 'paint.sl'
    scene.display.shading.color_type = 'VERTEX'
    scene.display.shading.show_specular_highlight = False
    scene.display.shading.show_cavity = True
    scene.display.shading.cavity_type = 'BOTH'
    scene.display.shading.curvature_ridge_factor = 0.24
    scene.display.shading.curvature_valley_factor = 0.45
    scene.display.shading.show_object_outline = False
    scene.display.shading.show_backface_culling = True
    scene.display.matcap_ssao_distance = 0.049
    scene.world = bpy.data.worlds.new('Studio')
    scene.world.color = (0.167, 0.174, 0.196)
    scene.render.film_transparent = False
    scene.render.image_settings.file_format = 'PNG'
    cam_data = bpy.data.cameras.new('Glass')
    cam = bpy.data.objects.new('Observer', cam_data)
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.type = 'ORTHO'
    shots = {
        'full': (8.0, 5.0, (0.0, -0.017, 0.91), 1.96, 720, 1080),
        'rear': (192.0, 8.0, (0.0, -0.017, 0.91), 1.96, 720, 1080),
        'head': (19.0, 2.0, (0.0, -0.066, 1.66), 0.408, 720, 720),
        'side': (85.0, 2.0, (0.0, -0.058, 1.645), 0.415, 690, 690),
        'chest': (4.0, 7.0, (0.0, -0.047, 1.296), 0.91, 980, 840),
        'heel': (40.0, 23.0, (0.195, -0.092, 0.084), 0.337, 890, 655),
        'forearm': (50.0, 5.0, (0.403, -0.125, 1.217), 0.61, 740, 740),
        'run': (51.0, 7.0, (0.0, -0.052, 0.90), 1.94, 790, 990),
        'raise': (11.0, 9.0, (0.0, -0.029, 1.47), 1.67, 960, 892),
    }
    for shot in args[1:]:
        grey = shot.endswith('-grey')
        tag = shot.split('-')[0]
        if tag not in shots:
            continue
        rig.animation_data_clear()
        for b in rig.pose.bones:
            b.matrix_basis = stride.Matrix.Identity(4)
        if tag == 'run':
            pose = stride.Pose(rig)
            pose.mark(0.206, True, 1)
            scene.frame_set(1)
        if tag == 'raise':
            rig.animation_data_clear()
            for sign, sfx in [(1, '.L'), (-1, '.R')]:
                # Stress test an above-head lift.
                for root, angle in [('shoulder01', 0.265), ('upperarm01', 1.816)]:
                    k = root + sfx
                    if k not in rig.pose.bones:
                        continue
                    b = rig.pose.bones[k]
                    rest = rig.data.bones[k].matrix_local.to_3x3()
                    rotation = stride.axis(-0.35, 0.0, sign * angle)
                    b.rotation_mode = 'QUATERNION'
                    b.rotation_quaternion = (
                        rest.transposed() @ stride.AXES @ rotation @ stride.INVERSE @ rest
                    ).to_quaternion()
        a, b, look, zoom, w, h = shots[tag]
        v = Vector((sin(a * pi / 180.0), -cos(a * pi / 180.0), sin(b * pi / 180.0)))
        cam.location = Vector(look) + 3.0 * v
        cam.rotation_euler = (-v).to_track_quat('-Z', 'Y').to_euler()
        cam.data.ortho_scale = zoom
        scene.render.resolution_x = w
        scene.render.resolution_y = h
        scene.render.resolution_percentage = 100
        scene.display.shading.color_type = 'SINGLE' if grey else 'VERTEX'
        scene.display.shading.single_color = (0.61, 0.62, 0.63)
        scene.render.filepath = str(WORK / (name + '-' + shot + '.png'))
        bpy.ops.render.render(write_still=True)


for name in args[0].split(','):
    render(name)
