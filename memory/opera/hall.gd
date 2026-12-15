extends "res://memory/opera/workshop.gd"
## An imagined winter ballet, seen above the orchestra. No engine TIME or Tweens:
## withholding tick() freezes every animated prop while the photographer looks around.
var eye := Vector3(4.35,7.23,15.63)
var look := Vector3(0,4.96,-1.7)
var age := 0.0
const LIGHT_STONE := Color("f6dcad")
const GOLD := Color("ebb765")
const CANVAS := Color("cda97f")
const DEPTH := Color("301727")
const CREAM := Color("ffeacc")
const FROST := Color("b1dcfb")
const GLOW_SHADER := preload("res://memory/opera/aura.gdshader")
const Finish := preload("res://memory/opera/salon/finish.gd")
const CYC_SHADER := preload("res://memory/opera/night.gdshader")
const LOW_STRINGS := 101
const CENTRE := Vector3(0,0,6.1)

var _salon := preload("res://memory/opera/salon/bel_etage.gd").new()
var _cloth: Array[ShaderMaterial] = []
var _cast: Array[Dictionary] = []
var _bows: Array[Node3D] = []
var _bow_poses: Array[Transform3D] = []
var _strokes: Array[Vector3] = []
var _dust: Node3D
var _snow: Node3D
var _baton: Node3D
var _whiskers: MeshInstance3D

func build() -> void:
	setup()
	_surfaces[WALNUT] = Finish.wood()
	_surfaces[GILT] = Finish.brass()
	_salon.load_house(_cloth)
	_surfaces[VELVET] = Finish.velvet(preload("res://memory/opera/salon/velvet.gdshader"))
	_models()
	_house_lights()
	_stage()
	_cyclorama()
	_pit()
	_auditorium()
	_salon.install(self)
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
		_cast[i].actor.pose(age)
	_salon.contacts(_surfaces[WALNUT],_cast)
	for i in _bows.size():
		var t := _bow_poses[i]
		var part := _strokes[i]
		var beat := sin(age*part.x+part.y)*part.z
		var draw := Vector3(.099,.017,0) if part.x<6. else Vector3(.086,.044,0)
		_bows[i].transform = t * Transform3D(Basis(Vector3.BACK,beat*.031),draw*beat)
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
	bulb_at(Vector3(0,10.5,6.1),Color("ffcc8f"),1.06,17)
	bulb_at(Vector3(0,7,17),Color("ffd491"),0.56,9)
	_aura(Vector3(0,10.063,6.7),Vector2(7.6,7.6),Color(1.0,0.69,0.33,0.36))
	for s in [-1,1]:
		_aura(Vector3(10.95*s,6.813,1.159),Vector2(4.2,4.02),Color(1.0,0.68,0.34,0.24))
		bulb_at(Vector3(8.7*s,8.75,6),Color("ffc988"),1.25,9)
		# Soft moonlit cross lights reveal the lifted arm and cheek at the wings.
		bulb_at(Vector3(4.53*s,3.77,-3.85),Color("c4d4ff"),1.373,4.51)
		_spot(Vector3(3.43*s,6.17,-.87),Vector3(4.113*s,1.996,-3.67),Color("c9ddff"),2.24,21.,false)
		bulb_at(Vector3(5.55*s,3.54,0.44),Color("ff9c52"),1.09,7)
		_spot(Vector3(5.8*s,8.15,-1),Vector3(-1.75*s,1.0,-2.36),Color("aacdff"),5.72,24)
		_aura(Vector3(2.2*s,4.61,-2.6),Vector2(4.3,10.2),Color(0.57,0.71,1.0,0.29),true, -0.68*s)
	bulb_at(Vector3(.11,4.01,-5.51),Color("91b7ff"),1.137,6.69)
	_spot(Vector3(1,7.88,-0.88),Vector3(0,1.5,-1.6),Color("fff0d6"),3.45,22)
	_aura(Vector3(0.52,4.7,-1.15),Vector2(4.5,8.8),Color(1.0,0.73,0.42,0.26),true,-0.15)

