extends SceneTree
## Run under X11 with software OpenGL, not --headless. Capture the real root viewport.
const OUT := "res://build/screens/"
const SITES := ["park", "arena", "opera"]
var game
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		printerr("screens.gd needs a graphical display, e.g. xvfb-run.")
		quit(1)
		return
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)) != OK:
		printerr("Cannot create ", OUT)
		quit(1)
		return
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	# Keep the composition deterministic even on slow renderers.
	Input.warp_mouse(Vector2(15, 15))
	game.set_process(false)
	game.set_process_input(false)
	game.sound.set_muted(true)
	await _save("00-menu")
	game.start()
	for n in SITES.size():
		await _save("%02d-%s" % [1 + n * 2, SITES[n]])
		game.collected.fill(true)
		game.cat.position = Vector3(game.PAD.x, 0.025, game.PAD.y)
		game._focus()
		if game.mode != "focus":
			_fail("Could not start puzzle at " + SITES[n])
			break
		game.focus = 1.0
		game._camera()
		game.timer = 1.0
		game._puzzle(1.0)
		await _save("%02d-%s-focus" % [2 + n * 2, SITES[n]])
		if n == 0:
			game.model.set_lit_buds(3)
		await game._capture()
		if game.shots.size() != n + 1 or game.shots[n] == null:
			_fail("Missing photo at " + SITES[n])
			break
		_validate(game.shots[n].get_image(), Vector2i(960, 540), "photo-" + SITES[n])
		game.flash = 0.0
		game.timer = 0.7
		game._process(0.0)
		if n == 0:
			await _save("07-quiz")
		game._answer(game.data.correct)
		if n == 0:
			await _save("08-postcard", true)
		game._continue()
	if not failed:
		if game.mode != "end" or game.shots.size() != SITES.size():
			_fail("Incomplete album")
		else:
			await _save("09-finish", true)
	game.queue_free()
	await process_frame
	await create_timer(0.15).timeout
	quit(1 if failed else 0)


func _frame() -> Image:
	game.ui.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _save(label: String, check_photos := false) -> void:
	var image := await _frame()
	if not _validate(image, Vector2i(1280, 720), label):
		return
	if image.save_png(OUT + label + ".png") != OK:
		_fail("Cannot write " + label)
	if check_photos:
		# Compare against a hidden test frame to detect a missing photo in the UI.
		var photos: Array = game.shots.duplicate()
		var marker := Image.create(960, 540, false, Image.FORMAT_RGBA8)
		marker.fill(Color.MAGENTA)
		game.shots.fill(ImageTexture.create_from_image(marker))
		var probe := await _frame()
		game.shots.assign(photos)
		if probe == null or probe.get_size() != image.get_size():
			_fail("Unable to verify displayed photos: " + label)
			return
		# The final album lays out one photo in each third of the screen.
		var changed := [0, 0, 0] if game.mode == "end" else [0]
		for y in range(0, 720, 8):
			for x in range(0, 1280, 8):
				if absf(image.get_pixel(x, y).g - probe.get_pixel(x, y).g) > 0.1:
					changed[floori(x * changed.size() / 1280.0)] += 1
		print(label, " photo samples: ", changed)
		if changed.min() < 120:
			_fail("Photos absent from " + label)


func _validate(image: Image, expected: Vector2i, label: String) -> bool:
	if image == null or image.is_empty() or image.get_size() != expected:
		_fail("Missing or incorrectly sized frame: " + label)
		return false
	var low := 1.0
	var high := 0.0
	for y in range(0, expected.y, 16):
		for x in range(0, expected.x, 16):
			var value := image.get_pixel(x, y).get_luminance()
			low = minf(low, value)
			high = maxf(high, value)
	print("%s %dx%d luminance range %.3f" % [label, expected.x, expected.y, high - low])
	if high - low < 0.1:
		_fail("Blank frame: " + label)
		return false
	return true


func _fail(message: String) -> void:
	failed = true
	printerr(message)
