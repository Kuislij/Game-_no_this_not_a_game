extends Node
## Opt-in inspection only. Borrow the actual posed models from both scenes.
## Lights, time, world-space lens and dimensions are independent of their bounds.
const SIZE:=Vector2i(1920,1080)
var out:String
var view:=SubViewport.new()
var lens:=Camera3D.new()
var record:FileAccess
var failed:=false

func play(game):
	reparent(get_tree().root)
	game.set_process(false)
	game.set_physics_process(false)
	game.set_process_input(false)
	game.test_inputs=true
	game.hud.hide()
	game.optics.hide()
	game.optics.screen.hide()
	var folder:="Casting"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--frames="):folder=arg.trim_prefix("--frames=")
	var base:=ProjectSettings.globalize_path("res://build") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir()
	out=base.path_join(folder)
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		get_tree().quit(1)
		return
	record=FileAccess.open(out.path_join("lens.txt"),FileAccess.WRITE)
	if not record:
		get_tree().quit(1)
		return
	view.size=SIZE
	view.own_world_3d=true
	view.msaa_3d=Viewport.MSAA_4X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(view)
	view.add_child(lens)
	lens.projection=Camera3D.PROJECTION_ORTHOGONAL
	lens.environment=Environment.new()
	var env:=lens.environment
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("4a5057")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("e9eef4")
	env.ambient_light_energy=.39
	light(Color("fff8ef"),Vector3(-32,-40,0),.88)
	light(Color("dce5ef"),Vector3(-17,93,0),.34)
	lens.make_current()
	await get_tree().process_frame
	game._enter("show")
	var hall=game.place
	hall.tick(2.72-hall.age)
	var solo:Node3D=hall._cast[0].actor
	var parent:=solo.get_parent()
	solo.reparent(view,false)
	await triplet("step",Vector3(-1.04,2.025,-1.47),2.28,Vector3(-1.04,2.535,-1.47))
	solo.reparent(parent,false)
	hall.tick(3.9-hall.age)
	solo.reparent(view,false)
	await triplet("leap",Vector3(.09,2.96,-1.41),1.85,Vector3(.09,3.32,-1.41))
	solo.reparent(parent,false)
	game._enter("row")
	var repeat=game.place.screen.replay
	var player:Node3D=repeat.crew[4]
	var prize:Node3D=repeat.cup
	for seconds:float in [1.15,1.93]:
		repeat.tick(seconds)
		parent=player.get_parent()
		var mount:=prize.get_parent()
		player.reparent(view,false)
		prize.reparent(view,false)
		var stage:="cup" if seconds>1.5 else "lift"
		await triplet(stage,Vector3(0,1.33,0),2.89,Vector3(0,1.864,.11))
		player.reparent(parent,false)
		prize.reparent(mount,false)
	record.close()
	print("Casting stills ",out," OK ",not failed)
	get_tree().quit(1 if failed else 0)

func light(color:Color,angles:Vector3,energy:float):
	var lamp:=DirectionalLight3D.new()
	view.add_child(lamp)
	lamp.light_color=color
	lamp.rotation_degrees=angles
	lamp.light_energy=energy

func triplet(key:String,center:Vector3,height:float,head:Vector3):
	await still(key+"-front",center,height,0.)
	await still(key+"-turn",center,height,-42.)
	await still(key+"-side",center,height,90.)
	await still(key+"-face",head,1.,-24.)

func still(key:String,center:Vector3,height:float,degrees:float):
	lens.size=height
	lens.transform=Transform3D(Basis(Vector3.UP,deg_to_rad(degrees)),center)
	lens.position+=lens.basis.z*5.
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im:=view.get_texture().get_image()
	if im.get_size()!=SIZE or im.save_png(out.path_join(key+".png"))!=OK:
		push_error("Missing or incomplete "+key)
		failed=true
	record.store_line("%s %s %.4f %s"%[key,str(lens.transform),height,str(view.size)])
