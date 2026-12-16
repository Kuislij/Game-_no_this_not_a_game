extends RefCounted

const MODEL := preload("res://memory/opera/architecture/facade.glb")
const Finish := preload("res://memory/opera/touch/finishes.gd")
const LIME := preload("res://memory/opera/touch/lime_cra.jpg")
const GLAZING := {"Amber":1.0, "Glaze":0.19, "Cold":0.08, "Tea":0.69, "Honey":0.96}

static func _material(key: String, wing: bool, base: StandardMaterial3D, shared: Dictionary) -> Material:
	if key in shared:
		return shared[key]
	if key in GLAZING:
		var pane := ShaderMaterial.new()
		pane.shader = preload("res://memory/opera/architecture/panes.gdshader")
		pane.set_shader_parameter("wing",wing)
		pane.set_shader_parameter("lamps",GLAZING[key])
		pane.set_shader_parameter("lime_cra",LIME)
		return pane
	var plaster := ShaderMaterial.new()
	plaster.shader = preload("res://memory/opera/architecture/stone.gdshader")
	plaster.set_shader_parameter("lime_cra",LIME)
	plaster.set_shader_parameter("lime_n",preload("res://memory/opera/touch/lime_n.jpg"))
	plaster.set_shader_parameter("plaster",preload("res://memory/opera/white_plaster_02_diff_1k.jpg"))
	plaster.set_shader_parameter("tint",base.albedo_color)
	plaster.set_shader_parameter("wing",wing)
	plaster.set_shader_parameter("trim",key in ["Cream","Carved"])
	return plaster

static func mount(parent: Node3D, granite: Material, bulbs: Material) -> void:
	var facade := MODEL.instantiate()
	parent.add_child(facade)
	var wood := ShaderMaterial.new()
	wood.shader = preload("res://memory/opera/architecture/joinery.gdshader")
	wood.set_shader_parameter("wood",preload("res://memory/opera/touch/pine_rgb.jpg"))
	wood.set_shader_parameter("rough",preload("res://memory/opera/touch/pine_rao.jpg"))
	wood.set_shader_parameter("grain",preload("res://memory/opera/touch/pine_n.jpg"))
	var letters := StandardMaterial3D.new()
	letters.albedo_color = Color("ffe6af")
	letters.metallic = .72
	letters.roughness = .28
	letters.emission_enabled = true
	letters.emission = Color("ffdda5")
	letters.emission_energy_multiplier = .96
	var shared := {
		"Opal": bulbs, "Letter": letters, "Granite": granite,
		"Ice": preload("res://memory/winter/snow.tres"), "Walnut": wood,
		"Bronze": Finish.metal(Color("b18853"),true),
		"Satin": Finish.metal(Color("936a3e"),true),
		"Rail": Finish.metal(Color("49716a")),
		"Slate": Finish.metal(Color("254842")),
		"Iron": Finish.metal(Color("24302d"))
	}
	var surfaces := {}
	for part: MeshInstance3D in facade.find_children("*","MeshInstance3D"):
		if part.name in [&"Gallery_Joint",&"House_Lime"]:
			_cut_reveal(part)
		var group := String(part.name).get_slice("_",0)
		var wing := group in ["Gallery","Annexe"]
		var base: StandardMaterial3D = part.mesh.surface_get_material(0)
		var key := base.resource_name
		if key.is_empty():
			key = String(part.name).get_slice("_",1).get_slice(".",0)
		var id := ("wing/" if wing else "front/")+key
		if not id in surfaces:
			surfaces[id] = _material(key,wing,base,shared)
		part.material_override = surfaces[id]
		part.layers = 1 if wing else 2
		part.lod_bias = 1.94 if group in ["Gallery","Title","Letter","Capital"] else 1.32
		if key in GLAZING or key in ["Opal","Inner"]:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# The gallery and the main house each have a flat backing behind the
# masonry. Turn the two triangles of each backing into a ring around the
# open casement. Keep the existing edges, normals and baked vertex colours.
static func _cut_reveal(part: MeshInstance3D) -> void:
	var arrays := part.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var corners := {}
	var triangles := PackedInt32Array()
	for i in range(0,indices.size(),3):
		var a := indices[i]
		var b := indices[i+1]
		var c := indices[i+2]
		var bounds := AABB(verts[a],Vector3.ZERO).expand(verts[b]).expand(verts[c])
		if bounds.position.x<21. or bounds.size.x>.01 or bounds.position.y>3.47 or bounds.end.y<6.45 \
				or bounds.position.z>-10.35 or bounds.end.z<-8.85:
			triangles.append_array([a,b,c])
			continue
		for edge in [[a,b],[b,c],[c,a]]:
			var u:int=edge[0]
			var v:int=edge[1]
			var delta := (verts[u]-verts[v]).abs()
			if minf(delta.y,delta.z)>.02:continue # internal diagonal
			for j:int in edge:
				if j in corners:continue
				corners[j]=verts.size()
				var p:=verts[j]
				verts.append(Vector3(p.x,3.47 if p.y<4.96 else 6.45,-10.35 if p.z< -9.60 else -8.85))
				arrays[Mesh.ARRAY_NORMAL].append(arrays[Mesh.ARRAY_NORMAL][j])
				arrays[Mesh.ARRAY_COLOR].append(arrays[Mesh.ARRAY_COLOR][j])
				for k in 4:
					arrays[Mesh.ARRAY_TANGENT].append(arrays[Mesh.ARRAY_TANGENT][4*j+k])
			triangles.append_array([u,v,corners[v],u,corners[v],corners[u]])
	if corners.is_empty():return
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_INDEX]=triangles
	var shell:=ArrayMesh.new()
	shell.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	shell.surface_set_material(0,part.mesh.surface_get_material(0))
	part.mesh=shell
