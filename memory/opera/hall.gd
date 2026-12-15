extends "res://memory/opera/workshop.gd"
## An imagined winter ballet, seen above the orchestra. No engine TIME or Tweens:
## withholding tick() freezes every animated prop while the photographer looks around.
var eye := Vector3(4.35,7.23,15.63)
var look := Vector3(0,4.96,-1.7)
var age := 0.0
const GOLD := Color("ebb765")
const FIRE := Color("ffdca0")
const LIGHT_STONE := Color("f6dcad")
const FRIEZE := Color("a55339")
const CANVAS := Color("cda97f")
const HONEY := Color("db8f50")
const HEM := Color("dfa450")
const DEPTH := Color("301727")
const CREAM := Color("ffeacc")
const SKIN := Color("eab697")
const SILK := Color("fff3db")
const FROST := Color("b1dcfb")
const GLOW_SHADER := preload("res://memory/opera/aura.gdshader")
const CLOTH_SHADER := preload("res://memory/opera/velour.gdshader")
const CYC_SHADER := preload("res://memory/opera/night.gdshader")
const CENTRE := Vector3(0,0,6.1)

var _cloth: Array[ShaderMaterial] = []
var _cast: Array[Dictionary] = []
var _crowd: Array[Node3D] = []
var _dust: Node3D
var _snow: Node3D
var _baton: Node3D

func build() -> void:
	setup()
	_house_lights()
	_stage()
	_cyclorama()
	_pit()
	_auditorium()
	_chandelier()
	_sconces()
	flush()
	_company()
	_motes()
	tick(0.0)

func tick(dt: float) -> void:
	age += dt
	for fabric in _cloth:
		fabric.set_shader_parameter("show_time",age)
	for i in _cast.size():
		_dance(_cast[i],i)
	for i in _crowd.size():
		_crowd[i].rotation.y = sin(age*1.35+0.97*i)*0.147
		_crowd[i].rotation.x = cos(age*2.08+i*0.53)*0.037
	_dust.position = Vector3(sin(age*0.9)*0.16,age*0.104,cos(age*0.74)*0.14)
	_snow.position = Vector3(sin(age*1.2)*0.14,-age*0.47,0)
	_baton.rotation.x = 0.72*cos(age*6.4)
	_baton.rotation.z = -0.5+0.45*sin(age*3.2)

