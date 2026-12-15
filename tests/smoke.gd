extends SceneTree
## godot --headless --script res://tests/smoke.gd
## Run the real scene on a deterministic clock; only the photo pixels require a GPU.

const STEP := 0.05
const ROUTES := [[0, 1, 2], [1, 2, 0], [2, 0, 1]]
const ANSWERS := [1, 2, 0]
var game
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	create_timer(30.0).timeout.connect(func():
		push_error("Route test timed out")
		quit(1)
	)
	var scene := load(ProjectSettings.get_setting("application/run/main_scene")) as PackedScene
	if scene == null or DisplayServer.get_name() != "headless":
		push_error("A valid main scene and --headless are required")
		quit(1)
		return
	game = scene.instantiate()
	root.add_child(game)
	game.set_process(false)
	await process_frame
	var passed := _route()
	game.queue_free()
	await process_frame
	# Allow the dummy audio driver to release any pending playback resources.
	await create_timer(0.25).timeout
	if passed and not failed:
		print("Route OK: 3 stops, 9 clues, 3 puzzles, quiz, album and restart.")
		quit(0)
	else:
		quit(1)


func _check(condition: bool, message: String) -> bool:
	if not condition and not failed:
		failed = true
		push_error("Stop %d (%s): %s" % [game.stage + 1, game.mode, message])
	return condition


func _advance(frames: int) -> void:
	for frame in frames:
		game._process(STEP)


func _route() -> bool:
	_check(game.mode == "menu", "missing menu")
	game._key(KEY_M)
	_check(game.muted, "mute")
	game._key(KEY_M)
	_check(not game.muted, "unmute")
	game._key(KEY_ENTER)
	game._key(KEY_ESCAPE)
	_advance(5)
	_check(game.overlay == "pause" and game.elapsed == 0.0, "pause must freeze the run")
	game._key(KEY_ESCAPE)

	for stage in ROUTES.size():
		if not _check(game.mode == "roam" and game.stage == stage, "wrong stop"):
			return false
		if not _explore(stage):
			return false
		var previous: int = game.mistakes
		match stage:
			0: _roses()
			1: _fountain()
			2: _melody()
		_check(game.mistakes == previous + 1, "expected one failed puzzle attempt")
		if not _check(game.mode == "shot" and game.shots.size() == stage + 1, "capture failed"):
			return false
		_advance(16)
		if not _check(game.mode == "quiz", "no quiz after photo"):
			return false
		game._key(KEY_TAB)
		_check(game.overlay == "notes", "notes unavailable during quiz")
		game._key(KEY_ESCAPE)
		if stage == 1:
			game._key(KEY_1)
			_check(game.mode == "quiz" and game.tried == [0], "wrong answer must allow retry")
		for i in ANSWERS[stage]:
			game._key(KEY_RIGHT)
		game._key(KEY_ENTER)
		if not _check(game.mode == "card", "correct answer did not unlock the card"):
			return false
		game._key(KEY_SPACE)

	_check(game.mode == "end" and game.earned == 2, "wrong final score")
	_check(game.stamps == [true, false, true] and game.mistakes == 4, "inconsistent stamps")
	game._key(KEY_LEFT)
	game._key(KEY_ENTER)
	_check(game.overlay == "album" and game.viewed == 2, "album wraparound")
	game._key(KEY_ESCAPE)
	game._key(KEY_R)
	_check(game.mode == "roam" and game.stage == 0 and not game.collected.has(true), "restart")
	_check(game.shots.is_empty() and game.stamps.is_empty(), "old album survived restart")
	_check(game.earned == 0 and game.mistakes == 0 and game.elapsed == 0.0, "score reset")
	game._key(KEY_ESCAPE)
	game._key(KEY_Q)
	return _check(game.mode == "menu" and game.overlay == "", "exit to menu")


func _walk(point: Vector2, shoot := false) -> bool:
	game.go(point, shoot)
	for frame in 200:
		game._process(STEP)
		var feet: Vector2 = game.feet()
		if not _check(feet.distance_to(game._safe(feet)) < 0.001, "walked through plinth"):
			return false
		if game.destination.is_empty():
			return _check(feet.distance_to(point) < 0.01, "stopped short of destination")
	return _check(false, "path timed out")


func _explore(stage: int) -> bool:
	# Each itinerary crosses from one side of the building to the other.
	if not _walk(game.PAD):
		return false
	game._key(KEY_E)
	_check(game.mode == "roam", "photo available before collecting clues")
	for i in ROUTES[stage]:
		var point: Vector2 = game.data.spots[i]
		_check(game._unproject(game.floor_point(point, 0)).distance_to(point) < 0.01, "projection")
		if not _walk(point):
			return false
		_check(game.collected[i] and game.info == game.data.notes[i], "clue or note missing")
	if not _walk(game.PAD, true):
		return false
	_check(game.mode == "focus", "automatic focus")
	game._key(KEY_ESCAPE)
	_check(game.mode == "roam" and not game.collected.has(false), "lost clues on back")
	game._key(KEY_E)
	_advance(10)
	return _check(game.mode == "focus" and game.focus == 1.0, "manual focus")


func _roses() -> void:
	_advance(16)
	game._key(KEY_SPACE)
	_check(game.count == 0, "miss lit a bud")
	for i in 3:
		for frame in 90:
			_advance(1)
			if absf(game.slider - game.ZONES[i]) < 0.07:
				break
		game._key(KEY_SPACE)
		if not _check(game.count == i + 1, "timed press missed"):
			return


func _fountain() -> void:
	var mouse := InputEventMouseMotion.new()
	for point in [Vector2(220, 180), game.project(game.Town.BALL)]:
		mouse.position = point
		game._input(mouse)
		game._key(KEY_SPACE)


func _melody() -> void:
	game._key(KEY_1)
	_check(game.count == 0, "accepted a note while playing the tune")
	_advance(76)
	game._key(KEY_2)
	_check(game.listening() and game.count == 0, "wrong note did not restart playback")
	_advance(24)
	game._key(KEY_R)
	var heard := []
	var previous := -1
	for frame in 80:
		_advance(1)
		if game.pulse >= 0 and game.pulse != previous:
			heard.append(game.pulse)
		previous = game.pulse
	if not _check(heard == [0, 2, 1, 2] and not game.listening(), "wrong melody"):
		return
	for note in heard:
		game._key(KEY_1 + note)
