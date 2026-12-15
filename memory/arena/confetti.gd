extends MultiMeshInstance3D
## Два потока над краями поля оставляют середину табло открытой.
var foil := ShaderMaterial.new()

func build() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 97
	var patch := QuadMesh.new()
	patch.size = Vector2(.051,.092)
	var pieces := MultiMesh.new()
	pieces.mesh = patch
	pieces.transform_format = MultiMesh.TRANSFORM_3D
	pieces.use_colors = true
	pieces.use_custom_data = true
	pieces.instance_count = 760
	var colors := [Color("fff0cb"),Color("fa9b40"),Color("ffc16a"),Color("fc631e")]
	for i in pieces.instance_count:
		var depth := rng.randf_range(6.,48.)
		var side := 1.0 if i%2 else -1.0
		var point := Vector3(rng.randf_range(.092,.91)*depth*side, rng.randf_range(2.,21.),-depth)
		if absf(point.x) < .20 * depth and point.y>3.5:
			point.x = side * depth * rng.randf_range(.25,.55)
		var size := rng.randf_range(.69,1.35)
		pieces.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*size),point))
		pieces.set_instance_color(i, colors[i%4])
		pieces.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	multimesh = pieces
	foil.shader = preload("res://memory/arena/celebration.gdshader")
	material_override = foil
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 18.
	visible = false

func tick(after_goal: float) -> void:
	visible = after_goal > 4.25
	if visible:
		foil.set_shader_parameter("story_time",after_goal)
