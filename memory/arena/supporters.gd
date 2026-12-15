extends Node3D
## Два ближайших ряда объёмны. Плечо, локоть и запястье тянутся к шарфу
## в пространстве болельщика. Один источник времени — постановка эпизода.
const Wardrobe := preload("res://memory/arena/wardrobe.gd")
const FONT := preload("res://assets/nunito.ttf")

class Fan:
	var pivot: Node3D
	var torso: MeshInstance3D
	var head: MeshInstance3D
	var arms: Array[Node3D] = []
	var scarf: Node3D
	var phase := 0.
	var activity := 0

var crowd: Array[Fan] = []
var wardrobes := []
var rng := RandomNumberGenerator.new()

func build() -> void:
	rng.seed = 20090520
	var atelier := Wardrobe.new()
	for i in Wardrobe.COATS.size():
		wardrobes.append([
			atelier.pants(i),atelier.coat(i),atelier.head(i),atelier.sleeve(i,false),
			atelier.sleeve(i,true),atelier.mitten(i),atelier.scarf(i),
		])
	for i in range(-19,20):
		# Зазор у стартового места оставляет пространство пружине камеры.
		if i >= 1 or i < -12:
			_fan(Vector3(i*.6,0,-.323), abs(i)%4, -1)
		_fan(Vector3(i*.6,.47,.843), posmod(i+1,4), -1)
		if abs(i)>1:
			_fan(Vector3(i*.60,-1.602,-3.11), 1 if abs(i)==2 else 3 if abs(i)==4 else 2, 5 if i==-2 else 0 if i==2 else -1)
	tick(.0,-1.0)

func _piece(parent: Node3D, model: Mesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = model
	parent.add_child(part)
	return part

func _fan(at: Vector3, pose: int, role: int) -> void:
	var f := Fan.new()
	var id := rng.randi_range(0,5) if role < 0 else role
	var outfit: Array = wardrobes[id]
	f.pivot = Node3D.new()
	f.pivot.position = at
	f.pivot.rotation.y = rng.randf_range(-.146,.146) if role < 0 else .058 * signf(at.x)
	f.pivot.scale.y = rng.randf_range(.917,1.055) if role < 0 else 1.025
	add_child(f.pivot)
	f.activity = pose
	f.phase = rng.randf()*TAU
	_piece(f.pivot,outfit[0])
	f.torso = _piece(f.pivot,outfit[1])
	f.head = _piece(f.pivot,outfit[2])
	for i in 2:
		f.arms.append(_piece(f.pivot,outfit[3]))
		f.arms.append(_piece(f.pivot,outfit[4]))
		f.arms.append(_piece(f.pivot,outfit[5]))
	if pose == 1:
		f.scarf = _piece(f.pivot,outfit[6])
		var label := Label3D.new()
		label.font = FONT
		label.font_size = 74
		label.text = "ШАХТЁР" if role != 0 else "ДОНЕЦК"
		label.pixel_size = .00158
		label.position.z = .020
		label.outline_size = 0
		label.modulate = Color("221e22") if id%2 else Color("ffce7e")
		f.scarf.add_child(label)
	crowd.append(f)

func _bone(node: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b-a
	var orientation := Basis(Quaternion(Vector3.UP,d.normalized()))
	orientation.y *= d.length()
	node.transform = Transform3D(orientation,a)

func _arm(f: Fan, j: int, palm: Vector3, height: float) -> void:
	var sign_x := j*2.-1.
	var shoulder := Vector3(sign_x*.198,1.4+height,0)
	var wrist := palm-Vector3.UP*.032
	var axis := wrist-shoulder
	var d := axis.normalized()
	var out := Vector3(.38*sign_x,-.63,.678)
	var bend := (out-d*out.dot(d)).normalized()
	var elbow := shoulder + axis*.51 + bend*sqrt(maxf(.003,.328*.328-axis.length_squared()*.25))
	_bone(f.arms[j*3],shoulder,elbow)
	_bone(f.arms[j*3+1],elbow,wrist)
	f.arms[j*3+2].position = wrist

func tick(clock: float, after_goal: float) -> void:
	var active := get_viewport().get_camera_3d()
	var camera_at := active.global_position if active else Vector3(0,3,-7)
	for f in crowd:
		var pos := f.pivot.position
		# При свободном вращении камеры ближайший зритель не загораживает кота.
		f.pivot.visible = absf(camera_at.x-pos.x)>.48 or absf(camera_at.z-pos.z)>.51
		if not f.pivot.visible:
			continue
		var t := clock * (3.4+f.phase*.23) + f.phase
		var wave := after_goal - 7.3 - absf(pos.x)*.084 - f.phase*.063
		var lift := smoothstep(.1,.74,wave)*(1.-smoothstep(.85,1.85,wave))
		var bounce := .013*sin(t)+.046*lift
		f.torso.position.y = bounce
		f.head.position = Vector3(0,1.447+bounce,0)
		f.head.rotation = Vector3(.11+.071*sin(t*.7), .248*sin(.65*t),.046*cos(.47*t))
		if f.scarf:
			f.scarf.position = Vector3(.071*sin(t*.51),1.977+.033*cos(t)+lift*.063,-.144+.035*cos(t*.76))
			f.scarf.rotation = Vector3(-.093,.052*sin(t),.096*sin(t*.88))
			for j in 2:
				_arm(f,j,f.scarf.transform*Vector3((j*2.-1)*.434,-.027,0),bounce)
		else:
			for j in 2:
				var s := j*2.-1.
				var target := Vector3(s*(.055+.112*(1.+cos(t*1.93))),1.465+.06*sin(t),-.386)
				if f.activity == 0 or f.activity == 3 and j == 1:
					target = Vector3(s*.236,1.826+.098*sin(t+j)+.167*lift,-.247-.058*sin(t*.5))
				_arm(f,j,target,bounce)
