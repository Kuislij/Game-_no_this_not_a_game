extends Node3D
## Два ближайших ряда объёмны. Плечо, локоть и запястье тянутся к шарфу
## в пространстве болельщика. Один источник времени — постановка эпизода.
const Terrace := preload("res://memory/arena/terrace.gd")
const Wardrobe := preload("res://memory/arena/wardrobe.gd")
const Loom := preload("res://memory/arena/knit.gd")

const SECOND := preload("res://memory/arena/bleachers/second.glb")

class Row:
	var instances := MultiMesh.new()
	var capacity := 0
	var used := 0

class Fan:
	var pivot: Node3D
	var torso: Node3D
	var head: Node3D
	var rows: Array[Row] = []
	var parts: Array[Node3D] = []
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
var racks := {}
var batches := {}
var cloth: ShaderMaterial
var fabric: Array[ShaderMaterial] = []
var rng := RandomNumberGenerator.new()

func build() -> void:
	rng.seed = 20090520
	var atelier := Wardrobe.new()
	cloth = atelier.cloth
	var distant := SECOND.instantiate()
	for child in distant.get_children():
		if child is MeshInstance3D:
			racks[str(child.name)]=child.mesh
	distant.free()
	var loom := Loom.new()
	for i in Wardrobe.COUNT:
		var material := ShaderMaterial.new()
		fabric.append(material)
		wardrobes.append(atelier.look(i,loom.make(i,material)))
	for i in range(-19,20):
		if i >= 1 or i < Terrace.FIRST_DETAIL:
			_fan(Vector3(i*.6,0,Terrace.ROW_Z-.323), abs(i)%4, -1)
		_fan(Vector3(i*.6,.47,Terrace.ROW_Z+.843), posmod(i+1,4), -1)
		if abs(i)>1:
			_fan(Vector3(i*.60,-1.602,-3.11), 1 if abs(i)==2 else 3 if abs(i)==4 else 2, 5 if i==-2 else 0 if i==2 else -1)
	# Добавляем новых зрителей последними, чтобы случайный выбор одежды
	# и жестов сохранился для тех, кто попадает в кадр после гола.
	for i in range(Terrace.FIRST_DETAIL,1):
		_fan(Vector3(i*.6,0,Terrace.ROW_Z-.367),0,-1)
	for row: Row in batches.values():
		row.instances.instance_count = row.capacity
	racks.clear()
	tick(.0,-1.0)

func _piece(parent: Node3D, model: Mesh) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = model
	parent.add_child(part)
	return part

# Joint pivots retain the same animated transforms. The secondary rows share a
# single geometry submission per style and garment instead of one per limb.
func _joint(f: Fan, model: Mesh, textile: ShaderMaterial, shadow := false) -> Node3D:
	var joint := Node3D.new()
	f.pivot.add_child(joint)
	if not batches.has(model):
		var batch := Row.new()
		batch.instances.transform_format = MultiMesh.TRANSFORM_3D
		batch.instances.mesh = model
		var shared := MultiMeshInstance3D.new()
		shared.multimesh = batch.instances
		shared.material_override = textile
		if not shadow:
			shared.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shared)
		batches[model] = batch
	var row: Row = batches[model]
	row.capacity += 1
	f.rows.append(row)
	f.parts.append(joint)
	return joint

func _secondary(f: Fan, id: int, pose: int) -> void:
	var suffix := str(id)
	_joint(f,racks["Legs"+suffix],cloth,true)
	f.torso = _joint(f,racks["Coat"+suffix],cloth,true)
	f.head = _joint(f,racks["Face"+suffix],cloth)
	for i in 2:
		f.arms.append(_joint(f,racks["Arm"+suffix],cloth))
		f.arms.append(_joint(f,racks["Cuff"+suffix],cloth))
		f.arms.append(_joint(f,racks[("Grip" if pose==1 else "Palm")+suffix],cloth))
	if pose==1:
		f.scarf = _joint(f,wardrobes[id][6],fabric[id])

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
	if nearby.x<0:
		_secondary(f,id,pose)
		crowd.append(f)
		return
	var legs:=_piece(f.pivot,outfit[0])
	f.torso = _piece(f.pivot,outfit[1])
	f.head = _piece(f.pivot,outfit[2])
	for i in 2:
		f.arms.append(_piece(f.pivot,outfit[3]))
		f.arms.append(_piece(f.pivot,outfit[4]))
		f.arms.append(_piece(f.pivot,outfit[7 if pose==1 or pose==3 else 5]))
	if pose == 1:
		f.scarf = _piece(f.pivot,outfit[6])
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
	if not f.scarf:
		axis = axis.limit_length(.646)
		wrist = shoulder+axis
	var d := axis.normalized()
	var out := Vector3(.75*sign_x,-.74,.139).lerp(Vector3(.76*sign_x,-.11,.434),smoothstep(-.19,.41,axis.y))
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

