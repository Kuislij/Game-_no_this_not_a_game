extends Node3D
## Non-blocking direction. Only the current set is in the tree. Retain the park for the tracks.
const Park := preload("res://memory/winter/park.gd")
const Winter := preload("res://memory/winter/day.gd")
const Outside := preload("res://memory/opera/outside.gd")
const Hall := preload("res://memory/opera/hall.gd")
const Arena := preload("res://memory/arena/stand.gd")
const ROAM := ["park","climb","back","row"]
const PHOTO := ["still","victory"]
const CUTS := {"bow":"wide","curtain":"show","flash":"back","eyes":"row","paper":"dawn"}
const LENGTH := {"bow":4.3,"curtain":1.8,"flash":1.45,"eyes":3.1,"paper":5.5}

var park := Park.new()
var place
var sky
var player = preload("res://memory/player.tscn").instantiate()
var cine := Camera3D.new()
var sound := preload("res://memory/voice.gd").new()
var optics := preload("res://memory/lens.gd").new()
var hud := preload("res://memory/hud.gd").new()
var phase := ""
var overlay := ""
var t := 0.0
var total := 0.0
var shots := []
var notes := []
var card := -1
var card_left := 0.0
var step := 0
var sensitive := 0.0024
var aim := Vector2.ZERO
var finder := false
var saving := false
var hinted := false
var goal := Vector3.ZERO
var jump_ok := false
var near := false
var last := Transform3D.IDENTITY
var last_fl := 58.0
var inspected := 0
var controls := Vector2.ZERO
var test_inputs := false

func _ready():
	add_child(cine)
	cine.near = 0.023
	cine.far = 460
	add_child(player)
	player.foot.connect(_step)
	player.landed.connect(_land)
	add_child(sound)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(optics)
	hud.g = self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_preferences()
	_mount(park)
	menu()

func _exit_tree():
	if not park.is_inside_tree():
		park.free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioServer.set_bus_mute(0,false)

func _load_preferences():
	var config := ConfigFile.new()
	if config.load("user://lens.cfg")==OK:
		sensitive = clampf(config.get_value("camera","sensitivity",sensitive),0.00055,0.006)
		player.shake = clampf(config.get_value("camera","shake",player.shake),0,1)

func preferences():
	var config := ConfigFile.new()
	config.set_value("camera","sensitivity",sensitive)
	config.set_value("camera","shake",player.shake)
	config.save("user://lens.cfg")

func _mount(scene):
	if place==scene:
		return
	if place:
		remove_child(place)
		if place!=park:
			place.queue_free()
	place = scene
	add_child(place)
	if place==park and park.get_child_count()>0:
		sky = park.get_node("Winter")
		return
	sky = null
	if place==park or place is Outside:
		sky = Winter.new()
		sky.name = "Winter"
		place.add_child(sky)
		sky.build(place!=park)
	place.build()

func menu():
	_mount(park)
	park.clear()
	sound.reset()
	sound.ambience = "wind"
	shots.clear()
	notes.clear()
	overlay = ""
	card_left = 0
	step = 0
	player.reach = 1.54
	inspected = 0
	park.get_node("Winter").flakes.speed_scale = 1
	hinted = false
	total = 0
	player.spawn(Vector3(0.35,0,0.59),2.24)
	player.visible = false
	_enter("menu")

func start():
	menu()
	player.visible = false
	_enter("iron")

func _cursor():
	var free := phase in ["menu","end"] or overlay!="" or test_inputs
	if DisplayServer.get_name()!="headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if free else Input.MOUSE_MODE_CAPTURED
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func record(index: int):
	if index not in notes:
		notes.append(index)
	card = index
	card_left = 6.5

