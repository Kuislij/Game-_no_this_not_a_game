extends Node3D
## Metres, facing -Z. Independent global rig joints keep the pads planted during IK.
## The controller supplies distance travelled per second and the ballistic arc fraction.

@onready var rig: Skeleton3D = $ginger/Ginger/Skeleton3D
var joints := {}
var rest := {}
var elapsed := 0.0
var step := 0.0
var motion := 0.0
var pace := 0.0
var gallop := 0.0
var touch := 0.0
var voice := 0.0
var syllable := 0.0
var sleep := 0.0
var squash := 0.0
var previous_jump := -1.0
var camera_tilt := 0.0
var camera_velocity := 0.0
var previous_heading := 0.0
var turn := 0.0
var legs: Array[Dictionary] = []
var body_shadow: MeshInstance3D

func _contact(size:Vector2, opacity:float) -> MeshInstance3D:
	var patch := MeshInstance3D.new()
	var shape := PlaneMesh.new()
	shape.size = size
	var material := ShaderMaterial.new()
	material.shader = preload("res://memory/cat/contact.gdshader")
	material.set_shader_parameter("opacity",opacity)
	patch.mesh = shape
	patch.material_override = material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(patch)
	return patch

func _ready() -> void:
	for i in rig.get_bone_count():
		var key := String(rig.get_bone_name(i))
		joints[key] = i
		rest[key] = rig.get_bone_rest(i).origin
	for mesh: MeshInstance3D in rig.find_children("*", "MeshInstance3D"):
		var mat: StandardMaterial3D = mesh.mesh.surface_get_material(0)
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = false
		if mesh.name in [&"Coat",&"Tufts",&"Lids"]:
			var fur := ShaderMaterial.new()
			fur.shader = preload("res://memory/cat/tabby.gdshader")
			fur.set_shader_parameter("flyaway",mesh.name == &"Tufts")
			fur.set_shader_parameter("fibers",preload("res://memory/cat/undercoat.png"))
			mesh.material_override = fur
		if mesh.name in [&"Tufts", &"Silk", &"Shine"]:
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mesh.name == &"Shine":
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if mesh.name == &"Cornea":
			mat.emission_enabled = true
			mat.emission = Color("526061")
			mat.emission_energy_multiplier = .14
		if mesh.name in [&"Metal",&"Leather"]:
			var trim := ShaderMaterial.new()
			trim.shader = preload("res://memory/cat/brass.gdshader")
			trim.set_shader_parameter("brass",mesh.name == &"Metal")
			trim.set_shader_parameter("grain_map",preload("res://memory/cat/undercoat.png"))
			mesh.material_override = trim
	body_shadow = _contact(Vector2(.304,.620),.24)
	for side in [-1,1]:
		for kind in ["Front","Back"]:
			var names := []
			var points := PackedVector3Array()
			for i in 4:
				var key := "%s%d_%d" % [kind,side,i]
				names.append(key)
				points.push_back(rest[key])
			legs.append({"patch":_contact(Vector2(.108,.129),.68),"front":kind == "Front","sign":side, "name":names, "p":points,
				"l1":points[0].distance_to(points[1]), "l2":points[1].distance_to(points[2]),"floor":Vector3.ZERO})
	previous_heading = rotation.y
	pose(0,0,-1,"")

func _rotate(key:String, around:Vector3, rotation_basis:Basis, delta:Vector3) -> void:
	rig.set_bone_pose(joints[key],Transform3D(rotation_basis, around + rotation_basis * (rest[key]-around) + delta))

func _support(leg:Dictionary, pad:Vector3, dt:float, reach:float, jump:float) -> Vector3:
	# Probe below the toe pad, not the ankle. At the lip of a bench the resting
	# paw can move inboard a little before the character commits to a jump.
	var wanted := Vector3.ZERO
	var actor := get_parent() as CharacterBody3D
	if actor and actor.is_on_floor() and jump < 0 and Engine.is_in_physics_frame() and reach < .001:
		var space := get_world_3d().direct_space_state
		var point := Vector3(pad.x,0,pad.z-.017)
		for fraction in [1.0,.76,.58]:
			var sample := to_global(point*fraction)
			var query := PhysicsRayQueryParameters3D.create(sample+Vector3.UP*.067,sample-Vector3.UP*.072,1)
			var hit := space.intersect_ray(query)
			if not hit.is_empty() and hit.normal.y > .83:
				wanted = point*(fraction-1.0)
				wanted.y = hit.position.y-global_position.y
				break
	leg.floor = leg.floor.lerp(wanted,1-exp(-dt*30))
	return leg.floor

