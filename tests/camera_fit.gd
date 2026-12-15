extends SceneTree
## godot --headless --script res://tests/camera_fit.gd [-- --fps=30 --detail]
## --raw runs Maggie.glb's walk with an independent trial harness. The regular
## test drives the in-game cat and measures the case in its actual body space.
## Skin triangles are sampled near the housing and lens, without the fur cards.

var actor := CharacterBody3D.new()
var cat:Node3D
var rig:Skeleton3D
var camera:Node3D
var player:AnimationPlayer
var raw := false
var verbose := false
var fps := 30
var step := .002
var joints := PackedInt32Array()
var inverse:Array[Transform3D] = []
var matrices:Array[Transform3D] = []
var vertices := PackedVector3Array()
var weights := PackedFloat32Array()
var slots := PackedInt32Array()
var indices := PackedInt32Array()
var points := PackedVector3Array()
var chin := PackedByteArray()
var best := [1.,1.]
var closest := [Vector3.ZERO,Vector3.ZERO]
var origin := [Vector3.ZERO,Vector3.ZERO]
var worst := [-1,-1]
var frame := 0
var count := 0
var overall := 1.
var speed := 0.
var dt := 0.
var real_scale := 1.
var launch := Vector3.ZERO
var approach := Vector3.ZERO
var duration := 0.
var jumps := 0
var base_depth := 0.
var arc_depth := 0.

func _initialize() -> void:
	study.call_deferred()

func setup() -> bool:
	root.add_child(actor)
	raw = "--raw" in OS.get_cmdline_user_args()
	verbose = "--detail" in OS.get_cmdline_user_args()
	if not raw:
		var hero := load("res://memory/cat/hero.tscn") as PackedScene
		if not hero: return false
		cat = hero.instantiate()
		if not ("camera" in cat):
			cat.free()
			return false
	if raw:
		cat = load("res://memory/cat/Maggie.glb").instantiate()
		actor.add_child(cat)
		rig = cat.find_children("*","Skeleton3D",true,false)[0]
		camera = load("res://memory/cat/accessory/camera.tscn").instantiate()
		cat.add_child(camera)
		player = cat.find_children("*","AnimationPlayer",true,false)[0]
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		player.play("walk")
	else:
		actor.add_child(cat)
		rig = cat.rig
		camera = cat.camera
	if not camera or not rig or not ("body" in camera):
		return false
	for option in OS.get_cmdline_user_args():
		if option.begins_with("--fps="): fps = clampi(int(option.get_slice("=",1)),8,144)
		if option.begins_with("--step="): step = clampf(float(option.get_slice("=",1))*.001,.0005,.008)
		if option.begins_with("--drop="): camera.drop = float(option.get_slice("=",1))*.001
		if option.begins_with("--depth="): camera.chest_depth = float(option.get_slice("=",1))*.001
		if option.begins_with("--arc="): arc_depth = float(option.get_slice("=",1))*.001
		if option.begins_with("--size="): camera.size = float(option.get_slice("=",1))
	base_depth = camera.chest_depth
	dt = 1./fps
	var body_mesh:MeshInstance3D
	for mesh:MeshInstance3D in cat.find_children("*","MeshInstance3D",true,false):
		if mesh.name==&"FurSkin" or (mesh.mesh and mesh.mesh.surface_get_material(0) and
			mesh.mesh.surface_get_material(0).resource_name=="FurSkin"):
			body_mesh = mesh
			break
	if not body_mesh or not body_mesh.skin:
		return false
	var arrays := body_mesh.mesh.surface_get_arrays(0)
	for slot in body_mesh.skin.get_bind_count():
		var bone := body_mesh.skin.get_bind_bone(slot)
		if bone<0: bone = rig.find_bone(body_mesh.skin.get_bind_name(slot))
		if bone<0: return false
		joints.append(bone)
		inverse.append(body_mesh.skin.get_bind_pose(slot))
		matrices.append(Transform3D.IDENTITY)
	vertices = arrays[Mesh.ARRAY_VERTEX]
	weights = arrays[Mesh.ARRAY_WEIGHTS]
	slots = arrays[Mesh.ARRAY_BONES]
	indices = arrays[Mesh.ARRAY_INDEX]
	points.resize(vertices.size())
	for p in vertices:
		chin.append(int(p.z<-.246 and p.y>.205))
	print("Raw walk" if raw else "Hero poses"," | ",vertices.size()," FurSkin points, ",
		indices.size()/3," triangles, ",joints.size()," binds, ",fps," Hz, local step ",step*1000.," mm")
	return not indices.is_empty() and not vertices.is_empty() and weights.size()==slots.size()

