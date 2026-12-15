extends SceneTree

func _initialize():
	_run.call_deferred()

func _run():
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280,720)
	var g = preload("res://memory/episode.tscn").instantiate()
	g.test_inputs = true
	root.add_child(g)
	current_scene = g
	g.set_process_input(false)
	g.set_physics_process(false)
	g.set_process(false)
	g.hud.hide()
	g._enter("row")
	var path := ProjectSettings.globalize_path("res://build/arena/review/")
	var count: int = g.place.get_child_count()
	var ok := await preload("res://review/stands/compare.gd").new().shoot(g, path)
	if ok:
		for mark in ["row","stands"]:
			var before := Image.load_from_file(path + mark + "-before.png")
			var after := Image.load_from_file(path + mark + "-after.png")
			ok = ok and before.get_size() == after.get_size() and before.get_data() != after.get_data()
	ok = ok and count == g.place.get_child_count() and g.place.fans.visible and g.player.view.current
	print("STANDS REVIEW ", ok)
	g.queue_free()
	await process_frame
	await create_timer(.48).timeout
	quit(0 if ok else 1)
