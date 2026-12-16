extends RefCounted
## Ember's fitted mesh and the four native cycles share the GLB skeleton.
const DEFAULT := preload("res://memory/cat/tabby/locomotion.scn")
# Metres/second measured from planted toes in the unscaled clips.
const SPEEDS := [0.37, 0.55, 1.98, 3.28]
# Phase of the right forefoot landing. WALK and TROT start on different feet.
const LANDING := [0.78, 0.77, 0.0, 0.86]
const FORWARD := Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT) # GLB +X -> game -Z

var weight := 0.0
var rig: Skeleton3D
var player: AnimationPlayer
var _axes := FORWARD
var _gaits: Dictionary[int, String] = {}
var _override := ""
var _slot := -1
var _parts: Array[MeshInstance3D] = []
var _cord: MeshInstance3D
var _controls := PackedInt32Array()
var _rest: Array[Transform3D] = []
var _output: Array[Transform3D] = []
var _ember := false
var _written := false
var _sample: Array[Transform3D] = []
var _from: Array[Transform3D] = []
var _fade := 1.0

func load_file(host: Node3D, path: String, requested_clip: String) -> String:
	var source: Node3D
	if path.is_empty():
		source = DEFAULT.instantiate()
	else:
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		var result := document.append_from_file(path, state)
		if result == OK and state.get_skins().is_empty():
			state = GLTFState.new()
			state.import_as_skeleton_bones = true
			result = document.append_from_file(path, state)
		if result != OK:
			return "Cannot read %s (%s)." % [path, error_string(result)]
		source = document.generate_scene(state, 60, false, false)
		if not source:
			return "The GLB did not produce a 3D scene."
		for mesh in source.find_children("*", "MeshInstance3D", true, false):
			mesh.free()
	var error := _prepare(host, source, requested_clip)
	if not error.is_empty():
		source.free()
		return error
	host.add_child(source)
	if not path.is_empty() and not _ember and _override.is_empty():
		preload("res://memory/cat/tabby/smooth_gait.gd").bake(rig,player)
	for part in _parts:
		part.skeleton = part.get_path_to(rig)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# Missing tracks must return to rest after a crossfade, not hold the old clip.
	player.deterministic = true
	if not path.is_empty():
		print("Cat animation clips: ", ", ".join(player.get_animation_list()))
	if not _override.is_empty():
		print("Cat animation preview: ", _override)
	return ""

func _prepare(host, source: Node3D, requested_clip: String) -> String:
	var players := source.find_children("*", "AnimationPlayer", true, false)
	var rigs := source.find_children("*", "Skeleton3D", true, false)
	if players.is_empty() or rigs.is_empty():
		return "Expected a skeleton with animation tracks."
	player = players[0]
	rig = rigs[0]
	var first := ""
	for clip_name in player.get_animation_list():
		var anim := player.get_animation(clip_name)
		if clip_name.get_file().nocasecmp_to("RESET") == 0 or anim.length <= 0.01:
			continue
		var drives_rig := false
		for i in anim.get_track_count():
			var path := anim.track_get_path(i)
			if path.get_subname_count() == 1 and player.get_node(player.root_node).get_node_or_null(NodePath(path.get_concatenated_names())) == rig:
				drives_rig = true
				break
		if not drives_rig:
			continue
		if first.is_empty():
			first = clip_name
		anim.loop_mode = Animation.LOOP_LINEAR
		if clip_name.nocasecmp_to(requested_clip) == 0:
			_override = clip_name
		var tokens := clip_name.to_lower().replace("-", "_").replace(" ", "_").split("_", false)
		if "walk" in tokens:
			_gaits[0 if "slow" in tokens else 1] = clip_name
		elif "trot" in tokens or "jog" in tokens:
			_gaits[2] = clip_name
		elif "run" in tokens or "gallop" in tokens or "sprint" in tokens:
			_gaits[3] = clip_name
	if not requested_clip.is_empty() and _override.is_empty():
		return "Clip %s was not found. Available: %s." % [requested_clip, player.get_animation_list()]
	if _gaits.is_empty() and _override.is_empty():
		if first.is_empty():
			return "No animation tracks on this skeleton."
		_override = first
	_ember = rig.find_bone("Sacrum") >= 0
	if _ember:
		for key in host.index:
			if rig.find_bone(key) < 0:
				return "Missing Ember joint %s." % key
		_axes = Basis.IDENTITY
	else:
		var template: Node
		var fitted := rig
		if not rig.has_node("Coat"):
			# External clips must use the exact same inverse bind matrices.
			template = DEFAULT.instantiate()
			fitted = template.find_child("Skeleton3D", true, false) as Skeleton3D
			if not _compatible(fitted):
				template.free()
				return "This GLB does not match the fitted Cat-Locomotion skeleton."
		for name_ in ["Coat", "Fringe", "Vibrissae", "Cord"]:
			var part := host.rig.get_node(NodePath(name_)) as MeshInstance3D
			var mesh := fitted.get_node(NodePath(name_)) as MeshInstance3D
			part.mesh = mesh.mesh
			part.skin = mesh.skin
			if name_ == "Cord":
				_cord = part
				part.skin = mesh.skin.duplicate()
			_parts.append(part)
		if template:
			template.free()
		for mesh in rig.find_children("*", "MeshInstance3D", true, false):
			mesh.free()
	_map_controls(host)
	return ""