func _enter(next: String):
	var active := get_viewport().get_camera_3d()
	if active:
		last = active.global_transform
		last_fl = active.fov
	phase = next
	t = 0
	finder = false
	aim = Vector2.ZERO
	near = false
	jump_ok = false
	hud.buttons.clear()
	_cursor()
	if phase in ROAM:
		player.view.make_current()
	else:
		cine.make_current()
	match phase:
		"wake":
			player.spawn(Vector3(0,0,0.13),-2.0)
			sound.cue("start")
		"park":
			player.spawn(Park.START,0)
			record(0)
			sound.say("iron_cat")
		"bow":
			sound.cue("violin")
			player.gesture("touch",2.5)
			sound.say("violin")
		"wide":
			_mount(Outside.new())
			player.spawn(place.spawn,0)
		"climb":
			step = 0
		"curtain":
			player.gesture("touch",1.3)
			sound.cue("fabric")
		"show":
			_mount(Hall.new())
			player.visible = false
			sound.ambience = "hall"
			sound.cue("solo")
		"still":
			sound.say("opening")
			record(1)
		"flash":
			sound.ambience = "applause"
		"back":
			_mount(park)
			player.visible = true
			player.spawn(Park.VIOLIN+Vector3(0.77,0,0.53),-0.18)
		"eyes":
			player.gesture("sleep",3.1)
			sound.ambience = "arena"
		"row":
			_mount(Arena.new())
			player.spawn(place.spawn,-PI/2)
			player.reach = 1.18
			player.pitch = -0.29
		"pan":
			player.visible = false
			place.celebrate()
		"victory":
			record(2)
		"paper":
			sound.ambience = "wind"
		"dawn":
			_mount(park)
			player.reach = 1.54
			player.visible = true
			player.spawn(Vector3(0.18,0,1.52),0)
			park.develop(shots)
			sound.finale = true
			sound.cue("finish")
		"end":
			player.visible = false
	if phase not in PHOTO+["park"]:
		card_left = 0
	_objective()
	_frame(0.0)

func _step(at: Vector3,heading: float):
	if place==park and absf(at.y)<0.02:
		park.print_paw(at,heading)
	sound.cue("step",-6)

func _land(at: Vector3):
	sound.cue("step",-6)
	if phase=="row":
		_enter("pan")
	elif phase=="climb" and step<place.steps.size() and at.distance_to(place.steps[step])<0.12:
		step+=1
		player.pitch = -0.12 if step<place.steps.size() else -0.24

func _objective():
	jump_ok = false
	near = false
	match phase:
		"park": goal = Park.VIOLIN
		"back": goal = Park.CUP
		"climb":
			goal = place.window if step>=place.steps.size() else place.steps[step]
			if step<place.steps.size():
				jump_ok = player.can_land(goal)
				return
		"row":
			goal = place.seat
			jump_ok = player.can_land(goal)
			return
		_: return
	near = player.position.distance_to(goal) < (0.82 if phase=="climb" else 1.38)

func _physics_process(dt):
	if overlay!="" or saving or phase not in ROAM:
		return
	var dir := controls
	if not test_inputs:
		dir = Vector2(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),
			int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
	player.walk(dt,dir,Input.is_key_pressed(KEY_SHIFT),phase=="climb" and step>0)
	_objective()

