extends SceneTree
## Render actual route landmarks and ensure each jump lands on the surface it advertises.
const Outside := preload("res://memory/opera/outside.gd")
const Hall := preload("res://memory/opera/hall.gd")
var camera := Camera3D.new()
var screenshots := DisplayServer.get_name() != "headless"
var failed := false

func _initialize() -> void:
	call_deferred("_exercise")

func _view(file: String, from: Vector3, at: Vector3, fov: float) -> void:
	if not screenshots:
		return
	camera.fov = fov
	camera.position = from
	camera.look_at(at)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png("res://build/opera/"+file+".png")
	if result != OK:
		failed = true

func _exercise() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/opera"))
	root.add_child(camera)
	camera.near = 0.02
	camera.current = true
	if not "--hall" in OS.get_cmdline_user_args():
		var out := Outside.new()
		root.add_child(out)
		var sky := WorldEnvironment.new()
		var e := Environment.new()
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color("fff9ee")
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = Color("b9cced")
		e.ambient_light_energy = 0.52
		e.fog_enabled = true
		e.fog_mode = Environment.FOG_MODE_DEPTH
		e.fog_depth_begin = 20
		e.fog_depth_end = 72
		e.fog_light_color = Color("fff9ee")
		sky.environment = e
		out.add_child(sky)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-34,37,0)
		sun.light_energy = 0.62
		sun.light_color = Color("fff4db")
		sun.shadow_enabled = true
		out.add_child(sun)
		var start := Time.get_ticks_msec()
		out.build()
		print("Opera street ready in ",Time.get_ticks_msec()-start," ms")
		await physics_frame
		await physics_frame
		for point: Vector3 in [out.spawn] + out.steps + [out.window]:
			var hit := out.get_world_3d().direct_space_state.intersect_ray(
				PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.52,point-Vector3.UP*0.08,1))
			if not hit or not is_equal_approx(hit.position.y,point.y):
				printerr("Incorrect support at ",point,": ",hit)
				failed = true
		await _view("wide",out.wide_from,out.wide_at,55)
		await _view("front",Vector3(0,2.1,43),Vector3(0,9,-2),39)
		await _view("spawn",out.spawn+Vector3(0,0.87,1.3),out.steps[0]+Vector3.UP*0.72,59)
		await _view("bench",out.steps[0]+Vector3(0.35,0.67,1.96),out.steps[1],59)
		await _view("jump",out.steps[2]+Vector3(0.0,0.76,1.47),out.steps[3],59)
		await _view("ledge",out.steps[4]+Vector3(0,0.80,1.4),out.window+Vector3.UP*0.19,59)
		await _view("window",out.window+Vector3(0.41,0.5,1.27),out.window+Vector3(-0.15,0.46,0),58)
		out.free()
		await process_frame
	if not "--street" in OS.get_cmdline_user_args():
		var hall := Hall.new()
		root.add_child(hall)
		var start := Time.get_ticks_msec()
		hall.build()
		print("Opera hall ready in ",Time.get_ticks_msec()-start," ms")
		hall.tick(0.05)
		await _view("house",hall.eye,hall.look,54)
		for i in 231:
			hall.tick(1.0/60)
		await _view("finale",hall.eye,hall.look,50)
		await _view("stage",hall.eye,Vector3(0,2.85,-1.7),25)
		await _view("reverse",Vector3(0,2,0),Vector3(0,6,9),67)
		hall.free()
	quit(1 if failed else 0)


