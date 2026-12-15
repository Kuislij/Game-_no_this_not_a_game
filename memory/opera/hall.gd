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
const Finish := preload("res://memory/opera/salon/finish.gd")
const CLOTH_SHADER := preload("res://memory/opera/velour.gdshader")
const CYC_SHADER := preload("res://memory/opera/night.gdshader")
const CENTRE := Vector3(0,0,6.1)

var _cloth: Array[ShaderMaterial] = []
var _cast: Array[Dictionary] = []
var _bows: Array[Node3D] = []
var _bow_poses: Array[Transform3D] = []
var _dust: Node3D
var _snow: Node3D
var _baton: Node3D
var _whiskers: MeshInstance3D

func build() -> void:
	setup()
	_surfaces[WALNUT] = Finish.wood()
	_surfaces[GILT] = Finish.brass()
	_surfaces[VELVET] = Finish.velvet(preload("res://memory/opera/salon/velvet.gdshader"))
	_models()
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
	_closeup()
	tick(0.0)

func _closeup() -> void:
	var hair := ShaderMaterial.new()
	hair.shader = preload("res://memory/opera/whiskers.gdshader")
	hair.render_priority = 12
	var mat := QuadMesh.new()
	mat.size = Vector2(2,2)
	_whiskers = surface_node(mat,hair,eye)
	_whiskers.extra_cull_margin = 42
	_whiskers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cloth.append(hair)

func tick(dt: float) -> void:
	age += dt
	_whiskers.visible = age>0.08 and age<3.8
	for fabric in _cloth:
		fabric.set_shader_parameter("show_time",age)
	for i in _cast.size():
		_dance(_cast[i],i)
	for i in _bows.size():
		var t := _bow_poses[i]
		var beat := sin(age*8.15+t.origin.x*0.15)
		var draw := Vector3(.084,.014,0) if t.origin.y<.56 else Vector3(.086,.044,0)
		_bows[i].transform = t * Transform3D(Basis(Vector3.BACK,beat*0.043),draw*beat)
	_dust.position = Vector3(sin(age*0.9)*0.16,age*0.104,cos(age*0.74)*0.14)
	_snow.position = Vector3(sin(age*1.2)*0.14,-age*0.47,0)
	_baton.position = Vector3(-0.283-0.045*sin(age*3.2),1.347+0.062*cos(age*6.4),2.217)
	_baton.rotation.x = 0.39+0.32*cos(age*6.4)
	_baton.rotation.z = 0.41+0.49*sin(age*3.2)