func _process(dt):
	hud.tick(dt)
	optics.update(self)
	if overlay!="" or saving:
		return
	dt = minf(dt,0.1)
	var before := t
	t += dt
	if phase not in ["menu","end"]:
		total += dt
	sound.tick(dt)
	if sky:
		sky.flakes.position = get_viewport().get_camera_3d().global_position+Vector3(-1,3,-2)
	if place==park:
		park.animate(phase,t)
	elif place is Arena and phase not in ["victory","paper"]:
		place.tick(dt)
	elif phase=="show" or (place is Outside and place.has_method("tick")):
		place.tick(dt)
	if player.visible and phase not in ROAM:
		player.pose(dt,0.66 if (phase=="wake" and t>1.12 and t<2.52) or (phase=="dawn" and t>0.7 and t<3.9) else 0.0)
	match phase:
		"iron":
			if before<2.1 and t>=2.1:
				sound.cue("photo")
		"wake":
			if t>=1.12:
				park.pendant.hide()
				player.show()
				player.position = Vector3(0,0,0.14).lerp(Park.START,smoothstep(1.12,2.52,t))
				player.hero.rotation.y = lerp_angle(-2,0,smoothstep(2.2,3.8,t))
			if t>4.6:
				_enter("park")
				return
		"park":
			if before<7 and t>=7:
				sound.cue("string")
		"wide":
			if t>7.5:
				_enter("climb")
				return
		"climb":
			if t>21 and not hinted and step<4:
				sound.say("window")
				hinted = true
		"show":
			if t>=3.9:
				_enter("still")
				return
		"back":
			if t>4.0:
				sound.ambience = "arena" if player.position.distance_to(Park.CUP)<5 else "wind"
		"pan":
			if before<2.35 and t>=2.35:
				sound.cue("whistle")
			if before<3.05 and t>=3.05:
				sound.say("commentator")
			if t>=15:
				_enter("victory")
				return
		"dawn":
			player.position = Vector3(0.18,0,1.52).lerp(Vector3(-0.02,0,0.29),smoothstep(0.7,3.9,t))
			if before<3.7 and t>=3.7:
				player.gesture("touch",2.1)
			if before<5.7 and t>=5.7:
				player.hide()
				park.pendant.show()
				park.photos.show()
				sound.say("return")
			if t>=15.8:
				_enter("end")
				return
	if phase in CUTS and t>=LENGTH[phase]:
		_enter(CUTS[phase])
		return
	_frame(dt)

func _look(origin: Vector3,at: Vector3,fov: float,blend := 1.0):
	var target := Transform3D(Basis.looking_at(at-origin),origin)
	cine.global_transform = last.interpolate_with(target,blend)
	cine.fov = lerpf(last_fl,fov,blend)

func _frame(dt):
	match phase:
		"menu": _look(Vector3(-.84+sin(t*.19)*.12,.88,2.38),Vector3(-.65,.85,0.),43)
		"iron":
			var u := smoothstep(1.7,5.6,t)
			_look(park.lens+Vector3(0.082,0.071,0.33).lerp(Vector3(0.58,0.31,2.48),u),park.lens.lerp(Vector3(0,0.8,0),u),42)
		"wake":
			var u := smoothstep(0,2.75,t)
			_look(Vector3(1.23,1.0,1.8),Vector3(0.27,0.35,0.06),52,u)
			if t>2.75:
				player.orbit(dt)
				cine.global_transform = cine.global_transform.interpolate_with(player.view.global_transform,smoothstep(2.75,4.6,t))
				cine.fov = lerpf(52,58,smoothstep(2.75,4.6,t))
		"bow","eyes","curtain":
			var p: Vector3 = player.position
			player.face(goal,1-exp(-dt*7))
			var target := p.lerp(goal,0.55)+Vector3.UP*0.54
			_look(target+Vector3(1.4,0.04,1.1),target,48,smoothstep(0,1.25,t))
		"wide":
			var u := smoothstep(1.85,7.5,t)
			sky.env.fog_depth_begin = lerpf(24,5,u)
			sky.env.fog_depth_end = lerpf(70,36,u)
			var front := Transform3D(Basis.looking_at(place.wide_at-place.wide_from),place.wide_from)
			cine.global_transform = front.interpolate_with(player.view.global_transform,u)
			cine.fov = lerpf(55,58,u)
		"show","still","pan","victory":
			var target: Vector3 = place.look
			var fov := 50.0 if place is Hall else 49.0
			var eye: Vector3 = place.eye
			if phase=="pan":
				if t<4.25:
					target=place.screen.position
					fov=lerpf(3.83,3.54,smoothstep(.0,4.25,t))
				elif t<9.8:
					eye=Vector3(7.5,-11.95,-38.5).lerp(Vector3(4.5,-12.55,-39.2),smoothstep(4.1,10.,t))
					target=Vector3(-1.6,-13.55,-49)
					fov=30.
				else:
					fov=lerpf(55.,49.,smoothstep(9.8,15.,t))
			if phase=="show":
				eye += Vector3(0.16,0.12,0.4)*(1-smoothstep(0,3.9,t))
			_look(eye,target,lerpf(cine.fov, fov*(0.78 if finder else 1.0),1-exp(-dt*12)) if phase in PHOTO else fov)
			cine.rotate_y(aim.x)
			cine.rotate_object_local(Vector3.RIGHT,aim.y)
		"dawn","end":
			var u := smoothstep(5.2,11.6,t) if phase=="dawn" else 1.0
			_look(Vector3(1.07,0.89,2.51).lerp(Vector3(0.07,0.97,0.88),u),Vector3(0,0.58,0.17).lerp(Vector3(0,0,0.384),u),lerpf(44,40,u))

