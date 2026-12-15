extends SceneTree
## Exercise the same button bounds and inputs as the 16:9 player window.
var g
var failed:=false

func _initialize():
	run.call_deferred()

func check(ok:bool,what:String):
	if not ok:
		push_error(what)
		failed=true

func key(code:Key):
	var e:=InputEventKey.new()
	e.physical_keycode=code
	e.pressed=true
	g._input(e)

func click(id:String):
	check(g.hud.buttons.has(id),"Missing button "+id)
	if not g.hud.buttons.has(id):return
	var p:Vector2=g.hud.buttons[id].get_center()
	var hover:=InputEventMouseMotion.new()
	hover.position=p
	g._input(hover)
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	e.position=p
	g._input(e)

func draw_frame():
	g._process(.05)
	await process_frame
	await RenderingServer.frame_post_draw

func run():
	if DisplayServer.get_name()=="headless":
		print("Presentation needs a rendered viewport")
		quit(2)
		return
	g=load("res://memory/episode.tscn").instantiate()
	g.test_inputs=true
	root.add_child(g)
	current_scene=g
	g.set_process_input(false)
	g.set_process(false)
	g.set_physics_process(false)
	await draw_frame()
	check(g.phase=="menu" and g.portrait and not g.player.visible,"Opening scene")
	check(g.hud.title.choice()=="start" and g.hud.buttons.size()==3,"Default action")
	key(KEY_UP)
	check(g.hud.title.choice()=="exit","Up wrap")
	key(KEY_DOWN)
	key(KEY_DOWN)
	key(KEY_ENTER)
	await draw_frame()
	check(g.overlay=="controls" and g.hud.buttons.size()==1,"Controls page")
	key(KEY_ESCAPE)
	await draw_frame()
	check(g.overlay=="" and g.hud.title.choice()=="controls","Restore selection")
	key(KEY_UP)
	key(KEY_ENTER)
	await draw_frame()
	check(g.phase=="iron" and not g.portrait,"Menu scenery leaked into intro")
	key(KEY_ESCAPE)
	key(KEY_Q)
	await draw_frame()
	check(g.phase=="menu" and g.portrait and g.hud.title.choice()=="start","Return from pause")
	click("controls")
	await draw_frame()
	check(g.overlay=="controls","Open controls by mouse")
	click("back")
	await draw_frame()
	check(g.overlay=="","Return by mouse")
	click("start")
	await draw_frame()
	check(g.phase=="iron" and not g.portrait,"Start by mouse")
	var captures:=[ImageTexture.create_from_image(Image.create(256,144,false,Image.FORMAT_RGBA8)),
		ImageTexture.create_from_image(Image.create(256,144,false,Image.FORMAT_RGBA8))]
	g.shots.assign(captures)
	g._enter("dawn")
	var prints:Node3D=g.park.photos
	for frame in range(1,481):
		g._process(1./30.)
		if frame in [190,207,225]:
			var visible_count:=0
			for paper in prints.get_children():
				if paper.is_visible_in_tree():visible_count+=1
			check(visible_count==[190,207,225].find(frame),"Print entrance at frame "+str(frame))
	await draw_frame()
	check(g.phase=="end" and prints.get_child_count()==2 and g.shots==captures,"Missing originals")
	click("album")
	await draw_frame()
	click("switch")
	await draw_frame()
	check(g.overlay=="album" and g.inspected==1,"Album navigation")
	click("back")
	await draw_frame()
	click("menu")
	await draw_frame()
	check(g.phase=="menu" and g.portrait and prints.get_child_count()==0,"Return from finale")
	g.queue_free()
	await process_frame
	print("Presentation tests ", "failed" if failed else "OK")
	quit(1 if failed else 0)
