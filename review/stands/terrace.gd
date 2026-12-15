# Geometry from e87326c. Only loaded by --review.
extends Node3D
## Литой пластик, нумерация на овальных вставках, металл каркаса и барьера.
const Shape := preload("res://memory/arena/shape.gd")
const ORANGE := Color("aa350e")
const STEEL := Color("777d85")
const DARK := Color("222434")
const CREAM := Color("f6ead3")
var floor_material := ShaderMaterial.new()

func _chair() -> ArrayMesh:
	var seat := Shape.new()
	seat.sides = 32
	seat.loft(Vector3.ZERO,[
		Vector4(.353,.002,.001,0), Vector4(.363,.22,.21,0),
		Vector4(.376,.26,.253,0), Vector4(.401,.271,.265,0),
		Vector4(.446,.276,.266,0), Vector4(.469,.269,.261,0),
		Vector4(.477,.248,.251,0), Vector4(.478,.24,.244,0),
		Vector4(.461,.207,.22,0), Vector4(.457,.13,.18,0),
		Vector4(.453,.001,.001,0)
	],ORANGE,.39)
	seat.loft(Vector3.ZERO,[
		Vector4(.41,0,0,.24), Vector4(.416,.2,.04,.24),
		Vector4(.445,.261,.05,.255), Vector4(.57,.276,.04,.267),
		Vector4(.745,.279,.039,.283), Vector4(.82,.273,.041,.302),
		Vector4(.867,.248,.042,.308), Vector4(.899,.201,.041,.316),
		Vector4(.92,.146,.039,.318), Vector4(.93,.077,.034,.318),
		Vector4(.932,0,.022,.318)
	],ORANGE,.53)
	seat.sides=12
	seat.rod(Vector3(-.25,.285,.136),Vector3(.25,.285,.136),.036,DARK,.42)
	for side: int in [-1,1]:
		var x := side*.201
		seat.rod(Vector3(x,.24,.16),Vector3(x,.51,.264),.021,STEEL)
		seat.rod(Vector3(x,.282,.15),Vector3(x,.362,-.12),.028,DARK,.45)
		seat.rod(Vector3(x,.011,.133),Vector3(x,.28,.133),.035,DARK,.36)
		seat.rod(Vector3(x,.015,.02),Vector3(x,.015,.218),.024,STEEL,.33)
		seat.rod(Vector3(x,.03,.044),Vector3(x,.047,.044),.012,STEEL)
		seat.rod(Vector3(x,.03,.207),Vector3(x,.047,.207),.012,STEEL)
		seat.orb(Vector3(x,.585,.227),Vector3(.011,.011,.007),STEEL)
	seat.sides=24
	seat.orb(Vector3(0,.808,.261),Vector3(.065,.04,.008),DARK)
	seat.orb(Vector3(0,.809,.259),Vector3(.061,.036,.008),CREAM)
	return seat.make(.38,.09)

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
	signpost.pixel_size = .00086
	signpost.font_size = 60
	signpost.outline_size = 0
	signpost.modulate = DARK
	signpost.position = p+Vector3(0,.808,.245)
	signpost.rotation_degrees = Vector3(0.,180.,0.)
	add_child(signpost)

func build() -> void:
	floor_material.shader = preload("res://memory/arena/stone.gdshader")
	_stone(Vector3(0.,-.17,.266), Vector3(23.4,.34,2.18))
	_stone(Vector3(0.,.229,1.059), Vector3(23.4,.482,.85))
	_stone(Vector3(0.,.689,1.548), Vector3(23.4,.485,.20))
	_stone(Vector3(0.,-1.727,-2.88), Vector3(22.8,.26,1.1))
	var raws := PackedVector3Array()
	for i in range(-19,20):
		if i == -9 or i >= 0 or i < -12:
			raws.append(Vector3(i*.60,0,0))
		raws.append(Vector3(i*.60,.47,1.19))
	var chairs := MultiMesh.new()
	chairs.transform_format = MultiMesh.TRANSFORM_3D
	chairs.mesh = _chair()
	chairs.instance_count = raws.size()
	for i in raws.size():
		var p := raws[i]
		chairs.set_instance_transform(i, Transform3D(Basis.IDENTITY,p))
		if p.z == 0. and p.x >= -5.41 and p.x < 1.8:
			_label_at(p,"%02d" % roundi(p.x/.6+18.0))
	var seats := MultiMeshInstance3D.new()
	seats.multimesh = chairs
	add_child(seats)
	var frame := Shape.new()
	frame.sides = 8
	for i in range(-8,9):
		var x := i*1.35+.675
		frame.rod(Vector3(x,0,-.724), Vector3(x,.226,-.724), .021,STEEL)
		frame.rod(Vector3(x,0,-.724), Vector3(x,.038,-.724), .052,DARK)
	frame.rod(Vector3(-11.,.23,-.724), Vector3(11.,.23,-.724),.027,STEEL)
	var boundary := MeshInstance3D.new()
	boundary.mesh = frame.make(.4,.52)
	add_child(boundary)
