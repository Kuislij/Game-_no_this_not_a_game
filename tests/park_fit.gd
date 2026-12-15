extends SceneTree
# Measure the real gait against the visual snow, without changing its IK targets.
func _initialize():
	play.call_deferred()

var bed:Image
func sample(s:Vector2i)->float:
	var k:=roundf(bed.get_pixelv(s).r*255.)
	return (k*k-900.)*.000004

func height(p:Vector3)->float:
	if not bed:return 0.
	var xy:=(Vector2(p.x,p.z)+Vector2(7.2,46.4))*20.
	var k:=Vector2i(xy)
	var f:=xy-Vector2(k)
	var a:=sample(k)
	var b:=sample(k+Vector2i.RIGHT)
	var c:=sample(k+Vector2i.DOWN)
	var d:=sample(k+Vector2i.ONE)
	return lerpf(lerpf(a,b,f.x),lerpf(c,d,f.x),f.y)

func play():
	var path:="res://build/contact"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--frames="):path="res://build/"+arg.trim_prefix("--frames=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	var render:=DisplayServer.get_name()!="headless"
	if render:
		root.mode=Window.MODE_WINDOWED
		root.borderless=true
		root.size=Vector2i(1920,1080)
	var terrain:="res://memory/winter/snowfield/bed.png"
	if ResourceLoader.exists(terrain):bed=load(terrain).get_image()
	var game=load("res://memory/episode.tscn").instantiate()
	game.test_inputs=true
	root.add_child(game)
	current_scene=game
	game.set_process(false)
	game.set_physics_process(false)
	game.set_process_input(false)
	game._enter("park")
	game.player.show()
	game.hud.hide()
	game.optics.hide()
	game.optics.screen.hide()
	game.cine.make_current()
	var fixtures:Array[String]=[]
	for child:StaticBody3D in game.park.find_children("*","StaticBody3D",true,false):
		var dim:Vector3=child.get_child(0).shape.size
		var p:=child.global_position
		fixtures.append("%d,%.5f,%.5f,%.5f,%.5f,%.5f,%.5f"%[child.collision_layer,p.x,p.y,p.z,dim.x,dim.y,dim.z])
	fixtures.sort()
	var data:=FileAccess.open(path+"/collisions.csv",FileAccess.WRITE)
	data.store_line("\n".join(fixtures))
	data.close()
	var player=game.player
	var cat=player.hero
	player.spawn(Vector3(.19,.0025,-2.16),.0)
	var out:=FileAccess.open(path+"/pads.csv",FileAccess.WRITE)
	out.store_line("tick,foot,x,z,plant_mm,snow_mm,gap_mm")
	var low:=INF
	var high:=-INF
	var count:=0
	var errors:=0
	var fixed:={}
	var slip:=0.
	for i in 168:
		await physics_frame
		player.walk(1./60.,Vector2(0,-1) if i<155 else Vector2.ZERO,false,false)
		for paw in cat.legs:
			if not paw.fixed:
				fixed.erase(paw.pad)
				continue
			var pose:Transform3D=cat.rig.get_bone_global_pose(paw.pad)
			var rot:Basis=pose.basis*cat.rest[paw.pad].basis.transposed()
			var sole:Vector3=cat.to_global(pose.origin+rot*Vector3(0.,-.014,-.011))
			var ground:=height(sole)
			var gap:=sole.y-ground
			if i>3:
				low=minf(low,gap)
				high=maxf(high,gap)
				count+=1
				if paw.pad in fixed:slip=maxf(slip,sole.distance_to(fixed[paw.pad]))
				else:fixed[paw.pad]=sole
				out.store_line("%s,%s,%.5f,%.5f,%.3f,%.3f,%.3f"%[i,paw.pad,sole.x,sole.z,1000*sole.y,1000*ground,1000*gap])
		if render and i in [31,66,103,143,166]:
			var side:=Vector3(.605,.098,.02) if i<143 else Vector3(.188,.418,.491)
			var at:=Vector3(0.,.09,0.) if i<143 else Vector3(0.,.009,.357)
			game.cine.position=player.position+side
			game.cine.look_at(player.position+at)
			game.cine.fov=36. if i<143 else 53.
			game.sky.flakes.position=player.position+Vector3.UP*2.
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(path+"/step%d.png"%i)!=OK:errors+=1
	out.close()
	print("Bodies ",fixtures.size()," contacts ",count," prints ",game.park.prints.get_child_count()," plant to snow (mm) ",low*1000,"..",high*1000," slip (mm) ",slip*1000)
	if count<120 or game.park.prints.get_child_count()<9 or slip>.002:errors+=1
	game.queue_free()
	await process_frame
	await create_timer(.38).timeout
	quit(1 if errors else 0)
