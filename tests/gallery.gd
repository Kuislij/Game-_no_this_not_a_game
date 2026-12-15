extends SceneTree
# Select camera marks directly for inexpensive CPU-rendered screenshots on Actions.
# tests/memory.gd verifies the continuous, physics-driven route separately.
var g
var path:="res://build/screens/"
var failed:=false

func _initialize():
	run.call_deferred()

func advance(seconds:float):
	var remaining:=seconds
	while remaining>.0001:
		var dt:=minf(.0333,remaining)
		g._process(dt)
		remaining-=dt

func picture(name:String):
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	if im==null or im.is_empty() or im.save_png(path+name+".png")!=OK:
		push_error(name)
		failed=true
	elif "--docs" in OS.get_cmdline_user_args():
		if im.save_webp("res://docs/screens/"+name+".webp",true,.91)!=OK:failed=true

func run():
	if DisplayServer.get_name()=="headless":
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	g=load("res://memory/episode.tscn").instantiate()
	g.test_inputs=true
	root.add_child(g)
	current_scene=g
	g.set_process_input(false)
	g.set_physics_process(false)
	g.set_process(false)
	g.sound.toggle()
	advance(2.)
	await picture("dawn-00-menu")
	g.start()
	advance(2.07)
	await picture("dawn-01-lens")
	advance(4.)
	g.key(KEY_E)
	advance(1.96)
	await picture("dawn-02-wake")
	advance(.84)
	await picture("dawn-03-cat")
	advance(3.2)
	await physics_frame
	await physics_frame
	advance(7.6)
	await picture("dawn-04-path")
	g._enter("wide")
	advance(1.65)
	await picture("dawn-05-opera")
	g._enter("show")
	advance(.95)
	await picture("dawn-06-hall")
	advance(3.7)
	g.finder=true
	advance(1.)
	await picture("dawn-07-finder")
	await g._capture()
	g._enter("row")
	g._enter("pan")
	advance(2.53)
	await picture("dawn-08-score")
	advance(4.81)
	await picture("dawn-09-pitch")
	advance(8.82)
	await picture("dawn-10-arena")
	g.finder=true
	advance(1.)
	await process_frame
	await g._capture()
	g._enter("dawn")
	advance(16.32)
	await picture("dawn-11-prints")
	g.queue_free()
	await process_frame
	await create_timer(.34).timeout
	quit(1 if failed else 0)
