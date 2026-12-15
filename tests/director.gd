extends SceneTree
# Camera marks in the running episode. Use -- --stills to save full-resolution frames.
var g
var output: String
var failed := false

func _initialize():
	run.call_deferred()

func take(label:String):
	if output.is_empty(): return
	await process_frame
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	if im.save_png(output+label+".png")!=OK: failed=true

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failed=true

func advance(to:float):
	while g.t+.0001<to:
		g._process(minf(.03333,to-g.t))

func run():
	if "--stills" in OS.get_cmdline_user_args() and DisplayServer.get_name()!="headless":
		output="res://build/diary%d/"%root.size.x
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	g=load("res://memory/episode.tscn").instantiate()
	g.test_inputs=true
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	g.set_physics_process(false)
	g.sound.toggle()
	await process_frame
	advance(1.)
	await take("00-title")
	g.key(KEY_2)
	check(g.phase=="menu" and not g.player.visible and not g.hud.buttons.has("classic"),"Legacy mode or early reveal")
	g.key(KEY_ENTER)
	advance(2.92)
	await take("01-lens")
	advance(6.1)
	await take("02-iron")
	g.key(KEY_E)
	for mark in [.85,1.48,1.91,2.4,2.56,2.8,2.93,3.8,4.52]:
		advance(mark)
		await take("03-wake-%.2f"%mark)
	for n in 9:
		g._process(.1)
		await physics_frame
	advance(1.3)
	await take("04-subtitle")
	check(not g.hud.glass.visible,"Caption overlaps subtitle")
	advance(7.7)
	await take("05-card")
	check(g.hud.glass.visible,"Missing history")
	g.key(KEY_ESCAPE)
	g._process(.05)
	await take("06-settings")
	g.key(KEY_ESCAPE)
	g.key(KEY_TAB)
	g._process(.05)
	await take("07-notes")
	g.key(KEY_ESCAPE)
	g.player.spawn(g.park.VIOLIN+Vector3(.32,0,1.12),0)
	g._objective()
	for n in 12:
		g._process(.08)
		await physics_frame
	await take("08-action")
	g.key(KEY_E)
	check(g.phase=="bow","Missing interaction")
	for mark in [1.32,2.38,3.42]:
		advance(mark)
		await take("09-bow-%.2f"%mark)
	g.shots=[null,null]
	g._enter("dawn")
	for mark in [2.,4.4,5.23,6.,12.]:
		advance(mark)
		await take("10-dawn-%.2f"%mark)
	g.queue_free()
	await process_frame
	await create_timer(.2).timeout
	print("Director tests ", "failed" if failed else "OK")
	quit(1 if failed else 0)
