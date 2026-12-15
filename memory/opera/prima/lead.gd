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
		player.seek(TAKEOFF,true)
		release = ANCHOR - to_local(pointe())
	pose(0.)

func pointe() -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(foot)*toe)

func free_toe() -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(other)*shoe)

func _thigh(i: int) -> Vector3:
	return rig.get_bone_global_pose(knees[i]).origin-rig.get_bone_global_pose(hips[i]).origin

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
		var air := (t-TAKEOFF)/(APEX-TAKEOFF)
		position = release.lerp(Vector3(.16,release.y,-1.5),air)
		position.y += .708*air*(2.-air)
	var centre := (rig.get_bone_global_pose(hips[0]).origin + rig.get_bone_global_pose(hips[1]).origin)*.5
	var left := _thigh(0)
	var right := _thigh(1)
	for textile in layers:
		textile.set_shader_parameter("hips",centre)
		textile.set_shader_parameter("beat",t)
		textile.set_shader_parameter("spin",spin)
		textile.set_shader_parameter("lift",lift)
		textile.set_shader_parameter("thigh_l",left)
		textile.set_shader_parameter("thigh_r",right)
