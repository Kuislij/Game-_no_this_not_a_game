extends Node3D
## Shared castings for the opera square. The source GLB has no physics bodies.
const STOCK := preload("res://memory/opera/street/ironwork.glb")
const CROWNS := preload("res://memory/opera/street/trees.glb")
const SPAN := 1.83
const ALONG := PI * .5
var stock := {}
var finishes := {}

func _init() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://memory/opera/street/wrought.gdshader")
	paint.set_shader_parameter("enamel_crw",preload("res://memory/opera/touch/enamel_crw.jpg"))
	paint.set_shader_parameter("enamel_n",preload("res://memory/opera/touch/enamel_n.jpg"))
	var opal := ShaderMaterial.new()
	opal.shader = preload("res://memory/opera/street/opal.gdshader")
	opal.set_shader_parameter("frost",preload("res://memory/opera/thaw/loose_crh.jpg"))
	var timber := ShaderMaterial.new()
	timber.shader = preload("res://memory/opera/street/oak.gdshader")
	timber.set_shader_parameter("pine_rgb",preload("res://memory/opera/touch/pine_rgb.jpg"))
	timber.set_shader_parameter("pine_rao",preload("res://memory/opera/touch/pine_rao.jpg"))
	timber.set_shader_parameter("pine_n",preload("res://memory/opera/touch/pine_n.jpg"))
	var snow := ShaderMaterial.new()
	snow.shader = preload("res://memory/opera/street/drift.gdshader")
	snow.set_shader_parameter("loose_crh",preload("res://memory/opera/thaw/loose_crh.jpg"))
	snow.set_shader_parameter("loose_n",preload("res://memory/opera/thaw/loose_n.jpg"))
	# Compressed snow is darker on the seat, where the lamp and kiosk overlap.
	var seat := snow.duplicate() as ShaderMaterial
	seat.set_shader_parameter("reflectance",.84)
	var bark := ShaderMaterial.new()
	bark.shader = preload("res://memory/opera/street/bark.gdshader")
	bark.set_shader_parameter("bark_rgb",preload("res://memory/winter/bark_brown_02_Diffuse.jpg"))
	bark.set_shader_parameter("bark_n",preload("res://memory/winter/bark_brown_02_nor_gl.jpg"))
	bark.set_shader_parameter("bark_r",preload("res://memory/winter/bark_brown_02_Rough.jpg"))
	bark.set_shader_parameter("powder",preload("res://memory/opera/thaw/loose_crh.jpg"))
	finishes = {"Wrought":paint,"Flurry":snow,"Opal":opal,"Timber":timber,"Bark":bark,"Rime":seat}
	for library: PackedScene in [STOCK,CROWNS]:
		var factory := library.instantiate()
		for piece: MeshInstance3D in factory.find_children("*","MeshInstance3D",true,false):
			stock[String(piece.name)] = piece.mesh
		factory.free()

func _piece(label: String,p: Vector3,angle := 0.,bias := 1.) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	part.mesh = stock[label]
	for i in part.mesh.get_surface_count():
		var material := part.mesh.surface_get_material(i)
		part.set_surface_override_material(i,finishes["Rime" if label=="Rime" else material.resource_name])
	part.lod_bias = bias
	part.position = p
	part.rotation.y = angle
	add_child(part)
	return part

func lamp(p: Vector3,distant := false) -> void:
	var post := _piece("Bouquet",p,.18 if p.x>18. else .0,.68 if distant else 1.54)
	if distant:
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _repeat(label: String,start: Vector3) -> void:
	# Short runs keep the correct local lights and frustum culling per lamp pool.
	var mesh := (stock[label] as ArrayMesh).duplicate() as ArrayMesh
	for i in mesh.get_surface_count():
		var material := mesh.surface_get_material(i)
		mesh.surface_set_material(i,finishes[material.resource_name])
	for section in 4:
		var repeated := MultiMesh.new()
		repeated.transform_format = MultiMesh.TRANSFORM_3D
		repeated.mesh = mesh
		repeated.instance_count = 5 if section==3 and label=="Pillar" else 4
		for i in repeated.instance_count:
			repeated.set_instance_transform(i,Transform3D(Basis(Vector3.UP,ALONG),Vector3.FORWARD*(i*SPAN)))
		var run := MultiMeshInstance3D.new()
		run.name = label + str(section)
		run.multimesh = repeated
		run.position = start + Vector3.FORWARD*(section*4*SPAN)
		add_child(run)

func grove(points: Array[Vector3]) -> void:
	var types := ["AvenueA","AvenueB","AvenueC"]
	var random := RandomNumberGenerator.new()
	random.seed = 19411215
	for i in points.size():
		var p := points[i]
		var angle := random.randf_range(-PI,PI)
		var size := random.randf_range(.91,1.14)
		var tree := _piece(types[i%3],p,angle,1.29 if i<4 else .86)
		tree.scale = Vector3.ONE*size
		var drift := _piece("SnowFan",p,angle)
		drift.scale = Vector3.ONE*size
		drift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Low winter shrubs leave open sight lines over the fence and towards the window.
	for xz: Vector2 in [Vector2(28.1,10.43),Vector2(27.72,8.85),Vector2(27.82,5.1),
			Vector2(27.64,1.23),Vector2(28.18,-.46),Vector2(27.55,-4.4),
			Vector2(27.61,-6.86),Vector2(27.68,-11.65),Vector2(28.92,-12.21),
			Vector2(27.77,-15.73),Vector2(29.06,-17.24),Vector2(31.44,-20.4)]:
		var bush := _piece("Coppice",Vector3(xz.x,0,xz.y),random.randf_range(-PI,PI),.9)
		bush.scale = Vector3.ONE*random.randf_range(.71,1.09)
		bush.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func square(bench: Vector3,rail_x: float) -> void:
	var origin := bench-Vector3.UP*.48
	_piece("Settee",origin,0.,2.8)
	_piece("Rime",origin,0.,2.8)
	var start := Vector3(rail_x,0.,12.31)
	_repeat("Pillar",start)
	_repeat("Overture",start)
	_piece("Snowbank",start,ALONG)
	# Extra backed benches face the park, beyond the existing boundary.
	for z in [6.82,-9.41]:
		var at := Vector3(rail_x+1.23,0,z)
		_piece("Settee",at,ALONG,.78)
		_piece("Backrest",at,ALONG,.78)
