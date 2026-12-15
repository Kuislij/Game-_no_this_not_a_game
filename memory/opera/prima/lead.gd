extends Node3D
## Five fitted HM08 dancers. Only the episode clock may advance their poses.
const MODELS := [
	preload("res://memory/opera/prima/Aurore.glb"),
	preload("res://memory/opera/prima/Corps1.glb"),
	preload("res://memory/opera/prima/Corps2.glb"),
	preload("res://memory/opera/prima/Corps3.glb"),
	preload("res://memory/opera/prima/Corps4.glb")]
const SHADER := preload("res://memory/opera/prima/satin.gdshader")
const SILK := preload("res://memory/opera/prima/satin.png")
const REST := preload("res://memory/opera/prima/pointe.gd")
const ANCHOR := Vector3(-1.155,.984,-1.47)
const TAKEOFF := 3.52
const APEX := 3.90
# Bridge the final extension of the loaded leg to the jeté.
const PUSH := 3.46
const CLEAR := 3.60
const RISE := .708
# Stagger the pairs in depth so all five lines read from the off-axis balcony.
const PLACES := [ANCHOR,Vector3(2.05,.984,-2.61),Vector3(-2.69,.984,-2.61),
	Vector3(3.83,.984,-3.69),Vector3(-4.59,.984,-3.69)]
const HEIGHT := [1.,.971,.985,.956,.964]

var rig: Skeleton3D
var player: AnimationPlayer
var fabric := ShaderMaterial.new()
var layers: Array[ShaderMaterial] = []
var foot: int
var other: int
var toe: Vector3
var shoe: Vector3
var release: Vector3
var compression: Vector3
var drive: Vector3
var role := 0
var hips: Array[int] = []
var knees: Array[int] = []

func build(part := 0) -> void:
	role = part
	var model: Node3D = MODELS[part].instantiate()
	add_child(model)
	model.scale *= HEIGHT[part]
	rig = model.find_children("*","Skeleton3D",true,false)[0]
	player = model.find_children("*","AnimationPlayer",true,false)[0]
	var body: MeshInstance3D = model.find_children("*","MeshInstance3D",true,false)[0]
	fabric.shader = SHADER
	layers.append(fabric)
	if body.mesh.get_surface_count()>1:
		var veil := ShaderMaterial.new()
		veil.shader = preload("res://memory/opera/prima/tulle.gdshader")
		layers.append(veil)
	for n in layers.size():
		layers[n].set_shader_parameter("silk",SILK)
		body.set_surface_override_material(n,layers[n])
	body.extra_cull_margin = 1.48
	body.lod_bias = 1.7 if role==0 else .97
	foot = rig.find_bone("foot.L" if part in [2,4] else "foot.R")
	other = rig.find_bone("foot.R" if part in [2,4] else "foot.L")
	# The platform is below the ankle in the en pointe bind pose.
	var delta := REST.TIP-rig.get_bone_global_rest(rig.find_bone("foot.R")).origin
	toe = rig.get_bone_global_rest(foot).basis.inverse()*delta
	shoe = rig.get_bone_global_rest(other).basis.inverse()*delta
	for suffix in [".L",".R"]:
		hips.append(rig.find_bone("upperleg01"+suffix))
		knees.append(rig.find_bone("lowerleg01"+suffix))
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play("Snowbound")
	if role==0:
		player.seek(PUSH-1./120.,true)
		var behind := ANCHOR - to_local(pointe())
		player.seek(PUSH,true)
		compression = ANCHOR - to_local(pointe())
		drive = (compression-behind)*120.
		player.seek(TAKEOFF,true)
		release = ANCHOR - to_local(pointe())
	pose(0.)

func pointe() -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(foot)*toe)

func free_toe() -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(other)*shoe)

func _thigh(i: int) -> Vector3:
	return rig.get_bone_global_pose(knees[i]).origin-rig.get_bone_global_pose(hips[i]).origin

func _flight(t: float) -> Vector3:
	var air := (t-TAKEOFF)/(APEX-TAKEOFF)
	return release.lerp(Vector3(.16,release.y,-1.5),air)+Vector3.UP*(RISE*air*(2.-air))