func _compatible(fitted: Skeleton3D) -> bool:
	if fitted.get_bone_count() != rig.get_bone_count():
		return false
	for i in rig.get_bone_count():
		if rig.get_bone_name(i) != fitted.get_bone_name(i) or rig.get_bone_parent(i) != fitted.get_bone_parent(i):
			return false
		if not rig.get_bone_rest(i).is_equal_approx(fitted.get_bone_rest(i)):
			return false
	return true

func _map_controls(cat):
	# Idle, interactions and jumps are not part of the GLB. Transfer only
	# their *motion* to the new rest pose. Helpers follow their parent.
	var keys := {"root":"Body", "Hip":"Sacrum", "chest_01":"Ribs", "chest_02":"Brisket",
		"neck_01":"Neck", "neck_02":"Atlas", "head":"Head", "jaw_JNT":"Jaw"}
	for i in 8:
		keys["Spine_"+str(i+1)] = ["Sacrum","Waist","Waist","Spine","Spine","Ribs","Ribs","Brisket"][i]
	for i in 17:
		keys["Tail_"+str(i+1)] = "Tail"+str(roundi(i*19./16.))
	for suffix in [".R", ".L"]:
		var fore := "_r" if suffix==".R" else "_l"
		var hind := "Right_" if suffix==".R" else "Left_"
		var chain := {"clavicle":"Blade","shoulder":"Arm","elbow":"Radius","wrist":"Wrist","hand":"Forepaw","fingerbase":"Foretoe"}
		for k in chain:
			keys[k+fore] = chain[k]+suffix
		keys[hind+"Thigh"] = "Thigh"+suffix
		keys[hind+"Knee"] = "Tibia"+suffix
		keys[hind+"Ankle"] = "Heel"+suffix
		keys[hind+"ToeBase"] = "Hindpaw"+suffix
		keys["ear_01"+fore+"_JNT"] = "Ear"+suffix
		keys["whiskerMain_01"+fore+"_bn"] = "Fan"+suffix
	for i in rig.get_bone_count():
		var key := String(rig.get_bone_name(i))
		var parent := rig.get_bone_parent(i)
		var control: int = _controls[parent] if parent>=0 else cat.index.Body
		if _ember:
			control = cat.index.get(key, control)
		elif keys.has(key):
			control = cat.index[keys[key]]
		_controls.append(control)
		_rest.append(Transform3D(_axes, Vector3.ZERO) * rig.get_bone_global_rest(i))
	_sample.resize(_controls.size())
	_output.resize(_controls.size())

func advance(dt: float, speed: float, ground: bool):
	if dt <= 0.0:
		weight = 0.0
		_slot = -1
		_fade = 1.0
		player.stop()
		return
	var moving := ground and speed > 0.06
	# Give the raised idle tail time to settle. Crouch must finish blending
	# within the controller's 110 ms anticipation before a jump.
	weight = move_toward(weight, 1.0 if moving else 0.0, dt / (0.16 if ground else 0.10))
	_fade = minf(1.0, _fade + dt / 0.08)
	if not moving:
		if weight == 0.0:
			_slot = -1
			_fade = 1.0
		return
	if _written:
		rig.reset_bone_poses()
		_written = false
	var wanted := 0 if speed < 0.46 else (1 if speed < 1.05 else (2 if speed < 2.65 else 3))
	# Don't restart a crossfade when collision or steering nudges speed
	# back and forth across a gait boundary.
	if _slot >= 0 and absi(wanted-_slot) == 1:
		var boundary: float = [.46,1.05,2.65][mini(_slot,wanted)]
		if absf(speed-boundary) < .045:
			wanted = _slot
	var slot := wanted
	if _override.is_empty() and not _gaits.has(wanted):
		for candidate in _gaits:
			if not _gaits.has(slot) or absf(SPEEDS[candidate] - speed) < absf(SPEEDS[slot] - speed):
				slot = candidate
	var clip: String = _override if not _override.is_empty() else _gaits[slot]
	if _slot < 0 or player.current_animation != clip:
		var phase := 0.0
		if _slot >= 0:
			phase = fposmod(player.current_animation_position / player.current_animation_length + LANDING[slot] - LANDING[_slot], 1.0)
			# Blending local joint angles pushes the pads through the floor.
			# Crossfade the final model-space transforms for the first 80 ms.
			_from = _sample.duplicate()
			_fade = 0.0
		rig.reset_bone_poses()
		player.play(clip, 0.0)
		player.seek(phase * player.current_animation_length, true)
		_slot = slot
	# A pinned clip is a reference preview at the exact authored speed.
	player.advance(dt if not _override.is_empty() else dt * speed / SPEEDS[slot])
	for i in _sample.size():
		var pose := rig.get_bone_global_pose(i)
		if _fade < 1.0:
			pose = _from[i].interpolate_with(pose, smoothstep(0.0, 1.0, _fade))
		_sample[i] = pose

