extends RefCounted
## Castings shared across the park. The mesh library contains no lights or bodies.
const STOCK := preload("res://memory/winter/boulevard/Rosarium.glb")
const LANTERNS := [3, -4, -12, -20, -28, -36, -42]
const SETTEES := [-1, -9, -16, -25, -33, -40]
const ARBORS := [-6, -14, -23, -31, -39]

static func _castings(park) -> Dictionary:
	var timber := ShaderMaterial.new()
	timber.shader = preload("res://memory/winter/boulevard/timber.gdshader")
	timber.set_shader_parameter("pine_rgb", preload("res://memory/opera/touch/pine_rgb.jpg"))
	timber.set_shader_parameter("pine_rao", preload("res://memory/opera/touch/pine_rao.jpg"))
	timber.set_shader_parameter("pine_n", preload("res://memory/opera/touch/pine_n.jpg"))
	var opal := ShaderMaterial.new()
	opal.shader = preload("res://memory/winter/boulevard/opal.gdshader")
	opal.set_shader_parameter("frost", preload("res://memory/opera/thaw/loose_crh.jpg"))
	var white := ShaderMaterial.new()
	white.shader = preload("res://memory/winter/boulevard/snow.gdshader")
	white.set_shader_parameter("powder", preload("res://memory/opera/thaw/loose_crh.jpg"))
	white.set_shader_parameter("powder_n", preload("res://memory/opera/thaw/loose_n.jpg"))
	var finishes := {
		"Forge": park.figures.metal(Color("34404a"), .46, .71),
		"Honeyed": park.figures.metal(Color("b28954"), .673, .29),
		"Rosehip": park.figures.metal(Color("863938"), .465, .32),
		"Pine": timber, "Flakes": white, "Opal": opal,
	}
	for label in ["Forge", "Honeyed", "Rosehip"]:
		finishes[label].set_shader_parameter("baked", true)
	var meshes := {}
	var stock := STOCK.instantiate()
	for node: MeshInstance3D in stock.find_children("*", "MeshInstance3D", true, false):
		var model := node.mesh.duplicate() as ArrayMesh
		for i in model.get_surface_count():
			var name := model.surface_get_material(i).resource_name
			model.surface_set_material(i, finishes[name])
		meshes[String(node.name)] = model
	stock.free()
	return meshes

static func _place(parent: Node3D, model: Mesh, p: Vector3, yaw: float, detail: float, height: float = 1.) -> void:
	var item := MeshInstance3D.new()
	item.mesh = model
	item.position = p
	item.rotation.y = yaw
	item.scale.y = height
	item.lod_bias = detail
	item.visibility_range_end = 36.
	parent.add_child(item)

static func _fence(parent: Node3D, model: Mesh, side: float) -> void:
	# A whole side as a single MultiMesh would submit all 52 bays even
	# while the camera looks away. Cull and select LOD in four-bay runs.
	for span in 13:
		var copies := MultiMesh.new()
		copies.transform_format = MultiMesh.TRANSFORM_3D
		copies.mesh = model
		copies.instance_count = 4
		for i in 4:
			copies.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3.FORWARD*i))
		var group := MultiMeshInstance3D.new()
		group.multimesh = copies
		group.position = Vector3(5.82*side, 0., 7.-span*4.)
		group.lod_bias = .79
		group.visibility_range_end = 33.
		parent.add_child(group)

static func _light(parent: Node3D, p: Vector3, corona: QuadMesh) -> void:
	var halo := MeshInstance3D.new()
	halo.mesh = corona
	halo.position = p + Vector3.UP*2.293
	halo.visibility_range_end = 20.
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(halo)
	var light := OmniLight3D.new()
	light.position = p + Vector3.UP*2.092
	light.light_color = Color("ffc071")
	light.light_energy = .41
	light.omni_range = 3.86
	light.omni_attenuation = 1.37
	light.distance_fade_enabled = true
	light.distance_fade_begin = 5.2
	light.distance_fade_length = 5.6
	parent.add_child(light)

static func furnish(parent: Node3D, park) -> void:
	var meshes := _castings(park)
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://memory/winter/halo.gdshader")
	glow.set_shader_parameter("tint", Color("f49e55"))
	var corona := QuadMesh.new()
	corona.size = Vector2.ONE*1.544
	corona.material = glow
	for side in [-1,1]:
		var yaw := 0. if side > 0 else PI
		_fence(parent, meshes["Railings"], side)
		for z in LANTERNS:
			var p := Vector3(2.42*side, 0., z)
			# Raise both arms by the musician without changing the footings.
			# The pedestal ends at the 1.825 m socket in Rosarium.
			var rise := .34 if z == -20 else 0.
			_place(parent, meshes["Pedestal"], p, yaw, 1.11, 1. + rise/1.825)
			var head := p + Vector3.UP*rise
			if z == -20 or z == -36:
				# Keep the fixture out of the musician's silhouette. At the
				# cup, cant the arm away from the adjacent tree branches.
				var direction: float = yaw + (.31*side if z == -36 else 0.)
				_place(parent, meshes["Bracket"], head, direction, 1.21)
				head += Vector3.RIGHT.rotated(Vector3.UP, direction)
			_place(parent, meshes["Lantern"], head, yaw, 1.17)
			_light(parent, head, corona)
			park.solid(p + Vector3.UP*1.06, Vector3(.16, 2.1, .16))
		for i in SETTEES.size():
			var p := Vector3(2.94*side, 0., SETTEES[i])
			_place(parent, meshes["Settee"], p, yaw, 1.45)
			var cap := "DriftEast" if (i%2 == 0) == (side > 0) else "DriftWest"
			_place(parent, meshes[cap], p, yaw, 1.)
			park.solid(p + Vector3.UP*.23, Vector3(.63, .45, 1.87))
			park.solid(p + Vector3.UP*.61 + Vector3.RIGHT*.277*side, Vector3(.091, .55, 1.87))
	for i in ARBORS.size():
		var p := Vector3(0., 0., ARBORS[i])
		_place(parent, meshes["Arbor"], p, 0., 1.18)
		_place(parent, meshes["Flights" if i%2 else "Ramblers"], p, 0., 1.28)
		for side in [-1,1]:
			park.solid(p + Vector3(side*1.91, .83, 0.), Vector3(.23, 1.66, .25))
