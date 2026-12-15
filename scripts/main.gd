extends Node3D
## Single-player mission. Movement stays on the XZ plane, HUD coordinates are 1280 × 720.
const Route := preload("res://scripts/route.gd")
const Town := preload("res://scripts/town.gd")
const Cat := preload("res://scripts/cat.gd")
const Sound := preload("res://scripts/music.gd")
const Interface := preload("res://scripts/interface.gd")
const MODELS := [preload("res://scripts/park.gd"), preload("res://scripts/arena.gd"), preload("res://scripts/theatre.gd")]
const EYE := Vector3(10,25,38)
const CENTER := Vector3(0,1.95,0)
const SPAN := 39.5
const PAD := Vector2(0,6.45)
const MELODY := [0,2,1,2]
const ZONES := [0.28,0.70,0.46]

var camera := Camera3D.new()
var sound := Sound.new()
var cat := Cat.new()
var ui := Interface.new()
var scenery: Node3D
var model: Node3D
var shadow := MeshInstance3D.new()
var world := Node3D.new()
var stage := 0
var data: Dictionary
var mode := "menu"
var overlay := ""
var muted := false
var clock := 0.0
var elapsed := 0.0
var timer := 0.0
var walk_time := 0.0
var foot := false
var trails := []
var destination: Array[Vector2] = []
var auto_shoot := false
var collected := [false,false,false]
var info := ""
var info_time := 0.0
var earned := 0
var mistakes := 0
var tried := []
var choice := 0
var shots := []
var stamps := []
var viewed := 0
var aim := Vector2.ZERO
var count := 0
var slider := 0.0
var beat := 0.0
var pulse := -1
var last_note := -1
var echo_time := 0.0
var feedback := 0.0
var flash := 0.0
var focus := 0.0
var target := CENTER
var transitioning := false


func _ready() -> void:
	_lights()
	add_child(world)
	add_child(cat)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.69
	disc.bottom_radius = 0.69
	disc.height = 0.006
	var shade := StandardMaterial3D.new()
	shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.albedo_color = Color("1d386561")
	disc.material = shade
	shadow.mesh = disc
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	add_child(camera)
	camera.current = true
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 140
	add_child(sound)
	var layer := CanvasLayer.new()
	add_child(layer)
	ui.game = self
	layer.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu()


func _lights() -> void:
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("102541")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("93b5fb")
	env.ambient_light_energy = 0.47
	sky.environment = env
	add_child(sky)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.position = Vector3(-8,12,7)
	sun.look_at(Vector3.ZERO)
	sun.light_energy = 0.52
	sun.light_color = Color("ffead5")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 85.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_opacity = 0.74
	sun.shadow_normal_bias = 0.65
	var rim := DirectionalLight3D.new()
	add_child(rim)
	rim.position = Vector3(6,5,-12)
	rim.look_at(Vector3.ZERO)
	rim.light_color = Color("8baaff")
	rim.light_energy = 0.15


func _site(n: int) -> void:
	stage = n
	data = Route.STOPS[stage]
	if is_instance_valid(scenery):
		world.remove_child(scenery)
		scenery.queue_free()
	scenery = Town.new()
	scenery.index = n
	world.add_child(scenery)
	model = MODELS[stage].new()
	model.position.z = -4
	scenery.add_child(model)
	collected = [false,false,false]
	cat.position = Vector3(0,0.025,9.0)
	cat.rotation.y = 0.3
	shadow.position = cat.position
	destination.clear()
	auto_shoot = false
	trails.clear()
	tried.clear()
	choice = 0
	timer = 0.0
	info_time = 0.0
	feedback = 0.0
	flash = 0.0
	focus = 0.0
	overlay = ""
	mode = "roam"
	sound.set_quiet(false)
	_camera()


func _menu() -> void:
	_site(0)
	mode = "menu"
	cat.position = Vector3(0.7,0.025,4.55)
	cat.scale = Vector3.ONE*1.52
	shadow.position = cat.position
	shadow.scale = cat.scale
	_camera()


