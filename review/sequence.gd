extends "res://review/square_walk.gd"
## Runs only from -- --square-walk --take=...
## Segment choice is a scene entry. Movement, orbit, jump and shutter are physical input.
const VIEW:=Vector2i(1920,1080)
const STILLS:={
	"wide":[.4,1.58,3.8,4.7,5.67,6.6,7.4,8.12,8.86,9.44,10.48],
	"arena_wake":[.81,1.56,2.24,2.95,3.64,4.14,5.46],
	"climb":[.38,1.98,3.87,5.93,6.6,7.07,8.17,9.4,10.05,10.64,11.38,12.6,13.7,14.75,15.4,16.3,18.55,20.87,21.5,23.9],
	"curtain":[.19,.87,1.27,1.57,1.84,2.14,2.52,3.04,3.47,3.82],
	"show":[.1,.42,.8,1.28,1.83,2.05,2.44,2.79,3.07,3.26,3.52,3.67,3.8,3.89],
	"still":[.28,1.12,2.15,3.11],
	"row":[.19,.77,1.15,1.85,2.47,3.08,3.5,4.46],
	"pan":[.37,.64,.97,1.42,1.69,1.93,2.38,2.64,2.89,3.28,3.87,4.53,6.24,8.7,9.96,10.72,12.2,13.32,14.55],
	"victory":[.63,1.27,2.18,3.23],
	"menu":[.47,1.3],
	"back":[.44,2.1,4.35,6.37,8.06,9.45,10.48,11.3,12.4],
	"eyes":[.58,1.6,2.48,3.54,4.07],
	"end":[.35],
	"iron":[.62,1.87,2.45,3.43,4.67,5.69],
	"wake":[.48,1.25,1.93,2.46,3.33,4.,4.69,5.52],
	"park":[.28,1.5,3.43,6.24,8.4,11.3,12.5],
	"bow":[.7,2.2,3.38,4.91],
	"dawn":[.61,1.55,2.8,3.59,4.32,5.55,6.42,7.22,9.3,11.54,12.56,14.5,15.48]
}
const SAMPLES:={
	"opening":["wide",4.35,7.45],
	"crossing":["climb",5.78,7.71],
	"jump":["climb",14.99,17.1],
	"orchestra":["show",.65,3.88],
	"row":["row",1.14,3.44],
	"whistle":["pan",1.82,3.83],
	"pitch":["pan",4.7,9.75],
	"lens":["victory",1.65,3.22],
	"bowl":["pan",10.12,14.94],
	"brass":["iron",.55,5.73],
	"awakening":["wake",.15,5.73],
	"arch":["park",1.15,10.9],
	"violin":["bow",.36,5.53],
	"avenue":["back",.8,10.1],
	"cup":["eyes",.22,4.18],
	"finale":["dawn",.4,6.26],
	"sunrise":["dawn",6.4,15.51]
}
var detail:=false
var movie:=false
var finale_movie:=false
var gestures:=false
var highlights:=false
var highlight_index:=0
var running:=false
var index:=0
var trace:FileAccess
var sections:={}
var mode_name:=""
var was:=""
var elapsed:=0.
var frame_tick:=0
var copy_frame:=false
var samples:Array[String]=[]

