extends RefCounted
## Bake a centred filter into the loop. No per-frame damping or phase lag.
## Each profile sets neighbour weight, maximum displacement (m) and angle (rad).
const SHOULDER := Vector3(.42, .0055, .080)
const LIMB := Vector3(.24, .0028, .045)
const BODY := Vector3(.22, .0014, .024)
const TAIL := Vector3(.23, .0030, .046)
const LOCK := Vector3.ZERO

static func _profile(key: String) -> Vector3:
	if key.begins_with("clavicle") or key.begins_with("shoulder"):
		return SHOULDER
	if key.begins_with("elbow") or key.ends_with("_Thigh") or key.ends_with("_Knee"):
		return LIMB
	if key.begins_with("Tail_"):
		return TAIL
	if key in ["Hip","chest_01","chest_02","neck_01","neck_02","head"] or (key.begins_with("Spine_") and key.substr(6).is_valid_int()):
		return BODY
	# Compensate for the changed parent in local space at the wrist and ankle.
	# Everything below these joints keeps its authored contact trajectory.
	if key.begins_with("wrist_") or key.ends_with("_Ankle"):
		return LOCK
	return Vector3.INF

static func _smooth(prev: Transform3D, current: Transform3D, next: Transform3D, profile: Vector3) -> Transform3D:
	if profile == LOCK:
		return current
	var middle := prev.interpolate_with(next, .5)
	var change := (middle.origin-current.origin)*profile.x
	var q := current.basis.get_rotation_quaternion()
	var target := middle.basis.get_rotation_quaternion()
	var amount := minf(profile.x, profile.z/maxf(.00001, q.angle_to(target)))
	return Transform3D(Basis(q.slerp(target,amount)),current.origin+change.limit_length(profile.y))

static func bake(rig: Skeleton3D, player: AnimationPlayer):
	var root := player.get_node(player.root_node)
	var prefix := String(root.get_path_to(rig)) + ":"
	var profiles := {}
	for i in rig.get_bone_count():
		var profile := _profile(rig.get_bone_name(i))
		if profile != Vector3.INF:
			profiles[i] = profile
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.deterministic = true
	for clip in player.get_animation_list():
		if clip not in ["WALK_SLOW","WALK","TROT","RUN"]:
			continue
		var anim := player.get_animation(clip)
		# Subdivide the changing local rotations, especially on the gallop.
		# Otherwise the wrist can stray between two exact contact keys.
		var step := 4 if clip == "RUN" or clip == "TROT" else 2
		var count := roundi(anim.length * 60.) * step
		if count < 3 * step:
			continue
		var frames := []
		rig.reset_bone_poses()
		player.play(clip,0.)
		for frame in count:
			player.seek(anim.length*frame/count,true)
			var pose: Array[Transform3D] = []
			for i in rig.get_bone_count():
				pose.append(rig.get_bone_global_pose(i))
			frames.append(pose)
		player.stop()
		# Work in skeleton space first so filtering a parent doesn't compound
		# the correction at the end of a long chain such as the tail.
		var filtered := []
		for frame in count:
			var pose: Array[Transform3D] = frames[frame].duplicate()
			for i in profiles:
				pose[i] = _smooth(frames[frame-step][i],pose[i],frames[(frame+step)%count][i],profiles[i])
			filtered.append(pose)
		for i in profiles:
			var path := NodePath(prefix+String(rig.get_bone_name(i)))
			for type in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D]:
				var old := anim.find_track(path,type)
				if old >= 0:
					anim.remove_track(old)
			var pos := anim.add_track(Animation.TYPE_POSITION_3D)
			var rot := anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(pos,path)
			anim.track_set_path(rot,path)
			var parent := rig.get_bone_parent(i)
			for k in count+1:
				var pose: Array = filtered[k%count]
				var local: Transform3D = pose[parent].affine_inverse()*pose[i]
				var t := anim.length*k/count
				anim.position_track_insert_key(pos,t,local.origin)
				anim.rotation_track_insert_key(rot,t,local.basis.get_rotation_quaternion())
	rig.reset_bone_poses()