func start() -> void:
	shots.clear()
	stamps.clear()
	mistakes = 0
	earned = 0
	elapsed = 0.0
	cat.scale = Vector3.ONE
	shadow.scale = Vector3.ONE
	_site(0)
	sound.cue("start")


func _camera() -> void:
	var eye := EYE.lerp(data.eye,focus)
	target = CENTER.lerp(data.center,focus)
	camera.size = lerpf(SPAN,data.span,focus)
	if mode == "menu":
		eye = Vector3(6+sin(clock*0.28)*3,21,38)
		target = Vector3(-5.55,2.4,-0.65)
		camera.size = 29.0
	camera.position = target + eye
	camera.look_at(target,Vector3.UP)
	cat.visible = focus < 0.6
	shadow.visible = cat.visible


func project(p: Vector3) -> Vector2:
	var local := camera.basis.inverse() * (p-target)
	return Vector2(640,360) + Vector2(local.x,-local.y) * 1280.0 / camera.size


func floor_point(p: Vector2, height := 0.02) -> Vector2:
	return project(Vector3(p.x,height,p.y))


func _unproject(p: Vector2) -> Vector2:
	var offset := (p-Vector2(640,360))*camera.size/1280.0
	var plane := target + camera.basis.x*offset.x - camera.basis.y*offset.y
	plane -= camera.basis.z*plane.y/camera.basis.z.y
	return Vector2(plane.x,plane.z)


func feet() -> Vector2:
	return Vector2(cat.position.x,cat.position.z)


func near_pad() -> bool:
	return feet().distance_to(PAD) < 1.5


func _wall() -> float:
	return 4.35 if stage == 1 else 2.15


func _safe(p: Vector2) -> Vector2:
	var at := p.clamp(Vector2(-12.52,-7.95),Vector2(12.52,9.7))
	if absf(at.x) < 9.55 and at.y < _wall():
		at.y = _wall()
	return at


func go(p: Vector2, shoot := false) -> void:
	# Two possible corners of the central plinth. The strip behind it is scenery.
	destination.clear()
	auto_shoot = shoot
	var finish := _safe(p)
	var start_pos := feet()
	var lane := _wall()+0.3
	if start_pos.y < lane and (signf(start_pos.x) != signf(finish.x) or absf(finish.x) < 9.55):
		destination.append(Vector2(10.2*signf(start_pos.x),lane))
	if finish.y < _wall() and (signf(start_pos.x) != signf(finish.x) or absf(start_pos.x) < 9.55):
		destination.append(Vector2(10.2*signf(finish.x),lane))
	destination.append(finish)


func _direction() -> Vector2:
	var left := Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var right := Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var up := Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var down := Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	return Vector2(int(right)-int(left), int(down)-int(up)).normalized()


func _walk(delta: float) -> void:
	var at := feet()
	var heading := _direction()
	var velocity := Vector2.ZERO
	var step := 5.3*delta
	if heading != Vector2.ZERO:
		destination.clear()
		auto_shoot = false
		var b := camera.basis
		var next := at + (Vector2(b.x.x,b.x.z)*heading.x + Vector2(b.z.x,b.z.z).normalized()*heading.y)*step
		if at.y < _wall() and absf(next.x) < 9.55:
			next.x = 9.55*signf(at.x)
		velocity = _safe(next)-at
	elif not destination.is_empty():
		var goal := destination[0]
		velocity = at.move_toward(goal,step)-at
		if at.distance_to(goal) <= step:
			destination.pop_front()
	var next_pos := at+velocity
	cat.position = Vector3(next_pos.x,0.025,next_pos.y)
	shadow.position = cat.position
	if velocity.length() > 0.0001:
		cat.rotation.y = lerp_angle(cat.rotation.y,atan2(velocity.x,velocity.y),1-exp(-16*delta))
		walk_time -= delta
		if walk_time <= 0.0:
			walk_time = 0.145
			var offset := velocity.normalized().orthogonal() * (0.25 if foot else -0.25)
			trails.append([at+offset,clock])
			foot = not foot
			sound.cue("step")
	cat.animate(delta, velocity.length()/maxf(0.0001,delta))
	for i in 3:
		if not collected[i] and next_pos.distance_to(data.spots[i]) < 1.14:
			collected[i] = true
			info = data.notes[i]
			info_time = 5.6
			cat.celebrate()
			sound.cue("pick")
	if auto_shoot and destination.is_empty() and near_pad():
		_focus()


