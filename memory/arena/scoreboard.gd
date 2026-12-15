extends Node2D
## Повтор в собственном окружении. Свет не влияет на поле и трибуны.
const FACE := preload("res://assets/nunito.ttf")
const Player := preload("res://memory/arena/footballer.gd")
const Holder := preload("res://memory/arena/first/captain.gd")
const Shape := preload("res://memory/arena/shape.gd")
const INK := Color("0d131b")
const WHITE := Color("eee9d9")
const GOLD := Color("f6bd63")
const WIDTH := 1024
const HEIGHT := 576

var time := -1.0
var crew: Array[Player] = []
var cup := MeshInstance3D.new()

func build(monitor: SubViewport) -> void:
	var cam := Camera3D.new()
	cam.position = Vector3(0.,2.71,7.)
	cam.fov = 24.7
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
	rim.light_energy = 1.18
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
	glint.light_energy = 1.49
	glint.omni_range = .929
	monitor.add_child(glint)
	var wardrobe := {}
	for i in 9:
		var actor:Player = Holder.new() if i==4 else Player.new()
		monitor.add_child(actor)
		actor.dress(Player.Kit.HOME if i!=7 else Player.Kit.HOME_KEEPER,i+1,wardrobe)
		actor.position = Vector3((i-4.)*.601,.028*sin(i*3.1),-.051*absf(i-4.)+.086*sin(i*11.))
		if i==4:
			actor.position.y=.0
		actor.rotation.y = PI+.146*(i-4.)
		crew.append(actor)
	var goblet := Shape.new()
	goblet.sides = 18
	var bronze := Color("9f653e")
	var silver := Color("e4dcc6")
	goblet.loft(Vector3.ZERO,[
		Vector4(-.05,.102,.102,0),Vector4(-.035,.112,.112,0),
		Vector4(.019,.12,.12,0),Vector4(.028,.114,.114,0),
		Vector4(.041,.125,.125,0),Vector4(.070,.103,.103,0),
		Vector4(.128,.082,.082,0),Vector4(.359,.129,.129,0),
		Vector4(.501,.149,.149,0),Vector4(.541,.161,.161,0),
		Vector4(.554,.161,.161,0),Vector4(.555,.145,.145,0),
		Vector4(.519,.14,.14,0),Vector4(.465,.005,.005,0)
	],silver,1.,Basis.IDENTITY,[bronze,bronze,bronze,INK,silver,bronze,silver,silver,silver,silver,WHITE,silver,INK,INK])
	for i in 12:
		var w := Vector3(sin(i*TAU/12),0,cos(i*TAU/12))
		goblet.rod(w*.078+Vector3.UP*.083,w*.141+Vector3.UP*.482,.008,silver)
	cup.mesh = goblet.make(.21,.56)
	monitor.add_child(cup)
	tick(-1.)

func tick(elapsed: float) -> void:
	time = elapsed
	var acts := [Player.Action.OPEN,Player.Action.ARMS_UP,Player.Action.EMBRACE,Player.Action.FIST,Player.Action.HOLD,Player.Action.FIST,Player.Action.CLAP,Player.Action.ARMS_UP,Player.Action.FIST]
	for i in crew.size():
		var rising := smoothstep(.50,1.92,elapsed) if i==4 else smoothstep(.12,1.14,elapsed+.61*cos(i*2.52))
		crew[i].pose(elapsed,0.,0.,acts[i],rising)
	crew[1].embrace(0,crew[2].body,Vector3(.129,.456,.077),smoothstep(.15,.83,elapsed))
	crew[2].embrace(0,crew[3].body,Vector3(.034,.433,.09),smoothstep(.26,.87,elapsed))
	crew[5].embrace(1,crew[4].body,Vector3(-.105,.433,.09),smoothstep(.34,.96,elapsed))
	var leader:=crew[4] as Holder
	cup.transform=leader.transform*Transform3D(Holder.FLIP,Vector3.ZERO)*leader.cup_pose
	queue_redraw()

func _text(line:String, x:float, y:float, width:float, size:int, color:Color) -> void:
	var need := FACE.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	if need > width:
		size = floori(size*width/need)
	draw_string(FACE,Vector2(x-width*.5,y),line,HORIZONTAL_ALIGNMENT_CENTER,width,size,color)

func _draw() -> void:
	if time<0:
		draw_rect(Rect2(0,0,WIDTH,HEIGHT),INK)
		_text("ДОНБАСС  АРЕНА",512,321,908,94,WHITE)
		return
	# Тихая серая задняя стенка и свет от дальних трибун.
	for i in 280:
		var x := fposmod(119.576*i,WIDTH)
		var y := 282.+fposmod(39.103*i,288.)
		var tone := Color("f6dba3") if i%4 else WHITE
		tone.a = .15+.23*pow(.5+.5*sin(i+time*5.),4.)
		var s := .8+fposmod(3.43*i,2.1)
		draw_circle(Vector2(x,y),s,tone)
	draw_rect(Rect2(0,0,WIDTH,243),INK)
	for i in 26:
		draw_rect(Rect2(0,243+i*3,WIDTH,3),Color(INK,1.-i/26.))
	_text("Воспоминание · Стамбул · 20 мая 2009",512,64,938,49,Color("d4d8dc"))
	draw_line(Vector2(51,92),Vector2(973,92),Color("46535f"),2.)
	_text("Шахтёр",190,212,310,88,WHITE)
	_text("2:1",512,238,270,169,GOLD)
	_text("Вердер",834,212,315,88,WHITE)