func _limb(leg:Dictionary, base:Vector3, stride:float, arc:float, jump:float,dt:float) -> void:
	var fore:bool = leg.front
	var side:int = leg.sign
	var pts:PackedVector3Array = leg.p
	var ids:Array = leg.name
	# At a walk the hind foot follows the ipsilateral forefoot. Blend into diagonal
	# pairs at a trot, then split the pairs into lead and trailing legs at speed.
	var lead := lerpf(.25,.5,smoothstep(.70,1.56,pace))
	var phase := fposmod(step+(0.0 if fore else lead) + (0.0 if side < 0 else .5-.375*gallop),1)
	var stance := lerpf(.625,.47,smoothstep(.66,1.45,pace))-.182*gallop
	var swing := clampf((phase-stance)/(1.0-stance),0,1)
	var u := minf(1,phase/stance)-smoothstep(0,1,swing)
	var travel := stride*stance*(u-.5)*motion
	var lift := pow(maxf(0.0,sin(PI*swing)),1.6)*motion
	var reach := touch if fore and side == 1 else 0.0
	var joint := pts[0]+base+Vector3(.003,.002,-.031)*reach
	joint.z += travel*(.35 if fore else .18)
	joint.y += (.009*lift-.019*absf(2*u-1)*motion if fore else -.006*lift)
	joint.x += side*(lift*.004+.002*reach)
	var pad := pts[3]+Vector3(0,lift*(.046+.024*gallop),travel)
	pad += _support(leg,pad,dt,reach,jump)*(1-arc)
	var landing := smoothstep(.44,.94,jump)
	if fore:
		pad += Vector3(.022,.162,-.157)*reach
		pad += Vector3(.012*side,.091-.056*landing,-.054-.087*landing)*arc
	else:
		pad += Vector3(.014*side,.045+.063*landing,.138-.184*landing)*arc
	var patch:MeshInstance3D = leg.patch
	patch.visible = jump<0 and reach < .18
	if patch.visible:
		patch.position = Vector3(pad.x,leg.floor.y+.002,pad.z-.018)
		patch.scale = Vector3.ONE*(1+.34*lift)
		patch.material_override.set_shader_parameter("opacity",.68-.59*lift)
	# Lift the carpus on the recovery stroke. Bend the hock in the opposite direction.
	var wrist := pad+(pts[2]-pts[3])
	wrist.z += travel*(-.19 if fore else -.21) + (.020*lift if fore else -.012*lift)
	if fore:
		wrist += arc*Vector3(0,.01,.024)
		wrist += reach*Vector3(0,-.042,.035)
	else:
		wrist += arc*Vector3(0,-.018,-.024)
	var down := wrist-joint
	var dist := maxf(.001, down.length())
	var axis := down/dist
	var pole := Vector3.BACK if fore else Vector3.FORWARD
	var bend := (pole-axis*pole.dot(axis)).normalized()
	var a := clampf((leg.l1*leg.l1-leg.l2*leg.l2+dist*dist)*.5/dist,.2*dist,.8*dist)
	var height := sqrt(maxf(.00012,leg.l1*leg.l1-a*a))
	var elbow := joint+a*axis+bend*height
	var points := [joint,elbow,wrist,pad]
	for i in 3:
		var old_dir := (pts[i+1]-pts[i]).normalized()
		var new_dir:Vector3 = (points[i+1]-points[i]).normalized()
		rig.set_bone_pose(joints[ids[i]],Transform3D(Basis(Quaternion(old_dir,new_dir)),points[i]))
	var flex := -.55*lift*(1.0-swing)-.68*arc-.22*reach
	rig.set_bone_pose(joints[ids[3]],Transform3D(Basis(Vector3.RIGHT,flex),pad))