func _focus() -> void:
	if not collected.has(false) and near_pad():
		mode = "focus"
		count = 0
		timer = 0.0
		feedback = 0.0
		slider = 0.0
		beat = 0.0
		info_time = 0.0
		aim = Vector2(452,285)
		destination.clear()
		auto_shoot = false
		if stage == 0:
			model.set_lit_buds(0)
		if stage == 2:
			sound.set_quiet(true)
			_replay()
		sound.cue("start")


func _replay() -> void:
	count = 0
	echo_time = 0.0
	last_note = -1
	pulse = -1


func listening() -> bool:
	return echo_time < 3.65


func _puzzle(delta: float) -> void:
	if stage == 0:
		beat += delta*(0.62+0.07*count)
		slider = pingpong(beat,1.0)
	elif stage == 1:
		aim = (aim + _direction()*400*delta).clamp(Vector2(65,110), Vector2(1215,542))
	else:
		echo_time += delta
		var n := floori((echo_time-0.64)/0.74)
		if n >= 0 and n < MELODY.size() and n != last_note:
			last_note = n
			pulse = MELODY[n]
			sound.cue("note%d"%pulse)
			feedback = 0.46
		if feedback <= 0:
			pulse = -1


func _attempt(i := -1) -> void:
	if focus < 1.0:
		return
	if stage == 0:
		if absf(slider - ZONES[count]) > 0.116:
			_miss()
			return
		count += 1
		model.set_lit_buds(count)
		sound.cue("pick")
		if count == 3:
			_capture()
	elif stage == 1:
		if aim.distance_to(project(Town.BALL)) <= 62.0:
			_capture()
		else:
			_miss()
	else:
		if listening() or i < 0 or i > 2:
			return
		if i != MELODY[count]:
			_miss()
			_replay()
			return
		pulse = i
		feedback = 0.29
		sound.cue("note%d"%i)
		count += 1
		if count == MELODY.size():
			_capture()


func _miss() -> void:
	sound.cue("error")
	feedback = -0.65
	mistakes += 1


func _capture() -> void:
	mode = "shot"
	timer = 0.0
	sound.set_quiet(false)
	sound.cue("photo")
	# Let the final puzzle highlight render without the interface before taking the photo.
	transitioning = true
	ui.queue_redraw()
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var frame := get_viewport().get_texture().get_image()
		frame.resize(960,540,Image.INTERPOLATE_LANCZOS)
		shots.append(ImageTexture.create_from_image(frame))
	else:
		shots.append(null)
	transitioning = false
	flash = 0.42


func _answer(i: int) -> void:
	if i == data.correct:
		var gold := tried.is_empty()
		stamps.append(gold)
		earned += int(gold)
		mode = "card"
		sound.cue("success")
	else:
		if not tried.has(i):
			tried.append(i)
		_miss()


func _continue() -> void:
	if stage < 2:
		_site(stage+1)
		sound.cue("start")
	else:
		mode = "end"
		viewed = 0
		sound.cue("finish")


