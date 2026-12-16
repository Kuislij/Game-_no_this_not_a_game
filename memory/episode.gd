extends Node3D
## Non-blocking direction. Only the current set is in the tree. Retain the park for the tracks.
const Park := preload("res://memory/winter/park.gd")
const Violin := preload("res://memory/winter/violin_touch.gd")
const Winter := preload("res://memory/winter/day.gd")
const Outside := preload("res://memory/opera/outside.gd")
const Hall := preload("res://memory/opera/hall.gd")
const Arena := preload("res://memory/arena/stand.gd")
const WindowEntry := preload("res://memory/opera/window_entry.gd")
const Waking := preload("res://memory/cat/tabby/wake.gd")
const ROAM := ["park","climb","back","row"]
const PHOTO := ["still","victory"]
const CUTS := {"bow":"wide","curtain":"show","flash":"back","eyes":"arena_wake","arena_wake":"row","wide":"climb","paper":"dawn"}
const LENGTH := {"bow":6.2,"curtain":WindowEntry.LENGTH,"flash":1.45,"eyes":4.3,"paper":5.5,
	"wide":Waking.STREET+Waking.DURATION,"arena_wake":Waking.AISLE+Waking.DURATION}

var park := Park.new()
var emerge := preload("res://memory/winter/reveal.gd").new()
var action_from:=Vector3.ZERO
var window_path:Curve3D
var contact:=Vector3.ZERO
var place
var flashes
var sky
var player = preload("res://memory/player.tscn").instantiate()
var cine := Camera3D.new()
var sound := preload("res://memory/voice.gd").new()
var optics := preload("res://memory/lens.gd").new()
var hud := preload("res://memory/hud.gd").new()
const Portrait := preload("res://memory/title/portrait.gd")
var portrait:Portrait
var waking:Waking
var phase := ""
var overlay := ""
var t := 0.0
var total := 0.0
var shots := []
var notes := []
var card := -1
var card_left := 0.0
var step := 0
const FOOTSTEPS := ["step", "step3", "step4", "step2"]
var step_count:=0
var sensitive := 0.0024
var aim := Vector2.ZERO
var finder := false
var zoom:=.78
var saving := false
var hinted := false
var goal := Vector3.ZERO
var jump_ok := false
var near := false
var last := Transform3D.IDENTITY
var last_fl := 58.0
var inspected := 0
var print_status:=""
var print_dir:=""
var controls := Vector2.ZERO
var test_inputs := false
var revision:="dev"
var plain:=false

func _ready():
	if FileAccess.file_exists("res://memory/revision.txt"):
		revision=FileAccess.get_file_as_string("res://memory/revision.txt").strip_edges()
	print("Murshrut ",revision," | ",scene_file_path," | ",OS.get_name()," | ",RenderingServer.get_video_adapter_name())
	var args:=OS.get_cmdline_user_args()
	plain="--plain" in args or "--review-models" in args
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
	add_child(optics.screen)
	hud.g = self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_preferences()
	_mount(park)
	park.add_child(emerge)
	emerge.build(player.hero,park.pendant)
	menu()
	if "--square-walk" in args:
		var street=load("res://review/square_walk.gd").new()
		add_child(street)
		street.play.call_deferred(self)
		return
	if "--route-check" in args:
		test_inputs=true
		set_process_input(false)
		_cursor()
		var route=load("res://review/route.gd").new()
		add_child(route)
		route.play.call_deferred(self)
		return
	if "--review-models" in args or "--review-motion" in args:
		test_inputs=true
		set_process_input(false)
		_cursor()
		var runner=load("res://review/driver.gd").new()
		add_child(runner)
		runner.play.call_deferred(self)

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
		if plain:
			sky.snow.hide()
			sky.flakes.hide()
	place.build()

func _reset_episode():
	_mount(park)
	emerge.reset()
	emerge.sparks.scale=Vector3.ONE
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
	print_status=""
	print_dir=""
	sky.flakes.speed_scale = 1
	sky.sunrise(0.)
	step_count=0
	hinted = false
	total = 0
	player.spawn(Vector3(0.35,0,0.59),2.24)
	player.visible = false

func menu():
	_reset_episode()
	_enter("menu")

