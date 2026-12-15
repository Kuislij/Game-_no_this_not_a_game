extends SceneTree
# Standard playback, a neutral inspection pass and two repeatable rehearsal lenses.
const HALL = preload("res://memory/opera/hall.gd")
const TIMES := [0.,.17,.32,.5,.75,.9,1.08,1.35,1.72,1.96,2.24,2.56,2.91,3.16,3.27,3.37,3.45,3.52,3.59,3.67,3.76,3.90]
var args := OS.get_cmdline_user_args()
var lens := Camera3D.new()
var dest: String
var hall
var solo
var failures := 0
var matte := StandardMaterial3D.new()
var neutral := Environment.new()

func _initialize(): start.call_deferred()

func start():
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	root.unfocusable = true
	root.size = Vector2i(1920,1080)
	root.position = Vector2i(1670,875)
	await process_frame
	root.add_child(lens)
	lens.current=true
	lens.near=.014
	for arg in args:
		if arg.begins_with("--frames="):
			dest="res://build/"+arg.trim_prefix("--frames=")+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	hall = HALL.new()
	root.add_child(hall)
	hall.build()
	solo = hall._cast[0].actor
	if "--extra-lod" in args:
		for node in solo.find_children("*","MeshInstance3D",true,false):node.lod_bias=8.
	if "--clay" in args: grey()
	if "--isolate" in args:
		solo.reparent(root,false)
		hall.hide()
	await process_frame
	if "--solo-motion" in args:
		# A fixed rehearsal camera. No edits to game cameras or show timing.
		lens.global_position=Vector3(.75,2.52,5.48)
		lens.look_at(Vector3(-.44,2.418,-1.47))
		lens.fov=25.8
		for i in 235:
			hall.tick(i/60.-hall.age)
			hall._whiskers.hide()
			await process_frame
			await RenderingServer.frame_post_draw
			var pose_image := root.get_texture().get_image()
			if pose_image.get_size()!=Vector2i(1920,1080) or pose_image.save_jpg(dest+"%05d.jpg"%i,.988)!=OK:failures+=1
	if "--inspect" in args:
		for t in TIMES:
			hall.tick(t-hall.age)
			var centre:=Vector3(solo.position.x,2.012+maxf(0.,solo.position.y-2.03),-1.47)
			var eye:=Vector3(.32,.23,5.51) if not "--side" in args else Vector3(-5.21,.17,1.34)
			await view("pose-%03d"%roundi(100.*t),centre+eye,centre,24.6)
	if "--room" in args:
		hall.tick(3.90-hall.age)
		await view("house",hall.eye,hall.look,50.)
		await view("stage",hall.eye,Vector3(0,2.85,-1.7),25.)
		await view("lens",hall.eye,hall.eye-(Basis.from_euler(Vector3(-.241369,.228929,0.))*Vector3.BACK),15.)
		await view("orchestra",Vector3(2.4,2.86,5.1),Vector3(0,0.82,1.48),46.)
		await view("crystal",Vector3(.61,6.99,10.64),Vector3(0,9.33,6.1),57.)
		await view("boxes",Vector3(0,2,0),Vector3(0,6,9),67.)
		await view("stalls",Vector3(-1.6,1.31,3.41),Vector3(-1.55,1.01,4.76),37.)
		await view("leap",Vector3(.54,2.785,3.56),Vector3(.132,2.916,-1.52),20.)
		await view("face",Vector3(.69,3.49,-.53),Vector3(.238,3.299,-1.49),30.)
		hall.tick(1.94-hall.age)
		await view("silhouette",Vector3(-.52,2.32,3.67),Vector3(-1.04,2.,-1.47),26.)
		hall.tick(.86-hall.age)
		await view("shoes",Vector3(-1.12,1.18,-.21),Vector3(-1.15,1.23,-1.47),28.)
	if "--balance" in args: measure()
	print("Study done, errors ",failures)
	quit(1 if failures>0 else 0)