func play_take(game,which:String):
	g=game
	mode_name=which
	reparent(get_tree().root)
	set_process(false)
	var args:=OS.get_cmdline_user_args()
	detail="--detail" in args
	var dir:=ProjectSettings.globalize_path("res://build") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir()
	output=dir.path_join(which)+"/"
	for a in args:
		if a.begins_with("--frames="):output=dir.path_join(a.trim_prefix("--frames="))+"/"
	captures=not "--skip-frames" in args
	movie=captures and "--motion" in args
	finale_movie=captures and "--finale-motion" in args
	gestures=captures and "--gestures" in args
	highlights=captures and which=="winter" and "--highlights" in args
	var folder:=output+"highlights/" if highlights else output
	if DirAccess.make_dir_recursive_absolute(folder)!=OK:
		push_error("Cannot open "+folder)
		get_tree().quit(1)
		return
	trace=FileAccess.open(output+"timeline.txt",FileAccess.WRITE)
	if not trace:
		get_tree().quit(1)
		return
	var window:=get_tree().root
	window.mode=Window.MODE_WINDOWED
	window.borderless=true
	window.size=VIEW
	# Respect the window position supplied to the review command.
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var actual:=window.get_texture().get_image().get_size()
	if actual!=VIEW or window.scaling_3d_scale!=1.:failures+=1
	note(["Take",which,g.revision,g.scene_file_path,g.player.hero.coat_root.scene_file_path])
	note(["Render",RenderingServer.get_video_adapter_name(),RenderingServer.get_current_rendering_method(),actual,window.scaling_3d_scale,window.msaa_3d,window.screen_space_aa])
	g.set_process_input(true)
	g.test_inputs=false
	seed(12041941)
	for name in SAMPLES: sections[name]=[]
	set_process(true)
	RenderingServer.frame_post_draw.connect(_drawn)
	running=true
	match which:
		"walk","weather","curtain":
			await exterior(which=="walk")
			if which=="curtain" and not failures:
				tap(KEY_E)
				await shutter("still")
		"hall":
			g._enter("show")
			await shutter("still")
		"bowl":
			await stadium()
		"park":
			await dawn_start()
		"link":
			g._enter("show")
			await shutter("still")
			await second_walk()
			if g.shots.size()!=1:failures+=1
		"winter":
			# Whole story from the menu, without a direct scene entry.
			if highlights:
				await pause_for(3.)
				tap(KEY_DOWN)
				await pause_for(1.5)
				tap(KEY_UP)
				await pause_for(1.5)
			else:
				await pause_for(1.48)
			await dawn_start()
			await exterior(false,false)
			if not failures:
				tap(KEY_E)
				await shutter("still")
				await second_walk()
				if not failures:await stadium(false)
				if not failures:await until("end",1.8 if highlights else .56,24.)
				if g.shots.size()!=2 or g.park.photos.get_child_count()!=2:failures+=1
		"duet":
			g._enter("show")
			await shutter("still")
			await stadium()
			if g.shots.size()!=2:failures+=1
		"return":
			g._enter("show")
			await shutter("still")
			await stadium()
			await until("dawn",15.64,24.)
			if g.shots.size()!=2 or not g.shots[0] or not g.shots[1]:failures+=1
		_:
			failures+=1
			push_error("Unknown sequence "+which)
	running=false
	set_process(false)
	RenderingServer.frame_post_draw.disconnect(_drawn)
	if not captures:
		var table:=FileAccess.open(output+"samples.csv",FileAccess.WRITE)
		if table:
			table.store_line("segment,unix_sec,delta_usec")
			table.store_line("\n".join(samples))
			table.close()
	for name in sections:
		var times:Array=sections[name]
		if times.size()<8:continue
		times.sort()
		note(["Timing",name,times.size(),snappedf(times[times.size()/2]*.001,.001),snappedf(times[int(times.size()*.95)]*.001,.001),snappedf(times.reduce(func(a,b):return a+b)*.001/times.size(),.001)])
	if highlights:note(["Highlights","frames",highlight_index])
	note(["Finished",which,"failures",failures,"frames",index,"photos",g.shots.size()])
	trace.close()
	g.sound.reset()
	g.sound.music.stop()
	g.queue_free()
	await get_tree().process_frame
	await get_tree().create_timer(.44).timeout
	get_tree().quit(1 if failures else 0)

func note(fields:Array):
	var line:=""
	for f in fields:line+=" "+str(f)
	trace.store_line(line.strip_edges())
	trace.flush()
	print(line)

