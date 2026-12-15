extends SceneTree
## The same rig, cloth and palette as in play. All stills stay in build/.
const Player:=preload("res://memory/arena/footballer.gd")
var lens:=Camera3D.new()
var out:="res://build/runs/fitting/"
var stage:=Node3D.new()
var grey:=StandardMaterial3D.new()

func _initialize():
	call_deferred("_start")

func light(color:Color,angles:Vector3,energy:float):
	var lamp:=DirectionalLight3D.new()
	root.add_child(lamp)
	lamp.light_color=color
	lamp.rotation_degrees=angles
	lamp.light_energy=energy

func _start():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--frames="): out="res://build/"+arg.trim_prefix("--frames=")+"/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	root.size=Vector2i(1920,1080)
	root.msaa_3d=Viewport.MSAA_4X
	root.add_child(stage)
	root.add_child(lens)
	lens.environment=Environment.new()
	lens.environment.background_mode=Environment.BG_COLOR
	lens.environment.background_color=Color("343d4a")
	lens.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	lens.environment.ambient_light_color=Color("eef4ff")
	lens.environment.ambient_light_energy=.29
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	light(Color("fff7ec"),Vector3(-32,-32,0),.94)
	light(Color("ebf6ff"),Vector3(-19,146,0),1.04)
	light(Color("eff6ff"),Vector3(-11,67,0),.22)
	grey.albedo_color=Color("bbbcc0")
	grey.roughness=.68
	var args:=OS.get_cmdline_user_args()
	if "--podium" in args:
		await podium("--series" in args)
		quit()
		return
	if "--drills" in args:
		await drills("--series" in args)
		quit()
		return
	var player:=Player.new()
	stage.add_child(player)
	player.rotation.y=PI
	player.dress(Player.Kit.HOME,33,{})
	player.pose(.34,0,0,Player.Action.RUN,0.)
	await shot("front",.99,2.1,0.)
	await shot("back",.99,2.1,180.)
	await shot("portrait",1.501,.756,-14.)
	await shot("crest",1.37,.282,4.)
	player.pose(1.3,1.56,3.8,Player.Action.RUN,0.)
	await shot("sprint",.955,2.05,55.)
	player.suit.material_override=grey
	await shot("clay",.955,2.05,55.)
	quit()

func shot(key:String,h:float,span:float,az:float,x:=0.,z:=0.,el:=0.):
	lens.size=span
	lens.transform=Transform3D(Basis.from_euler(Vector3(deg_to_rad(el),deg_to_rad(az),0)),Vector3(x,h,z))
	lens.position+=lens.basis.z*5.
	await process_frame
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	var film:=key.begins_with("finish-") or key.begins_with("lift-")
	var saved:=im.save_jpg(out+key+".jpg",.985) if film else im.save_png(out+key+".png")
	if im.get_size()!=Vector2i(1920,1080) or saved!=OK:
		push_error("Missing or incomplete "+key)
		quit(1)
	print("Shot ",key)
func podium(series:bool):
	var replay:=preload("res://memory/arena/scoreboard.gd").new()
	var monitor:=SubViewport.new()
	monitor.own_world_3d=true
	monitor.size=Vector2i(replay.WIDTH,replay.HEIGHT)
	monitor.msaa_3d=Viewport.MSAA_4X
	monitor.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(monitor)
	monitor.add_child(replay)
	replay.build(monitor)
	for i in [0,6,12,16,20,25,30,36,41,46,57,72,80,87,94]:
		replay.tick(i/24.)
		await process_frame
		await RenderingServer.frame_post_draw
		monitor.get_texture().get_image().save_png(out+"board-%03d.png"%i)
	monitor.render_target_update_mode=SubViewport.UPDATE_DISABLED
	var captain:=replay.crew[4]
	captain.reparent(stage,false)
	replay.cup.reparent(stage,false)
	for time:float in [.19,1.04,1.93]:
		replay.tick(time)
		var center:Vector3=replay.cup.position
		var mark:=str(roundi(time*100))
		await shot("lift"+mark,1.708,1.93,0.)
		await shot("elbows"+mark,1.717,1.86,82.)
		await shot("grip"+mark,center.y+.037,.393,17.,center.x,center.z,-8.)
		await shot("silver"+mark,center.y+.25,.784,-12.,center.x,center.z,-13.)
	if series:
		for i in 145:
			replay.tick(i/48.)
			await shot("lift-%04d"%i,1.692,1.94,-29.+i*.473,0.,.04,-6.)
	captain.suit.material_override=grey
	var chasing:Array[Material]=[]
	for child in replay.cup.find_children("*","MeshInstance3D",true,false):
		for n in child.mesh.get_surface_count():
			chasing.append(child.get_surface_override_material(n))
			child.set_surface_override_material(n,grey)
	await shot("clay-award",1.33,2.83,-23.)
	await shot("clay-elbows",1.781,1.65,46.)
	for child in replay.cup.find_children("*","MeshInstance3D",true,false):
		for n in child.mesh.get_surface_count():child.set_surface_override_material(n,chasing[n])
	monitor.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	captain.reparent(monitor,false)
	replay.cup.reparent(monitor,false)
	await process_frame
	await RenderingServer.frame_post_draw
	monitor.queue_free()
	await process_frame
	await RenderingServer.frame_post_draw

func drills(series:bool):
	var field:=preload("res://memory/arena/field.gd").new()
	stage.add_child(field)
	field.build()
	field.position=Vector3.ZERO
	var ground:=Node3D.new()
	stage.add_child(ground)
	ground.position.y=14.65
	var parts=preload("res://memory/arena/batch.gd").new()
	preload("res://memory/arena/turf.gd").mount(ground,parts)
	parts.add(ground,"Corners")
	field.tick(4.5,-1.)
	await shot("goal",1.2,5.51,169.,0.,-35.,-12.)
	await shot("ball",.166,.429,19.,field.ball.position.x,field.ball.position.z,-17.)
	for time:float in [3.42,4.35,5.65,6.34,7.23,8.52,10.36,13.4]:
		field.tick(4.5+time,time)
		var mark:=str(roundi(time*100))
		var pivot:=field.roster[0].player.position
		await shot("team"+mark,1.04,2.504,27.,pivot.x,pivot.z,-8.)
		if time>7.:
			await shot("team-reverse"+mark,1.209,1.821,173.,pivot.x,pivot.z,-21.)
		if time==3.42:
			await shot("shirt",1.37,.853,14.,pivot.x,pivot.z,-5.)
			var keeper:=field.roster[10].player
			await shot("keeper",1.03,2.31,13.,keeper.position.x,keeper.position.z)
	if series:
		for i in 291:
			var t:=2.17+i/30.
			field.tick(4.5+t,t)
			var pivot:=field.roster[0].player.position
			await shot("finish-%04d"%i,1.14,2.758,31.-i*.11,pivot.x,pivot.z,-7.)
	for path in field.roster:path.player.suit.material_override=grey
	await shot("clay-field",1.,2.211,10.,-2.,-49.,-5.)
