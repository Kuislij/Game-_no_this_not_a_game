extends Node3D
## Call pose(dt, neck, chest) after animating the bones, including on idle
## frames. Both transforms are in this node's space, +Y up, -Z forward.
## Place this node at the cat's origin. Pass dt=0 when teleporting.

@export var neck_radius := Vector2(.051, .065)
@export var collar_angle := .81
@export var chest_depth := .083
@export var drop := .082
@export_range(.3, 2., .01) var size := 1.
@export var gap := .006

@onready var body: Node3D = $Body
@onready var strap: MeshInstance3D = $Strap
var _previous := Vector3.ZERO
var _velocity := Vector3.ZERO
var _swing := Vector3.ZERO
var _rate := Vector3.ZERO
var _first := true

func _ready() -> void:
	for part:MeshInstance3D in body.find_children("*","MeshInstance3D",true,false):
		var surface: StandardMaterial3D = part.mesh.surface_get_material(0)
		surface.vertex_color_use_as_albedo = true
		surface.vertex_color_is_srgb = false
		if part.name == &"Shine":
			surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		var finish := ShaderMaterial.new()
		if part.name == &"Cornea":
			finish.shader = preload("res://memory/cat/iris.gdshader")
		else:
			finish.shader = preload("res://memory/cat/brass.gdshader")
			finish.set_shader_parameter("brass",part.name == &"Metal")
			finish.set_shader_parameter("grain_map",preload("res://memory/cat/undercoat.png"))
		part.material_override = finish
	var thread := ShaderMaterial.new()
	thread.shader = preload("res://memory/cat/accessory/strap.gdshader")
	strap.material_override = thread
	strap.mesh = _ribbon()
	strap.custom_aabb = AABB(Vector3(-.6,-.3,-.75),Vector3(1.2,1.25,1.5))
	pose(0.,Transform3D(Basis.IDENTITY, Vector3(0,.281,-.179)),
		Transform3D(Basis.IDENTITY, Vector3(0,.203,-.130)))
	_first = true

func _ribbon() -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var indices := PackedInt32Array()
	for part in 3:
		var offset := vertices.size()
		var cuts := 68 if part==0 else 34
		var sides := 12 if part==0 else 8
		for i in cuts+1:
			for j in sides+1:
				var f := float(i)/cuts
				var u := float(j)/sides
				var n := Vector3(cos(u*TAU),sin(u*TAU),0.)
				vertices.append(n*.003+Vector3.BACK*(f*.12))
				normals.append(n)
				uv.append(Vector2(f,u))
				uv2.append(Vector2(part,0.))
				if i<cuts and j<sides:
					var a := offset+i*(sides+1)+j
					var b := a+sides+1
					indices.append_array(PackedInt32Array([a,b,a+1,b,b+1,a+1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _pendulum(dt:float, center:Vector3, frame:Basis) -> Vector3:
	var world := global_transform * center
	var delta := world-_previous
	_previous = world
	if _first or dt<=0. or dt>.125 or delta.length()>.28:
		_first = false
		_swing = Vector3.ZERO
		_rate = Vector3.ZERO
		_velocity = Vector3.ZERO
		return Vector3.ZERO
	# Integrate the change in suspension velocity. Constant speed alone
	# should not make a pendant float out ahead of the chest.
	var velocity := delta/dt
	_rate -= (velocity-_velocity).limit_length(2.4)*.33
	_velocity = velocity
	var remaining := dt
	while remaining>0.:
		var h := minf(.008,remaining)
		_rate += (-216.*_swing-16.*_rate)*h
		_swing = (_swing+_rate*h).limit_length(.035*size)
		remaining -= h
	var local := (global_basis*frame).inverse()*_swing / size
	return Vector3(.012*tanh(local.x/.012),.008*tanh(local.y/.014),
		-.019*tanh(maxf(0.,-local.z)/.019))*size

func pose(dt:float, neck:Transform3D, chest:Transform3D) -> void:
	var frame := chest.basis.orthonormalized()
	var collar := neck.basis.orthonormalized()
	var across := collar.x*neck_radius.x
	var back := (cos(collar_angle)*collar.z+sin(collar_angle)*collar.y)*neck_radius.y
	var rel := frame.transposed()*(neck.origin-chest.origin)
	# Reserve the depth of the rear plate, plus the small clearance needed
	# for a tilted corner. The cord cannot pull the case through the chest.
	var forward := maxf(chest_depth+gap+.012*size,-rel.z+back.dot(frame.z)+.005*size)
	var center := Vector3(rel.x*.55,rel.y-drop,-forward)
	var swing := _pendulum(dt,chest.origin+frame*center,frame)
	var tilt := Basis.from_euler(Vector3(-swing.z*9.,-swing.x*6.,swing.x*11.)/size)
	center += swing
	center.z -= size*(.033*absf(tilt.x.z)+.021*absf(tilt.y.z))
	body.transform = Transform3D(frame*tilt.scaled(Vector3.ONE*size),chest.origin+frame*center)
	# The loop centres are +/-35, 13, 0 mm from the case centre before the
	# original .908 reduction. End each cord inside the upper brass arc.
	var material := strap.material_override as ShaderMaterial
	material.set_shader_parameter("neck",neck.origin)
	material.set_shader_parameter("across",across)
	material.set_shader_parameter("back",back)
	material.set_shader_parameter("down",-frame.y)
	material.set_shader_parameter("left_lug",body.transform*Vector3(-.0324,.01525,0.))
	material.set_shader_parameter("right_lug",body.transform*Vector3(.0324,.01525,0.))
	material.set_shader_parameter("thickness",size)
