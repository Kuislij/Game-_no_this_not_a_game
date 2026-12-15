extends SceneTree
## Capture the actual imported rig in neutral light. Use -- --park for the episode.
var cat:Node3D
var camera:Camera3D
var count := 0
var output := "res://build"

func _initialize() -> void:
	run.call_deferred()

func save_frame(label:String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var filename := output.path_join("cat_"+label+".png")
	if root.get_texture().get_image().save_png(filename) != OK:
		push_error("Cannot save "+filename)
		quit(1)
	count += 1

func shoot(label:String,origin:Vector3,target:Vector3) -> void:
	camera.global_position = origin
	camera.look_at(target)
	await save_frame(label)

func park() -> void:
	var game = load("res://memory/episode.tscn").instantiate()
	game.test_inputs = true
	root.add_child(game)
	await process_frame
	await save_frame("menu")
	game.key(KEY_ENTER)
	game.key(KEY_E)
	while game.phase == "wake" and game.t<2.1:
		await process_frame
	await save_frame("awakening")
	while game.phase == "wake":
		await process_frame
	game.controls = Vector2.UP
	for i in 45:
		await physics_frame
	await save_frame("roaming")
	game.controls = Vector2.ZERO
	game.player.yaw = 2.45
	game.player.pitch = -.075
	game.player.reach = .90
	game.key(KEY_F)
	for i in 15:
		await physics_frame
	await save_frame("outdoors")
	await create_timer(.76).timeout
	var heading:float = game.player.hero.rotation.y
	game.player.reach = 1.1
	game.player.pitch = -.084
	for mark in [["rear",.0],["side",PI*.5],["face",PI]]:
		game.player.yaw = heading+mark[1]
		for i in 8:
			await physics_frame
		await save_frame("park_"+mark[0])
	game.queue_free()
	await process_frame
	await create_timer(.48).timeout

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			output = arg.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	if DisplayServer.get_name()=="headless":
		push_error("Use tests/cat_rig.gd for headless checks.")
		quit(1)
		return
	if "--park" in OS.get_cmdline_user_args():
		await park()
		quit(0)
		return
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-1.0, 2.3, 0)
	light.light_energy = .95
	light.light_color = Color("fff1e0")
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 3.0
	light.shadow_bias = .018
	light.shadow_normal_bias = .9
	root.add_child(light)
	var back := DirectionalLight3D.new()
	back.rotation = Vector3(-.25, -.8, 0)
	back.light_energy = .58
	back.light_color = Color("fff9dd")
	root.add_child(back)
	var floor_node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(8,8)
	floor_node.mesh = plane
	root.add_child(floor_node)
	camera = Camera3D.new()
	camera.near = .01
	camera.fov = 35
	root.add_child(camera)
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("d7e1eb")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("cedcf2")
	camera.environment.ambient_light_energy = .41
	cat = preload("res://memory/cat/hero.tscn").instantiate()
	root.add_child(cat)
	cat.pose(.01,0,-1,"")
	await shoot("side",Vector3(.88,.31,.05),Vector3(0,.202,.04))
	await shoot("near",Vector3(.17,.315,-.64),Vector3(0,.282,-.235))
	await shoot("portrait",Vector3(.0,.32,-.686),Vector3(0,.307,-.275))
	await shoot("profile",Vector3(.43,.31,-.224),Vector3(0,.302,-.23))
	await shoot("back",Vector3(-.26,.46,1.08),Vector3(0,.214,.0))
	await shoot("front",Vector3(-.54,.35,-.67),Vector3(0,.195,-.036))
	for i in 32:
		cat.pose(.025,1.14,-1,"")
		if i>=16 and i%2==0:
			await shoot("walk"+str(i),Vector3(.88,.28,.05),Vector3(0,.202,.04))
	for i in 13:
		cat.pose(.035,0,i/12.0,"")
		if i%3==0:
			await shoot("air"+str(i),Vector3(.88,.28,.05),Vector3(0,.202,.04))
	for i in 24:
		cat.pose(.018,3.4,-1,"")
		if i>=12 and i%3==0:
			await shoot("run"+str(i),Vector3(.88,.29,.05),Vector3(0,.202,.04))
	for mode in ["touch","sleep","meow"]:
		for i in (15 if mode=="meow" else 36):
			cat.pose(.022,0,-1,mode)
		await shoot(mode,Vector3(.27,.29,-.74),Vector3(0,.22,-.13))
		if mode=="touch":
			await shoot("paw",Vector3(.83,.25,.006),Vector3(0,.22,.006))
	print("Saved ",count," poses")
	quit()

