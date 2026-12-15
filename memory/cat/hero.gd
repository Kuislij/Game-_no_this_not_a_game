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
var crouch := 0.0
var squash := 0.0
var previous_jump := -1.0
var camera_tilt := 0.0
var camera_velocity := 0.0
var previous_heading := 0.0
var turn := 0.0
var gaze := Vector2.ZERO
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
			var glass := ShaderMaterial.new()
			glass.shader = preload("res://memory/cat/iris.gdshader")
			mesh.material_override = glass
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
			legs.append({"key":kind+str(side)+"_","patch":_contact(Vector2(.108,.129),.68),"front":kind == "Front","sign":side, "name":names, "p":points,
				"l1":points[0].distance_to(points[1]), "l2":points[1].distance_to(points[2]),"floor":Vector3.ZERO,
				"fixed":false, "anchor":Vector3.ZERO, "shift":Vector3.ZERO,
				"last":points[3], "settle":-1., "moving":false, "from":points[3],
				"phase":0., "cycle":.386, "stance":.62})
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

func _plant(leg:Dictionary, target:Vector3, swing:float, moving:bool, dt:float) -> Vector3:
	# Anchor at touchdown in world space. A changing stride and a curved path
	# otherwise drag a pad along the snow even when the average speed is exact.
	var heel:Vector3 = leg.p[3]
	if moving:
		leg.settle = -1.
		if swing<=.00001:
			if leg.fixed:
				var correction:Vector3 = to_local(leg.anchor)-target
				correction.y = 0.
				correction.x = clampf(correction.x,-.022,.022)
				correction.z = clampf(correction.z,-.154,.154)
				leg.shift = correction
				target += correction
				target.z = clampf(target.z,heel.z-.168,heel.z+.168)
			else:
				leg.shift = Vector3.ZERO
			leg.anchor = to_global(target)
			leg.fixed = true
		else:
			target += leg.shift*(1.-smoothstep(.0,.62,swing))
			leg.fixed = false
	else:
		# Finish an airborne swing first. Reposition the remaining support pair
		# with a small independent step, so the final stop never skates.
		if leg.moving:
			leg.from = leg.last
			leg.settle = 0.
		leg.fixed = false
		leg.shift = Vector3.ZERO
		if leg.settle>=0.:
			leg.settle += dt
			var start:Vector3 = leg.from
			var distance := start.distance_to(heel)
			var delay := .0 if start.y>heel.y+.002 else .085
			var u := smoothstep(delay,delay+.094+distance*.44,leg.settle)
			target = start.lerp(heel,u)
			target.y += minf(.035,distance*.36)*sin(PI*u)
		else:
			target = heel
	leg.last = target
	leg.moving = moving
	return target