func apply_pose(cat, posture := Callable()):
	if _ember:
		for i in _controls.size():
			var j := _controls[i]
			var authored := Transform3D(cat.correction, Vector3.ZERO) * _sample[i]
			cat.pose_now[j] = cat.pose_now[j].interpolate_with(authored, weight)
		return
	var frame := Transform3D(cat.correction * _axes, Vector3.UP * (cat.surface_level + 0.0015) * weight)
	for part in _parts:
		part.transform = frame
	# At full weight the native clip gives us the base pose directly.
	# Crossfades and procedural poses need an explicit blend before steering.
	if weight < 1.0 or _fade < 1.0:
		var back := Transform3D(frame.basis.transposed(), Vector3.ZERO)
		var blend := smoothstep(0.0, 1.0, weight)
		for i in _controls.size():
			var j := _controls[i]
			var pose: Transform3D = back * cat.pose_now[j] * cat.rest[j].inverse() * _rest[i]
			if weight > 0.0:
				pose = pose.interpolate_with(_sample[i], blend) if weight < 1.0 else _sample[i]
			_output[i] = pose
			var parent := rig.get_bone_parent(i)
			if parent >= 0:
				pose = _output[parent].affine_inverse() * pose
			rig.set_bone_pose(i, pose)
		_written = true
	# The collar, the eye shader and the camera case must see the final pose.
	if posture.is_valid():
		posture.call()
	elif weight>0. and cat.corner.apply(rig,cat.global_transform*frame,weight):
		_written=true
	_accessories(cat,frame)

func _joint(frame: Transform3D, key: String) -> Transform3D:
	var i := rig.find_bone(key)
	return frame * rig.get_bone_global_pose(i) * _rest[i].affine_inverse()

func _accessories(cat,frame: Transform3D):
	# The case and cord are separate props authored on Ember's control rig.
	# These transforms never influence coat vertices.
	var chest := _joint(frame,"chest_02")
	var skull := _joint(frame,"head")
	var collar := chest.translated_local(Vector3(0,-.022,.031))
	cat.torso = Transform3D(cat.correction.transposed(),Vector3.ZERO) * collar
	for key in ["Brisket","Neck","Arm.L","Arm.R"]:
		cat.pose_now[cat.index[key]] = collar * cat.rest[cat.index[key]]
	cat.coat.set_shader_parameter("head_axes",cat.global_basis*skull.basis)
	var head: Transform3D = skull * cat.rest[cat.index.Head]
	head.origin = skull * _rest[rig.find_bone("head")].origin
	cat.pose_now[cat.index.Head] = head
	if weight == 0.0:
		return
	for paw in cat.legs:
		var joint: String
		if paw.front:
			joint = "fingerbase_r" if paw.side>0 else "fingerbase_l"
		else:
			joint = "Right_ToeBase" if paw.side>0 else "Left_ToeBase"
		var pad: Vector3 = frame * rig.get_bone_global_pose(rig.find_bone(joint)).origin
		paw.lift = pad.y - paw.rest[3].y
		paw.shadow(cat,cat.correction.transposed()*pad,cat.airborne)

func attach_case(cat):
	if not _cord:
		return
	var i: int = cat.index.Finder
	var case_motion: Transform3D = cat.pose_now[i] * cat.rest[i].inverse()
	# Undo the cord endpoint rest offset in fit_cat.py. Joint 0 on this
	# private skin carries the camera's suspension without editing the rig.
	var to_control := Transform3D(FORWARD, Vector3(0,.022,-.031))
	_cord.skin.set_bind_pose(0, rig.get_bone_global_pose(0).affine_inverse() * _cord.transform.affine_inverse() * case_motion * to_control)
