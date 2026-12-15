extends Node3D
## Два ближайших ряда объёмны. Плечо, локоть и запястье тянутся к шарфу
## в пространстве болельщика. Один источник времени — постановка эпизода.
const Wardrobe := preload("res://memory/arena/wardrobe.gd")
const Loom := preload("res://memory/arena/knit.gd")

class Fan:
	var pivot: Node3D
	var torso: MeshInstance3D
	var head: MeshInstance3D
	var arms: Array[Node3D] = []
	var scarf: Node3D
	var phase := 0.
	var activity := 0

	var variant: int = -1
	var starts_seated := false
	var stall := 0
	var row := 0
	var pants: ShaderMaterial
	var anim: ShaderMaterial

var actors := preload("res://memory/arena/bleachers/actors.gd").new()
var crowd: Array[Fan] = []
var wardrobes := []
var cloth: ShaderMaterial
var fabric: Array[ShaderMaterial] = []
var rng := RandomNumberGenerator.new()

func build() -> void:
	rng.seed = 20090520
	var atelier := Wardrobe.new()
	cloth = atelier.cloth
	var loom := Loom.new()
	for i in Wardrobe.COUNT:
		var material := ShaderMaterial.new()
		fabric.append(material)
		wardrobes.append(atelier.look(i,loom.make(i,material)))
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
	var id := rng.randi_range(0,Wardrobe.COUNT-1) if role < 0 else role
	if at.z< -2.0 and absf(absf(at.x)-1.8)<.001:
		id=2 if at.x<0. else 4
	var nearby:=actors.cast(at,id,pose)
	if nearby.x>=0:
		id=nearby.x
		pose=nearby.y
	var outfit: Array = wardrobes[id]
	f.pivot = Node3D.new()
	f.pivot.position = at
	if role<0:
		f.pivot.position += Vector3(.045*sin(22.451*at.x),0,.052*sin(43.454*at.x))
	f.pivot.rotation.y = rng.randf_range(-.146,.146) if role < 0 else .058 * signf(at.x)
	f.pivot.scale = Vector3.ONE*(.93+.047*cos(42.55*at.x)) if role<0 else Vector3.ONE
	f.pivot.scale.y = rng.randf_range(.896,1.08) if role < 0 else 1.025
	add_child(f.pivot)
	f.activity = pose
	f.phase = rng.randf()*TAU
	var legs:=_piece(f.pivot,outfit[0])
	f.torso = _piece(f.pivot,outfit[1])
	f.head = _piece(f.pivot,outfit[2])
	for i in 2:
		f.arms.append(_piece(f.pivot,outfit[3]))
		f.arms.append(_piece(f.pivot,outfit[4]))
		f.arms.append(_piece(f.pivot,outfit[7 if pose==1 or (nearby.x>=0 and pose==3) else 5]))
	if pose == 1:
		f.scarf = _piece(f.pivot,outfit[6])
	if nearby.x>=0:
		actors.dress(f,id,cloth,legs)
	crowd.append(f)

func _bone(node: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b-a
	var orientation := Basis(Quaternion(Vector3.UP,d.normalized()))
	orientation.y *= d.length()
	node.transform = Transform3D(orientation,a)

func _arm(f: Fan, j: int, palm: Vector3) -> void:
	var sign_x := j*2.-1.
	var shoulder := f.torso.transform*Vector3(sign_x*.189,1.394,0)
	var wrist := palm-Vector3.UP*.047 if not f.scarf else palm - f.scarf.basis.y*.047
	var axis := wrist-shoulder
	var d := axis.normalized()
	var out := Vector3(.38*sign_x,-.63,.678)
	var bend := (out-d*out.dot(d)).normalized()
	var elbow := shoulder + axis*.51 + bend*sqrt(maxf(.003,.328*.328-axis.length_squared()*.25))
	_bone(f.arms[j*3],shoulder,elbow)
	_bone(f.arms[j*3+1],elbow,wrist)
	var glove := f.arms[j*3+2]
	glove.position = wrist
	if f.scarf:
		glove.basis = f.scarf.basis
	else:
		glove.basis = Basis(Quaternion(Vector3.UP,(wrist-elbow).normalized()))
	if j==0:
		glove.basis.x *= -1.

func tick(clock: float, after_goal: float) -> void:
	cloth.set_shader_parameter("story_time",clock)
	for item in actors.individual:
		item.set_shader_parameter("story_time",clock)
	for knit in fabric:
		knit.set_shader_parameter("story_time",clock)
	var active := get_viewport().get_camera_3d()
	var camera_at := active.global_position if active else Vector3(0,3,-7)
	for f in crowd:
		var pos := f.pivot.position
		# При свободном вращении камеры ближайший зритель не загораживает кота.
		f.pivot.visible = absf(camera_at.x-pos.x)>.48 or absf(camera_at.z-pos.z)>.51
		if not f.pivot.visible:
			continue
		if f.variant>=0:
			actors.act(f,clock,after_goal)
			continue
		var t := clock * (3.4+f.phase*.23) + f.phase
		var wave := after_goal - 7.3 - absf(pos.x)*.084 - f.phase*.063
		var lift := smoothstep(.1,.74,wave)*(1.-smoothstep(.85,1.85,wave))
		var bounce := .009*sin(t)+.031*lift
		var weight := sin(.45*t+.6*f.phase)
		var lean := .032*weight
		f.torso.rotation.z = lean
		f.torso.rotation.y = .056*sin(.42*t+f.phase)
		f.torso.scale.z = 1.+.012*sin(t*.614)
		f.torso.position.x = .032*weight
		f.torso.position.y = bounce
		f.head.position = Vector3(-.013*weight,1.46+bounce,0)
		f.head.rotation = Vector3(-.076+.067*sin(t*.7)+.147*lift, .227*sin(.47*t)+.095*sin(.13*t),.058*cos(.47*t)+lean)
		if f.scarf:
			f.scarf.position = Vector3(.059*sin(t*.51),1.997+.034*cos(t)+lift*.063,-.147+.035*cos(t*.76))
			f.scarf.rotation = Vector3(-.093,.052*sin(t),.092*sin(t*.88+f.phase))
			for j in 2:
				_arm(f,j,f.scarf.transform*Vector3((j*2.-1)*Loom.GRIP,0,0))
		else:
			for j in 2:
				var s := j*2.-1.
				var target := Vector3(s*(.047+.097*(1.+cos(t*1.93))),1.449+.069*sin(t)+.15*lift,-.386-.047*weight)
				if f.activity == 0 or f.activity == 3 and j == 1:
					target = Vector3(s*.236,1.826+.098*sin(t+j)+.167*lift,-.247-.058*sin(t*.5))
				_arm(f,j,target)
