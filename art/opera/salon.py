"""Blender 4.5: blender -b --factory-startup -noaudio -t 3 -P art/opera/salon.py
Optional arguments after -- :
  proof   render neutral Workbench views of the objects in build/salon
  preview inspect without changing the shipped GLB or AO bake
  studio  save the inspection .blend even in preview mode
  draft   inspect the architecture alone
  reuse   reuse the existing lighting bake if portal geometry is unchanged
  bake    regenerate the lighting bake in a preview session
"""
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from atelier import *
import house, drapery

args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
if 'draft' in args and 'preview' not in args:
    args.append('preview')
for make in (house.portal,house.gallery,house.portraits,house.chandelier,drapery.curtains):
    print('Model', make.__name__, flush=True)
    make()
    if make==house.portal and ('preview' not in args or 'bake' in args) and 'reuse' not in args:
        import bake_house
        bake_house.bake()

if 'draft' not in args:
    import strings, winterset
    winterset.decor()
    strings.pit()
    strings.seats()
    strings.instruments()

scene=bpy.context.scene
print('Library',len(scene.objects),'objects,',sum(len(m.polygons) for m in bpy.data.meshes),'unique faces',flush=True)
mat=bpy.data.materials.new('Theatre')
mat.use_nodes=True
mat.use_backface_culling=False
tree=mat.node_tree
attr=tree.nodes.new('ShaderNodeVertexColor')
attr.layer_name='Enamel'
tree.links.new(attr.outputs['Color'],tree.nodes['Principled BSDF'].inputs['Base Color'])
for m in bpy.data.meshes:
    m.materials.append(mat)
if 'preview' not in args:
    bpy.ops.export_scene.gltf(filepath=str(ROOT/'memory/opera/salon/BelEtage.glb'),export_format='GLB',export_animations=False,
        export_vertex_color='ACTIVE',export_skins=False,export_yup=True)

# Finish the .blend for inspection. Match shell, stage height and seat pitch
# to hall.gd without exporting duplicate floors or additional gameplay props.
if 'draft' not in args:
    shell=Model('AtelierPreview')
    shell.block(D,'352233',(0,-.258,14.652),(35,.47,21.23))
    shell.block(P,IVORY,(0,12.76,10),(38,.35,37))
    shell.block(P,IVORY,(0,6.35,21),(32,13.4,.48))
    for sign in [-1,1]:
        shell.block(P,IVORY,(14.38*sign,6,9),(.82,13.5,23))
    shell.block(W,DARK,(0,.34,-5.),(24,1.2,9.78))
    for i in range(41):
        shell.block(W,'694c51',(0,.955,-9.6+i*.24),(13.29 if i==40 else 23.,.05,.238))
    shell.block(D,'142441',(0,5.47,-9.419),(26,9,.01))
    for j in range(16):
        h=.06+j*.081
        shell.block(V,WINE,(0,.5*h-.05,4.65+j*.79),(25,h,.82))
    shell.instance()
    library=[obj for obj in scene.objects if '_Kit' in obj.name]
    preview=bpy.data.collections.new('Seating preview')
    scene.collection.children.link(preview)
    def repeat(label,delta,angle):
        pose=BL@Matrix.Translation(Vector(delta))@Matrix.Rotation(angle,4,'Y')@BL.inverted()
        for item in library:
            if '_Kit'+label in item.name:
                copy=bpy.data.objects.new('Preview'+label,item.data)
                preview.objects.link(copy)
                copy.matrix_world=pose
    for j in range(5):
        for i in range(-16,17):
            x=.61*(i+.32*(j%2))
            if abs(i)!=10:
                repeat('Armchair',(x,.06+j*.081,4.65+j*.79),x*.034)
    for j in range(3):
        for i in range(-8+j,9-j):
            if i==0 or (j==1 and i in [-7,-6,-1,5,6]): continue
            x=(i+.46*(j%2))*.78
            z=.916+.869*j-abs(x)*.063+.046*cos(i*2.88+j)
            for form in ('Stand','Score'):
                repeat(form,(x,-.176,z),-atan2(x,3.52-z+.385*j))
for obj in list(scene.objects):
    if '_Kit' in obj.name:
        obj.hide_render=True
cam=bpy.data.cameras.new('Reference camera')
cam_obj=bpy.data.objects.new('Loge',cam)
scene.collection.objects.link(cam_obj)
scene.camera=cam_obj
scene.render.engine='BLENDER_WORKBENCH'
scene.render.resolution_x=1440
scene.render.resolution_y=810
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.display.render_aa='8'
scene.view_settings.view_transform='Standard'
sh=scene.display.shading
sh.light='STUDIO'
sh.studio_light='paint.sl'
sh.show_cavity=True
sh.cavity_type='BOTH'
sh.curvature_ridge_factor=.72
sh.curvature_valley_factor=1.38
sh.cavity_ridge_factor=.69
sh.cavity_valley_factor=1.22
sh.single_color=(.54,.54,.54)
def shoot(name,eye,at,vfov,dye=False):
    cam_obj.location=BL@Vector(eye)
    cam_obj.rotation_euler=(BL@Vector(A(at)-eye)).to_track_quat('-Z','Y').to_euler()
    cam.lens=18*9./16./np.tan(np.deg2rad(vfov*.5))
    sh.color_type='VERTEX' if dye else 'SINGLE'
    scene.render.filepath=str(DEST/(name+'.png'))
    if 'proof' in args:
        print('View',name,flush=True)
        bpy.ops.render.render(write_still=True)

if 'proof' in args:
    shoot('velours',(4.35,7.23,15.63),(0,4.96,-1.7),50,True)
    shoot('chute',(2.54,8.35,10.03),(0,9.638,5.23),27)
    shoot('crystal',(2.54,8.35,10.03),(0,9.638,5.23),27,True)
    shoot('loggia',(-2.688,6.661,6.017),(-11.471,6.073,3.717),44)
    shoot('lambrequin',(1.98,5.4,8.057),(3.17,5.775,-.044),42)
    if 'draft' not in args:
        strings.review(shoot)
shoot('chambre',(4.35,7.23,15.63),(0,4.96,-1.7),50)
for obj in scene.objects:
    if '_Kit' in obj.name:
        obj.hide_set(True)
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_perspective='CAMERA'
        area.spaces.active.shading.color_type='VERTEX'
if 'preview' not in args or 'studio' in args:
    bpy.ops.wm.save_as_mainfile(filepath=str(DEST/'BelEtage.blend'),compress=True)