func _process(dt):
	if not running:return
	elapsed+=dt
	var now:=Time.get_ticks_usec()
	if frame_tick>0 and not captures:
		for name in SAMPLES:
			var band:Array=SAMPLES[name]
			if g.phase==band[0] and g.t>=band[1] and g.t<band[2]:
				sections[name].append(now-frame_tick)
				samples.append("%s,%.5f,%d"%[name,Time.get_unix_time_from_system(),now-frame_tick])
	frame_tick=now
	if g.phase!=was:
		was=g.phase
		note(["Scene",index,was,elapsed,now])
	copy_frame=false
	if captures and g.phase in STILLS:
		for at in STILLS[g.phase]:
			var label:String="%s-%04d"%[g.phase,roundi(at*100)]
			if (g.t+.0001)>=at and not marks.has(label):
				marks[label]=true
				copy_frame=true
				var cam:=get_viewport().get_camera_3d()
				var env:=cam.get_world_3d().environment
				var storm:float=g.sky.snow.clock if g.sky else -1.
				var power:float=g.place.storm.get_shader_parameter("gust") if g.place.has_method("weather") else 0.
				note(["Mark",label,index,snappedf(g.t,.001),g.player.position,cam.global_position,cam.global_rotation,cam.fov,env.tonemap_exposure if env else -1,storm,power])

func _drawn():
	if not running:return
	var film:bool=movie or (finale_movie and g.phase=="dawn")
	if gestures and (g.phase in ["bow","wide","curtain","arena_wake","row"] or (g.phase=="show" and g.t<1.6)):
		film=true
	# Record at --fixed-fps 30. Give the selected cuts a gapless sequence of their own.
	var highlight:bool=highlights and (g.phase in ["menu","bow"]
		or (g.phase=="dawn" and g.t+.0001>=4.6)
		or (g.phase=="end" and g.t+.0001<1.8))
	if captures and (film or copy_frame or highlight):
		var pic:=get_viewport().get_texture().get_image()
		if pic==null or pic.is_empty():
			failures+=1
		else:
			if copy_frame and pic.save_png(output+marks.keys().back()+".png")!=OK:failures+=1
			if detail and copy_frame and g.phase=="pan" and g.t<4.25:
				# The replay is a real 3D scene inside the stadium scoreboard.
				var board:Image=g.place.screen.monitor.get_texture().get_image()
				if board==null or board.is_empty() or board.save_png(output+marks.keys().back()+"-board.png")!=OK:failures+=1
			if film and pic.save_jpg(output+"%05d.jpg"%index,.99)!=OK:failures+=1
			if highlight:
				if pic.save_jpg(output+"highlights/%05d.jpg"%highlight_index,.99)==OK:
					highlight_index+=1
				else:
					failures+=1
	index+=1

func tap(key:Key):
	press(key,true)
	press(key,false)

func click(button:MouseButton):
	for state in [true,false]:
		var event:=InputEventMouseButton.new()
		event.button_index=button
		event.pressed=state
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func until(stage:String,at:float,timeout:float):
	var deadline:=elapsed+timeout
	while elapsed<deadline and (g.phase!=stage or g.t<at):
		await get_tree().physics_frame
	if g.phase!=stage:
		failures+=1
		push_error("Did not reach "+stage+" from "+g.phase)

func orbit_to(y:float,p:float,seconds:float):
	var from:=Vector2(g.player.yaw,g.player.pitch)
	var frames:=roundi(Engine.physics_ticks_per_second*seconds)
	for i in frames:
		var to:=from.lerp(Vector2(y,p),smoothstep(0.,1.,(i+1.)/frames))
		aim(to.x,to.y)
		await get_tree().physics_frame

