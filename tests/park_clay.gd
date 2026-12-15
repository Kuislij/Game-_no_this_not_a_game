extends SceneTree
# Isolate the same sculpture meshes used by the game. No sky, mist, textures or HUD.
func _initialize():
	study.call_deferred()

func study():
	root.mode=Window.MODE_WINDOWED
	root.borderless=true
	root.size=Vector2i(1920,1080)
	await process_frame
	await RenderingServer.frame_post_draw
	var out := "res://build/clay"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--frames="): out = "res://build/" + arg.trim_prefix("--frames=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var park = preload("res://memory/winter/park.gd").new()
	var group:=Node3D.new()
	root.add_child(group)
	for obj in [park.figures,park.photos,park.pendant,park.spirit,park.prints]: park.add_child(obj)
	park.figures.build(park)
	park.spirit.hide()
	park.figures.flake.hide()
	var clay := StandardMaterial3D.new()
	clay.albedo_color=Color("a2a2a2")
	clay.roughness=.66
	clay.cull_mode=BaseMaterial3D.CULL_DISABLED
	for mesh:MeshInstance3D in park.find_children("*","MeshInstance3D",true,false):
		if not mesh.visible or mesh==park.figures.flake or mesh.get_parent()==park.spirit: continue
		var copy:=MeshInstance3D.new()
		copy.mesh=mesh.mesh
		copy.material_override=clay
		copy.transform=mesh.transform
		var node:=mesh.get_parent()
		while node!=park:
			copy.transform=node.transform*copy.transform
			node=node.get_parent()
		group.add_child(copy)
	park.free()
	var stage := WorldEnvironment.new()
	var env:=Environment.new()
	stage.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("484848")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.29
	root.add_child(stage)
	for v in [Vector3(-39,-42,.66),Vector3(-17,139,.39)]:
		var sun:=DirectionalLight3D.new()
		sun.rotation_degrees=Vector3(v.x,v.y,0)
		sun.light_energy=v.z
		sun.shadow_enabled=true
		sun.shadow_bias=.013
		sun.directional_shadow_max_distance=6.
		root.add_child(sun)
	var cam:=Camera3D.new()
	cam.near=.01
	cam.far=7.
	root.add_child(cam)
	for data in [["cat",Vector3.ZERO,.84],["strings",Vector3(-1.6,0,-18),.94],["trophy",Vector3(1.7,0,-35),1.12],["lens",Vector3(-.15,.756,.063),.004],["portrait",Vector3(-.14,1.035,-.028),0.],["violin",Vector3(-1.585,1.323,-17.94),0.],["band",Vector3(1.7,.975,-35),0.]]:
		for i in 2:
			var center:Vector3=data[1]+Vector3.UP*data[2]
			cam.fov=39.
			var dist:float=3.45*data[2] if data[0]!="lens" else .213
			if data[0]=="portrait":dist=.54
			if data[0]=="violin":dist=1.19
			if data[0]=="band":dist=1.34
			cam.position=center+Vector3(.1 if i==0 else .9,.08,.995 if i==0 else .435)*dist
			cam.look_at(center)
			await process_frame
			await RenderingServer.frame_post_draw
			var pic:=root.get_texture().get_image()
			if pic.get_size()!=Vector2i(1920,1080) or pic.save_png(out.path_join(data[0]+str(i)+".png"))!=OK:
				quit(1)
				return
	group.queue_free()
	await process_frame
	quit()
