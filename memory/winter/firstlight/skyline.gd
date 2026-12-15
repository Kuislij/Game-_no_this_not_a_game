extends RefCounted

## Beyond the second row, draw only the optical coverage of the park trees.
## Eight projections of the grove share one draw call and cast no shadows.
static func mount(parent: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7134
	var sites: Array[Vector2] = []
	for side in [-1., 1.]:
		for i in 25:
			var z := 17. - i*3.1 + rng.randf_range(-1., 1.)
			var x := rng.randf_range(16., 21.) if i%2 else rng.randf_range(23., 28.)
			sites.append(Vector2(x*side, z))
		for i in 11:
			var x := -16. + i*3.24 + rng.randf_range(-.97, .97)
			var z := rng.randf_range(15., 24.)
			sites.append(Vector2(x, z if side > 0 else -42. - z))

	var grove := MultiMesh.new()
	grove.transform_format = MultiMesh.TRANSFORM_3D
	grove.use_custom_data = true
	grove.mesh = QuadMesh.new()
	grove.instance_count = sites.size()
	for i in sites.size():
		var extent := rng.randf_range(7.5, 13.9)
		var size := Vector3(extent*rng.randf_range(.83, 1.36), extent, 1.)
		var root := Vector3(sites[i].x, extent*.471, sites[i].y)
		grove.set_instance_transform(i, Transform3D(Basis.from_scale(size), root))
		var tile := Color(i%4, rng.randi_range(0,1), rng.randi_range(0,1), rng.randf_range(.17, .36))
		grove.set_instance_custom_data(i, tile)

	var surface := ShaderMaterial.new()
	surface.shader = preload("res://memory/winter/firstlight/skyline.gdshader")
	surface.set_shader_parameter("silhouettes", preload("res://memory/winter/firstlight/skyline.png"))
	surface.render_priority = -125
	var distant := MultiMeshInstance3D.new()
	distant.multimesh = grove
	distant.material_override = surface
	distant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(distant)
