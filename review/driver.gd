extends Node
## Opt-in verification in the release build. No mode is reachable from the game menu.
var game
var out:String
var success:=true

func play(episode):
	game=episode
	reparent(get_tree().root)
	var args:=OS.get_cmdline_user_args()
	var base:=ProjectSettings.globalize_path("res://build") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir()
	out=base.path_join("Review-"+game.revision)+"/"
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		push_error("Cannot create "+out)
		get_tree().quit(1)
		return
	print("Review ",out," | ",game.player.hero.coat_root.scene_file_path," | ",game.player.hero.rig.get_bone_count()," bones")
	if "--route-check" in args:
		var replay=load("res://review/route.gd").new()
		add_child(replay)
		replay.begin(game,out)
		return
	if DisplayServer.get_name()=="headless":
		get_tree().quit(1)
		return
	if "--review-motion" in args:
		await motion()
	else:
		await stills()
	print("Verification ", "OK" if success else "failed")
	game.sound.reset()
	game.sound.music.stop()
	game.queue_free()
	await get_tree().process_frame
	await get_tree().create_timer(.95).timeout
	get_tree().quit(0 if success else 1)

func shot(name:String):
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pic:=get_viewport().get_texture().get_image()
	if pic==null or pic.is_empty() or pic.save_png(out+name+".png")!=OK:
		success=false
		push_error(name)
	else: print(name," ",pic.get_size())

func stills():
	var g=game
	g.set_process(false)
	g.set_physics_process(false)
	g.hud.hide()
	g.optics.hide()
	g.optics.screen.hide()
	g.sound.toggle()
	g._enter("park")
	g.player.show()
	g.park.pendant.hide()
	g.player.spawn(Vector3(.52,.001,-4.91),0.)
	g.t=4.
	g.optics.update(g)
	await get_tree().physics_frame
	await get_tree().physics_frame
	# Both skeletons start from rest at the same marker and face the same direction.
	var before=load("res://review/cat/hero.tscn").instantiate()
	var after=g.player.hero
	g.player.add_child(before)
	var mark:Vector3=g.player.global_position
	for pose in [before,after]:
		pose.rotation.y=0.
		for i in 60:
			pose.pose(1./60.,0.,-1.,"")
		var count:=0
		for surface:MeshInstance3D in pose.rig.find_children("*","MeshInstance3D"):
			for n in surface.mesh.get_surface_count():
				count+=surface.mesh.surface_get_array_len(n)
		print("Actor ",pose.coat_root.scene_file_path," vertices ",count)
	for angle in ["camera","portrait","profile","face"]:
		if angle=="camera":
			g.player.view.make_current()
		else:
			var eye:Vector3={"portrait":Vector3(.34,.354,-.82),"profile":Vector3(1.33,.327,.008),"face":Vector3(-.045,.336,-.744)}[angle]
			var target:=Vector3(0,.28,-.218) if angle!="profile" else Vector3(0,.211,.086)
			g.cine.make_current()
			g.cine.look_at_from_position(mark+eye,mark+target,Vector3.UP)
			g.cine.fov=31. if angle!="profile" else 28.
		g.optics.update(g)
		for earlier in [true,false]:
			before.visible=earlier
			after.visible=not earlier
			await shot("cat-"+angle+("-before" if earlier else "-after"))
	before.free()
	g.player.hide()
	g._enter("wide")
	g.player.hide()
	g.hud.hide()
	if not await load("res://review/opera/compare.gd").new().shoot(g,out):success=false
	g._enter("row")
	g.hud.hide()
	if not await load("res://review/stands/compare.gd").new().shoot(g,out):success=false
	for name in ["front","corner","row","stands"]:
		for version in ["-before","-after"]:
			if not FileAccess.file_exists(out+name+version+".png"):
				success=false
				push_error(name+version)
	g._enter("show")
	g.t=2.
	g.place.tick(2.)
	g._frame(0.)
	await shot("theatre")
	g._enter("park")
	g.player.show()

func press(code:Key, down:bool):
	var event:=InputEventKey.new()
	event.physical_keycode=code
	event.keycode=code
	event.pressed=down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func move_mouse(yaw:float,pitch:float):
	var event:=InputEventMouseMotion.new()
	event.screen_relative=Vector2(game.player.yaw-yaw,game.player.pitch-pitch)/game.sensitive
	event.relative=event.screen_relative
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func wait_for(seconds:float):
	await get_tree().create_timer(seconds,false,true).timeout

func motion():
	# Feed the regular input path. Never prescribe transforms, speed, targets or poses.
	var g=game
	g._enter("wide")
	g._enter("climb")
	g.set_process_input(true)
	g.test_inputs=false
	await wait_for(.56)
	press(KEY_W,true)
	await wait_for(1.84)
	press(KEY_W,false)
	press(KEY_S,true)
	await wait_for(1.11)
	press(KEY_S,false)
	press(KEY_W,true)
	await wait_for(.81)
	press(KEY_W,false)
	await wait_for(.37)
	for i in 65:
		move_mouse(-1.28*smoothstep(0.,1.,i/64.),-.17)
		await get_tree().physics_frame
	press(KEY_F,true)
	press(KEY_F,false)
	await wait_for(.85)
	for i in 54:
		move_mouse(-1.28*(1.-smoothstep(0.,1.,i/53.)),-.19)
		await get_tree().physics_frame
	move_mouse(0.,-.19)
	press(KEY_W,true)
	while not g.jump_ok and g.t<20.:
		await get_tree().physics_frame
	press(KEY_W,false)
	if not g.jump_ok:
		success=false
		push_error("Bench not reached "+str(g.player.position))
		return
	for i in 2:
		await wait_for(.32)
		press(KEY_SPACE,true)
		press(KEY_SPACE,false)
		await wait_for(1.34)
		print("Controller landing ",g.step," ",g.player.position)
		if g.step!=i+1:success=false
	await wait_for(.52)
	g.test_inputs=true
	g.set_process_input(false)