func advance(mode:String) -> void:
	if raw:
		player.seek(frame*dt,true)
		var n := rig.get_bone_global_pose(rig.find_bone("DEF-spine.005")).origin
		var c := rig.get_bone_global_pose(rig.find_bone("DEF-spine.004")).origin
		camera.pose(dt,Transform3D(Basis.IDENTITY,n+Vector3(0,-.013,.018)),
			Transform3D(Basis.IDENTITY,c+Vector3(0,-.068,.022)))
		return
	var t := frame*dt
	var action := ""
	var jump := -1.
	var desired := 0.
	match mode:
		"walk": desired = .87
		"trot": desired = 1.35
		"sprint","approach": desired = 3.4
		"turn":
			desired = 1.35
			cat.rotation.y += dt*(7. if t<.51 else -8.)
		"crouch":
			speed = 0.
			action = "crouch"
		"jump_up","jump_down":
			# Match player.gd's ballistic arc, including forward acceleration
			# and the abrupt change in vertical velocity on impact.
			jump = minf(.99999,(frame+1)*dt/duration)
			var h := .28+.46*absf(approach.y)
			actor.position = launch+approach*smoothstep(0.,1.,jump)+Vector3.UP*(4.*h*jump*(1.-jump))
		"land":
			actor.position = launch+approach
			if t<.24: action = "land"
		"touch","meow","sleep":
			if t<.82: action = mode
	speed = move_toward(speed,desired,dt*(10 if desired>speed else 15))
	actor.position += Vector3.FORWARD.rotated(Vector3.UP,cat.rotation.y)*speed*dt
	if arc_depth!=0.:
		camera.chest_depth = base_depth + arc_depth*sin(PI*clampf(jump,0.,1.))
	cat.pose(dt,speed,jump,action)

func skin() -> void:
	var model_to_case:Transform3D = camera.body.global_transform.affine_inverse()*rig.global_transform
	real_scale = camera.body.global_basis.x.length()
	for slot in joints.size():
		matrices[slot] = model_to_case*rig.get_bone_global_pose(joints[slot])*inverse[slot]
	var stride := weights.size()/vertices.size()
	for i in vertices.size():
		var p := Vector3.ZERO
		for j in range(i*stride,(i+1)*stride):
			if weights[j]>0.:
				p += (matrices[slots[j]]*vertices[i])*weights[j]
		points[i] = p

func probe(p:Vector3, area:int) -> void:
	# SDF of a conservative bevelled case, its top dials, and the protruding
	# objective. Positive distance is free space, negative lies inside.
	var q := p.abs()-Vector3(.028,.0165,.0085)
	var shell := q.max(Vector3.ZERO).length()+minf(maxf(q.x,maxf(q.y,q.z)),0.)-.0037
	var lens := Vector2(Vector2(p.x,p.y+.0009).length()-.0167,absf(p.z+.0174)-.0077)
	var dial := Vector2(Vector2(absf(p.x)-.0218,p.z-.0009).length()-.005,absf(p.y-.0191)-.0028)
	var score := minf(shell,minf(lens.max(Vector2.ZERO).length()+minf(0.,maxf(lens.x,lens.y)),
		dial.max(Vector2.ZERO).length()+minf(0.,maxf(dial.x,dial.y))))*real_scale
	if score<best[area]:
		best[area] = score
		closest[area] = p
		origin[area] = actor.to_local(camera.body.global_position)
		worst[area] = frame
	overall = minf(overall,score)

func measure() -> void:
	skin()
	for i in points.size():
		probe(points[i],chin[i])
	for j in range(0,indices.size(),3):
		var id := indices[j]
		var a := points[id]
		var b := points[indices[j+1]]
		var c := points[indices[j+2]]
		var lo := a.min(b).min(c)
		var hi := a.max(b).max(c)
		if lo.x>.043 or lo.y>.034 or lo.z>.023 or hi.x<-.043 or hi.y<-.034 or hi.z<-.036:
			continue
		var cuts := clampi(ceili(maxf(a.distance_to(b),maxf(b.distance_to(c),c.distance_to(a)))/step),1,64)
		for u in cuts:
			for v in range(cuts-u+1):
				if u==0 and (v==0 or v==cuts):
					continue
				probe(a+((b-a)*u+(c-a)*v)/cuts,chin[id])
	count += 1

func study() -> void:
	if not setup():
		push_error("Missing or invalid FurSkin, skeleton bind, animation player or camera")
		quit(2)
		return
	var modes := ["raw_walk"] if raw else ["idle","walk","trot","sprint","turn","stop",
		"crouch","jump_up","land","approach","crouch","jump_down","land","touch","meow","sleep"]
	for mode in modes:
		best = [1.,1.]
		worst = [-1,-1]
		var samples := fps
		match mode:
			"jump_up","jump_down":
				launch = actor.position
				var step_to := Vector3(0,.54,-.92) if mode=="jump_up" else Vector3(0,-.54,-1.26)
				approach = step_to.rotated(Vector3.UP,cat.rotation.y)
				duration = .38+approach.length()*.16
				samples = ceili(duration*fps)-1
				jumps += 1
			"crouch": samples = ceili(.11*fps)
			"land","approach","stop": samples = ceili(.49*fps)
		for i in samples:
			frame = i
			advance(mode)
			measure()
		var result:String = mode+str(jumps) if mode=="land" else mode
		for area in 2:
			result += " | %s %+.2f mm @%.3fs" % ["chin" if area else "chest",best[area]*1000.,worst[area]*dt]
			if verbose or best[area]<0.:
				result += " (case center %s, contact in case %s)" % [str(origin[area]),str(closest[area])]
		print(result)
	print("%d frames, peak penetration %.3f mm, closest signed clearance %.3f mm" % [count,maxf(0.,-overall*1000.),overall*1000.])
	if overall<0.:
		print("Try --drop=mm for the chin, --depth=mm for the chest or --size=factor. --arc=mm adds clearance in flight. --step=0.5 refines contacts.")
	actor.queue_free()
	await process_frame
	quit(1 if overall<0. or overall>=1. or (not raw and jumps!=2) else 0)