func _limb(leg:Dictionary, base:Vector3, stride:float, arc:float, jump:float,dt:float,speed:float) -> void:
	var fore:bool = leg.front
	var side:int = leg.sign
	var pts:PackedVector3Array = leg.p
	var ids:Array = leg.name
	# A walking hind paw lands near the departing front paw. Cross into
	# diagonal support at a trot, then split the pairs for a transverse gallop.
	var lead := lerpf(.266,.50,smoothstep(.70,1.52,pace))
	var phase := fposmod(step+(0.0 if fore else lead) + (0.0 if side < 0 else .5-.38*gallop),1)
	var stance := lerpf(.623,.46,smoothstep(.62,1.38,pace))-.182*gallop
	# Change cadence during recovery only. In particular, switching from
	# diagonal support to a gallop must not prolong an already planted stride.
	if speed>.02 and leg.moving:
		var advance:float = dt*speed/leg.cycle
		var candidate:float = leg.phase+advance
		if leg.phase>leg.stance:
			var error := angle_difference(candidate*TAU,phase*TAU)/TAU
			candidate += clampf(error*(1.-exp(-dt*29.)),-.62*advance,.62*advance)
		if candidate<1.:
			stride = leg.cycle
			stance = leg.stance
		phase = fposmod(candidate,1.)
	if speed>.02 and phase<stance and not leg.fixed and motion<.999:
		phase = lerpf(stance*.5,phase,motion)
	leg.cycle = stride
	leg.stance = stance
	leg.phase = phase
	var swing := clampf((phase-stance)/(1.0-stance),0,1)
	# C1 loop. Keep the stance derivative equal to +speed, then briefly
	# overshoot on both ends of the airborne recovery, like a real foot.
	var travel := stride*(phase-.5*stance-smoothstep(0,1,swing))*motion
	var lift := pow(maxf(0.0,sin(PI*swing)),1.54)*motion
	var reach := touch if fore and side == 1 else 0.0
	var pad := pts[3]+Vector3(side*.006*lift,lift*(.047+.030*gallop),travel)
	if jump<0 and crouch<.01 and touch<.0005:
		if get_parent() is CharacterBody3D:
			pad = _plant(leg,pad,swing,speed>.02,dt)
			travel = pad.z-pts[3].z
			lift = clampf((pad.y-pts[3].y)/(.047+.03*gallop),0.,1.)
		else:
			leg.moving = speed>.02
	else:
		if jump<0 and crouch>.01:
			var u := smoothstep(.0,.94,crouch)
			pad = leg.last.lerp(pts[3],u)
			pad.y += .025*sin(PI*u)*smoothstep(.02,.14,leg.last.distance_to(pts[3]))
			travel = pad.z-pts[3].z
			lift = clampf((pad.y-pts[3].y)/.047,0.,1.)
		leg.fixed = false
		leg.moving = false
		leg.settle = -1.
		leg.shift = Vector3.ZERO
	var joint := pts[0]+base+Vector3(.003,.002,-.033)*reach
	joint.z += travel*(.35 if fore else .20)
	joint.y += (.009 if fore else -.004)*lift-.011*minf(1,absf(travel/.109))
	joint.x += side*(lift*.004+.002*reach)
	pad += _support(leg,pad,dt,reach,jump)*(1-arc)
	# The forepaws fold, then extend towards the landing. The hind legs kick
	# off, stream back during flight and recover underneath the pelvis.
	var time := clampf(jump+side*.033*arc,0,1)
	var landing := smoothstep(.19,.62,time)
	if fore:
		pad += Vector3(.022,.162,-.153)*reach
		pad += Vector3(side*.009,.140-.105*landing,-.010-.150*landing)*arc
		joint.z -= .039*arc
	else:
		var drive := sin(PI*smoothstep(0,.68,time))
		var recover := sin(PI*smoothstep(.47,1.,time))
		pad += Vector3(.012*side*arc,.059*drive+.094*recover,.178*drive-.084*recover)
		joint.z += .031*drive-.017*recover
	var patch:MeshInstance3D = leg.patch
	patch.visible = jump<0 and reach < .18
	if patch.visible:
		patch.position = Vector3(pad.x,leg.floor.y+.002,pad.z-.018)
		patch.scale = Vector3.ONE*(1+.34*lift)
		patch.material_override.set_shader_parameter("opacity",.68-.59*lift)
	# Rotate the entire metacarpus/metatarsus around the pad. Keeping the
	# heel offset constant would make the stance look plantigrade.
	var extension := pad.z-pts[3].z
	var angle := .147-5.8*extension+.72*lift if fore else .386-8.5*extension+.24*lift
	angle += .81*reach + arc*(1.10-1.02*landing if fore else -.21)
	angle = clampf(angle,-1.23,1.64)
	var heel := Vector2(pts[2].y-pts[3].y,pts[2].z-pts[3].z).length()
	var wrist := pad+Vector3(pts[2].x-pts[3].x,cos(angle)*heel,sin(angle)*heel)
	var down := wrist-joint
	var dist := maxf(.001, down.length())
	var axis := down/dist
	# A final few millimetres of scapular glide keep the long bones inextensible.
	# A smooth reach limit avoids snapping when the limb approaches straight.
	var limit := sqrt(leg.l1*leg.l1-.00028)+sqrt(leg.l2*leg.l2-.00028)
	var extra := dist-limit
	var glide := .5*(extra+sqrt(extra*extra+.000064))
	joint += axis*glide
	dist -= glide
	var pole := Vector3.BACK if fore else Vector3.FORWARD
	var bend := (pole-axis*pole.dot(axis)).normalized()
	var a := clampf((leg.l1*leg.l1-leg.l2*leg.l2+dist*dist)*.5/dist,.2*dist,.8*dist)
	var height := sqrt(maxf(.00014,leg.l1*leg.l1-a*a))
	var elbow := joint+a*axis+bend*height
	var points := [joint,elbow,wrist,pad]
	var last := Basis.IDENTITY
	for i in 3:
		var old_dir := (pts[i+1]-pts[i]).normalized()
		var new_dir:Vector3 = (points[i+1]-points[i]).normalized()
		var orient := Basis(Quaternion(old_dir,new_dir))
		rig.set_bone_pose(joints[ids[i]],Transform3D(orient,points[i]))
		if i == 0:
			rig.set_bone_pose(joints[leg.key+"blade"],Transform3D(last.slerp(orient,.48),joint))
		else:
			rig.set_bone_pose(joints[leg.key+"fold"+str(i)],Transform3D(last.slerp(orient,.5),points[i]))
		last = orient
	var flex := (-.88+1.26*swing)*lift-.13*reach
	flex -= (1.09-.97*landing if fore else .71)*arc
	rig.set_bone_pose(joints[ids[3]],Transform3D(Basis(Vector3.RIGHT,flex),pad))

