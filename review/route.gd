extends Node
var root:Window
## Runs the authored route with real physics, viewfinder events and no teleporting.
## Add -- --screens to record real viewport frames, or -- --realtime for timed review.
var game
var screens := false
var realtime := false
var previous := ""
var seen := {}
var entered := 0
var paused_once := false
var first
var start_ms := 0
var path := "res://build/check/"
var frame_times := []
var last_frame := 0
var failed := false
var hold := 0.0
var size_requested:=Vector2i(1280,720)
var demo:=false
var intervals:={}
var previous_us:=0

func play(episode):
	reparent(get_tree().root)
	var base:=ProjectSettings.globalize_path("res://build") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir()
	var output:String=base.path_join("Review-"+episode.revision)+"/"
	if DirAccess.make_dir_recursive_absolute(output)!=OK:
		push_error("Cannot create "+output)
		get_tree().quit(1)
		return
	print("Route ",episode.scene_file_path," / ",episode.player.hero.coat_root.scene_file_path)
	begin(episode,output)

func begin(episode, export_path:=""):
	root=get_tree().root
	game=episode
	screens = "--screens" in OS.get_cmdline_user_args()
	demo="--demo" in OS.get_cmdline_user_args()
	realtime = "--realtime" in OS.get_cmdline_user_args() or demo
	if "--1080" in OS.get_cmdline_user_args():
		size_requested=Vector2i(1920,1080)
	if screens or demo:
		root.mode=Window.MODE_WINDOWED
		root.borderless=true
		root.size=size_requested
	if screens and export_path=="":
		path = "res://build/%d/"%root.size.x
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	if export_path!="":
		path=export_path
		realtime=true
		screens="--screens" in OS.get_cmdline_user_args()
	if not realtime:
		game.sound.toggle()
	start_ms = Time.get_ticks_msec()
	await get_tree().process_frame
	await get_tree().process_frame
	while is_instance_valid(game) and not failed:
		await get_tree().process_frame
		var tick:=Time.get_ticks_usec()
		if previous_us>0 and game.phase==previous and game.t>.85:
			if not intervals.has(previous):intervals[previous]=[]
			intervals[previous].append((tick-previous_us)/1000.)
		previous_us=tick
		if game.phase!=previous:
			print(game.phase," ",snapped(game.total,0.01),"s  ",game.player.position)
			previous=game.phase
			entered=Time.get_ticks_msec()
		if Time.get_ticks_msec()-entered>90000 or game.t>80:
			fail("Route timed out")
			break
		if game.saving:
			continue
		var t: float = game.t
		var p = game.player
		game.controls = Vector2.ZERO
		match game.phase:
			"menu":
				snap("00-menu")
				if t>(3.7 if demo else .8):
					game.key(KEY_ENTER)
			"iron":
				if t>2:
					snap("01-lens")
				if t>5.8:
					snap("02-iron")
				if t>6.1:
					game.key(KEY_E)
			"wake":
				if t>1.92: snap("03-reveal")
				if t>2.42:
					snap("03-wake")
			"arena_wake":
				if t>.84:snap("04-arena-wake")
			"park","climb","back","row":
				if t>0.9:
					snap("04-"+game.phase)
				if game.phase=="park" and t>7.8: snap("04-history")
				if game.phase=="back" and (game.shots.size()!=1 or game.shots[0]!=first or game.park.prints.get_child_count()<10):
					fail("Lost tracks or first print")
					break
				if game.phase=="row":
					if game.jump_ok or p.jump>=0. or absf(p.position.y)>.01:
						fail("Unexpected jump or raised support in the aisle")
						break
					if t>1.0 and realtime:
						frame_times.append(Time.get_ticks_usec()-last_frame)
				last_frame = Time.get_ticks_usec()
				if p.jump>=0:
					if p.jump>0.54:
						snap("06-"+game.phase+str(game.step))
					hold = t+(1.35 if realtime else 0.28)
					continue
				if demo and game.phase=="park":
					p.yaw=-.48*sin(t*PI/6.) if t<6. else .0
					if t>3.1 and not seen.has("meow"):
						game.key(KEY_F)
						seen["meow"]=true
				if demo and game.phase=="climb" and t<6.:
					p.yaw=.61*sin(t*PI/6.)
					p.pitch=-.21+.53*sin(t*PI/6.)
				if t<hold or t<(6.6 if realtime else 1.2):
					continue
				if game.near:
					if game.phase=="climb" and game.step!=game.place.steps.size():
						fail("Skipped a landing on the way to the window")
						break
					snap("07-"+game.phase)
					game.key(KEY_E)
				elif game.jump_ok:
					game.key(KEY_SPACE)
				else:
					var v: Vector3 = (game.goal-p.position).rotated(Vector3.UP,-p.yaw)
					game.controls = Vector2(v.x,v.z).normalized()
				if game.phase=="climb" and game.step==5:
					snap("08-ledge")
			"wide":
				hold=0
				if t>1.1:
					snap("05-wide")
			"show":
				if t>2:
					snap("09-show")
			"still","victory":
				hold=0
				if t>1.1:
					snap("10-"+game.phase)
				if not paused_once and not demo:
					paused_once=true
					var stop: float = game.place.age
					game.key(KEY_ESCAPE)
					await get_tree().process_frame
					await get_tree().process_frame
					if game.overlay!="pause" or game.place.age!=stop:
						fail("Pause or frozen performance broken")
					game.key(KEY_ESCAPE)
					game.key(KEY_TAB)
					game.key(KEY_ESCAPE)
				if demo:
					var f:=smoothstep(2.,6.,t)*(1.-smoothstep(7.,11.,t))
					game.aim=Vector2(.095*f,-.055*f)
				if t>(12.2 if demo else 9.2) and not game.finder:
					click(MOUSE_BUTTON_RIGHT)
				if t>10:
					snap("11-"+game.phase)
				if t>(16.5 if realtime else 10.4):
					click(MOUSE_BUTTON_LEFT)
					if game.hud.visible and game.saving:
						fail("HUD visible during exposure")
			"flash":
				first = game.shots[0]
				if screens and not first: fail("First photo absent")
			"pan":
				if t>2:
					snap("12-score")
				if t>7.04:
					snap("12-pitch")
			"dawn":
				if t>9.0:
					snap("13-dawn")
			"end":
				if game.shots.size()!=2 or (screens and game.shots[1]==null) or game.notes.size()!=3:
					fail("Missing prints or notes")
					break
				snap("14-end")
				if screens and not seen.has("check-saves"):
					seen["check-saves"]=true
					game._save_photos(ProjectSettings.globalize_path(path))
					for name in ["01-Opera.png","02-Arena.png"]:
						if not FileAccess.file_exists(game.print_dir.path_join(name)):
							fail("Could not save photo "+name)
				if demo and t>4.5:break
				if not demo and t>0.5:
					game.key(KEY_ENTER)
					game.key(KEY_RIGHT)
					if game.inspected!=1: fail("Album")
					game.key(KEY_ESCAPE)
					print("Elapsed wall time ",(Time.get_ticks_msec()-start_ms)/1000.0)
					if frame_times:
						frame_times.sort()
						print("Row median frame ms ",frame_times[frame_times.size()/2]/1000.0)
					game.key(KEY_R)
					if game.phase!="iron" or game.shots or game.notes:
						fail("Restart")
					game.key(KEY_ESCAPE)
					game.key(KEY_Q)
					if game.phase!="menu": fail("Menu")
					break
	for scene in intervals:
		var times:Array=intervals[scene]
		if times.size()<20: continue
		times.sort()
		print("Render ms ",scene," median=",snapped(times[times.size()/2],.01)," p95=",snapped(times[int(times.size()*.95)],.01)," frames=",times.size())
	if demo:
		print("Demo total seconds ",game.total," wall seconds ",(Time.get_ticks_msec()-start_ms)/1000.)
	game.queue_free()
	await get_tree().process_frame
	await get_tree().create_timer(0.35).timeout
	if not failed:
		print("Two exposures complete." if demo else "Memory OK: two returns, five landings, two exposures, pause, notes, album, restart.")
	get_tree().quit(1 if failed else 0)

func click(button):
	var e := InputEventMouseButton.new()
	e.pressed = true
	e.button_index = button
	game._input(e)

func snap(label: String):
	if screens and not seen.has(label):
		seen[label]=true
		await RenderingServer.frame_post_draw
		var picture := root.get_texture().get_image()
		if picture==null or picture.is_empty():
			fail("Empty viewport at "+label)
			return
		if picture.get_size()!=size_requested:fail("Unexpected frame size "+str(picture.get_size()))
		if label=="00-menu":print("Rendered size ",picture.get_size())
		if picture.save_png(path+label+".png")!=OK:
			fail("No frame "+label)

func fail(why: String):
	push_error(why+" in "+game.phase+" at "+str(game.player.position)+" target "+str(game.goal))
	failed=true
