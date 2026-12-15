extends SceneTree
## Exercise the 5 real jump arcs, curtain and final frozen frame in the integrated episode.
## Run with --fixed-fps 30 for a deterministic sequence. Images go only to ignored build/.
var game
var screens := DisplayServer.get_name() != "headless"
var seen := {}
var path := "res://build/opera/"
var bad_save := false
var requested_size := Vector2i(1280,720)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	if screens:
		root.mode = Window.MODE_WINDOWED
		root.borderless = true
		if "--1080" in OS.get_cmdline_user_args():
			requested_size = Vector2i(1920,1080)
		root.size = requested_size
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	game = load("res://memory/episode.tscn").instantiate()
	game.test_inputs = true
	root.add_child(game)
	current_scene = game
	game.sound.toggle()
	game._enter("wide")
	var p = game.player
	var wait_to := 0.0
	for frame_count in 4500:
		await process_frame
		var t: float = game.t
		game.controls = Vector2.ZERO
		match game.phase:
			"wide":
				if t > 1.15: _capture("establish")
				if t > 4.77: _capture("descent")
			"climb":
				if t < 0.3:
					continue
				_capture("arrival")
				if p.jump >= 0:
					if p.jump > 0.52:
						_capture("arc"+str(game.step))
					wait_to = t+0.29
					continue
				if t < wait_to:
					continue
				if game.near:
					_capture("windowsill")
					game.key(KEY_E)
				elif game.jump_ok:
					_capture("step"+str(game.step))
					game.key(KEY_SPACE)
				else:
					if game.step==5:
						_capture("walk")
					game.controls = Vector2(0,-1)
			"curtain":
				if t>0.71: _capture("paw")
				if t>1.02: _capture("touch")
			"show":
				if t>1.27: _capture("box")
				if t>2.66: _capture("ballet")
			"still":
				if t>0.42: _capture("freeze")
				if t>1.0: game.finder = true
				if t>1.8: _capture("framed")
				if t>2.1:
					if bad_save or game.step != 5 or game.place.age<3.89 or game.place.age>4.05:
						break
					print("Opera OK · 5 jumps, walk to window, curtain, freeze at ",game.place.age)
					game.queue_free()
					await process_frame
					await create_timer(0.37).timeout
					quit(0)
					return
		if t>45:
			break
	printerr("Opera failed at ",game.phase," / ",game.step," · ",p.position)
	quit(1)

func _capture(label: String) -> void:
	if not screens or seen.has(label):
		return
	seen[label] = true
	await RenderingServer.frame_post_draw
	var rendered := root.get_texture().get_image()
	if rendered.get_size()!=requested_size and not bad_save:
		printerr("Requested ",requested_size," but captured ",rendered.get_size())
		bad_save = true
	if rendered.save_png(path+"play-"+str(root.size.x)+"-"+label+".png") != OK:
		bad_save = true