func _face(index: int, from: Vector3, to: Vector3) -> void:
	var basis_now := rig.get_bone_global_pose(index).basis
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(index)).basis
	var turn := Basis(Quaternion(from.normalized(),to.normalized()))
	rig.set_bone_pose_rotation(index,(parent.inverse()*turn*basis_now).orthonormalized().get_rotation_quaternion())

func _push(t: float) -> void:
	# Match position and velocity at both ends. Baking a planted leg alone
	# made the pelvis slow down immediately before the jump.
	var duration := CLEAR-PUSH
	var u := clampf((t-PUSH)/duration,0.,1.)
	var velocity := Vector3(.16-release.x,2.*RISE*(APEX-CLEAR)/(APEX-TAKEOFF),-1.5-release.z)/(APEX-TAKEOFF)
	var target := compression.lerp(_flight(CLEAR),smoothstep(0.,1.,u))
	target += duration*u*(1.-u)*((1.-u)*drive-u*velocity)
	# The arms and leading leg rise before the pelvis. Keep weight in
	# the plié through release. Both derivatives vanish at the endpoints.
	var load_curve:=4.*u*(1.-u)
	target.y-=.062*load_curve*load_curve
	# Solve the supporting chain in rig space. Follow the existing plane
	# of the knee and the authored pitch of the satin platform.
	var hip := rig.get_bone_global_pose(hips[1]).origin
	var knee := rig.get_bone_global_pose(knees[1]).origin
	var ankle := rig.get_bone_global_pose(foot)
	var delta := rig.global_basis.inverse()*global_basis*(position-target)
	var unload := maxf(.0,(t-TAKEOFF)/(CLEAR-TAKEOFF))
	var end := ankle.origin+delta*exp(-3.8*unload)*(1.-smoothstep(.0,1.,unload))
	var axis := (end-hip).normalized()
	var pole := (knee-hip).slide(axis).normalized()
	var upper2 := hip.distance_squared_to(knee)
	var lower2 := knee.distance_squared_to(ankle.origin)
	var dist := hip.distance_to(end)
	var along := (upper2+dist*dist-lower2)/(2.*dist)
	var bend := hip+axis*along+pole*sqrt(maxf(.0,upper2-along*along))
	_face(hips[1],knee-hip,bend-hip)
	_face(knees[1],rig.get_bone_global_pose(foot).origin-bend,end-bend)
	var parent := rig.get_bone_global_pose(rig.get_bone_parent(foot)).basis
	rig.set_bone_pose_rotation(foot,(parent.inverse()*ankle.basis).orthonormalized().get_rotation_quaternion())
	position=target

func pose(seconds: float) -> void:
	var t := minf(seconds,APEX)
	player.seek(t,true)
	var lift := 0.
	var spin := 0.
	if role==0:
		spin = 6.35*smoothstep(.30,.87,t)*(1.-smoothstep(1.34,1.81,t))
		lift = -.53*smoothstep(3.2,3.54,t)+1.53*smoothstep(3.52,3.9,t)
	if role!=0 or t<=TAKEOFF:
		position = PLACES[role] - to_local(pointe())
	else:
		# The root travels independently of the trailing leg after release.
		position = _flight(t)
	if role==0 and t>PUSH and t<CLEAR:
		_push(t)
	var centre := (rig.get_bone_global_pose(hips[0]).origin + rig.get_bone_global_pose(hips[1]).origin)*.5
	var left := _thigh(0)
	var right := _thigh(1)
	# The loose tulle lags behind the stitched trim at takeoff, then
	# rebounds. Both passes stay on the episode clock when it freezes.
	var lag := smoothstep(3.43,3.54,t)*(1.-smoothstep(3.54,3.68,t))
	var settle := smoothstep(3.56,3.70,t)*(1.-smoothstep(3.70,3.87,t))
	for textile in layers:
		var motion := lift
		if role==0 and textile!=fabric:
			motion += -.32*lag+.18*settle
		textile.set_shader_parameter("hips",centre)
		textile.set_shader_parameter("beat",t)
		textile.set_shader_parameter("spin",spin)
		textile.set_shader_parameter("lift",motion)
		textile.set_shader_parameter("thigh_l",left)
		textile.set_shader_parameter("thigh_r",right)