func grey():
	neutral.background_mode = Environment.BG_COLOR
	neutral.background_color = Color("414751")
	neutral.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	neutral.ambient_light_color = Color.WHITE
	neutral.ambient_light_energy = .36
	neutral.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	matte.albedo_color = Color(.614,.614,.614)
	matte.roughness = .74
	matte.cull_mode = BaseMaterial3D.CULL_DISABLED
	lens.environment = neutral
	for item in hall.find_children("*","Light3D",true,false): item.visible=false
	for side in [-1,1]:
		var key := DirectionalLight3D.new()
		key.shadow_enabled = side<0 and "--isolate" in args
		key.directional_shadow_max_distance=36.
		key.shadow_blur=1.5
		key.rotation_degrees = Vector3(-37,-34,0) if side<0 else Vector3(-17,121,0)
		key.light_energy = .91 if side<0 else .44
		root.add_child(key)
	for node in hall.find_children("*","GeometryInstance3D",true,false):
		if node is GPUParticles3D or node is CPUParticles3D:
			node.hide()
		elif node is MeshInstance3D or node is MultiMeshInstance3D:
			if node.material_override is ShaderMaterial and node.material_override.shader.resource_path.get_file() in ["glint.gdshader","aura.gdshader","halo.gdshader","night.gdshader","whiskers.gdshader","lace.gdshader"]:
				node.hide()
			elif node is MeshInstance3D and node.get_parent() is Skeleton3D:
				# Preserve the cut of the skirt during the jump. Only replace
				# the surface response, leaving vertex displacement intact.
				for n in node.mesh.get_surface_count():
					var mat=node.get_active_material(n)
					if mat is ShaderMaterial and "void fragment()" in mat.shader.code:
						var grey_shader:=Shader.new()
						grey_shader.code=mat.shader.code.get_slice("void fragment()",0)+"void fragment(){if(!FRONT_FACING) NORMAL=-NORMAL; ALBEDO=vec3(.614); ROUGHNESS=.74;}"
						mat.shader=grey_shader
					else: node.set_surface_override_material(n,matte)
			else:
				node.material_override = matte
	hall._snow.hide()
	hall._dust.hide()

func view(key: String, from: Vector3, at: Vector3, fov: float):
	lens.global_position=from
	lens.look_at(at)
	lens.fov=fov
	if "--clay" in args:hall._whiskers.hide()
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	if pic.get_size()!=Vector2i(1920,1080) or pic.save_png(dest+key+".png")!=OK:failures+=1

func measure():
	var poses := FileAccess.open(dest+"contact.csv",FileAccess.WRITE)
	poses.store_line("t,role,root_x,root_y,root_z,toe_x,toe_y,toe_z,free_x,free_y,free_z")
	for a in hall._cast:
		var clip: Animation = a.actor.player.get_animation("Snowbound")
		if absf(clip.length-a.actor.APEX)>.001: failures+=1
	var slip:=0.
	var clearance:=10.
	var last_pos:=Vector3.ZERO
	var last_speed:=Vector3.ZERO
	var jump_change:=0.
	for frame in range(469):
		var time:=frame/120.
		hall.tick(time-hall.age)
		for a in hall._cast:
			var actor=a.actor
			var foot:Vector3=actor.pointe()
			var free:Vector3=actor.free_toe()
			var pos:Vector3=actor.position
			if actor.role==0:
				var speed:=(pos-last_pos)*120.
				if time>=3.40:
					jump_change=maxf(jump_change,last_speed.distance_to(speed))
				last_speed=speed
				last_pos=pos
			if actor.role>0 or time<=3.52:
				slip=maxf(slip,foot.distance_to(actor.PLACES[actor.role]))
			clearance=minf(clearance,free.y-.98)
			poses.store_line("%.5f,%s,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f,%.6f"%[time,actor.role,pos.x,pos.y,pos.z,foot.x,foot.y,foot.z,free.x,free.y,free.z])
	poses.close()
	print("Max planted drift ",slip*1000," mm. Free toe minimum clearance ",clearance*1000," mm")
	# At release, a mismatched vertical tangent looks like a second kick.
	print("Peak soloist velocity change per 1/120 s during takeoff ",jump_change," m/s")
	if slip>.0001 or clearance<-.001 or jump_change>.82: failures+=1