func _house_lights() -> void:
	var house := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("200f1a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("fbbed6")
	env.ambient_light_energy = 0.26
	house.environment = env
	add_child(house)
	bulb_at(Vector3(0,10.5,6.1),Color("ffcc8f"),1.53,17)
	bulb_at(Vector3(0,7,17),Color("ffd491"),0.64,9)
	for s in [-1,1]:
		bulb_at(Vector3(8.7*s,8.75,6),Color("ffbf76"),1.3,9)
		bulb_at(Vector3(5.55*s,3.54,0.44),Color("ff9c52"),1.53,7)
		_spot(Vector3(5.8*s,8.15,-1),Vector3(-1.75*s,1.0,-2.36),Color("aacdff"),8.2,22)
		_aura(Vector3(2.2*s,4.61,-2.6),Vector2(4.3,10.2),Color(0.57,0.71,1.0,0.13),true, -0.68*s)
	_spot(Vector3(1,7.88,-0.88),Vector3(0,1.5,-1.6),Color("fff0d6"),5.25,21)
	_aura(Vector3(0.52,4.7,-1.15),Vector2(4.5,8.8),Color(1.0,0.73,0.42,0.15),true,-0.15)

func _spot(p: Vector3, at: Vector3, col: Color, power: float, angle: float) -> void:
	var spot := SpotLight3D.new()
	add_child(spot)
	spot.position = p
	spot.look_at(at,Vector3.UP)
	spot.light_color = col
	spot.light_energy = power
	spot.spot_angle = angle
	spot.spot_range = p.distance_to(at)+3.5
	spot.spot_attenuation = 0.91
	spot.shadow_enabled = true
	spot.shadow_bias = 0.061
	spot.shadow_opacity = 0.58
	spot.shadow_normal_bias = 0.68

func _aura(p: Vector3, size: Vector2, c: Color, shaft := false, angle := 0.0) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var mat := ShaderMaterial.new()
	mat.shader = GLOW_SHADER
	mat.set_shader_parameter("tint",c)
	mat.set_shader_parameter("shaft",shaft)
	var haze := surface_node(quad,mat,p,Basis(Vector3.BACK,angle))
	haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _stage() -> void:
	# Proscenium, nested plaster mouldings, leafy red-and-gold trim and footlights.
	box(Vector3(0,0.34,-5.0),Vector3(24,1.2,10.46),WOOD,PLAIN)
	for i in 41:
		box(Vector3(0,0.955,-9.6+i*0.24),Vector3(16,0.05,0.238),Color("694c51").lightened(rng.randf()*0.029),PLAIN)
	box(Vector3(0,0.60,0.23),Vector3(16,0.76,0.44),WINE,VELVET)
	for i in 33:
		ball(Vector3((i-16)*0.41,1.0,0.18),Vector3(0.072,0.051,0.062),FIRE,LIT)
	box(Vector3(0,11.02,-0.56),Vector3(35,5.9,1.0),CANVAS,PLAIN)
	for s in [-1,1]:
		box(Vector3(11.62*s,4.1,-0.54),Vector3(9.8,8.2,1.0),CANVAS,PLAIN)
		box(Vector3(9.9*s,3.0,-5),Vector3(3.0,11,9),BLACK,PLAIN)
	for trim in [[0,0.31,0.57,IVORY],[0.20,0.065,0.64,GOLD],[0.33,0.21,0.58,LIGHT_STONE],
			[0.47,0.10,0.67,IVORY],[0.66,0.29,0.48,FRIEZE],[0.85,0.10,0.66,GOLD],
			[1.02,0.3,0.55,LIGHT_STONE],[1.22,0.18,0.61,IVORY]]:
		frame(Vector3(0,3.61,0),13.56+2*trim[0],8.98+2*trim[0],trim[1],trim[2],trim[3])
	for i in 73:
		var x := 0.204*(i-36)
		var rot := Basis(Vector3.BACK, PI*0.25)
		box(Vector3(x,8.76,0.267),Vector3(0.142,0.142,0.074),GOLD,METAL,rot)
		ball(Vector3(x,8.76,0.323),Vector3.ONE*0.092,IVORY)
	for side in [-1,1]:
		for i in 43:
			var p := Vector3(7.44*side,0.15+i*0.202,0.267)
			box(p,Vector3(0.135,0.135,0.08),GOLD,METAL,Basis(Vector3.BACK,PI/4))
			ball(p+Vector3.BACK*0.049,Vector3.ONE*0.087,IVORY)
		_drape(side)
	# Scalloped pelmet with a fine gilded border.
	for i in 126:
		var a := i*0.11-6.875
		var h := 0.73+0.29*pow(absf(sin(a*PI/4.6+PI/2)),0.74)
		var z := -0.44+sin(a*15.0)*0.071
		column(Vector3(a,8.26-h/2,z),0.19,h,WINE.lightened(0.03),VELVET)
		ball(Vector3(a,8.26-h,z),Vector3(0.19,0.055,0.19),HEM,METAL)

func _drape(side: int) -> void:
	var model := PlaneMesh.new()
	model.orientation = PlaneMesh.FACE_Z
	model.size = Vector2(3.25,7.38)
	model.subdivide_width = 112
	model.subdivide_depth = 37
	var mat := ShaderMaterial.new()
	mat.shader = CLOTH_SHADER
	mat.set_shader_parameter("fibres",preload("res://memory/opera/velour_velvet_diff_1k.jpg"))
	mat.set_shader_parameter("edge",float(side))
	_cloth.append(mat)
	var node := surface_node(model,mat,Vector3(5.78*side,4.68,-0.89))
	node.custom_aabb = AABB(Vector3(-3.5,-4,-1),Vector3(7,8,2))
	for j in 3:
		line(Vector3(5.29*side,4.28+j*0.031,-0.61),Vector3(6.88*side,4.04+j*0.031,-0.64),0.035,GOLD)
	line(Vector3(5.56*side,4.21,-0.56),Vector3(5.49*side,3.73,-0.58),0.022,HONEY)
	ball(Vector3(5.49*side,3.73,-0.58),Vector3(0.11,0.13,0.11),GOLD,METAL)
	for i in 11:
		var x := (5.49+float(i-5)*0.008)*side
		line(Vector3(x,3.71,-0.58),Vector3(x+(i-5)*0.008,3.49,-0.58),0.008,GOLD)


func _cyclorama() -> void:
	var model := QuadMesh.new()
	model.size = Vector2(18,9)
	var mat := ShaderMaterial.new()
	mat.shader = CYC_SHADER
	surface_node(model,mat,Vector3(0,5.50,-9.41))
	for k in 2:
		var col := Color("6286b3") if k == 0 else Color("203661")
		for i in 26:
			var x := rng.randf_range(-8,8)
			var h := rng.randf_range(0.65,3.8) * (0.57+0.078*absf(x))
			var z := -8.97+k*0.67+rng.randf()*0.22
			box(Vector3(x,1+h*0.45,z),Vector3(0.043,h*0.91,0.024),col,LIT)
			for j in 9:
				var p := Vector3(x,1+h*(1-j*0.093),z)
				for s in [-1,1]:
					var v := Vector3(0.038*(j+1)*s,-0.17-j*0.022,0)*h
					box(p+v*0.5,Vector3(v.length(),h*0.049,0.035),col,LIT,Basis(Vector3.BACK,atan2(v.y,v.x)))
		for i in 11:
			ball(Vector3(rng.randf_range(-8,8),1.0,-7.55+k*0.5),Vector3(4,rng.randf_range(0.44,1.3),0.74),FROST.darkened(k*0.3),LIT)
	# Flat painted birch cutouts nearest the wings.
	for s in [-1,1]:
		for i in 5:
			var p := Vector3((4.19+0.69*i)*s,0.99,-5.7-rng.randf())
			var a := p
			for j in 12:
				var b := a+Vector3(rng.randf_range(-0.2,0.2),0.57,0)
				line(a,b,0.076-j*0.004,FROST,LIT)
				if j>3:
					var v := Vector3(rng.randf_range(0.5,1.3)*s*(1 if j%2 else -1),1.1,0)
					line(a,a+v,0.016,FROST,LIT)
					line(a+v*0.37,a+v*0.72+Vector3.UP*0.66,0.011,FROST,LIT)
				a = b

func _pit() -> void:
	# Round orchestra pit, wood panelling, music stands, violin bows and conductor.
	var p := Vector3(0,0,0.15)
	ellipse(p+Vector3.UP*0.42,7.34,3.88,0.26,1.05,HONEY,PLAIN,-PI*0.5,PI*0.5,46)
	ellipse(p+Vector3.UP*0.986,7.34,3.88,0.31,0.092,BRASS,METAL,-PI*0.5,PI*0.5,46)
	ellipse(p+Vector3.UP*0.147,7.34,3.88,0.28,0.14,WOOD,PLAIN,-PI*0.5,PI*0.5,46)
	for i in 39:
		var theta := (i-19)*PI/40
		box(p+Vector3(7.5*sin(theta),0.48,4.0*cos(theta)),Vector3(0.06,0.94,0.06),WOOD,PLAIN)
	for j in 3:
		for i in range(-8,9):
			if absi(i)>8-j or (i==0 and j<2):
				continue
			var x := (i+(j%2)*0.46)*0.71
			var z := 0.79+0.82*j-absf(x)*0.05
			var f := Vector3(x,0,z)
			var jacket := DARK.lightened(rng.randf()*0.039)
			ball(f+Vector3.UP*0.38,Vector3(0.46,0.63,0.29),jacket,PLAIN)
			ball(f+Vector3.UP*0.627,Vector3(0.426,0.22,0.265),jacket,PLAIN)
			ball(f+Vector3.UP*0.84,Vector3(0.19,0.245,0.215),SKIN,PLAIN)
			ball(f+Vector3(0,0.91,-0.018),Vector3(0.21,0.175,0.22),WOOD,PLAIN)
			for s in [-1,1]:
				line(f+Vector3(0.165*s,0.625,0),f+Vector3(0.22*s,0.517,0.125),0.05,jacket,PLAIN)
				line(f+Vector3(0.22*s,0.517,0.125),f+Vector3(0.18*s,0.708,0.248),0.039,jacket,PLAIN)
				ball(f+Vector3(0.18*s,0.708,0.248),Vector3.ONE*0.08,SKIN,PLAIN)
			box(f+Vector3(0,0.82,0.31),Vector3(0.4,0.25,0.031),IVORY,PLAIN,Basis(Vector3.RIGHT,0.87))
			column(f+Vector3(0,0.42,0.32),0.024,0.87,BRASS,METAL)
			line(f+Vector3(0.13,0.65,0.18),f+Vector3(rng.randf_range(-0.25,0.08),rng.randf_range(0.98,1.36),0.38),0.009,BRASS)
			ball(f+Vector3(0.16,0.64,0.18),Vector3(0.23,0.09,0.39),HONEY,METAL)
	ball(Vector3(0,0.86,1.94),Vector3(0.52,0.82,0.33),BLACK,PLAIN)
	ball(Vector3(0,1.39,1.95),Vector3(0.215,0.28,0.24),SHELL,PLAIN)
	line(Vector3(0.2,1.1,1.94),Vector3(0.39,1.36,2.1),0.06,BLACK)
	flush()
	_baton = group_node("Conductor", Vector3(-0.2,1.11,1.94))
	line(Vector3.ZERO,Vector3(0,0.34,0),0.056,BLACK)
	line(Vector3(0,0.34,0),Vector3(0.17,0.61,0),0.014,SILK,LIT)
	flush(_baton)

func _auditorium() -> void:
	box(Vector3(0,-0.26,10),Vector3(35,0.47,30),DEPTH,PLAIN)
	box(Vector3(0,12.76,10),Vector3(38,0.35,37),CANVAS)
	box(Vector3(0,6.35,21),Vector3(32,13.4,0.48),SHELL)
	for side in [-1,1]:
		box(Vector3(14.38*side,6,9),Vector3(0.82,13.5,23),SHELL)
		for y in [2.4,2.53,3.11,3.24,9.34,9.46,10.06,10.2]:
			box(Vector3(13.99*side,y,8),Vector3(0.34,0.088,20),LIGHT_STONE)
		for i in 31:
			for y in [2.79,9.74]:
				column(Vector3(13.88*side,y,0.08+i*0.64),0.39,0.066,GOLD,METAL,Basis(Vector3.BACK,PI/2))
		for z in [2.47,6.83,11.23]:
			_root = Transform3D(Basis(Vector3.UP,-side*PI/2),Vector3(13.86*side,1.34,z))
			box(Vector3.ZERO,Vector3(1.47,2.65,0.15),WOOD,PLAIN)
			frame(Vector3.ZERO,1.51,2.76,0.13,0.31,IVORY)
			_root = Transform3D.IDENTITY
	# Main floor and rising stalls.
	for j in 16:
		var y := 0.06+j*0.081
		var z := 4.65+j*0.79
		box(Vector3(0,y*0.5-0.05,z),Vector3(25,y,0.82),SEAT,VELVET)
		for i in range(-18,19):
			if abs(i)==10 or (j<3 and abs(i)>15):
				continue
			var x := 0.61*(i+0.32*(j%2))
			_person(Vector3(x,y,z),x*0.034)
	flush()
	# Upper balcony and scalloped side boxes, rosettes and gold-rimmed lights.
	for i in range(-22,23):
		var angle := i*0.085
		var rad := Vector3(12.1*sin(angle),0,13.32*cos(angle))
		_root = Transform3D(Basis(Vector3.UP,angle),CENTRE+rad)
		var cord := 1.05+0.093*absf(sin(angle))
		box(Vector3(0,4.31,0.31),Vector3(cord+0.04,0.34,4.05),CANVAS)
		box(Vector3(0,4.85,-1.62),Vector3(cord+0.03,1.16,0.36),SHELL,PLAIN)
		for y in [4.27,4.38,4.68,5.27,5.34]:
			box(Vector3(0,y,-1.84),Vector3(cord+0.037,0.041,0.056),GOLD,METAL)
		for j in 5:
			var x := (j-2)*0.20
			ball(Vector3(x,4.54,-1.82),Vector3(0.125,0.115,0.082),BRASS,METAL)
		ball(Vector3(0,4.98,-1.84),Vector3(0.22,0.22,0.11),FIRE,LIT)
		box(Vector3(0,5.43,-1.65),Vector3(cord+0.057,0.15,0.44),SEAT,VELVET)
		# Upper row of portraits between engaged columns.
		var back := Vector3(0,8.48,1.34)
		box(back,Vector3(cord+0.18,7.42,0.26),CANVAS)
		box(back,Vector3(0.64,2.10,0.31),WINE,VELVET)
		column(back+Vector3.UP*1.03,0.63,0.31,WINE,VELVET,Basis(Vector3.RIGHT,PI/2))
		arch(back+Vector3(0,1.03,-0.17),0.36,0.08,0.15,IVORY,STONE,12)
		for side in [-1,1]:
			box(back+Vector3(0.36*side,-0.15,-0.17),Vector3(0.07,2.4,0.11),IVORY)
		if i%6!=0:
			var bust := back+Vector3(0,0.41,-0.27)
			ball(bust+Vector3.UP*0.17,Vector3(0.27,0.39,0.28),IVORY)
			ball(bust-Vector3.UP*0.09,Vector3(0.48,0.24,0.26),IVORY)
			box(bust-Vector3.UP*0.25,Vector3(0.57,0.12,0.37),LIGHT_STONE)
			box(bust-Vector3.UP*0.69,Vector3(0.39,0.81,0.21),SHELL)
		column(back+Vector3(0.544,0,-0.15),0.2,3.9,LIGHT_STONE)
		box(back+Vector3(0.54,1.87,-0.17),Vector3(0.34,0.24,0.38),GOLD,METAL)
		ball(back+Vector3(0.535,2.13,-0.17),Vector3(0.22,0.32,0.28),LIGHT,LIT)
		for y in [10.26,10.73,11.09,11.3]:
			box(Vector3(0,y,1.09),Vector3(1.21,0.133,0.62),LIGHT_STONE)
		if i%5 != 0:
			for n in 2:
				var z := -0.83+n*0.78
				for sign_x in [-1,1]:
					_person(Vector3(0.253*sign_x,4.66+n*0.42,z),0)
	_root = Transform3D.IDENTITY
	flush()
	# A velvet rim directly below the lens.
	_root = Transform3D(Basis(Vector3.UP,0.246),eye)
	box(Vector3(0,-1.7,1.08),Vector3(4.6,0.45,3.54),WOOD)
	box(Vector3(0,-1.01,-0.72),Vector3(4.6,0.8,0.28),SHELL)
	for z in [-0.88,2.75]:
		for y in [-0.71,-1.29,-1.52]:
			box(Vector3(0,y,z),Vector3(4.61,0.065,0.074),GOLD,METAL)
	for i in 13:
		ball(Vector3((i-6)*0.334,-1.01,-0.887),Vector3(0.134,0.134,0.073),FIRE,LIT)
	box(Vector3(0,-0.59,-0.72),Vector3(4.61,0.11,0.29),SEAT,VELVET)
	line(Vector3(-2.31,-0.56,-0.72),Vector3(2.31,-0.56,-0.72),0.091,WINE,VELVET)
	line(Vector3(-2.31,-0.598,-0.63),Vector3(2.31,-0.598,-0.63),0.009,GOLD)
	for s in [-1,1]:
		box(Vector3(2.04*s,-1.56,1.57),Vector3(0.44,2.24,4.06),SHELL)
		box(Vector3(2.04*s,-0.48,1.57),Vector3(0.53,0.13,4.06),WINE,VELVET)
		box(Vector3(2.04*s,-2.16,-0.39),Vector3(0.53,1.34,0.47),SHELL)
	_root = Transform3D.IDENTITY

func _person(p: Vector3, yaw: float) -> void:
	var origin := _root
	_root = origin*Transform3D(Basis(Vector3.UP,yaw),p)
	box(Vector3(0,0.45,0.235),Vector3(0.51,0.81,0.10),SEAT,VELVET,Basis(Vector3.RIGHT,0.091))
	ball(Vector3(0,0.86,0.266),Vector3(0.51,0.176,0.116),SEAT,VELVET)
	box(Vector3(0,0.42,-0.039),Vector3(0.51,0.133,0.54),SEAT,VELVET)
	box(Vector3(0.27,0.53,0),Vector3(0.03,0.22,0.49),HONEY,PLAIN)
	var palette := [Color("182433"),Color("292129"),Color("202733"),Color("51303b"),Color("343823"),Color("6a5055"),Color("744f44")]
	var hair := [Color("301f1b"),Color("443132"),Color("c49c71"),Color("25212b"),Color("685255"),Color("a28172")]
	var skin := SKIN.darkened(rng.randf_range(0,0.28))
	var coat: Color = palette[rng.randi()%palette.size()]
	var top := rng.randf_range(0.954,1.12)
	var head := Vector3(rng.randf_range(-0.04,0.04),top,-0.03)
	ball(head-Vector3.UP*0.31,Vector3(0.43,0.61,0.37),coat,PLAIN)
	ball(head-Vector3.UP*0.21,Vector3(0.453,0.18,0.318),coat,PLAIN)
	column(head-Vector3.UP*0.105,0.113,0.169,skin,PLAIN)
	var animate := rng.randf()<0.056
	var saved := _batches
	var part: Node3D
	if animate:
		_batches = {}
		part = group_node("Head", _root*head)
		_crowd.append(part)
		_root.origin = Vector3.ZERO
		head = Vector3.ZERO
	ball(head,Vector3(0.199,0.251,0.223),skin,PLAIN)
	var color: Color = hair[rng.randi()%hair.size()]
	var long := rng.randf()<0.46
	ball(head+Vector3(0,0.061,0.021),Vector3(0.228,0.175,0.23),color,PLAIN)
	ball(head+Vector3(0,-0.024 if long else 0.037,0.075),Vector3(0.23,0.373 if long else 0.193,0.177),color,PLAIN)
	if long and rng.randf()<0.59:
		ball(head+Vector3(0,0.09,0.129),Vector3(0.102,0.11,0.094),color,PLAIN)
	if animate:
		flush(part)
		_batches = saved
	_root = origin


func _motes() -> void:
	_dust = group_node("Gold dust",Vector3.ZERO)
	for i in 200:
		var p := Vector3(rng.randf_range(-4.3,4.3),rng.randf_range(1.16,7.53),rng.randf_range(-2.01,2.1))
		ball(p,Vector3.ONE*rng.randf_range(0.005,0.023),CREAM,LIT)
	flush(_dust)
	_snow = group_node("Painted snowfall",Vector3.ZERO)
	for i in 290:
		var p := Vector3(rng.randf_range(-6.3,6.3),rng.randf_range(1.3,10.03),rng.randf_range(-6.9,-4.75))
		ball(p,Vector3.ONE*rng.randf_range(0.026,0.051),FROST,LIT)
	flush(_snow)

func _chandelier() -> void:
	var p := Vector3(0,9.91,5.23)
	column(p+Vector3.UP*1.14,0.17,2.66,GOLD,METAL)
	ball(p,Vector3(2.59,0.68,2.59),LIGHT,LIT)
	_aura(p+Vector3.BACK*1.21,Vector2(7.6,7.6),Color(1.0,0.69,0.33,0.46))
	for row in 4:
		var radius := 1.51-row*0.345
		var y := 0.26-row*0.31
		var count := 88-row*18
		ellipse(p+Vector3.UP*y,radius,radius,0.071,0.078,GOLD,METAL,0,TAU,count)
		ellipse(p+Vector3.UP*(y-0.18),radius-0.09,radius-0.09,0.045,0.048,BRASS,METAL,0,TAU,count)
		for i in count:
			var b := Basis(Vector3.UP,TAU*i/count)
			var loc := p+b.z*(radius-0.061)+Vector3.UP*(y-0.14)
			var dia := 0.085+rng.randf()*0.03
			var hue := [Color("ffeabb"),Color("ffffff"),Color("ffcb83"),Color("ffe1af")][rng.randi()%4] as Color
			ball(loc,Vector3(dia,0.254,dia),hue,LIT,b)
			ball(loc-Vector3.UP*0.186,Vector3(dia,0.118,dia),hue,LIT,b)
			if row==0 and i%8==0:
				line(loc,p+Vector3.UP*1.83,0.019,GOLD)
	column(CENTRE+Vector3.UP*12.23,5.4,0.24,LIGHT_STONE)
	ellipse(CENTRE+Vector3.UP*12.08,2.41,2.41,0.29,0.19,GOLD,METAL)
	ellipse(CENTRE+Vector3.UP*12.03,1.97,1.97,0.09,0.13,LIGHT,LIT)
	for i in 64:
		var angle := TAU*i/64
		var b := Basis(Vector3.UP,angle)
		box(CENTRE+Vector3.UP*12.51+b.z*7.54,Vector3(0.072,0.18,10),LIGHT_STONE,STONE,b)
		box(CENTRE+Vector3.UP*12.43+b.z*10.54,Vector3(0.41,0.21,0.48),FRIEZE,STONE,b)
		ball(CENTRE+Vector3.UP*12.29+b.z*10.54,Vector3(0.21,0.19,0.21),GOLD,METAL)
	ellipse(CENTRE+Vector3.UP*12.34,11.76,11.76,0.61,0.48,BRASS,METAL)

func _company() -> void:
	for i in 5:
		var actor := group_node("Soloist" if i==0 else "Corps",Vector3.ZERO)
		var torso := group_node("Ribcage",Vector3.ZERO,actor)
		var silk := SILK if i==0 else FROST
		var hem := GOLD if i==0 else Color("81b8df")
		var bodice := Color("ecd5af") if i==0 else Color("83b4ec")
		ball(Vector3(0,0.14,0),Vector3(0.242,0.38,0.205),bodice,PLAIN)
		ball(Vector3(0,0.348,0),Vector3(0.314,0.276,0.215),silk,PLAIN)
		ball(Vector3(0,0.42,0),Vector3(0.352,0.126,0.164),bodice,PLAIN)
		column(Vector3(0,0.503,0),0.094,0.147,SKIN,PLAIN)
		ellipse(Vector3(0,0.443,0),0.132,0.11,0.012,0.021,hem,METAL,0,TAU,16)
		flush(torso)
		var head := group_node("Head",Vector3(0,0.649,0),torso)
		ball(Vector3.ZERO,Vector3(0.168,0.226,0.199),SKIN,PLAIN)
		ball(Vector3(0,0.047,-0.036),Vector3(0.177,0.156,0.17),WOOD,PLAIN)
		ball(Vector3(0,0.103,-0.118),Vector3.ONE*0.103,WOOD,PLAIN)
		ball(Vector3(0,-0.012,0.096),Vector3(0.025,0.039,0.031),SKIN,PLAIN)
		for x in [-1,1]:
			ball(Vector3(0.033*x,0.015,0.089),Vector3(0.02,0.008,0.011),BLACK,PLAIN)
			ball(Vector3(0.082*x,-0.033,0),Vector3.ONE*0.025,FIRE,LIT)
		for j in 9:
			var a := (j-4)*0.28
			ball(Vector3(0.077*sin(a),0.087+0.026*cos(3*a),0.076*cos(a)),Vector3(0.021,0.053,0.02),hem,LIT)
		flush(head)
		var tutu := group_node("Tulle",Vector3(0,0.05,0),actor)
		for j in 28:
			var b := Basis(Vector3.UP,TAU*j/28)
			var dip := sin(j*PI*0.5)*0.017
			ball(b.z*0.243+Vector3.UP*(dip-0.062),Vector3(0.138,0.052,0.464),silk,PLAIN,b*Basis(Vector3.RIGHT,0.38))
			ball(b.z*0.38+Vector3.UP*(dip-0.143),Vector3(0.102,0.036,0.162),hem,PLAIN,b*Basis(Vector3.RIGHT,0.46))
		ellipse(Vector3.UP*0.063,0.127,0.125,0.026,0.061,hem,METAL,0,TAU,16)
		flush(tutu)
		var limbs: Array[Node3D] = []
		for side in [-1,1]:
			var upper := group_node("UpperArm",Vector3(0.15*side,0.413,0),torso)
			ball(Vector3(0,0,0),Vector3(0.138,0.117,0.139),silk,PLAIN)
			line(Vector3.ZERO,Vector3.DOWN*0.287,0.043,SKIN,PLAIN)
			flush(upper)
			var fore := group_node("Forearm",Vector3.DOWN*0.282,upper)
			ball(Vector3.DOWN*0.113,Vector3(0.072,0.308,0.067),SKIN,PLAIN)
			ball(Vector3.DOWN*0.298,Vector3(0.067,0.135,0.051),SKIN,PLAIN)
			flush(fore)
			var thigh := group_node("Thigh",Vector3(0.078*side,0,0),actor)
			ball(Vector3.DOWN*0.181,Vector3(0.138,0.53,0.126),CREAM,PLAIN)
			ball(Vector3.DOWN*0.402,Vector3(0.098,0.109,0.096),CREAM,PLAIN)
			flush(thigh)
			var knee := group_node("Calf",Vector3.DOWN*0.405,thigh)
			ball(Vector3.DOWN*0.155,Vector3(0.104,0.38,0.118),CREAM,PLAIN)
			line(Vector3.DOWN*0.14,Vector3.DOWN*0.409,0.032,CREAM,PLAIN)
			ball(Vector3(0,-0.467,0.039),Vector3(0.083,0.21,0.097),silk,PLAIN,Basis(Vector3.RIGHT,-0.41))
			flush(knee)
			limbs.append_array([upper,fore,thigh,knee])
		_cast.append({"actor":actor,"torso":torso,"head":head,"tutu":tutu,"limbs":limbs})

func _dance(actor: Dictionary, i: int) -> void:
	var lead := i==0
	var side := 1.0 if i%2 else -1.0
	var beat := age*3.04 + (0.0 if lead else i*0.56)
	var rise := smoothstep(2.63,3.86,age)
	var air := clampf((age-3.41)/0.98,0,1)
	var lift := 4*air*(1-air) if lead else 0.0
	var sweep := sin(beat)
	var x := lerpf(-1.51,1.38,air) if lead else side*(2.14 if i<=2 else 3.96)
	if lead:
		x+=0.68*sin(age*1.84)*(1-rise)
	var z := -1.55 if lead else (-2.96 if i<=2 else -4.01)
	actor.actor.position = Vector3(x,1.947+lift*0.925,z)
	actor.actor.rotation.y = (TAU*smoothstep(0.32,2.41,age)+rise*0.42) if lead else -side*(0.62+0.37*sweep)
	actor.torso.rotation.z = -0.11*side*sweep-0.25*lift
	actor.head.rotation = Vector3(-0.16-0.14*rise,side*0.29,-side*0.11)
	actor.tutu.rotation.z = sin(beat-0.32)*0.12
	for n in 2:
		var sign_x := float(n*2-1)
		var arm := lerpf(1.85+cos(beat+0.52*n)*0.77,1.63 if sign_x==side else 2.48,rise)
		actor.limbs[4*n].rotation.z = sign_x*arm
		actor.limbs[4*n+1].rotation.z = sign_x*(0.24+0.21*(1-rise))
		var free_leg := side==sign_x
		var lift_leg := (0.52+0.36*sweep)*(1-rise)+rise*1.42 if free_leg else 0.023
		actor.limbs[4*n+2].rotation.z = sign_x*lerpf(lift_leg,1.36,lift)
		actor.limbs[4*n+3].rotation.x = 0.67*(1-rise) if free_leg else 0.03

func _sconces() -> void:
	# Continue the auditorium frieze along the side walls of the portal.
	for s in [-1,1]:
		var x: float = s*11.11
		for h in [2.4,2.52,3.13,3.22,9.34,9.46,10.06,10.20]:
			box(Vector3(x,h,0.058),Vector3(5.96,0.077,0.18),LIGHT_STONE)
		for j in 9:
			for h in [2.81,9.74]:
				var c := Vector3((8.45+0.65*j)*s,h,0.047)
				column(c,0.359,0.09,GOLD,METAL,Basis(Vector3.RIGHT,PI/2))
				column(c+Vector3.BACK*0.051,0.266,0.067,FRIEZE,PLAIN,Basis(Vector3.RIGHT,PI/2))
				ball(c+Vector3.BACK*0.114,Vector3(0.094,0.094,0.036),LIGHT_STONE)
		frame(Vector3(x,6.26,0.095),4.86,5.51,0.074,0.169,LIGHT_STONE)
		# Parcel-gilt sconce, opaline shades and cast shadow relief.
		for dx in [-0.41,0.0,0.41]:
			var p := Vector3(x+dx,5.82-absf(dx)*0.46,0.52)
			line(Vector3(x,5.07,0.25),p,0.047,GOLD)
			column(p,0.233,0.106,GOLD,METAL)
			ball(p+Vector3.UP*0.22,Vector3(0.193,0.469,0.193),LIGHT,LIT)
		line(Vector3(x,4.52,0.234),Vector3(x,6.25,0.234),0.043,BRASS)
		ball(Vector3(x,4.83,0.25),Vector3(0.274,0.466,0.27),GOLD,METAL)
		bulb_at(Vector3(x,6.14,0.82),Color("ffb564"),1.58,4.22)
		_aura(Vector3(x,5.98,0.794),Vector2(3.9,3.89),Color(1.0,0.65,0.29,0.28))
		var last := Vector3(x-1.6,7.99,0.197)
		for j in 21:
			var u := float(j)/20.0
			var at := Vector3(x-1.6+3.2*u,8.0-0.64*sin(PI*u),0.197)
			line(last,at,0.038,GOLD)
			ball(at,Vector3(0.108,0.16,0.119),GOLD,METAL)
			last = at
		ball(Vector3(x,7.52,0.258),Vector3(0.43,0.61,0.42),GOLD,METAL)
	# Top ornament.
	for d in [0.0,0.18,0.33]:
		box(Vector3(0,10.21+d,0.119),Vector3(16.5+d,0.124,0.218+d),LIGHT_STONE)
	for j in 48:
		box(Vector3((j-23.5)*0.337,10.03,0.18),Vector3(0.134,0.247,0.149),GOLD,METAL)