func _capture():
	if saving or phase not in PHOTO or not finder:
		return
	saving = true
	hud.hide()
	optics.glass.set_shader_parameter("find",0.)
	if DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		var frame := get_viewport().get_texture().get_image()
		if frame.get_width()>1920:
			frame.resize(1920,1080,Image.INTERPOLATE_LANCZOS)
		shots.append(ImageTexture.create_from_image(frame))
	else:
		shots.append(null)
	sound.cue("photo")
	hud.show()
	saving = false
	_enter("flash" if phase=="still" else "paper")

func panel(id: String):
	overlay = id
	sound.hold(id!="")
	if sky:
		sky.flakes.speed_scale = 1 if id=="" else 0
	hud.buttons.clear()
	_cursor()

func act(id: String):
	match id:
		"start": start()
		"exit": get_tree().quit()
		"menu": menu()
		"back": panel("")
		"album": panel("album")
		"switch": inspected = 1-inspected
		"less": sensitive = maxf(0.00055,sensitive-0.0004)
		"more": sensitive = minf(0.006,sensitive+0.0004)
		"down": player.shake = maxf(0,player.shake-0.1)
		"up": player.shake = minf(1,player.shake+0.1)
		"sound": sound.toggle()
	if id in ["less","more","down","up"]:
		preferences()

func key(k: int):
	if saving:
		return
	if k==KEY_F11:
		var full := DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if k==KEY_M:
		sound.toggle()
		return
	if overlay!="":
		if k in [KEY_ESCAPE,KEY_TAB]:
			panel("")
		elif k==KEY_Q and overlay=="pause":
			menu()
		elif overlay=="album" and k in [KEY_RIGHT,KEY_LEFT,KEY_ENTER]:
			act("switch")
		return
	if phase=="menu":
		if k in [KEY_ENTER,KEY_SPACE,KEY_E]:
			start()
		return
	if phase=="end":
		if k==KEY_R:
			start()
		elif k==KEY_ENTER:
			act("album")
		elif k==KEY_ESCAPE:
			menu()
		return
	if k==KEY_ESCAPE:
		panel("pause")
	elif k==KEY_TAB and player.jump<0:
		panel("notes")
	elif k==KEY_F and phase in ROAM:
		player.gesture("meow",0.76)
		sound.cue("meow")
	elif k==KEY_SPACE and jump_ok:
		player.leap(goal)
		jump_ok = false
	elif k==KEY_E:
		if phase=="iron":
			_enter("wake")
		elif near and player.jump<0:
			_enter({"park":"bow","back":"eyes","climb":"curtain"}[phase])

func _input(e):
	if saving:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		key(e.physical_keycode if e.physical_keycode else e.keycode)
	elif e is InputEventMouseMotion and overlay=="":
		var d: Vector2 = e.screen_relative*sensitive
		if phase in ROAM:
			player.yaw -= d.x
			player.pitch = clampf(player.pitch-d.y,-1.05,0.54)
		elif phase in PHOTO:
			aim -= d*(0.37 if finder else 0.65)
			aim = aim.clamp(Vector2(-1.3,-0.65),Vector2(1.3,0.76))
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if overlay!="" or phase in ["menu","end"]:
				act(hud.hit(e.position))
			elif phase in PHOTO:
				_capture()
		elif e.button_index==MOUSE_BUTTON_RIGHT and phase in PHOTO and overlay=="":
			finder = not finder