func exterior(profile:bool,direct:=true):
	if direct:g._enter("wide")
	await until("climb",.37,g.LENGTH.wide+2.)
	if profile:
		press(KEY_W,true)
		await pause_for(.96)
		press(KEY_W,false)
		await orbit_to(PI/2,-.035,1.38)
		press(KEY_D,true)
		await pause_for(1.13)
		press(KEY_D,false)
		press(KEY_A,true)
		await pause_for(1.21)
		press(KEY_A,false)
		press(KEY_D,true)
		await pause_for(1.24)
		press(KEY_D,false)
		await pause_for(.55)
		await orbit_to(0.,-.157,1.26)
	else:
		await orbit_to(0.,-.173,.67)
	press(KEY_W,true)
	while not g.jump_ok and g.t<23.:await get_tree().physics_frame
	press(KEY_W,false)
	var crowd=g.place.crowd
	note(["People",crowd.watched.size(),crowd.closest,crowd.steps])
	if crowd.watched.size()<3 or crowd.closest<.29:failures+=1
	await pause_for(.47)
	for i in 5:
		if not g.jump_ok:
			failures+=1
			push_error("Jump blocked "+str(g.player.position))
			return
		tap(KEY_SPACE)
		await pause_for(1.13)
		note(["Landing",i+1,index,g.player.position])
		if g.step!=i+1:failures+=1
	press(KEY_W,true)
	while not g.near and g.t<34.:await get_tree().physics_frame
	press(KEY_W,false)
	await pause_for(.85)
	if not g.near:failures+=1

func shutter(which:String):
	await until(which,1.63,g.LENGTH.curtain+6.5)
	click(MOUSE_BUTTON_RIGHT)
	if detail:
		# Ordinary finder controls. The camera, FOV limits and lighting are the
		# very same ones a player gets. No direct writes to the shot transform.
		for i in 10:click(MOUSE_BUTTON_WHEEL_UP)
		var target:=Vector2(-.017,-.115) if which=="still" else Vector2(.034,-.228)
		var event:=InputEventMouseMotion.new()
		event.screen_relative=(g.aim-target)/(g.sensitive*.47*g.zoom)
		event.relative=event.screen_relative
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		note(["Lens",which,g.zoom,g.aim])
	await pause_for(1.97)
	var prior:int=g.shots.size()
	click(MOUSE_BUTTON_LEFT)
	await pause_for(.82)
	if g.shots.size()!=prior+1 or not g.shots.back():
		failures+=1
	elif captures and which in ["still","victory"]:
		# Save the actual print from the in-game album after the shutter,
		# without replaying the frame or drawing the finder reticle over it.
		var photo:Image=g.shots.back().get_image()
		var filename:="first-photo.png" if which=="still" else "second-photo.png"
		if photo==null or photo.save_png(output+filename)!=OK:failures+=1

func stadium(direct:=true):
	if direct:
		g.player.show()
		g._enter("arena_wake")
		await until("row",.03,g.LENGTH.arena_wake+1.5)
	if g.phase!="row":return
	await pause_for(.76)
	press(KEY_W,true)
	while not g.near and g.phase=="row" and g.t<7.:await get_tree().physics_frame
	press(KEY_W,false)
	await pause_for(.35)
	if not g.near or g.jump_ok or g.player.jump>=0.:
		failures+=1
		push_error("Cannot reach the railing on foot")
		return
	tap(KEY_E)
	await until("pan",.2,3.)
	await until("victory",.29,17.)
	await shutter("victory")

func dawn_start():
	tap(KEY_ENTER)
	await until("iron",5.91,7.)
	tap(KEY_E)
	await until("park",.23,7.)
	await orbit_to(.127,-.127,.54)
	press(KEY_W,true)
	while not g.near and g.t<18.:await get_tree().physics_frame
	press(KEY_W,false)
	await pause_for(.42)
	if not g.near:
		failures+=1
		push_error("Violin out of reach "+str(g.player.position))
		return
	tap(KEY_E)
	await until("bow",5.69,7.)

func second_walk():
	await until("back",.31,4.)
	if g.phase!="back":return
	await orbit_to(-.144,-.13,.51)
	press(KEY_W,true)
	while not g.near and g.t<18.:await get_tree().physics_frame
	press(KEY_W,false)
	await pause_for(.41)
	if not g.near:
		failures+=1
		push_error("Cup out of reach "+str(g.player.position))
		return
	tap(KEY_E)
	await until("row",.03,g.LENGTH.eyes+g.LENGTH.arena_wake+1.5)