func _house_lights() -> void:
	var house := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("200f1a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("debfde")
	env.ambient_light_energy = 0.184
	house.environment = env
	add_child(house)
	bulb_at(Vector3(0,10.5,6.1),Color("ffcc8f"),1.11,17)
	bulb_at(Vector3(0,7,17),Color("ffd491"),0.56,9)
	for s in [-1,1]:
		bulb_at(Vector3(8.7*s,8.75,6),Color("ffbf76"),1.03,9)
		bulb_at(Vector3(5.55*s,3.54,0.44),Color("ff9c52"),1.09,7)
		_spot(Vector3(5.8*s,8.15,-1),Vector3(-1.75*s,1.0,-2.36),Color("aacdff"),5.72,24)
		_aura(Vector3(2.2*s,4.61,-2.6),Vector2(4.3,10.2),Color(0.57,0.71,1.0,0.29),true, -0.68*s)
	_spot(Vector3(1,7.88,-0.88),Vector3(0,1.5,-1.6),Color("fff0d6"),3.45,22)
	_aura(Vector3(0.52,4.7,-1.15),Vector2(4.5,8.8),Color(1.0,0.73,0.42,0.26),true,-0.15)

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
	box(Vector3(0,0.34,-5.0),Vector3(24,1.2,10.46),WOOD,WALNUT)
	for i in 41:
		box(Vector3(0,0.955,-9.6+i*0.24),Vector3(16,0.05,0.238),Color("694c51").lightened(rng.randf()*0.029),WALNUT)
	# Receivers only. The large flat boards otherwise project a grid onto
	# themselves under the two crossing side spots in the GL shadow atlas.
	var floor_node := group_node("Stage floor",Vector3.ZERO)
	flush(floor_node)
	for board: GeometryInstance3D in floor_node.get_children():
		board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
		frame(Vector3(0,3.61,0),13.56+2*trim[0],8.98+2*trim[0],trim[1],trim[2],trim[3],GILT if trim[3]==GOLD else STONE)
	for i in 73:
		var x := 0.204*(i-36)
		var rot := Basis(Vector3.BACK, PI*0.25)
		box(Vector3(x,8.76,0.267),Vector3(0.142,0.142,0.074),GOLD,GILT,rot)
		ball(Vector3(x,8.76,0.323),Vector3.ONE*0.092,IVORY)
	for side in [-1,1]:
		for i in 43:
			var p := Vector3(7.44*side,0.15+i*0.202,0.267)
			box(p,Vector3(0.135,0.135,0.08),GOLD,GILT,Basis(Vector3.BACK,PI/4))
			ball(p+Vector3.BACK*0.049,Vector3.ONE*0.087,IVORY)
		_drape(side)
	# Scalloped pelmet with a fine gilded border.
	for i in 126:
		var a := i*0.11-6.875
		var h := 0.73+0.29*pow(absf(sin(a*PI/4.6+PI/2)),0.74)
		var z := -0.44+sin(a*15.0)*0.071
		column(Vector3(a,8.26-h/2,z),0.19,h,WINE.lightened(0.03),VELVET)
		ball(Vector3(a,8.26-h,z),Vector3(0.19,0.055,0.19),HEM,GILT)

func _drape(side: int) -> void:
	var model := PlaneMesh.new()
	model.orientation = PlaneMesh.FACE_Z
	model.size = Vector2(3.25,7.38)
	model.subdivide_width = 112
	model.subdivide_depth = 37
	var mat := Finish.velvet(CLOTH_SHADER)
	mat.set_shader_parameter("edge",float(side))
	_cloth.append(mat)
	var node := surface_node(model,mat,Vector3(5.78*side,4.68,-0.89))
	node.custom_aabb = AABB(Vector3(-3.5,-4,-1),Vector3(7,8,2))
	for j in 3:
		line(Vector3(5.29*side,4.28+j*0.031,-0.61),Vector3(6.88*side,4.04+j*0.031,-0.64),0.035,GOLD)
	line(Vector3(5.56*side,4.21,-0.56),Vector3(5.49*side,3.73,-0.58),0.022,HONEY)
	ball(Vector3(5.49*side,3.73,-0.58),Vector3(0.11,0.13,0.11),GOLD,GILT)
	for i in 11:
		var x := (5.49+float(i-5)*0.008)*side
		line(Vector3(x,3.71,-0.58),Vector3(x+(i-5)*0.008,3.49,-0.58),0.008,GOLD)


func _cyclorama() -> void:
	var model := QuadMesh.new()
	model.size = Vector2(18,9)
	var mat := ShaderMaterial.new()
	mat.shader = CYC_SHADER
	surface_node(model,mat,Vector3(0,5.47,-9.41))
	# Birch trunks and twigs stand in front of the painted drop.
	for s in [-1,1]:
		for i in 4:
			var p := Vector3((4.61+0.61*i)*s,0.99,-5.7-rng.randf())
			var bark := [Color("35435b"),Color("7795b4"),Color("839db9"),Color("44516e")][i] as Color
			var lean: float = -rng.randf_range(-0.02,0.11)*s
			var a := p
			for j in 12:
				var b := a+Vector3(lean+rng.randf_range(-0.071,0.071),0.57,0)
				var width := (0.082-j*0.005)*((i%2)*0.26+0.74)
				line(a,b,width,bark,LIT)
				line(a+Vector3(-width*0.5,0,width*0.67),b+Vector3(-width*0.5,0,width*0.67),width*0.221,Color("d4ddea"),LIT)
				if j>3:
					var v := Vector3(rng.randf_range(0.5,1.3)*s*(1 if j%2 else -1),1.1,0)
					line(a,a+v,0.014,bark,LIT)
					for n in 4:
						var w := a+v*(0.29+0.166*n)
						var sprig := v*0.36+Vector3.UP*rng.randf_range(-0.36,0.51)
						line(w,w+sprig,0.009,bark,LIT)
						line(w+sprig*0.66,w+sprig*0.74+Vector3.UP*0.16,0.005,bark,LIT)
				a = b

func _pit() -> void:
	# Round orchestra pit, wood panelling, music stands, violin bows and conductor.
	var p := Vector3(0,0,0.15)
	for x in [-3.23,0.0,3.23]:
		bulb_at(Vector3(x,1.94,3.57),Color("ffcf98"),.53,4.07)
	ellipse(p+Vector3.UP*0.42,7.34,3.88,0.26,1.05,HONEY,WALNUT,-PI*0.5,PI*0.5,46)
	ellipse(p+Vector3.UP*0.986,7.34,3.88,0.31,0.092,BRASS,GILT,-PI*0.5,PI*0.5,46)
	ellipse(p+Vector3.UP*0.147,7.34,3.88,0.28,0.14,WOOD,WALNUT,-PI*0.5,PI*0.5,46)
	for i in 39:
		var theta := (i-19)*PI/40
		box(p+Vector3(7.5*sin(theta),0.48,4.0*cos(theta)),Vector3(0.06,0.94,0.06),WOOD,WALNUT)
	# Musicians face the conductor. Bows travel across the strings in offset groups.
	for j in 3:
		for i in range(-8,9):
			if absi(i)>8-j or (i==0 and j<2):
				continue
			var x := (i+(j%2)*0.46)*0.78
			var z := 0.74+0.88*j-absf(x)*0.067
			_root = Transform3D(Basis(Vector3.UP,-atan2(x,5.1)),Vector3(x,-0.26,z))
			var strings := absi(i)<6
			var profile := rng.randi_range(0,7)
			var coat := "Violinist" if strings else "Cellist"
			if profile in [0,2,4,5,7]:
				coat += "2"
			place(coat,Vector3.ZERO,Vector3.ONE,Color.WHITE,PIT_BODY,Basis.IDENTITY)
			var poise := Basis(Vector3.UP,rng.randf_range(-.23,.14))*Basis(Vector3.RIGHT,rng.randf_range(.047,.23))*Basis(Vector3.BACK,-.13 if strings else .094)
			place("Head"+str(profile),Vector3(0,1.076,0.029),Vector3.ONE,Color.WHITE,PIT_HEAD,poise)
			box(Vector3(0,0.424,0.015),Vector3(0.412,0.084,0.406),BLACK,PLAIN)
			box(Vector3(0,0.241,0.015),Vector3(0.08,0.42,0.11),DARK,METAL)
			var desk := Vector3(0,0.833,0.481)
			box(desk,Vector3(0.414,0.278,0.019),BLACK,PLAIN,Basis(Vector3.RIGHT,0.81))
			for s in [-1,1]:
				box(desk+Vector3(s*0.091,0.021,-0.017),Vector3(0.177,0.251,0.01),IVORY,PLAIN,Basis(Vector3.RIGHT,0.817))
				for k in 4:
					box(desk+Vector3(s*0.091,0.028+(k-1.5)*0.037,-0.026+(k-1.5)*0.039),
						Vector3(0.142,0.011,0.002),Color("534c48"),PLAIN,Basis(Vector3.RIGHT,0.817))
			column(Vector3(0,0.52,0.411),0.016,0.88,BRASS,METAL)
			if strings:
				place("Violin",Vector3(0.011,0.959,0.092),Vector3.ONE,Color.WHITE,PLAIN,
					Basis(Vector3.UP,0.56)*Basis(Vector3.RIGHT,PI*0.56)*Basis(Vector3.UP,PI))
				var pose := _root * Transform3D(Basis.IDENTITY, Vector3(0.111,1.001,0.301))
				_bow_poses.push_back(pose)
			else:
				place("Violin",Vector3(0.046,0.088,0.384),Vector3.ONE*2.09,Color.WHITE,PLAIN,
					Basis(Vector3.RIGHT,-0.23)*Basis(Vector3.BACK,-0.09))
				_bow_poses.push_back(_root * Transform3D(Basis(Vector3.BACK,-.264),Vector3(.099,.661,.405)))
			_root = Transform3D.IDENTITY
	place("Conductor",Vector3(0,0.334,1.94),Vector3.ONE,Color.WHITE,PIT_BODY,Basis.IDENTITY)
	place("Head3",Vector3(0,1.414,1.94),Vector3.ONE,Color.WHITE,PIT_HEAD,Basis.IDENTITY)
	box(Vector3(0,0.113,1.94),Vector3(.658,.41,.631),WOOD,PLAIN)
	box(Vector3(0,0.319,1.94),Vector3(.732,.036,.71),BLACK,PLAIN)
	flush()
	for transform_bow in _bow_poses:
		var bow := group_node("Bow",transform_bow.origin)
		_bows.push_back(bow)
		line(Vector3(-0.328,-0.118,0),Vector3(0.25,0.158,0),0.005,BRASS)
		line(Vector3(-0.297,-0.122,0),Vector3(0.251,0.151,0),0.003,IVORY)
		line(Vector3(-0.337,-0.122,0),Vector3(-.263,-.087,0),.009,WOOD)
		flush(bow)
	_baton = _model(self,"Baton",Vector3(-0.283,1.347,2.217))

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
				column(Vector3(13.88*side,y,0.08+i*0.64),0.39,0.066,GOLD,GILT,Basis(Vector3.BACK,PI/2))
		for z in [2.47,6.83,11.23]:
			_root = Transform3D(Basis(Vector3.UP,-side*PI/2),Vector3(13.86*side,1.34,z))
			box(Vector3.ZERO,Vector3(1.47,2.65,0.15),WOOD,WALNUT)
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
			box(Vector3(0,y,-1.84),Vector3(cord+0.037,0.041,0.056),GOLD,GILT)
		for j in 5:
			var x := (j-2)*0.20
			ball(Vector3(x,4.54,-1.82),Vector3(0.125,0.115,0.082),BRASS,GILT)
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
		box(back+Vector3(0.54,1.87,-0.17),Vector3(0.34,0.24,0.38),GOLD,GILT)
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
	box(Vector3(0,-1.7,1.08),Vector3(4.6,0.45,3.54),WOOD,WALNUT)
	box(Vector3(0,-1.01,-0.72),Vector3(4.6,0.8,0.28),SHELL)
	for z in [-0.88,2.75]:
		for y in [-0.71,-1.29,-1.52]:
			box(Vector3(0,y,z),Vector3(4.61,0.065,0.074),GOLD,GILT)
	for i in 13:
		ball(Vector3((i-6)*0.334,-1.01,-0.887),Vector3(0.134,0.134,0.073),FIRE,LIT)
	box(Vector3(0,-0.59,-0.72),Vector3(4.61,0.11,0.29),SEAT,VELVET)
	line(Vector3(-2.31,-0.56,-0.72),Vector3(2.31,-0.56,-0.72),0.091,WINE,VELVET)
	line(Vector3(-2.31,-0.536,-0.824),Vector3(2.31,-0.536,-0.824),0.005,GOLD)
	for j in 59:
		ball(Vector3((j-29)*0.077,-0.536,-0.84),Vector3(0.009,0.008,0.009),GOLD,GILT)
	line(Vector3(-2.31,-0.598,-0.63),Vector3(2.31,-0.598,-0.63),0.009,GOLD)
	for s in [-1,1]:
		box(Vector3(2.04*s,-1.56,1.57),Vector3(0.44,2.24,4.06),SHELL)
		box(Vector3(2.04*s,-0.48,1.57),Vector3(0.53,0.13,4.06),WINE,VELVET)
		box(Vector3(2.04*s,-2.16,-0.39),Vector3(0.53,1.34,0.47),SHELL)
	_root = Transform3D.IDENTITY

func _patron(facing: Basis) -> void:
	var body := rng.randi_range(0,7)
	var female := body in [0,2,4,5,7]
	var hairstyles := [0,2,4,5,7] if female else [1,3,6]
	var hair: int = hairstyles[rng.randi()%hairstyles.size()]
	var size := Vector3(rng.randf_range(0.9,1.05),rng.randf_range(0.91,1.12),rng.randf_range(0.86,1.01))
	var from := Vector3(0,0.0,0.0)
	var lean := rng.randf_range(-0.064,0.131)
	var slant := rng.randf_range(-0.041,0.041)
	var b := facing*Basis(Vector3.RIGHT,lean)*Basis(Vector3.BACK,slant)
	from = Vector3.UP*0.45-b.y*0.45
	var dye := Color(rng.randf_range(0.63,1.0),rng.randf_range(0.72,1.0),rng.randf_range(0.71,1.0))
	place("Patron"+str(body),from,size,dye,BODY,b)
	var gaze := b*Basis(Vector3.UP,rng.randf_range(-0.27,0.27))*Basis(Vector3.RIGHT,-0.035)
	place("Head"+str(hair),from+b*(Vector3(0,1.072,0.018)*size),Vector3.ONE*rng.randf_range(0.948,1.03),Color.WHITE,HEAD,gaze)

func _person(p: Vector3, yaw: float) -> void:
	var origin := _root
	_root = origin*Transform3D(Basis(Vector3.UP,yaw),p)
	box(Vector3(0,0.45,0.235),Vector3(0.51,0.81,0.10),SEAT,VELVET,Basis(Vector3.RIGHT,0.091))
	ball(Vector3(0,0.827,0.259),Vector3(0.524,0.159,0.127),SEAT,VELVET)
	box(Vector3(0,0.42,-0.039),Vector3(0.51,0.133,0.54),SEAT,VELVET)
	box(Vector3(0.27,0.53,0),Vector3(0.041,0.22,0.49),WOOD,WALNUT)
	box(Vector3(0.27,0.64,-0.017),Vector3(0.065,0.035,0.442),HONEY,WALNUT)
	if rng.randf()>0.034:
		_patron(Basis(Vector3.UP,PI+rng.randf_range(-0.093,0.093)))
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
	# Two nested crystal bowls. Strands wrap a scalloped armature, then
	# gather into the pendant, following the profile of the house chandelier.
	const DARK_GILT := Color("754a29")
	var p := Vector3(0,10.063,5.23)
	var jewel := PrismMesh.new()
	jewel.left_to_right = 0.5
	jewel.size = Vector3.ONE
	_mesh["crystal"] = jewel
	var amber := ShaderMaterial.new()
	amber.shader = preload("res://memory/opera/crystal.gdshader")
	_surfaces[CRYSTAL] = amber
	column(p+Vector3.UP*1.14,0.127,2.66,DARK_GILT,METAL)
	for i in 3:
		column(p+Vector3.UP*(0.6+i*0.15),0.498-i*0.109,0.093,DARK_GILT,METAL)
	_aura(p+Vector3.BACK*1.47,Vector2(7.6,7.6),Color(1.0,0.69,0.33,0.42))
	for i in 96:
		var b := Basis(Vector3.UP,TAU*i/96.)
		var edge := p+b.z*1.58
		if i%6==0:
			line(edge,p+Vector3.UP*1.4,0.014,DARK_GILT)
			column(edge-Vector3.UP*0.185,0.061,0.348,DARK_GILT,METAL)
			column(edge-Vector3.UP*0.348,0.104,0.051,DARK_GILT,METAL)
			ball(edge-Vector3.UP*0.369,Vector3(0.095,0.064,0.095),Color.WHITE,LIT)
			ball(edge,Vector3.ONE*0.067,GOLD,LIT)
		else:
			box(edge,Vector3(0.055,0.035,0.056),GOLD,LIT,b)
		for j in 4:
			var f := j*0.243
			place("crystal",p+b.z*(0.57-f*0.265)+Vector3.UP*(0.15+f*0.67),
				Vector3(0.027,0.18,0.043),Color("eac199"),CRYSTAL,b*Basis(Vector3.RIGHT,-0.293))
	for row in 2:
		var origin := p-Vector3.UP*(0.083+row*0.857)
		var radius := 1.56 if row==0 else 0.71
		var span := 0.926 if row==0 else 0.361
		var count := 132 if row==0 else 62
		var depth := 15 if row==0 else 7
		ellipse(origin+Vector3.UP*0.08,radius,radius,0.068,0.122,DARK_GILT,METAL,0,TAU,count)
		ellipse(origin+Vector3.UP*0.017,radius,radius,0.047,0.031,GOLD,METAL,0,TAU,count)
		for i in count:
			var b := Basis(Vector3.UP,TAU*i/count)
			var envelope := 0.977+0.023*cos(TAU*11*i/count)
			var last := b.z*(radius*envelope)
			for j in depth:
				var phase := (j+1)*1.23/depth
				var next := b.z*(cos(phase)*radius*envelope)-Vector3.UP*(span*sin(phase))
				var stroke := next-last
				var angle := atan2(-stroke.dot(b.z),-stroke.y)
				var tint := Color("fbd7aa").lerp(Color("ac7354"),rng.randf()*0.93)
				if rng.randf()<0.061:
					tint = Color("fff7e2")
				var width := cos(phase)*radius*TAU/count*0.944
				place("crystal",origin+0.5*(last+next),Vector3(width,stroke.length()*0.956,0.053),tint,CRYSTAL,
					b*Basis(Vector3.RIGHT,angle)*Basis(Vector3.UP,PI*0.5*(1 if i%2 else -1)))
				last = next
			if i%6==0:
				line(origin+last,origin+Vector3.UP*0.026,0.004,DARK_GILT)
	var finial := p-Vector3.UP*1.267
	column(finial,0.487,0.071,DARK_GILT,METAL)
	column(finial-Vector3.UP*0.036,0.441,0.042,GOLD,METAL)
	ball(finial-Vector3.UP*0.08,Vector3(0.146,0.117,0.146),DARK_GILT,METAL)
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

func _models() -> void:
	var collection := preload("res://memory/opera/company.glb").instantiate()
	for obj in collection.find_children("*","MeshInstance3D",true,false):
		_mesh[str(obj.name)] = obj.mesh
	collection.free()
	for k in [BODY,HEAD,PIT_BODY,PIT_HEAD]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://memory/opera/spectators.gdshader")
		mat.set_shader_parameter("is_head",k in [HEAD,PIT_HEAD])
		mat.set_shader_parameter("in_pit",k in [PIT_BODY,PIT_HEAD])
		_surfaces[k] = mat
		_cloth.append(mat)

func _model(parent: Node3D, form: String, p: Vector3, tint := Color.WHITE) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.name = form
	piece.mesh = _mesh[form]
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.albedo_color = tint
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.63
	mat.rim_enabled = true
	mat.rim = 0.33
	mat.rim_tint = 0.76
	piece.material_override = mat
	piece.position = p
	parent.add_child(piece)
	return piece

func _joint(piece: MeshInstance3D, pivot: Vector3, is_face := false, tint := Color.WHITE) -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://memory/opera/deform.gdshader")
	skin.set_shader_parameter("pivot",pivot)
	skin.set_shader_parameter("rotation",Basis.IDENTITY)
	skin.set_shader_parameter("face",is_face)
	skin.set_shader_parameter("fabric",tint)
	piece.material_override = skin
	return skin

func _company() -> void:
	var solo := preload("res://memory/opera/prima/lead.gd").new()
	solo.name = "Soloist"
	add_child(solo)
	solo.build()
	_cast.append({"actor":solo})
	for i in range(1,5):
		var actor := group_node("Soloist" if i==0 else "Corps",Vector3.ZERO)
		var tint := [Color("fff0d6"),Color("c4d5ff"),Color("e2d4ff"),Color("acbee9"),Color("b1c9e6")][i] as Color
		var torso := _model(actor,"Bodice",Vector3.ZERO,tint)
		var head := _model(torso,["Ballerina","Ballerina2","Ballerina4","Ballerina4","Ballerina2"][i],Vector3(0,0.629,0.021))
		var neck := _joint(head,Vector3(0,-.106,-.036),true)
		var tutu := _model(actor,"Tulle",Vector3(0,0.045,0),tint)
		var limbs: Array[Node3D] = []
		var joints: Array[ShaderMaterial] = []
		for side in [-1,1]:
			var upper := _model(torso,"Sleeve",Vector3(0.152*side,0.405,0.001),tint)
			var fore := Node3D.new()
			upper.add_child(fore)
			var thigh := _model(actor,"Thigh",Vector3(0.069*side,0,0))
			var knee := _model(thigh,"Pointe",Vector3.DOWN*0.405)
			joints.append(_joint(upper,Vector3.DOWN*.281,false,tint))
			joints.append(_joint(thigh,Vector3.DOWN*.405))
			limbs.append_array([upper,fore,thigh,knee])
		_cast.append({"actor":actor,"torso":torso,"neck":neck,"tutu":tutu,"limbs":limbs,"joints":joints})

func _dance(actor: Dictionary, i: int) -> void:
	if i==0:
		actor.actor.pose(age)
		return
	var lead := i==0
	var side := 1.0 if i%2 else -1.0
	var free_side := 1.0 if lead else side
	var beat := age*3.04 + (0.0 if lead else i*0.56)
	var rise := smoothstep(2.42,3.83,age)
	var air := clampf((age-3.52)/0.76,0,1)
	var lift := 4*air*(1-air) if lead else 0.0
	var sweep := sin(beat)
	var turn := smoothstep(0.29,1.98,age)
	var fold := smoothstep(.19,.62,age)*(1.-smoothstep(1.43,2.1,age)) if lead else 0.
	var plie := pow(sin(PI*smoothstep(2.86,3.53,age)),2) if lead else 0.
	var thrust := pow(clampf((age-3.27)/.25,.0,1.),2.) if lead else 0.
	var bend := .681*plie if lead else (1-rise)*(0.117+0.14*sweep)
	var root: Node3D = actor.actor
	root.scale = Vector3.ONE*(1. if lead else 1.+.023*cos(2.46*i))
	root.rotation.y = TAU*turn+.25*smoothstep(2.2,3.52,age)+.30*lift if lead else -side*(.62+.35*sweep)
	actor.torso.rotation = Vector3(.21*bend,.094*sweep,-.082*side*sweep-.19*lift-.091*thrust*(1.-lift))
	var spot := -.54*sin(TAU*turn)*fold
	var nod := Vector3(-.099-.124*rise,side*.21+.127*sweep+spot,-side*.08)
	actor.neck.set_shader_parameter("rotation",Basis.from_euler(nod))
	actor.tutu.rotation.z = sin(beat-.34)*.104
	actor.tutu.rotation.x = -bend*.36
	actor.tutu.scale = Vector3(1.+lift*.19,1.-.48*lift,1.+lift*.15)
	for n in 2:
		var sign_x := float(n*2-1)
		# Draw the arms into first position during the turn, then open them
		# in sequence as the supporting leg straightens.
		var arm := lerpf(1.75+cos(beat+.52*n)*.73,1.62 if sign_x==side else 2.48,rise)
		arm = lerpf(arm,.69,fold)-plie*(.82+.13*n)
		actor.limbs[4*n].rotation = Vector3(-.65*(1.-rise)-.27*fold,.14*sign_x,sign_x*arm)
		actor.limbs[4*n+1].rotation = Vector3(-.54*(1.-rise)-.29*fold,.12,sign_x*lerpf(-.13+.42*(1.-rise),-1.42,fold))
		var free_leg := free_side==sign_x
		var spread := .029+.334*thrust
		var thigh := -bend
		var knee := 2.*bend+.008
		if free_leg:
			spread = lerpf((.47+.33*sweep)*(1.-rise)+rise*1.41,.63,fold)-plie*.67
			thigh -= .84*fold
			knee = .76*(1.-rise)+.83*fold+.79*plie
		actor.limbs[4*n+2].rotation = Vector3(thigh,0,sign_x*lerpf(spread,1.443,lift))
		actor.limbs[4*n+3].rotation = Vector3(knee,0,-sign_x*1.13*fold if free_leg else 0.)
		actor.joints[2*n].set_shader_parameter("rotation",actor.limbs[4*n+1].basis)
		actor.joints[2*n+1].set_shader_parameter("rotation",actor.limbs[4*n+3].basis)
	# Solve the root from the supporting pointe so it stays planted through
	# the pirouette. The soloist continues along a ballistic arc at release.
	var anchor := Vector3(-1.155,.984,-1.47) if lead else Vector3(side*(2.18 if i<=2 else 4.07),.984,-2.62 if i<=2 else -3.58)
	var toe := Vector3(0,-.563,.066)
	if not lead or age<=3.52:
		var support := 0 if free_side>0 else 4
		var tip: Vector3 = actor.limbs[support+2].transform*(actor.limbs[support+3].transform*toe)
		root.position = anchor-root.basis*tip
	else:
		var extension := Vector3.DOWN*.405+Basis(Vector3.RIGHT,.008)*toe
		var tip := Vector3(-.069,0,0)+Basis(Vector3.BACK,-.363)*extension
		root.position = anchor-Basis(Vector3.UP,.25)*tip+Vector3(air*1.861,lift*.778,.113*lift)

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
