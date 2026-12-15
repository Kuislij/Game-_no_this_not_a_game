extends Node3D
## Литой пластик, нумерация на овальных вставках, металл каркаса и барьера.
const Shape := preload("res://memory/arena/shape.gd")
const Models := preload("res://memory/arena/wardrobe.gd")
const STEEL := Color("777d85")
const DARK := Color("222434")
var floor_material := ShaderMaterial.new()

func _seating(layout: PackedVector3Array, seat: Mesh, surface: Material) -> void:
	var chairs := MultiMesh.new()
	chairs.transform_format = MultiMesh.TRANSFORM_3D
	chairs.mesh = seat
	chairs.instance_count = layout.size()
	for i in layout.size():
		chairs.set_instance_transform(i,Transform3D(Basis.IDENTITY,layout[i]))
	var seats := MultiMeshInstance3D.new()
	seats.multimesh = chairs
	seats.material_override = surface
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
	signpost.position = p+Vector3(0,.834,.236)
	signpost.rotation_degrees = Vector3(0.,180.,0.)
	add_child(signpost)

func build() -> void:
	floor_material.shader = preload("res://memory/arena/stone.gdshader")
	floor_material.set_shader_parameter("cast_cra",preload("res://memory/arena/terrace/cast_cra.jpg"))
	floor_material.set_shader_parameter("cast_n",preload("res://memory/arena/terrace/cast_n.jpg"))
	_stone(Vector3(0.,-.17,.266), Vector3(23.4,.34,2.18))
	_stone(Vector3(0.,.229,1.059), Vector3(23.4,.482,.85))
	_stone(Vector3(0.,.689,1.548), Vector3(23.4,.485,.20))
	_stone(Vector3(0.,-1.727,-2.88), Vector3(22.8,.26,1.1))
	var front := PackedVector3Array()
	var rear := PackedVector3Array()
	var landing := PackedVector3Array()
	var atelier := Models.new()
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
		elif i>0 or i < -12:
			front.append(p)
		rear.append(p+Vector3(0,.47,1.19))
	_seating(landing,atelier.library["Perch"],surface)
	_seating(front,atelier.library["RowSeat"],surface)
	_seating(rear,atelier.library["RaisedSeat"],surface)
	var frame := Shape.new()
	frame.sides = 8
	for i in range(-8,9):
		var x := i*1.35+.675
		frame.rod(Vector3(x,0,-.724), Vector3(x,.226,-.724), .021,STEEL)
		frame.rod(Vector3(x,0,-.724), Vector3(x,.038,-.724), .052,DARK)
	frame.rod(Vector3(-11.,.23,-.724), Vector3(11.,.23,-.724),.027,STEEL)
	var boundary := MeshInstance3D.new()
	boundary.mesh = frame.make()
	var rail: ShaderMaterial = surface.duplicate()
	rail.set_shader_parameter("guard",true)
	boundary.material_override = rail
	add_child(boundary)