func _spot(p: Vector3, at: Vector3, col: Color, power: float, angle: float, shadows := true) -> void:
	var spot := SpotLight3D.new()
	add_child(spot)
	spot.position = p
	spot.look_at(at,Vector3.UP)
	spot.light_color = col
	spot.light_energy = power
	spot.spot_angle = angle
	spot.spot_range = p.distance_to(at)+3.5
	spot.spot_attenuation = 0.91
	spot.shadow_enabled = shadows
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
	# Keep the sprung stage at 0.980 m under the pointe animation.
	box(Vector3(0,0.34,-5.0),Vector3(24,1.2,9.78),WOOD,WALNUT)
	for i in 41:
		box(Vector3(0,0.955,-9.6+i*0.24),Vector3(13.29 if i==40 else 23.,0.05,0.238),Color("694c51").lightened(rng.randf()*0.029),WALNUT)
	# Receivers only. The large flat boards otherwise project a grid onto
	# themselves under the two crossing side spots in the GL shadow atlas.
	var floor_node := group_node("Stage floor",Vector3.ZERO)
	flush(floor_node)
	for board: GeometryInstance3D in floor_node.get_children():
		board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _cyclorama() -> void:
	var model := QuadMesh.new()
	model.size = Vector2(26,9)
	var mat := ShaderMaterial.new()
	mat.shader = CYC_SHADER
	surface_node(model,mat,Vector3(0,5.47,-9.41))

func _pit() -> void:
	# Round orchestra pit, wood panelling, music stands, violin bows and conductor.
	for x in [-3.23,0.0,3.23]:
		bulb_at(Vector3(x,1.94,3.57),Color("ffcf98"),.617,4.07)
	# Musicians face the conductor. Bows travel across the strings in offset groups.
	for j in 3:
		for i in range(-8,9):
			# Reserve a double width for the harp and the pair of pedal drums.
			if absi(i)>8-j or i==0 or (j==1 and i in [-7,-6,-1,5,6]):
				continue
			var x := (i+(j%2)*0.46)*0.78
			var z := .916+.869*j-absf(x)*.063+.046*cos(i*2.88+j)
			var cello := i>=2 and j>=1 or i>=6
			var viola := i<0 and j==2
			var scatter := sin(3.1*x+1.72*z)
			var turn := -atan2(x,3.52-z+.385*j)+scatter*.072
			var desk := Transform3D(Basis(Vector3.UP,turn),Vector3(x,-.176,z))
			var lean := Basis(Vector3.RIGHT,.045+.057*scatter)*Basis(Vector3.BACK,.052*cos(2.31*x+z))
			_root = desk*Transform3D(lean,Vector3.UP*.427-lean.y*.427)
			var tempo := 4.075 if cello else 8.15
			var seat := _root.origin
			var phase := seat.x*.123+sin(3.1*seat.x+1.72*seat.z)*.533+(1.54 if cello else (-1.63 if viola else 0.))
			_strokes.append(Vector3(tempo,phase,.863+.213*cos(seat.x*3.4-seat.z)))
			var profile := rng.randi_range(0,7)
			var coat := "Cellist" if cello else "Violinist"
			if profile in [0,2,4,5,7]:
				coat += "2"
			place(coat,Vector3.ZERO,Vector3.ONE,Color.WHITE,LOW_STRINGS if cello else PIT_BODY,Basis.IDENTITY)
			var poise := Basis(Vector3.UP,rng.randf_range(-.29,.21))*Basis(Vector3.RIGHT,rng.randf_range(.041,.276))*Basis(Vector3.BACK,.116 if cello else -.157)
			place("Head"+str(profile),Vector3(0,1.076,0.029),Vector3.ONE,Color.WHITE,PIT_HEAD,poise)
			_salon.place("Stand",desk)
			var stand_offset := Vector3(-.263,0,.105) if cello else Vector3(.041*scatter,0,.057)
			_salon.place("Score",desk*Transform3D(Basis(Vector3.UP,.28 if cello else .0),stand_offset))
			if not cello:
				var size := 1.12 if viola else 1.
				var tilt := Basis(Vector3.UP,.56+.064*scatter)*Basis(Vector3.RIGHT,PI*(.554+.026*scatter))*Basis(Vector3.UP,PI)
				_salon.place("Strad",_root*Transform3D(tilt.scaled(Vector3.ONE*size),Vector3(.011,.959,.092)))
				var slant := Basis(Vector3.UP,.184)*Basis(Vector3.BACK,.098*scatter)
				_bow_poses.push_back(_root*Transform3D(slant,Vector3(.081,.997,.249)))
			else:
				var tilt := Basis(Vector3.RIGHT,-.228)*Basis(Vector3.BACK,-.089+.036*scatter)
				_salon.place("Strad",_root*Transform3D(tilt.scaled(Vector3(2.193,2.214,2.328)),Vector3(.046,.076,.307)))
				line(Vector3(.046,.091,.307),Vector3(.044,-.011,.324),.006,BRASS,METAL)
				_bow_poses.push_back(_root*Transform3D(Basis(Vector3.BACK,-.258+.054*scatter),Vector3(.14,.616,.346)))
			_root = Transform3D.IDENTITY
	place("Conductor",Vector3(0,0.334,1.94),Vector3.ONE,Color.WHITE,PIT_BODY,Basis.IDENTITY)
	place("Head3",Vector3(0,1.414,1.94),Vector3.ONE,Color.WHITE,PIT_HEAD,Basis.IDENTITY)
	var ensemble := group_node("Orchestra",Vector3.ZERO)
	flush(ensemble)
	for prop: GeometryInstance3D in ensemble.get_children():
		prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for transform_bow in _bow_poses:
		var bow := group_node("Bow",transform_bow.origin)
		_bows.push_back(bow)
		_salon.bow(bow)
	_baton = _model(self,"Baton",Vector3(-0.283,1.347,2.217))

