extends SceneTree
## Lighting reference only. The hero is off-screen during the actual performance.
var dest:="res://build/lighting"

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):dest="res://build/"+arg.substr(6)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	seed(12152026)
	run.call_deferred()

func run():
	root.mode=Window.MODE_WINDOWED
	root.borderless=true
	root.size=Vector2i(1920,1080)
	var g=load("res://memory/episode.tscn").instantiate()
	g.test_inputs=true
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	g.set_physics_process(false)
	g.set_process_input(false)
	for phase in ["park","wide","show","row"]:
		g._enter(phase)
		if phase=="wide":g._enter("climb")
		await physics_frame
		var point:=Vector3(.19,.0025,-2.16)
		if phase=="wide":point=Vector3(22.65,.0025,8.35)
		if phase=="show":point=Vector3(-1.4,.981,-1.23)
		if phase=="row":point=g.place.spawn
		g.player.spawn(point,0.)
		g.player.position=point
		g.player.hero.pose(0.,0.,-1.,"")
		g.player.show()
		g.hud.hide()
		g.optics.hide()
		g.optics.screen.hide()
		g.cine.make_current()
		g.cine.near=.012
		g.cine.position=point+Vector3(-.69,.325,-.76)
		g.cine.look_at(point+Vector3(0,.224,0))
		g.cine.fov=32.
		for i in 4:await process_frame
		await RenderingServer.frame_post_draw
		var pic:=root.get_texture().get_image()
		if pic.save_png(dest.path_join(phase+".png"))!=OK or pic.get_size()!=Vector2i(1920,1080):
			push_error("Capture failed at "+phase)
			quit(1)
			return
		print(phase," ",point," ",pic.get_size())
	g.queue_free()
	await process_frame
	await create_timer(.41).timeout
	quit()
