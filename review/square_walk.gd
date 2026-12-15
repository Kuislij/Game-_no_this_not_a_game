extends Node
## Opt-in playback of physical controls, starting with the normal exterior reveal.
## Never sets player positions, rotates the camera directly or bypasses a jump check.
var g
var output:=""
var captures:=true
var marks:={}
var failures:=0
var timings:Array[int]=[]
var previous:=0
var start:=0

func play(game):
	if "--casting" in OS.get_cmdline_user_args():
		var casting=load("res://review/casting.gd").new()
		game.add_child(casting)
		casting.play(game)
		return
	if "--plates" in OS.get_cmdline_user_args():
		var inspect=load("res://review/plates.gd").new()
		game.add_child(inspect)
		inspect.play(game)
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--take="):
			var playback=load("res://review/sequence.gd").new()
			game.add_child(playback)
			playback.play_take(game,arg.trim_prefix("--take="))
			return
	g=game
	reparent(get_tree().root)
	var args:=OS.get_cmdline_user_args()
	var dir:=ProjectSettings.globalize_path("res://build") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir()
	for a in args:
		if a.begins_with("--frames="):dir=dir.path_join(a.trim_prefix("--frames="))
	output=dir+"/"
	DirAccess.make_dir_recursive_absolute(output)
	captures=not "--skip-frames" in args
	if "--1080" in args:
		var window:=get_tree().root
		window.mode=Window.MODE_WINDOWED
		window.borderless=true
		window.size=Vector2i(1920,1080)
		window.position=Vector2i.ZERO
		await get_tree().process_frame
	g.set_process_input(true)
	g.test_inputs=false
	g._enter("wide")
	print("Winter square ",g.scene_file_path," ",g.player.hero.coat_root.scene_file_path)
	start=Time.get_ticks_msec()
	set_process(true)
	while g.phase=="wide":
		snap("01-front",1.56)
		snap("02-arrivals",5.66)
		await get_tree().physics_frame
	await pause_for(.48)
	press(KEY_W,true)
	while g.player.position.z>11.94 and g.t<5.:
		snap("03-opening",1.27)
		await get_tree().physics_frame
	press(KEY_W,false)
	for i in 55:
		aim(.70*smoothstep(.0,.78,i/54.),-.21+.329*smoothstep(.0,.83,i/54.))
		await get_tree().physics_frame
	snap("04-voices",0.)
	await pause_for(.28)
	for i in 52:
		var u:=smoothstep(.0,1.,i/51.)
		aim(.70*(1.-u),.119-.293*u)
		await get_tree().physics_frame
	press(KEY_W,true)
	while not g.jump_ok and g.t<19.:
		var z:float=g.player.position.z
		if z<10.7:snap("05-pair",.0)
		if z<9.:snap("06-crossing",.0)
		if z<7.7:snap("07-boots",.0)
		if z<6.2:snap("08-queue",.0)
		if z<4.8:snap("09-bench",.0)
		await get_tree().physics_frame
	press(KEY_W,false)
	await pause_for(.38)
	snap("10-jump",0.)
	if g.place.crowd:
		var crowd=g.place.crowd
		print("Street contacts: ",crowd.watched.size()," within 94 cm, nearest centre ",crowd.closest," m, heel strikes ",crowd.steps)
		if crowd.watched.size()<3 or crowd.closest<.29 or crowd.steps<8:failures+=1
	else:
		push_error("Missing forecourt")
		failures+=1
	print("Bench approach ",g.player.position," time ",g.t)
	for i in 5:
		if not g.jump_ok:
			push_error("Missing jump at "+str(g.player.position))
			failures+=1
			break
		press(KEY_SPACE,true)
		press(KEY_SPACE,false)
		await pause_for(.43)
		if i==0:snap("11-leap",0.)
		await pause_for(.64)
		print("Landing ",g.step," ",g.player.position)
		if g.step!=i+1: failures+=1
		if i==0:snap("12-bench",0.)
		if i==2:snap("13-awning",0.)
	if g.step==5:
		press(KEY_W,true)
		while not g.near and g.t<31.:await get_tree().physics_frame
		press(KEY_W,false)
		await pause_for(.52)
		snap("14-window",0.)
		if not g.near:failures+=1
	await pause_for(.6)
	set_process(false)
	print("Square route ", "OK" if not failures else "failed")
	if timings.size()>30:
		timings.sort()
		print("Street frame times median ",timings[timings.size()/2]*.001," p95 ",timings[int(timings.size()*.95)]*.001," ms elapsed ",Time.get_ticks_msec()-start," ms")
	g.sound.reset()
	g.sound.music.stop()
	g.queue_free()
	await get_tree().process_frame
	await get_tree().create_timer(.55).timeout
	get_tree().quit(1 if failures else 0)

func _process(_dt):
	if not is_instance_valid(g):return
	var now:=Time.get_ticks_usec()
	if previous and g.phase=="climb" and g.step==0:timings.append(now-previous)
	previous=now

func press(key:Key, down:bool):
	var event:=InputEventKey.new()
	event.physical_keycode=key
	event.keycode=key
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func aim(yaw:float,pitch:float):
	var event:=InputEventMouseMotion.new()
	event.screen_relative=Vector2(g.player.yaw-yaw,g.player.pitch-pitch)/g.sensitive
	event.relative=event.screen_relative
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func pause_for(duration:float):
	await get_tree().create_timer(duration,false,true).timeout

func snap(label:String,at:float):
	if not captures or marks.has(label) or g.t<at:return
	marks[label]=true
	await RenderingServer.frame_post_draw
	var pic:=get_viewport().get_texture().get_image()
	if pic==null or pic.is_empty() or pic.save_png(output+label+".png")!=OK: failures+=1
	else: print(label," ",g.t," s ",g.player.position)