func start():
	_reset_episode()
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
	if portrait and next!="menu":
		remove_child(portrait)
		portrait.queue_free()
		portrait=null
	if waking and waking.blend>0. and next in ROAM:
		player.pose(0.)
	waking=null
	window_path=null
	phase = next
	t = 0
	finder = false
	zoom=.78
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
		"menu":
			hud.title.reset()
			if not portrait:
				portrait=Portrait.new()
				add_child(portrait)
				portrait.mount(cine)
		"wake":
			player.spawn(Vector3(-.32,0,.32),0)
			player.hero.rotation.y=-PI/2
			player.visible=true
			emerge.step(phase,0.,park.lens)
			sound.cue("start")
		"park":
			player.spawn(Park.START,0)
			record(0)
			sound.say("iron_cat")
		"bow":
			action_from=player.position
			sound.say("violin")
		"wide":
			player.visible=true
			_mount(Outside.new())
			player.spawn(place.spawn,0)
			waking=Waking.new(player.hero)
			waking.play(self,0.)
		"climb":
			step = 0
		"curtain":
			action_from=player.position
			WindowEntry.start(self)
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
			action_from=player.position
			contact=Park.CUP+Vector3(0,.14,.245)
			sound.ambience = "arena"
		"arena_wake","row":
			if not place is Arena:
				_mount(Arena.new())
				flashes=preload("res://memory/bleachers.gd").new()
				place.add_child(flashes)
				flashes.build(place.bowl)
				flashes.visible=not plain
				player.show()
				player.reach = 1.18
				player.spawn(place.spawn,-PI/2)
				player.pitch = -0.29
				player.orbit(1.)
			if phase=="arena_wake":
				waking=Waking.new(player.hero)
				waking.play(self,0.)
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
			emerge.step(phase,0.,park.lens)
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
	if sky and player.speed>1.8: sky.scatter(at,false)
	if place is Outside and place.crowd and absf(at.y)<.03:
		place.crowd.tracks.puff(at,heading,.39,.69)
		place.crowd.tracks.set_process(false)
	sound.cue("seat" if place is Arena else FOOTSTEPS[step_count%4],-6)
	step_count+=1

func _land(at: Vector3):
	if sky: sky.scatter(at,true)
	sound.cue("seat" if place is Arena else "landing",-4)
	if phase=="climb" and step<place.steps.size() and at.distance_to(place.steps[step])<0.12:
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
			goal = place.viewpoint
			near = player.position.distance_to(goal) < .84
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
	player.walk(dt,dir,not test_inputs and Input.is_key_pressed(KEY_SHIFT),phase=="climb" and step>0)
	# Поднимаем камеру до вершины прыжка, чтобы уши не сливались с карнизом.
	# orbit() каждый тик восстанавливает угол мыши. К финальной посадке
	# выходим на штатные −0,24 радиана, не сдвигая точку прыжка.
	if phase=="climb":
		var remaining:int=place.steps.size()-step
		if remaining==2:
			player.arm.rotation.x-=.26*smoothstep(.0,.71,player.jump)
		elif remaining==1:
			player.arm.rotation.x-=lerpf(.26,.12,smoothstep(.0,.97,player.jump))
	_objective()