func pose(dt:float, speed:float, jump:float, action:String) -> void:
	elapsed += dt
	var t := elapsed
	var arc := sin(PI*clampf(jump,0,1))
	body_shadow.visible = jump<0
	body_shadow.position.y = .001 - minf(0,global_position.y) if absf(global_position.y)<.01 else .001
	if previous_jump >= 0 and jump < 0:
		squash = 1.0
		camera_velocity += 2.8
	previous_jump = jump
	crouch = move_toward(crouch,float(action=="crouch"),dt*(9.2 if jump<0 else 13.0))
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
	gallop = smoothstep(1.63,3.10,pace)
	motion = move_toward(motion,smoothstep(.022,.40,pace)*(1-smoothstep(.0,.24,jump))*(1-crouch),dt*8.6)
	var stride := .386+.132*smoothstep(.1,1.38,pace)+.39*gallop
	step = fposmod(step+dt*speed/stride,1.0)
	var beat := step*TAU
	var side := sin(beat)*motion
	var sway := cos(beat*2)*motion
	var breath := sin(t*2.9)*(1-motion)
	var pitch := sin(jump*TAU)*.41*arc
	var reach := cos(beat+.30)*gallop*motion
	var bow := sin(beat+.30)*gallop*motion
	var hind := Vector3(-side*.006,.004*sway-.010*motion-.030*impact-.142*pitch,.005*side)
	var chest := Vector3(side*.005-.014*touch,.006*sway+.002*breath-.007*motion-.050*impact+.144*pitch,.001-.008*touch)
	hind += Vector3(0,.018*bow-.057*crouch,.019*reach-.022*crouch)
	chest += Vector3(0,-.021*bow-.054*crouch,-.019*reach+.013*crouch)
	var mid := chest.lerp(hind,.51)+Vector3(-.004*side,.008*motion+.008*arc-.022*reach+.018*crouch,0)
	_rotate("Pelvis",rest.Pelvis,Basis.from_euler(Vector3(pitch-.14*reach,-.07*side,-.06*side)),hind)
	_rotate("Chest",rest.Chest,Basis.from_euler(Vector3(pitch+.13*reach,.06*side,.055*side)),chest)
	_rotate("Spine",rest.Spine,Basis.from_euler(Vector3(pitch,.032*side,.04*side)),mid)
	for leg in legs:
		_limb(leg,chest if leg.front else hind,stride,arc,jump,dt,speed)
	var neck_offset := chest+Vector3(0,pitch*.047-.008*motion,-.009*motion)
	var head_offset := neck_offset+Vector3(.003*side,.003*breath-.004*sway-.017*motion-.017*sleep+.04*pitch+.016*bow-.013*gallop,-.018*motion)
	var listening := smoothstep(.5,.91,sin(t*1.35+.3))*(1-motion)*(1-sleep)
	var head_rot := Basis.from_euler(Vector3(.036*listening+.028*breath+.107*voice+.078*touch-.112*sleep+.48*pitch-.026*motion,
		.18*sin(.98*t)*sin(.49*t)*(1-motion)+turn*.56-.03*side,.032*sin(t*1.77)+.069*listening-turn*.35))
	_rotate("Neck",rest.Neck,Basis.IDENTITY.slerp(head_rot,.55),neck_offset)
	_rotate("Head",rest.Head,head_rot,head_offset)
	var jaw_pivot:Vector3 = rest.Jaw
	_rotate("Jaw",jaw_pivot,head_rot*Basis(Vector3.RIGHT,-.31*voice),head_offset+(head_rot* (jaw_pivot-rest.Head) - (jaw_pivot-rest.Head)))
	# Short saccades precede head turns. The dark corneal border stays put.
	var glance := Vector2(.00091*tanh(4.*sin(2.42*t))*(1-motion)-.0051*turn,
		.00062*listening+.00054*touch-.00042*motion+.00061*voice)
	gaze = gaze.lerp(glance,1-exp(-dt*17.))
	var eyelids := fposmod(t,11.67)
	var blink := 1.0-smoothstep(.017,.13,absf(eyelids-2.89))
	blink = maxf(blink,1.-smoothstep(.023,.16,absf(eyelids-7.15)))
	blink = maxf(blink,.61*(1.-smoothstep(.02,.115,absf(eyelids-7.52))))
	blink = maxf(blink,.12*voice+.06*listening)
	for s in [-1,1]:
		var twitch := exp(-18.0*pow(fposmod(t+s*.17,4.6)-1.4,2))*sin(18*t)
		var pinna := Basis.from_euler(Vector3(-.21*twitch+.06*motion+.25*gallop+.36*arc+.06*breath,
			s*(.18*twitch+.1*sin(t*1.9+s)),s*.087*twitch))
		var whisker := Basis.from_euler(Vector3(-.054*voice+.021*breath,s*(.092*motion-.12*touch+.04*sin(t*4.2)),.036*s*sway))
		var lid := Basis.from_scale(Vector3(1,maxf(.002,1-maxf(blink,sleep)),1))
		for pair in [["Pinna",pinna],["Bristle",whisker],["Lid",lid]]:
			var key:String = pair[0]+str(s)
			var p:Vector3 = rest[key]
			rig.set_bone_pose(joints[key],Transform3D(head_rot*pair[1],rest.Head+head_rot*(p-rest.Head)+head_offset))
		var pupil := "Pupil"+str(s)
		var drift := Vector3(gaze.x,gaze.y,.49*gaze.x*s)
		var eyelid:Vector3 = rest["Lid"+str(s)]
		var center:Vector3 = eyelid + lid*(rest[pupil]-eyelid+drift)
		var pupil_at:Vector3 = rest.Head + head_rot*(center-rest.Head)+head_offset
		var iris := Basis.from_scale(Vector3(1.+.068*voice-.045*motion,1.,1.))
		rig.set_bone_pose(joints[pupil],Transform3D(head_rot*lid*iris,pupil_at))
	var tail_pos:Vector3 = rest.Tip0+hind
	for i in 15:
		var v := i/14.0
		var sway_angle := -.20+.26*sin(t*2.33-4*v)+.28*sin(t*1.3-2*v)+.19*motion*sin(beat-v*4)-turn*1.9
		var curl := lerpf(-.19,.73,smoothstep(.04,.54,v))+.79*smoothstep(.66,1.0,v)+.16*sin(t*1.6-v*2.8)
		curl -= .78*motion*v+.49*arc+.178*impact+.24*gallop*v+.18*crouch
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
