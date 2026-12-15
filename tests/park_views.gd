extends SceneTree
func _initialize():
	study.call_deferred()

func study():
	root.mode=Window.MODE_WINDOWED
	root.borderless=true
	root.size=Vector2i(1920,1080)
	var dir:="res://build/runs/detail"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--frames="):dir="res://build/"+arg.trim_prefix("--frames=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var park=preload("res://memory/winter/park.gd").new()
	root.add_child(park)
	var sky=preload("res://memory/winter/day.gd").new()
	sky.name="Winter"
	park.add_child(sky)
	sky.build(false)
	park.build()
	park.animate("menu",0.)
	park.clear()
	var cam=Camera3D.new()
	cam.near=.017
	root.add_child(cam)
	for data in [["bark",Vector3(2.84,.6,-5.43),Vector3(3.56,.59,-5.89),52.],["boughs",Vector3(.34,.75,-4.32),Vector3(3.56,2.4,-5.89),68.],["cat",Vector3(.49,1.08,2.64),Vector3(0,.82,0),41.],["side",Vector3(2,.92,.87),Vector3(0,.78,0),46.],["mask",Vector3(-.14,1.055,.56),Vector3(-.15,1.02,0),40.],["brass",Vector3(-.11,.8,.275),Vector3(-.15,.76,.063),31.],["string",Vector3(-1.37,1.21,-15.58),Vector3(-1.52,.9,-18),47.],["trophy",Vector3(1.43,1.26,-31.97),Vector3(1.7,1.13,-35),48.],["snow",Vector3(1.14,.14,-4.5),Vector3(1.58,0,-6.1),54.],["arch",Vector3(.0,.48,-2.16),Vector3(.04,1.84,-6),57.],["peacock",Vector3(0.49,.78,-6.33),Vector3(3.02,.65,-6.56),43.],["panel",Vector3(-.56,.89,-12.24),Vector3(-3.02,1.04,-12.97),48.],["seat",Vector3(1.78,.78,.39),Vector3(2.94,.39,-1),48.],["lamp",Vector3(1.12,2.01,-3.41),Vector3(2.42,2.34,-4),45.]]:
		cam.position=data[1]
		cam.look_at(data[2])
		cam.fov=data[3]
		sky.flakes.position=cam.position+Vector3.UP*2.
		await process_frame
		await RenderingServer.frame_post_draw
		var pic:=root.get_texture().get_image()
		pic.save_png(dir.path_join(data[0]+".png"))
		print("Shot ",data[0]," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	park.queue_free()
	await process_frame
	quit()
