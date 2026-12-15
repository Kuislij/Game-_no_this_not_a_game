"""Build the editable Blender file and the game GLB. Run with bpy 4.5."""

import sys

import bpy
import details
import felt
import numpy as np
from anatomy import orbital_uv, refine
from reduce import check, mesh
from retouch import repair
from skeleton import joints, weights
from source import ASSET, WORK


def xyz(v):
    return (0.001 * v[0], -0.001 * v[2], 0.001 * v[1])


def skeleton(js):
    arm = bpy.data.armatures.new("Photographer")
    rig = bpy.data.objects.new("EmberRig", arm)
    bpy.context.collection.objects.link(rig)
    rig.show_in_front = True
    arm.display_type = "STICK"
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for name, (parent, p) in js.items():
        b = arm.edit_bones.new(name)
        b.head = xyz(p)
        if parent:
            b.parent = arm.edit_bones[parent]
        end = next((x for child, (joint, x) in js.items() if joint == name), None)
        if name == "Body":
            end = p + [0, 30, 0]
        if name == "Head":
            end = p + [0, 0, -49]
        if name.startswith("Ear"):
            end = p + [12 if p[0] > 0 else -12, 37, -12]
        if name.startswith("Fan"):
            end = p + [22 if p[0] > 0 else -22, 0, -5]
        if name.startswith("Jaw"):
            end = p + [0, -22, -35]
        if name == "Tail19":
            end = p + [0, 0, 14]
        if end is None:
            end = p + [0, -3, -9]
        b.tail = xyz(end)
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def bind(mesh, rig, names, order, values):
    groups = [mesh.vertex_groups.new(name=n) for n in names]
    # The exporter's weld key includes weights. All vertices on either side
    # of a UV seam are weighted before the exporter splits the UVs.
    for j in range(values.shape[1]):
        nodes = order[:, j]
        v = values[:, j]
        for i in np.where(v > 0.0001)[0].tolist():
            groups[nodes[i]].add([i], float(v[i]), "REPLACE")
    mod = mesh.modifiers.new("Skin", "ARMATURE")
    mod.object = rig
    mesh.parent = rig


def textile(obj):
    m = bpy.data.materials.new(name="Red mackerel and cream")
    obj.data.materials.append(m)
    m.use_nodes = True
    tree = m.node_tree
    bs = tree.nodes.get("Principled BSDF")
    for i, (name, slot) in enumerate([("Marmalade", "Base Color"), ("Satin", "Roughness")]):
        tex = tree.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(ASSET / (name + ".jpg")))
        if i:
            tex.image.colorspace_settings.name = "Non-Color"
        tex.location = (-530, 370 - i * 370)
        if i:
            split = tree.nodes.new("ShaderNodeSeparateColor")
            split.location = (-330, 0)
            tree.links.new(tex.outputs["Color"], split.inputs[0])
            tree.links.new(split.outputs[2], bs.inputs[slot])
            normal = tree.nodes.new("ShaderNodeNormalMap")
            normal.location = (-95, -410)
            normal.inputs["Strength"].default_value = 0.59
            join = tree.nodes.new("ShaderNodeCombineColor")
            join.location = (-310, -260)
            join.inputs[2].default_value = 1.0
            for c in range(2):
                tree.links.new(split.outputs[c], join.inputs[c])
            tree.links.new(join.outputs[0], normal.inputs["Color"])
            tree.links.new(normal.outputs[0], bs.inputs["Normal"])
        else:
            tree.links.new(tex.outputs["Color"], bs.inputs[slot])
    bs.inputs["Sheen Weight"].default_value = 0.16


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = np.load(WORK / "low.npz")
    p, f, uv = repair(s["p"], s["f"], s["uv"])
    p = refine(p, f)
    js = joints()
    rig = skeleton(js)
    cat = mesh("Coat", p, f, uv)
    orbital_uv(cat.data, p, f)
    check(cat, p, f)
    names = list(js.keys())
    order, values = weights(p, f, names)
    bind(cat, rig, names, order, values)
    textile(cat)
    surface = details.Surface(p, f, order, values, names)
    details.gauges(surface)
    for key, fn in [("Cord", details.cord), ("Vibrissae", details.muzzle)]:
        pts, faces, tex, bones, influence = fn(surface)
        addon = mesh(key, pts, faces, tex)
        bind(addon, rig, names, bones, influence)
        m = bpy.data.materials.new(name=key)
        m.diffuse_color = (0.061, 0.026, 0.014, 1.0) if key == "Cord" else (0.63, 0.52, 0.33, 1.0)
        addon.data.materials.append(m)
        np.savez(
            WORK / (key + ".npz"),
            p=pts,
            f=faces,
            uv=tex,
            order=bones,
            values=influence,
            names=names,
        )
    if "--bare" not in sys.argv:
        pts, faces, tex, bones, influence, norm = felt.edge(surface, uv)
        fringe = mesh("Fringe", pts, faces, tex)
        bind(fringe, rig, names, bones, influence)
        fringe.data.normals_split_custom_set_from_vertices(norm[:, [0, 2, 1]] * [1, -1, 1])
        fringe.data.materials.append(cat.data.materials[0])
    np.savez(WORK / "skin.npz", p=p, f=f, uv=uv, order=order, values=values, names=names)
    bpy.context.view_layer.objects.active = rig
    result = bpy.ops.export_scene.gltf(
        filepath=str(ASSET / "Ember.glb"),
        export_format="GLB",
        export_yup=True,
        export_animations=False,
        export_texcoords=True,
        export_skins=True,
        export_normals=True,
        export_materials="NONE",
        export_leaf_bone=False,
        export_all_influences=False,
        export_def_bones=False,
        export_extras=False,
    )
    assert "FINISHED" in result
    # Keep the editable prop with the Blender source only. The runtime
    # references the same rangefinder separately for its collision response.
    from mathutils import Matrix

    finder = ASSET.parent / "accessory/rangefinder.glb"
    bpy.ops.object.select_all(action="DESELECT")
    bpy.ops.import_scene.gltf(filepath=str(finder))
    for obj in list(bpy.context.selected_objects):
        if obj.type != "MESH":
            continue
        obj.matrix_world = (
            Matrix.Translation(xyz(details.CENTER))
            @ Matrix.Rotation(details.REST_TILT, 4, "X")
            @ Matrix.Scale(details.SIZE, 4)
        ) @ obj.matrix_world
        world = obj.matrix_world.copy()
        obj.parent = rig
        obj.parent_type = "BONE"
        obj.parent_bone = "Finder"
        obj.matrix_world = world
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(WORK / "Ember.blend"), compress=True)
    print(len(names), "bones", len(p), "body vertices", len(f), "body triangles")


if __name__ == "__main__":
    build()
