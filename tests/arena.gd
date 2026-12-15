extends SceneTree
## Изолированная проба коллизий, ракурсы арены и стоимость заполненной трибуны.
const Stand := preload("res://memory/arena/stand.gd")
var stand := Stand.new()
var camera := Camera3D.new()

func _initialize() -> void:
	call_deferred("_start")

func _view(from: Vector3, to: Vector3, lens: float, tag: String) -> void:
	camera.look_at_from_position(from, to, Vector3.UP)
	camera.fov = lens
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var filename := "res://build/arena/%s_%d.png" % [tag, root.size.x]
	print("SAVED ", filename, " ", root.get_texture().get_image().save_png(filename))

func _start() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920,1080) if "--hd" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	var started := Time.get_ticks_msec()
	root.add_child(stand)
	root.add_child(camera)
	camera.position = Vector3(-6.42,1.12,-.02)
	stand.build()
	print("BUILD_MS ", Time.get_ticks_msec() - started, " FAR ", stand.bowl.distant_count, " NEAR ", stand.fans.crowd.size())
	await physics_frame
	await physics_frame
	for p in [stand.spawn, stand.seat, Vector3(-2.7,0,0)]:
		var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN)
		var hit := stand.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or p.distance_to(hit.position) > 0.001:
			push_error("Нет опоры под лапами на %s" % p)
			quit(1)
			return
	print("ARENA FLOOR OK")
	if DisplayServer.get_name() == "headless":
		quit()
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/arena"))
	camera.near = 0.025
	camera.far = 305

	await _view(Vector3(-6.42, 1.12, -0.02), Vector3(-4.46, 0.45, 0.0), 57.0, "row")
	await _view(Vector3(-3.2, 0.79, 0.14), Vector3(-0.2, 0.56, 0.0), 58.0, "jump")
	stand.celebrate()
	stand.tick(2.5)
	await _view(stand.eye, Vector3(0, 12.8, -124), 15.0, "board")
	stand.tick(8.5)
	await _view(stand.eye, stand.look, 50.0, "frame")
	await _view(stand.eye, stand.look, 39.0, "finder")
	await _view(Vector3(-64,8.1,-28), Vector3(0,-5,-100), 66.0, "refCorner")
	await _view(Vector3(73,8.5,-87.5), Vector3(0,0,-87.5), 71.0, "refSide")
	camera.look_at_from_position(stand.eye, stand.look, Vector3.UP)
	camera.fov = 50
	started = Time.get_ticks_msec()
	for i in 90:
		stand.tick(1.0 / 60.0)
		await process_frame
	print("GPU ", RenderingServer.get_video_adapter_name(), " FRAME_MS ", (Time.get_ticks_msec() - started)/90.0, " DRAWS ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " PRIMS ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
