extends Node2D
## Повтор в собственном окружении. Свет не влияет на поле и трибуны.
const FACE := preload("res://assets/nunito.ttf")
const Player := preload("res://memory/arena/footballer.gd")
const Holder := preload("res://memory/arena/first/captain.gd")
const Goblet:=preload("res://memory/arena/silver/Chalice.glb")
const CHASE:=preload("res://memory/arena/silver/chase.gdshader")
const NUMBERS:=[22,17,8,7,33,11,5,30,18]
const MODELS:=["Mid1","Hero5","Hero2","Hero1","Hero0","Hero3","Hero4","Keeper","Mid0"]
const VARIANTS:=[1,5,2,1,0,3,4,4,0]
const INK := Color("0d131b")
const WHITE := Color("eee9d9")
const GOLD := Color("f6bd63")
const WIDTH := 1536
const HEIGHT := 864

var time := -1.0
var crew: Array[Player] = []
var cup:=Goblet.instantiate() as Node3D

func build(monitor: SubViewport) -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(0.,2.081,7.)
	cam.fov = 19.8
	cam.environment = Environment.new()
	cam.environment.background_mode = Environment.BG_COLOR
	cam.environment.background_color = Color("535b68")
	cam.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	cam.environment.ambient_light_color = Color("c2cce2")
	cam.environment.ambient_light_energy = .231
	monitor.add_child(cam)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-28,201,0)
	rim.light_color = Color("ffcb83")
	rim.light_energy = .95
	monitor.add_child(rim)
	var back := DirectionalLight3D.new()
	back.rotation_degrees = Vector3(-17,-121,0)
	back.light_color = Color("b0cceb")
	back.light_energy = .74
	monitor.add_child(back)
	# Тёплая верхняя группа слева от камеры и рассеянный свет трибун.
	# Угол даёт полутон на дальней щеке, блик серебра держим отдельно.
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-28,-37,0)
	key.light_color = Color("fff1e0")
	key.light_energy = .822
	key.light_specular = .34
	monitor.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-7,56,0)
	fill.light_color = Color("c6deff")
	fill.light_energy = .265
	fill.light_specular = .11
	monitor.add_child(fill)
	var glint := OmniLight3D.new()
	glint.position = Vector3(.444,2.52,.671)
	glint.light_color = Color("fff3db")
	glint.light_energy = .56
	glint.omni_range = .929
	monitor.add_child(glint)
	var background:=MeshInstance3D.new()
	var wall:=QuadMesh.new()
	wall.size=Vector2(7.5,4.24)
	var defocus:=ShaderMaterial.new()
	defocus.shader=preload("res://memory/arena/silver/ground.gdshader")
	wall.material=defocus
	background.mesh=wall
	background.position=Vector3(0,2.1,-3.6)
	monitor.add_child(background)
	var wardrobe := {}
	for i in 9:
		var actor:Player = Holder.new() if i==4 else Player.new()
		monitor.add_child(actor)
		var model:String=MODELS[i]
		actor.dress(Player.Kit.HOME if i!=7 else Player.Kit.HOME_KEEPER,NUMBERS[i],wardrobe,model,VARIANTS[i])
		actor.ceremony=true
		var distance:=absf(i-4.)
		actor.position = Vector3((i-4.)*.502,.041*distance-.044*sin(i*2.7),-.106*distance-.241*(i%2))
		if i==4: actor.position=Vector3.ZERO
		if i in [3,5]:actor.position.y+=.084
		if i==7:actor.position+=Vector3(.054,.065,0.)
		if i==6:actor.position.y-=.11
		actor.rotation.y = PI-.115*(i-4.)
		crew.append(actor)
	monitor.add_child(cup)
	var silver:=cup.find_child("Chalice*",true,false) as MeshInstance3D
	if not silver: silver=cup.find_children("*","MeshInstance3D")[0]
	for k in silver.mesh.get_surface_count():
		var label:=silver.mesh.surface_get_material(k).resource_name
		if label not in ["Chased","Onyx","Interior"]:continue
		var chasing:=ShaderMaterial.new()
		chasing.shader=CHASE
		chasing.set_shader_parameter("surface",["Chased","Onyx","Interior"].find(label))
		silver.set_surface_override_material(k,chasing)
	tick(-1.)

func tick(elapsed: float) -> void:
	time = elapsed
	const ACTS:=[Player.Action.FIST,Player.Action.ARMS_UP,Player.Action.CLAP,Player.Action.FIST,Player.Action.HOLD,Player.Action.FIST,Player.Action.ARMS_UP,Player.Action.WAIVE,Player.Action.CLAP]
	for i in crew.size():
		var rising := smoothstep(.50,1.92,elapsed) if i==4 else smoothstep(.13,1.08,elapsed+.51*cos(i*2.52))
		crew[i].focus=clampf((4.-i)*.214,-.7,.7)*rising
		crew[i].press=rising if i in [3,5] else 0.
		crew[i].locked=0
		if i==1 and elapsed>=.83 or i==3 and elapsed>=.87:crew[i].locked=1
		if i==5 and elapsed>=.96 or i==6 and elapsed>=1.21:crew[i].locked=2
		crew[i].pose(elapsed,0.,0.,ACTS[i],rising)
	crew[1].embrace(0,crew[2],1,Vector3(.06,.046,-.091),smoothstep(.15,.83,elapsed))
	crew[3].embrace(0,crew[4],1,Vector3(.036,-.074,-.134),smoothstep(.26,.87,elapsed))
	crew[5].embrace(1,crew[4],0,Vector3(-.03,-.061,-.133),smoothstep(.34,.96,elapsed))
	crew[6].embrace(1,crew[5],0,Vector3(-.036,.09,-.05),smoothstep(.48,1.21,elapsed))
	var leader:=crew[4] as Holder
	cup.transform=leader.transform*Transform3D(Holder.FLIP,Vector3.ZERO)*leader.cup_pose
	queue_redraw()

func _text(line:String, x:float, y:float, width:float, size:int, color:Color) -> void:
	var need := FACE.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if need > width:
		size = floori(size*width/need)
	draw_string(FACE,Vector2(x-width*.5,y),line,HORIZONTAL_ALIGNMENT_CENTER,width,size,color)

func _draw() -> void:
	draw_set_transform(Vector2.ZERO,0.,Vector2.ONE*1.5)
	if time<0:
		draw_rect(Rect2(0,0,1024,576),INK)
		_text("ДОНБАСС  АРЕНА",512,321,908,94,WHITE)
		return
	draw_rect(Rect2(0,0,1024,131),INK)
	for i in 24:
		draw_rect(Rect2(0,131+i*2,1024,2),Color(INK,1.-i/24.))
	draw_line(Vector2(51,26),Vector2(181,26),Color("935239"),2.)
	draw_line(Vector2(843,26),Vector2(973,26),Color("336857"),2.)
	_text("Воспоминание · Стамбул · 20 мая 2009",512,36,645,32,Color("d4d8dc"))
	_text("Шахтёр",241,110,336,72,WHITE)
	_text("2:1",512,118,228,104,GOLD)
	_text("Вердер",783,110,336,72,WHITE)