func _process(dt):
	hud.tick(dt)
	if overlay!="" or saving:
		if not saving: optics.update(self)
		return
	dt = minf(dt,0.1)
	var before := t
	t += dt
	if phase not in ["menu","end"]:
		total += dt
	sound.tick(dt)
	if place==park:
		park.animate(phase,t)
		if phase=="dawn": sky.sunrise(smoothstep(3.84,12.12,t))
	elif place is Arena and phase not in ["victory","paper"]:
		place.tick(dt)
		flashes.frame(place.clock,place.after_goal,player.shake)
	elif phase=="show" or (place is Outside and place.has_method("tick")):
		place.tick(dt)
	if waking:
		waking.play(self,dt)
	elif phase=="curtain":
		WindowEntry.play(self,dt)
	elif player.visible and phase not in ROAM+["wake","dawn","bow","eyes"]:
		player.pose(dt)
	match phase:
		"iron":
			if before<2.1 and t>=2.1:
				sound.cue("photo")
		"wake":
			var u:=smoothstep(1.43,3.83,t)
			var pos:=Vector3(-.32,.002,.32).lerp(Park.START,u)
			pos.z+=.08*sin(PI*u)
			var tangent:=atan2(-1.02,.05-.08*PI*cos(PI*u))
			player.hero.rotation.y=lerp_angle(tangent,0.,smoothstep(3.43,4.52,t))
			_direct(pos,dt)
			emerge.step(phase,t,park.lens)
			if t>5.85:
				emerge.reset()
				_enter("park")
				return
		"bow":
			Violin.play(self,dt)
			if before<Violin.NOTE and t>=Violin.NOTE:
				sound.cue("violin")
		"eyes":
			var dest:=contact+Vector3(-.047,0,.34)
			dest.y=.002
			_direct(action_from.lerp(dest,smoothstep(.15,1.81,t)),dt)
			if t<1.46:
				player.face(dest,1.-exp(-dt*9.))
			else:
				player.face(contact+Vector3(-.047,0,0),1.-exp(-dt*10.))
			if before<1.68 and t>=1.68:
				player.gesture("touch",1.56)
			if before<3.10 and t>=3.10:
				player.gesture("sleep",1.2)
		"park":
			if before<7 and t>=7:
				sound.cue("string")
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
			_direct(Vector3(0.18,0,1.52).lerp(Vector3(-0.042,0,0.338),smoothstep(.7,3.85,t)),dt)
			player.hero.rotation.y=.176*(1.-smoothstep(3.,4.,t))
			emerge.step(phase,t,park.lens)
			if before<3.7 and t>=3.7:
				player.gesture("touch",2.1)
			if before<6.36 and t>=6.36:
				player.hide()
				emerge.reset()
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

func _direct(pos:Vector3,dt:float):
	var moved:=pos.distance_to(player.position)
	player.position=pos
	player.pose(dt,moved/maxf(dt,.001))
	if phase!="wake" or t>2.05:
		player.tracks(moved,true)

func _look(origin: Vector3,at: Vector3,fov: float,blend := 1.0):
	var target := Transform3D(Basis.looking_at(at-origin),origin)
	cine.global_transform = last.interpolate_with(target,blend)
	cine.fov = lerpf(last_fl,fov,blend)

func _frame(dt):
	match phase:
		"menu": portrait.frame(self,dt)
		"iron":
			var u := smoothstep(1.7,5.6,t)
			_look(park.lens+Vector3(0.082,0.071,0.33).lerp(Vector3(0.58,0.31,2.48),u),park.lens.lerp(Vector3(0,0.8,0),u),42)
		"wake":
			var u:=smoothstep(1.33,4.04,t)
			var at:=Vector3(-.16,.19,.3).lerp(Vector3(.73,.215,.28),u)
			_look(Vector3(.45,.58,1.29).lerp(Vector3(1.29,.34,1.33),u),at,44.,smoothstep(0.,1.43,t))
			player.orbit(dt)
			if t>3.64:
				var blend:=smoothstep(3.64,5.85,t)
				cine.global_transform=cine.global_transform.interpolate_with(player.view.global_transform,blend)
				cine.fov=lerpf(44.,58.,blend)
		"bow":
			Violin.camera(self)
		"eyes":
			var u:=smoothstep(2.04,3.61,t)
			var low:=contact+Vector3(.0,.09,.08)
			var high:=contact+Vector3(0,.135,.119)
			var from:=low+Vector3(.81,.22,.21)
			var to:=high+Vector3(.36,.03,-.112)
			_look(from.lerp(to,u),low.lerp(high,u),lerpf(47.,39.,u),smoothstep(0,1.79,t))
		"curtain":
			WindowEntry.camera(self,dt)
		"wide","arena_wake":
			waking.camera(self)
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
			_look(eye,target,lerpf(cine.fov, fov*(zoom if finder else 1.0),1-exp(-dt*12)) if phase in PHOTO else fov)
			cine.rotate_y(aim.x)
			cine.rotate_object_local(Vector3.RIGHT,aim.y)
		"dawn","end":
			var u := smoothstep(6.3,12.12,t) if phase=="dawn" else 1.0
			_look(Vector3(1.07,.89,2.51).lerp(Vector3(.885,.351,1.14),smoothstep(1.,4.21,t)).lerp(Vector3(.07,.97,.88),u),Vector3(0,.58,.17).lerp(Vector3(.0,.26,.241),smoothstep(1.,4.21,t)).lerp(Vector3(0,0,.384),u),lerpf(44,40,u))

	if sky:
		var eye:=get_viewport().get_camera_3d().global_position
		sky.flakes.position=eye+Vector3(-1,3,-2)
		var gust:float=0. if plain else sky.snow.move(dt,phase,t,eye)
		if place==park:
			sky.env.fog_depth_end=30.-gust*9.6
			sky.env.fog_depth_begin=2.4-gust*.7
		elif place is Outside:
			place.weather(phase,t,gust,sky)
			if place.crowd:place.crowd.advance(dt,self,gust)
	optics.update(self)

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
	if place is Outside and place.crowd:place.crowd.audio.hold(id!="")
	if sky:
		sky.flakes.speed_scale = 1 if id=="" else 0
	hud.buttons.clear()
	_cursor()

