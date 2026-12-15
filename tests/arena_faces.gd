extends SceneTree
## Off-screen roster camera. Portraits use the actual in-game levels of detail.
const Field:=preload("res://memory/arena/field.gd")
const Player:=preload("res://memory/arena/footballer.gd")
const FONT:=preload("res://assets/nunito.ttf")
const INK:=Color("0c151e")
const HOME:=Color("ff782e")
const AWAY:=Color("66dcbd")
const WHITE:=Color("f7f4e9")
var panel:=SubViewport.new()

func _initialize(): start.call_deferred()

func rect(p:Vector2,size:Vector2,color:Color):
	var r:=ColorRect.new()
	r.position=p
	r.size=size
	r.color=color
	panel.add_child(r)

func caption(s:String,p:Vector2,size:int,color:Color):
	var k:=Label.new()
	k.text=s
	k.position=p
	k.add_theme_font_override("font",FONT)
	k.add_theme_font_size_override("font_size",size)
	k.add_theme_color_override("font_color",color)
	panel.add_child(k)

func light(v:SubViewport,color:Color,angles:Vector3,energy:float):
	var lamp:=DirectionalLight3D.new()
	v.add_child(lamp)
	lamp.light_color=color
	lamp.rotation_degrees=angles
	lamp.light_energy=energy

func start():
	root.size=Vector2i(640,360)
	panel.size=Vector2i(3840,2848)
	panel.disable_3d=true
	panel.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(panel)
	rect(Vector2.ZERO,panel.size,INK)
	caption("МУРШРУТ    /    ДОНБАСС АРЕНА",Vector2(52,24),57,WHITE)
	caption("ЛИЦА ФУТБОЛИСТОВ      •      РАБОЧАЯ ВЕРСИЯ    03",Vector2(2703,41),36,Color("abc3d4"))
	var field:=Field.new()
	root.add_child(field)
	field.build()
	var watch:=[]
	for i in 24:
		var pos:=Vector2(45+(i%6)*626,137+floori(i/6.)*671)
		var stage:=SubViewport.new()
		stage.size=Vector2i(617,580)
		stage.own_world_3d=true
		stage.msaa_3d=Viewport.MSAA_4X
		stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(stage)
		var player:Player
		if i==11:
			player=Player.new()
			stage.add_child(player)
			player.dress(2,30,field.wardrobe,"Keeper",4)
		else:
			player=field.roster[i if i<11 else i-1].player
			player.reparent(stage,false)
		player.position=Vector3.ZERO
		player.rotation.y=PI+(.09 if i<12 else -.09)
		if i==11:
			player.ceremony=true
			player.rotation.y=PI-.34
			player.focus=-.24
			player.pose(2.94,0.,0.,Player.Action.WAIVE,1.)
		else:
			player.pose(.23-player.phase+.051*i,0.,0.,Player.Action.RUN,0.)
		var cam:=Camera3D.new()
		cam.projection=Camera3D.PROJECTION_ORTHOGONAL
		cam.size=.571
		cam.position=Vector3(0,1.562*player.stature,3.)
		cam.environment=Environment.new()
		cam.environment.background_mode=Environment.BG_COLOR
		cam.environment.background_color=Color("2d3948") if i<12 else Color("203941")
		cam.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
		cam.environment.ambient_light_color=Color("eef4ff")
		cam.environment.ambient_light_energy=.32
		stage.add_child(cam)
		light(stage,Color("fff1e0"),Vector3(-32,-32,0),.97)
		light(stage,Color("c9e6ff"),Vector3(-21,153,0),1.32)
		light(stage,Color("d9eaff"),Vector3(-11,67,0),.19)
		var photo:=TextureRect.new()
		photo.texture=stage.get_texture()
		photo.position=pos
		panel.add_child(photo)
		var accent:=HOME if i<12 else AWAY
		if i==23:accent=Color("ffcf71")
		rect(pos+Vector2(0,580),Vector2(617,69),Color("182432"))
		rect(pos+Vector2(0,580),Vector2(7,69),accent)
		var team:="ШАХТЁР" if i<12 else "ВЕРДЕР"
		if i==23:team="СУДЬЯ"
		if i==11:team+="   /   ВРАТАРЬ · ТАБЛО"
		if i in [10,22]:team+="   /   ВРАТАРЬ · ПОЛЕ"
		if i==0:team+="    /    КАПИТАН"
		caption(team,pos+Vector2(26,595),28,WHITE)
		if i!=23:caption("№ "+str(player.actor),pos+Vector2(487,588),38,accent)
		watch.append(stage)
	for i in 5:await process_frame
	await RenderingServer.frame_post_draw
	var filename:="res://build/arena/faces.png"
	var frame:=panel.get_texture().get_image()
	print("Portraits ",watch.size()," ",frame.get_size()," ",frame.save_png(filename))
	quit()