func _auditorium() -> void:
	box(Vector3(0,-.26,14.652),Vector3(35,.47,21.23),DEPTH,PLAIN)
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
	# Keep contiguous rows in separate visibility bounds. Otherwise a single
	# spectator at the bottom of the view submits all sixteen rows and seats.
	flush()
	for j in 16:
		var y := 0.06+j*0.081
		var z := 4.65+j*0.79
		box(Vector3(0,y*0.5-0.05,z),Vector3(25,y,0.82),SEAT,VELVET)
		for i in range(-18,19):
			if abs(i)==10 or (j<3 and abs(i)>15):
				continue
			var x := 0.61*(i+0.32*(j%2))
			_person(Vector3(x,y,z),x*0.034,j>>2)
		if j%4==3: flush()
	# Elliptical dress circle. The first row follows the new rounded barrier.
	for i in range(-21,22):
		var angle := i*.089
		var rad := Vector3(9.858*sin(angle),0,12.238*cos(angle))
		_root = Transform3D(Basis(Vector3.UP,angle),CENTRE+rad)
		box(Vector3(0,4.513,.8),Vector3(1.28,.427,2.44),CANVAS)
		box(Vector3(0,4.87,1.36),Vector3(1.28,.546,1.86),CANVAS)
		for n in 2:
			if i%6==0 and n==1:
				continue
			for dx in [-.253,.253]:
				var direction := .0
				if absi(i)>12:
					direction = -.292*signf(float(i))
				_person(Vector3(dx,4.731+n*.414,n*.796),direction,4+((i+21)>>3))
		if (i+21)%8==7: flush()
	_root = Transform3D.IDENTITY
	flush()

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

func _person(p: Vector3, yaw: float, block: int) -> void:
	var origin := _root
	_root = origin*Transform3D(Basis(Vector3.UP,yaw),p)
	_salon.place("Armchair",_root,block)
	if rng.randf()>.083:
		_patron(Basis(Vector3.UP,PI+rng.randf_range(-0.093,0.093)))
	_root = origin

func _motes() -> void:
	_dust = group_node("Gold dust",Vector3.ZERO)
	for i in 151:
		var p := Vector3(rng.randf_range(-4.3,4.3),rng.randf_range(1.16,7.53),rng.randf_range(-2.01,2.1))
		ball(p,Vector3.ONE*rng.randf_range(0.005,0.023),CREAM,LIT)
	flush(_dust)
	_snow = group_node("Painted snowfall",Vector3.ZERO)
	for i in 290:
		var p := Vector3(rng.randf_range(-6.3,6.3),rng.randf_range(1.3,10.03),rng.randf_range(-6.9,-4.75))
		ball(p,Vector3.ONE*rng.randf_range(0.026,0.051),FROST,LIT)
	flush(_snow)

func _models() -> void:
	var collection := preload("res://memory/opera/company.glb").instantiate()
	for obj in collection.find_children("*","MeshInstance3D",true,false):
		_mesh[str(obj.name)] = obj.mesh
	collection.free()
	for k in [BODY,HEAD,PIT_BODY,PIT_HEAD,LOW_STRINGS]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://memory/opera/spectators.gdshader")
		mat.set_shader_parameter("is_head",k in [HEAD,PIT_HEAD])
		mat.set_shader_parameter("in_pit",k in [PIT_BODY,PIT_HEAD,LOW_STRINGS])
		mat.set_shader_parameter("low_strings",k==LOW_STRINGS)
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

func _company() -> void:
	for role in 5:
		var actor := preload("res://memory/opera/prima/lead.gd").new()
		actor.name = "Soloist" if role==0 else "Corps%d"%role
		add_child(actor)
		actor.build(role)
		_cast.append({"actor":actor})