func _save_photos(root_path:=""):
	if shots.size()!=2 or not shots[0] or not shots[1]:return
	if not print_dir.is_empty():
		OS.shell_open(print_dir)
		return
	if root_path.is_empty():root_path=OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if root_path.is_empty():root_path=OS.get_user_data_dir()
	var destination:=root_path.path_join("Murshrut").path_join(str(Time.get_unix_time_from_system()).replace(".","-"))
	if DirAccess.make_dir_recursive_absolute(destination)!=OK:
		print_status="Не удалось создать папку"
		return
	for i in 2:
		var photo:Image=shots[i].get_image()
		if photo.save_png(destination.path_join(["01-Opera.png","02-Arena.png"][i]))!=OK:
			print_status="Не удалось записать снимок"
			return
	print_status="Сохранено в «Изображения / Murshrut»"
	print_dir=destination

func act(id: String):
	match id:
		"start": start()
		"exit": get_tree().quit()
		"menu": menu()
		"back": panel("")
		"album": panel("album")
		"controls": panel("controls")
		"switch": inspected = 1-inspected
		"save": _save_photos()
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
		if k in [KEY_ESCAPE,KEY_TAB] or (overlay=="controls" and k in [KEY_ENTER,KEY_SPACE,KEY_E]):
			panel("")
		elif k==KEY_Q and overlay=="pause":
			menu()
		elif overlay=="album" and k==KEY_S:
			_save_photos()
		elif overlay=="album" and k in [KEY_RIGHT,KEY_LEFT,KEY_ENTER]:
			act("switch")
		return
	if phase=="menu":
		if k in [KEY_ENTER,KEY_SPACE,KEY_E]:
			act(hud.title.choice())
		elif k in [KEY_DOWN,KEY_S,KEY_TAB]:
			hud.title.step(1)
		elif k in [KEY_UP,KEY_W]:
			hud.title.step(-1)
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
		if player.jump>=0: sound.cue("jingle",1.)
		jump_ok = false
	elif k==KEY_E:
		if phase=="iron":
			_enter("wake")
		elif near and player.jump<0:
			_enter({"park":"bow","back":"eyes","climb":"curtain","row":"pan"}[phase])

func _input(e):
	if saving:
		return
	if e is InputEventKey and e.pressed and not e.echo:
		key(e.physical_keycode if e.physical_keycode else e.keycode)
	elif e is InputEventMouseMotion and overlay=="":
		var d: Vector2 = e.screen_relative*sensitive
		if phase=="menu":
			hud.title.hover(hud.hit(e.position))
		elif phase in ROAM:
			player.yaw -= d.x
			player.pitch = clampf(player.pitch-d.y,-1.05,0.54)
		elif phase in PHOTO:
			aim -= d*(.47*zoom if finder else .65)
			aim = aim.clamp(Vector2(-1.3,-0.65),Vector2(1.3,0.76))
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT:
			if overlay!="" or phase in ["menu","end"]:
				act(hud.hit(e.position))
			elif phase in PHOTO:
				_capture()
		elif phase in PHOTO and overlay=="":
			if e.button_index==MOUSE_BUTTON_RIGHT:
				finder = not finder
				sound.cue("focus",-9.)
			elif finder and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
				zoom=clampf(zoom*(.897 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1.115),.30,1.08)
			elif e.button_index==MOUSE_BUTTON_MIDDLE:
				zoom=.78
				aim=Vector2.ZERO
