extends Node3D
## Литой пластик, нумерация на овальных вставках, металл каркаса и барьера.
const HARDWARE := preload("res://memory/arena/structure/Terrace.glb")
const DARK := Color("222434")
var floor_material := ShaderMaterial.new()

func _seating(layout: PackedVector3Array, seat: Mesh, surface: Material, shadows := true) -> void:
	var chairs := MultiMesh.new()
	chairs.transform_format = MultiMesh.TRANSFORM_3D
	chairs.mesh = seat
	chairs.instance_count = layout.size()
	for i in layout.size():
		chairs.set_instance_transform(i,Transform3D(Basis.IDENTITY,layout[i]))
	var seats := MultiMeshInstance3D.new()
	seats.multimesh = chairs
	seats.material_override = surface
	if not shadows:
		seats.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(seats)

func _stone(at: Vector3, size: Vector3) -> void:
	var model := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = floor_material
	model.mesh = box
	model.position = at
	add_child(model)

func _label_at(p: Vector3, caption: String) -> void:
	var signpost := Label3D.new()
	signpost.text = caption
	signpost.font = preload("res://assets/nunito.ttf")
	signpost.pixel_size = .000672
	signpost.font_size = 60
	signpost.outline_size = 0
	signpost.modulate = DARK
	signpost.position = p+Vector3(0,.839,.236)
	signpost.rotation_degrees = Vector3(-6.28,180.,0.)
	add_child(signpost)

func build() -> void:
	floor_material.shader = preload("res://memory/arena/stone.gdshader")
	floor_material.set_shader_parameter("cast_cra",preload("res://memory/arena/terrace/cast_cra.jpg"))
	floor_material.set_shader_parameter("cast_n",preload("res://memory/arena/terrace/cast_n.jpg"))
	var kit := HARDWARE.instantiate()
	var parts := {}
	for member in kit.get_children():
		if member is MeshInstance3D:
			parts[str(member.name)] = member.mesh
	kit.free()
	_stone(Vector3(0.,-1.727,-2.88), Vector3(22.8,.26,1.1))
	var front := PackedVector3Array()
	var rear := PackedVector3Array()
	var outer := PackedVector3Array()
	var distant := PackedVector3Array()
	var landing := PackedVector3Array()
	var cast := PackedVector3Array()
	var posts := PackedVector3Array()
	var guides := PackedVector3Array()
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://memory/arena/seating.gdshader")
	surface.set_shader_parameter("shell_cra",preload("res://memory/arena/terrace/shell_cra.jpg"))
	surface.set_shader_parameter("shell_n",preload("res://memory/arena/terrace/shell_n.jpg"))
	surface.set_shader_parameter("steel_cra",preload("res://memory/arena/terrace/steel_cra.jpg"))
	surface.set_shader_parameter("steel_n",preload("res://memory/arena/terrace/steel_n.jpg"))
	for i in range(-19,20):
		var p := Vector3(i*.60,.0,.0)
		if i in [-9,0]:
			landing.append(p)
			_label_at(p,"%02d" % (i+18))
		elif i>0 and i<=5:
			front.append(p)
		elif i>5 or i < -12:
			outer.append(p)
		var behind := p+Vector3(0,.47,1.19)
		if i>=-11 and i<=4:
			rear.append(behind)
		else:
			distant.append(behind)
	for i in range(-10,10):
		var section := Vector3((i+.5)*1.2,0,0)
		cast.append(section)
		if i % 2:
			guides.append(section)
	for i in range(-8,8):
		posts.append(Vector3((i+.5)*1.35,0,-.724))
	_seating(landing,parts["Perch"],surface)
	_seating(front,parts["RowSeat"],surface)
	_seating(rear,parts["RaisedSeat"],surface)
	# За ближайшими зрителями видны только контуры. Тени скрытых каркасов
	# не попадают в каскады направленного света поверх основных кресел.
	_seating(outer,parts["Outer"],surface,false)
	_seating(distant,parts["Far"],surface,false)
	_seating(cast,parts["Cast"],floor_material)
	_seating(cast,parts["Nosings"],surface)
	_seating(guides,parts["Marker"],surface)
	_seating(posts,parts["Barrier"],surface)