func _within(frustum: Array[Plane], center: Vector3) -> bool:
	# Margin includes an extended scarf and the shadow from the upper row.
	for plane in frustum:
		if plane.distance_to(center) > 2.45:
			return false
	return true

func tick(clock: float, after_goal: float) -> void:
	cloth.set_shader_parameter("story_time",clock)
	actors.lower.set_shader_parameter("story_time",clock)
	actors.contact.set_shader_parameter("story_time",clock)
	for item in actors.individual:
		item.set_shader_parameter("story_time",clock)
	for knit in fabric:
		knit.set_shader_parameter("story_time",clock)
	var active := get_viewport().get_camera_3d()
	var camera_at := active.global_position if active else Vector3(0,3,-7)
	var planes: Array[Plane] = []
	if active: planes = active.get_frustum()
	for row: Row in batches.values():
		row.used = 0
	for f in crowd:
		var pos := f.pivot.position
		# Камера останавливается перед коленями сидящих, их скрывать не нужно.
		f.pivot.visible = f.starts_seated or absf(camera_at.x-pos.x)>.48 or absf(camera_at.z-pos.z)>.51
		if not f.pivot.visible:
			continue
		if f.variant>=0:
			actors.act(f,clock,after_goal,camera_at.x)
			continue
		if not _within(planes,pos+Vector3.UP):
			continue
		var t := clock * (3.4+f.phase*.23) + f.phase
		var wave := after_goal - 7.3 - absf(pos.x)*.084 - f.phase*.063
		var lift := smoothstep(.1,.74,wave)*(1.-smoothstep(.85,1.85,wave))
		# The back rows follow the whistle seat by seat, then join the wave.
		var beat := after_goal-actors.WHISTLE-.089-.032*absf(pos.x)-.27*(1.+cos(f.phase))
		var rise := smoothstep(.0,.694+.142*cos(2.*f.phase),beat)
		var pulse := smoothstep(.09,.49,beat)*(1.-smoothstep(.59,1.14,beat))
		var bounce := .009*sin(t)+.031*lift+.022*pulse
		var weight := sin(.45*t+.6*f.phase)
		var lean := .032*weight
		f.torso.rotation.z = lean
		f.torso.rotation.y = .056*sin(.42*t+f.phase)
		f.torso.scale.z = 1.+.012*sin(t*.614)
		f.torso.position.x = .032*weight
		f.torso.position.y = bounce
		f.head.position = Vector3(-.013*weight,1.46+bounce,0)
		f.head.rotation = Vector3(-.128+.067*sin(t*.7)+.114*lift+.094*rise+.1*pulse, .227*sin(.47*t)+.095*sin(.13*t),.058*cos(.47*t)+lean)
		if f.scarf:
			var z := lerpf(-.381,-.154,rise)-.135*sin(PI*rise)
			var y := lerpf(1.283,1.928,rise)+.032*cos(t)+lift*.057+.043*pulse
			f.scarf.position = Vector3(.05*sin(t*.51),y,z+.031*cos(t*.76))
			f.scarf.rotation = Vector3(-.093,.052*sin(t),.072*sin(t*.88+f.phase))
			for j in 2:
				var side:=2.*j-1.
				var shoulder:=f.torso.transform*Vector3(.189*side,1.394,0)
				var arm:=f.scarf.transform*Vector3(side*Loom.GRIP,-.047,.0)-shoulder
				var reach:=sqrt(maxf(.0,.646*.646-arm.x*arm.x-arm.z*arm.z))
				f.scarf.position.y-=maxf(.0,arm.y-reach)
			for j in 2:
				_arm(f,j,f.scarf.transform*Vector3((j*2.-1)*Loom.GRIP,0,0))
		else:
			for j in 2:
				var s := j*2.-1.
				var clap := smoothstep(.04,.93,.5+.5*cos(t*1.93+.491*sin(t*.46)))
				var target := Vector3(s*(.047+.19*clap),1.246+.212*rise+.069*sin(t)+.13*lift,-.386-.047*weight)
				if f.activity != 2:
					var progress := rise-.39*rise*(1.-rise) if j==0 else rise
					if f.activity==3 and j==0:progress*=.39
					var low := Vector3(.121*s,1.166+.05*sin(.716*t+j),-.319)
					var high := Vector3(s*.236,1.826+.098*sin(t+j)+.152*lift+.097*pulse,-.227-.058*sin(t*.5))
					target=low.lerp(high,progress)+Vector3(.074*s,.0,-.124)*sin(PI*progress)
				_arm(f,j,target)
		var base := f.pivot.transform
		for i in f.rows.size():
			var row := f.rows[i]
			row.instances.set_instance_transform(row.used,base*f.parts[i].transform)
			row.used += 1
	for row: Row in batches.values():
		row.instances.visible_instance_count = row.used
	actors.embrace(clock,after_goal)
