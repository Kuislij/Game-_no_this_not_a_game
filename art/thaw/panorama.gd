extends SceneTree
## Static environment for the ironwork. The six faces never ship with the game.
## Run against a GL viewport (not --headless) before running forge.py.
const FACES = [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]
const OUT = "res://build/park-pano/"

func _initialize() -> void:
	bake.call_deferred()

func bake() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(640,640)
	root.scaling_3d_scale = 1.0
	var park = load("res://memory/winter/park.gd").new()
	root.add_child(park)
	park.build()
	park.figures.hide()
	park.pendant.hide()
	var day = load("res://memory/winter/day.gd").new()
	root.add_child(day)
	day.build(false)
	day.flakes.hide()
	day.snow.hide()
	var cam := Camera3D.new()
	cam.fov=90.
	root.add_child(cam)
	cam.position=Vector3(.32,1.08,-14.5)
	cam.current=true
	for time in 2:
		day.sunrise(float(time))
		park.figures.illuminate(float(time))
		await capture(cam,"" if time==0 else "gold-")
	print("Winter sky OK")
	quit()

func capture(cam:Camera3D,prefix:String):
	for i in FACES.size():
		var dir:Vector3=FACES[i]
		cam.look_at(cam.position+dir,Vector3.BACK if dir.y!=0 else Vector3.UP)
		for j in 3:
			await process_frame
			await RenderingServer.frame_post_draw
		var face := root.get_texture().get_image()
		if face.get_size()!=Vector2i(640,640) or face.save_png(OUT+prefix+"%d.png"%i)!=OK:
			push_error("Cannot bake park")
			quit(1)
			return