func pose(dt:float, speed:float, jump:float, action:String) -> void:
	elapsed += dt
	var t := elapsed
	var arc := sin(PI*clampf(jump,0,1))
	body_shadow.visible = jump<0
	body_shadow.position.y = maxf(.001,-global_position.y+.001 if absf(global_position.y)<.01 else .001)
	if previous_jump >= 0 and jump < 0:
		squash = 1.0
		camera_velocity += 2.8
	previous_jump = jump
	squash = maxf(0,squash-dt*4.8)
	var impact := sin(squash*PI)
	touch = move_toward(touch,float(action=="touch"),dt*3.1)
	syllable = syllable+dt if action=="meow" else 0.0
	var vowel := sin(PI*clampf(syllable/.76,0,1))
	voice = move_toward(voice,pow(maxf(0,vowel),.56),dt*8.6)
	sleep = move_toward(sleep,float(action=="sleep"),dt*3.7)
	turn = lerpf(turn,clampf(angle_difference(previous_heading,rotation.y),-.25,.25),1-exp(-dt*12))
	previous_heading = rotation.y
	pace = lerpf(pace,minf(speed,4.0),1-exp(-dt*21))
	gallop = smoothstep(1.7,3.2,pace)
	motion = move_toward(motion,smoothstep(.035,.48,pace)*(1-arc),dt*8.6)
	var stride := .375+.165*smoothstep(.1,1.38,pace)+.39*gallop
	step = fposmod(step+dt*speed/stride,1.0)
	var beat := step*TAU
	var side := sin(beat)*motion
	var sway := cos(beat*2)*motion
	var breath := sin(t*2.9)*(1-motion)
	var pitch := sin(jump*TAU)*.33*arc
	var hind := Vector3(-side*.006,.004*sway-.009*motion-.030*impact-.142*pitch,.005*side)
	var chest := Vector3(side*.005-.014*touch,.006*sway+.002*breath-.007*motion-.050*impact+.144*pitch,.001-.008*touch)
	hind.y += .017*gallop*sin(beat)
	chest.y -= .022*gallop*sin(beat)
	var mid := chest.lerp(hind,.51)+Vector3(-.004*side,.008*motion+.018*arc+.011*gallop*cos(beat+.47),0)
	_rotate("Pelvis",rest.Pelvis,Basis.from_euler(Vector3(pitch,-.07*side,-.06*side)),hind)
	_rotate("Chest",rest.Chest,Basis.from_euler(Vector3(pitch,.06*side,.055*side)),chest)
	_rotate("Spine",rest.Spine,Basis.from_euler(Vector3(pitch,.032*side,.04*side)),mid)
	for leg in legs:
		_limb(leg,chest if leg.front else hind,stride,arc,jump,dt)
	var neck_offset := chest+Vector3(0,pitch*.047,-.009*motion)
	var head_offset := neck_offset+Vector3(.003*side,.003*breath-.002*sway-.022*motion-.017*sleep+.04*pitch,-.018*motion)
	var head_rot := Basis.from_euler(Vector3(.028*breath+.107*voice+.078*touch-.112*sleep+.5*pitch,
		.18*sin(.98*t)*sin(.49*t)*(1-motion)+turn*.56-.03*side,.045*sin(t*1.77)-turn*.35))
	_rotate("Neck",rest.Neck,Basis.IDENTITY.slerp(head_rot,.55),neck_offset)
	_rotate("Head",rest.Head,head_rot,head_offset)
	var jaw_pivot:Vector3 = rest.Jaw
	_rotate("Jaw",jaw_pivot,head_rot*Basis(Vector3.RIGHT,-.38*voice),head_offset+(head_rot* (jaw_pivot-rest.Head) - (jaw_pivot-rest.Head)))
	var blink := 1.0-smoothstep(.018,.115,absf(fposmod(t,4.11)-2.89))
	for s in [-1,1]:
		var twitch := exp(-18.0*pow(fposmod(t+s*.17,4.6)-1.4,2))*sin(18*t)
		var pinna := Basis.from_euler(Vector3(-.21*twitch-.16*motion-.14*arc+.06*breath,
			s*(.18*twitch+.1*sin(t*1.9+s)),s*.087*twitch))
		var whisker := Basis.from_euler(Vector3(-.054*voice+.021*breath,s*(.092*motion-.12*touch+.04*sin(t*4.2)),.036*s*sway))
		var lid := Basis.from_scale(Vector3(1,maxf(.035,1-maxf(blink,sleep)),1))
		for pair in [["Pinna",pinna],["Bristle",whisker],["Lid",lid]]:
			var key:String = pair[0]+str(s)
			var p:Vector3 = rest[key]
			rig.set_bone_pose(joints[key],Transform3D(head_rot*pair[1],rest.Head+head_rot*(p-rest.Head)+head_offset))
	var tail_pos:Vector3 = rest.Tip0+hind
	for i in 15:
		var v := i/14.0
		var sway_angle := -.20+.26*sin(t*2.33-4*v)+.28*sin(t*1.3-2*v)+.19*motion*sin(beat-v*4)-turn*1.9
		var curl := lerpf(-.19,.73,smoothstep(.04,.54,v))+.79*smoothstep(.66,1.0,v)+.16*sin(t*1.6-v*2.8)
		curl -= .65*motion*v+.35*arc+.178*impact
		var direction := Vector3(sway_angle,sin(curl),cos(curl)).normalized()
		var basis := Basis(Quaternion(Vector3.BACK,direction))
		rig.set_bone_pose(joints["Tip"+str(i)],Transform3D(basis,tail_pos))
		tail_pos += direction*.023
	# Damped pendulum for the lens; semi-implicit substeps keep long frames stable.
	var target := .055*motion+.026*breath+.24*arc+.043*sway
	var remaining := minf(dt,.10)
	while remaining>0.0:
		var h := minf(remaining,.008)
		camera_velocity += (185*(target-camera_tilt)-12*camera_velocity)*h
		camera_tilt += camera_velocity*h
		remaining -= h
	var swing := Basis.from_euler(Vector3(camera_tilt,.046*side,.077*side-.2*turn))
	var anchor := Vector3(0,.271,-.204)
	_rotate("Bellows",anchor,swing,neck_offset+Vector3(.005*side,0,-.009*motion-.023*arc))