func _process(delta: float) -> void:
	clock += delta
	ui.queue_redraw()
	if overlay != "":
		return
	delta = minf(delta,0.075)
	timer += delta
	info_time = maxf(0.0,info_time-delta)
	feedback = move_toward(feedback,0.0,delta)
	flash = maxf(0.0,flash-delta)
	while not trails.is_empty() and clock-trails[0][1] > 4.0:
		trails.pop_front()
	focus = move_toward(focus, 0.0 if mode in ["roam","menu"] else 1.0,delta*2.7)
	_camera()
	if mode in ["roam","focus","quiz"]:
		elapsed += delta
	match mode:
		"menu":
			cat.animate(delta,0.0)
		"roam":
			_walk(delta)
		"focus":
			_puzzle(delta)
		"shot":
			if not transitioning and timer > 0.65:
				mode = "quiz"
				sound.cue("pick")


func _input(event: InputEvent) -> void:
	if transitioning or mode == "shot":
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode if event.physical_keycode else event.keycode
		_key(key)
	elif event is InputEventMouseMotion:
		if overlay == "" and mode == "focus" and stage == 1:
			aim = event.position
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_click(event.position)


func _key(k: int) -> void:
	var ok := k in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E]
	if k == KEY_M:
		act("sound")
		return
	if k == KEY_F11:
		if DisplayServer.get_name() != "headless":
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if overlay != "":
		if k in [KEY_ESCAPE,KEY_TAB] or ok:
			overlay = ""
		elif k == KEY_Q and overlay == "pause":
			_menu()
		return
	if k == KEY_ESCAPE:
		if mode in ["menu","end"]:
			if mode == "end":
				_menu()
		elif mode == "focus":
			act("leave")
		else:
			overlay = "pause"
		return
	if k == KEY_TAB and mode in ["roam","quiz"]:
		overlay = "notes"
		return
	if k in [KEY_1,KEY_2,KEY_3]:
		act("number%d" % (k-KEY_1))
	elif ok:
		match mode:
			"menu": start()
			"roam": _focus()
			"focus": _attempt()
			"quiz": _answer(choice)
			"card": _continue()
			"end": act("album")
	elif mode == "focus" and k == KEY_R and stage == 2:
		_replay()
	elif mode in ["quiz","end"] and k in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		var d := -1 if k in [KEY_LEFT,KEY_UP] else 1
		if mode == "quiz":
			choice = posmod(choice+d,3)
		else:
			viewed = posmod(viewed+d,3)
	elif mode == "end" and k == KEY_R:
		start()


func _click(p: Vector2) -> void:
	var id := ui.hit(p)
	if id != "":
		# Ignore stale hit areas if multiple input events arrive before the next draw.
		ui.buttons.clear()
		act(id)
		return
	if overlay != "":
		return
	if mode == "roam":
		for i in 3:
			if not collected[i] and p.distance_to(floor_point(data.spots[i],1.05)) < 46:
				go(data.spots[i])
				return
		if not collected.has(false) and p.distance_to(floor_point(PAD,0.68)) < 85:
			go(PAD,true)
			return
		go(_unproject(p))
	elif mode == "focus" and stage != 2:
		aim = p
		_attempt()


func act(id: String) -> void:
	match id:
		"sound":
			muted = not muted
			sound.set_muted(muted)
		"notes","pause","help","album": overlay = id
		"back": overlay = ""
		"menu": _menu()
		"memory": get_tree().change_scene_to_file("res://memory/episode.tscn")
		"start": start()
		"leave":
			mode = "roam"
			sound.set_quiet(false)
			if stage == 0:
				model.set_lit_buds(0)
		"focus": go(PAD,true)
		"shoot": _attempt()
		"next": _continue()
		"repeat": _replay()
		"quit":
			transitioning = true
			sound.set_muted(true)
			await get_tree().create_timer(0.15).timeout
			get_tree().quit()
		_:
			if id.begins_with("number"):
				var i := int(id.right(1))
				if mode == "focus" and stage == 2:
					_attempt(i)
				elif mode == "quiz":
					_answer(i)
				elif mode == "end":
					viewed = i
					overlay = "album"

