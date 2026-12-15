extends Node3D
## A skinned ballerina. The hall's clock alone drives the clip and the skirt.
const MODEL := preload("res://memory/opera/prima/Aurore.glb")
const SHADER := preload("res://memory/opera/prima/satin.gdshader")
const REST := preload("res://memory/opera/prima/pointe.gd")
const ANCHOR := Vector3(-1.155,.984,-1.47)
const TAKEOFF := 3.52
const APEX := 3.90

var rig: Skeleton3D
var player: AnimationPlayer
var fabric := ShaderMaterial.new()
var foot: int
var toe: Vector3
var release: Vector3

func build() -> void:
	var model := MODEL.instantiate()
	add_child(model)
	rig = model.find_children("*","Skeleton3D",true,false)[0]
	player = model.find_children("*","AnimationPlayer",true,false)[0]
	var body: MeshInstance3D = model.find_children("*","MeshInstance3D",true,false)[0]
	fabric.shader = SHADER
	fabric.set_shader_parameter("silk",preload("res://memory/opera/prima/satin.png"))
	body.material_override = fabric
	body.extra_cull_margin = 1.45
	foot = rig.find_bone("foot.R")
	toe = rig.get_bone_global_rest(foot).affine_inverse()*REST.TIP
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play("Snowbound")
	player.seek(TAKEOFF,true)
	release = ANCHOR - _tip()
	pose(0.)

func _tip() -> Vector3:
	return to_local(rig.to_global(rig.get_bone_global_pose(foot)*toe))

func pointe() -> Vector3:
	return rig.to_global(rig.get_bone_global_pose(foot)*toe)

func pose(seconds: float) -> void:
	var t := minf(seconds,APEX)
	player.seek(t,true)
	fabric.set_shader_parameter("beat",t)
	if t<=TAKEOFF:
		position = ANCHOR - _tip()
	else:
		var air := (t-TAKEOFF)/(APEX-TAKEOFF)
		# The centre of mass follows a parabola after the toe leaves the floor.
		position = release.lerp(Vector3(.16,release.y,-1.5),air)
		position.y += .736*air*(2.-air)
