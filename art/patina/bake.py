"""Bake exposure of metal castings on the assembled forecourt in Blender.
Invoke in art/surfaces/carve.py immediately before exporting active vertex colours.
All vertices are world metric. The source has no scene lights or collision bodies.
"""
import bpy
import math
import numpy as np
from mathutils.bvhtree import BVHTree

def castings(objects):
    objects=[o for o in objects if o.type=='MESH' and o.data.vertices]
    coords=[]
    polys=[]
    for o in objects:
        off=len(coords)
        coords.extend(o.matrix_world @ v.co for v in o.data.vertices)
        polys.extend(tuple(i+off for i in p.vertices) for p in o.data.polygons)
    bvh=BVHTree.FromPolygons(coords,polys,epsilon=.000005)
    rays=[]
    for i in range(16):
        azimuth=i*math.pi*(3-math.sqrt(5))
        u=(i+.5)/16
        rays.append((math.cos(azimuth)*math.sqrt(1-u),math.sin(azimuth)*math.sqrt(1-u),math.sqrt(u)))
    for o in objects:
        m=o.data
        if not m.materials or m.materials[0].name not in {'Ink','Bronze','Gold','Copper'}:
            continue
        nv=len(m.vertices)
        # Signed bending across the small bevels, normalised per edge rather
        # than by triangle area. The long flat faces stay dark where two
        # gilded strips meet; a sharp return polishes more quickly.
        xyz=np.empty(nv*3,np.float32)
        normal=np.empty_like(xyz)
        m.vertices.foreach_get("co",xyz)
        m.vertices.foreach_get("normal",normal)
        edges=np.empty(len(m.edges)*2,np.int32)
        m.edges.foreach_get("vertices",edges)
        pairs=edges.reshape(-1,2)
        u,v=np.r_[pairs[:,0],pairs[:,1]],np.r_[pairs[:,1],pairs[:,0]]
        pos=xyz.reshape(-1,3)
        vec=pos[u]-pos[v]
        length=np.linalg.norm(vec,axis=1)
        bend=(vec*normal.reshape(-1,3)[u]).sum(axis=1)/np.maximum(.00001,length)
        bend*=.25+.75*np.clip(1.-length/.074,0,1)
        curvature=np.bincount(u,weights=bend,minlength=nv)/np.maximum(1,np.bincount(u,minlength=nv))
        convex=np.clip(curvature*3.25,0.,1.)
        data=m.color_attributes.get('Foundry') or m.color_attributes.new(name='Foundry',type='BYTE_COLOR',domain='POINT')
        m.color_attributes.active_color=data
        m.color_attributes.render_color_index=0
        # A low-discrepancy hemisphere with short fall-off sees both welded
        # joins and the overhanging snow. An open edge wears before a recess.
        transform=o.matrix_world
        rotation=transform.to_3x3().inverted_safe().transposed()
        visible=[]
        out=data.data
        for vert in m.vertices:
            ix=vert.index
            n=(rotation @ vert.normal).normalized()
            a=n.orthogonal().normalized()
            b=n.cross(a)
            start=transform @ vert.co+n*.00095
            shadow=0.
            for x,y,z in rays:
                d=bvh.ray_cast(start,a*x+b*y+n*z,.25)[3]
                if d is not None:shadow+=(1.-d*4)**1.5
            light=1-shadow/len(rays)
            visible.append(light)
            out[ix].color=(light,float(convex[ix]),.125,1.)
        print('Foundry',o.name,nv,'mean access %.3f, edge %.3f'%(np.mean(visible),np.mean(convex)),flush=True)

bpy.context.view_layer.update()
castings(bpy.context.scene.objects)
