"""Front-projected occlusion and light masks for the static plaster relief.
Ray-test the actual Blender carving, including the gilded stems and brackets.
R is local ambient visibility. G/B are visibility towards the pendants/wall lamps.
"""
from atelier import *
from mathutils.bvhtree import BVHTree

def bake():
    bpy.context.view_layer.update()
    w,h=1792,832
    px=28./w
    vertices=[]
    faces=[]
    for obj in bpy.context.scene.objects:
        if obj.type!='MESH' or not ('Mirror' in obj.name or 'Rinceau' in obj.name):
            continue
        if obj.name.startswith('Opal'):
            continue
        verts=[obj.matrix_world@v.co for v in obj.data.vertices]
        k=len(vertices)
        vertices.extend(verts)
        faces.extend([tuple(k+i for i in p.vertices) for p in obj.data.polygons])
    tree=BVHTree.FromPolygons(vertices,faces)
    print('Baking relief illumination',len(faces),flush=True)
    pixels=np.ones((h,w,4),np.float32)
    lamp=Vector((0,-5.23,9.847))
    shadow=Vector((0,1,0))
    height=np.full((h,w),-.056,np.float32)
    for x in range(w):
        u=(x+.5)*px-14
        wall=Vector((10.95*(1 if u>0 else -1),-1.128,6.803))
        for y in range(h):
            v=(y+.5)*px
            if abs(u)<6.558 and v<7.975:
                continue
            p,_,_,_=tree.ray_cast(Vector((u,-1.7,v)),shadow,2.1)
            if p is None:continue
            height[y,x]=-p.y
            p.y-=.012
            if tree.ray_cast(p,lamp-p,(lamp-p).length)[0] is not None:pixels[y,x,1]=.0
            if abs(u)>7.41 and abs(v-6.803)<3.95:
                if tree.ray_cast(p,wall-p,(wall-p).length)[0] is not None:pixels[y,x,2]=.0
    # Integrate the projected horizon over a 0.6 m neighbourhood.
    occlusion=np.zeros_like(height)
    padded=np.pad(height,42,mode='edge')
    for t in np.arange(12)*tau/12:
        horizon=np.zeros_like(height)
        for k in (1,2,4,7,12,22,39):
            a=42+round(sin(t)*k)
            b=42+round(cos(t)*k)
            diff=np.maximum(0.,padded[a:a+h,b:b+w]-height-.004)
            horizon=np.maximum(horizon,diff/np.sqrt(diff*diff+(k*px*1.41)**2)*(1.-k*.018))
        occlusion+=horizon
    pixels[:,:,0]=np.clip(1.-occlusion*.129,.0,1.)
    for radius in (1,2,3):
        q=pixels[:,:,:3] if radius==1 else pixels[:,:,1:3]
        for axis in (0,1):
            q[:]=sum(np.roll(q,k,axis=axis) for k in range(-radius,radius+1))/(2*radius+1)
    tex=bpy.data.images.new('Gesso',width=w,height=h,alpha=False,float_buffer=False,is_data=True)
    tex.colorspace_settings.name='Non-Color'
    tex.pixels.foreach_set(pixels.ravel())
    tex.file_format='PNG'
    tex.filepath_raw=str(ROOT/'memory/opera/salon/gesso.png')
    tex.save()
    bpy.data.images.remove(tex)
    print('Baked',flush=True)
