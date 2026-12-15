extends Node3D
## Пантомима после финального свистка. Позиции ниже принадлежат эпизоду
## воспоминания и не воспроизводят реальную расстановку игроков.
const Player := preload("res://memory/arena/footballer.gd")
const Shape := preload("res://memory/arena/shape.gd")
const Kit := Player.Kit
const Action := Player.Action
const ROLL := .117
const GRASS_Y := -14.65
const BEAT := 2.35

class Route:
	var player: Player
	var origin: Vector3
	var arrive: Vector3
	var facing: float
	var delay: float
	var duration: float
	var action: int
	var boot_shadows: Array[MeshInstance3D] = []

var roster: Array[Route] = []
var wardrobe := {}
var ball := Node3D.new()
var contact: PlaneMesh

func build() -> void:
	position.y = GRASS_Y
	_shadow_material()
	# Пара в центре, двое с флангов, подбегающие партнёры и вратарь.
	_actor(Kit.HOME, 9, Vector2(-4.4,-52), Vector2(-2.0,-48.9),164.,.0,2.1,Action.ARMS_UP)
	_actor(Kit.HOME, 7, Vector2(.9,-56),Vector2(-1.347,-48.776),149.,.10,3.54,Action.FIST)
	_actor(Kit.HOME, 8, Vector2(-13.1,-48.3),Vector2(-2.616,-49.02),-148.,.13,4.52,Action.EMBRACE)
	_actor(Kit.HOME, 3, Vector2(8.2,-59.2),Vector2(-.712,-49.214),125.,.48,5.51,Action.OPEN)
	_actor(Kit.HOME, 5, Vector2(-4.7,-69.7),Vector2(-2.084,-49.582),-163.,.56,6.53,Action.CLAP)
	_actor(Kit.HOME, 4, Vector2(-20.1,-63.9),Vector2(-3.42,-49.766),-128.,.33,7.23,Action.WAIVE)
	_actor(Kit.HOME, 11, Vector2(22.9,-59.2),Vector2(4.4,-51.87),116.,.54,8.35,Action.CLAP)
	_actor(Kit.HOME, 6, Vector2(6.6,-85.35),Vector2(4.47,-65.),154.,1.16,11.15,Action.ARMS_UP)
	_actor(Kit.HOME, 2, Vector2(-16.52,-89.28),Vector2(-9.24,-64.),-138.,.39,10.8,Action.OPEN)
	_actor(Kit.HOME, 10, Vector2(14.03,-96.8),Vector2(10.98,-72.6),147.,1.2,11.26,Action.CLAP)
	_actor(Kit.HOME_KEEPER, 1, Vector2(-.6,-136.85),Vector2(-1.8,-110.),-171.,.1,10.0,Action.ARMS_UP)
	# Бело-зелёные расходятся к центру поля.
	_actor(Kit.AWAY, 2, Vector2(6.08,-47.07),Vector2(9.66,-52.7),-23.,.4,8.75,Action.TIRED)
	_actor(Kit.AWAY, 6, Vector2(-14.82,-53.4),Vector2(-16.81,-59.93),24.,.42,9.3,Action.TIRED)
	_actor(Kit.AWAY, 4, Vector2(.15,-59.8),Vector2(1.2,-68.5),12.,1.41,10.3,Action.TIRED)
	_actor(Kit.AWAY, 8, Vector2(-23.6,-73.),Vector2(-23.7,-77.7),45.,2.2,9.,Action.RUN)
	_actor(Kit.AWAY, 5, Vector2(23.7,-71.),Vector2(17.23,-79.2),22.,.88,9.6,Action.RUN)
	_actor(Kit.AWAY, 9, Vector2(-4.5,-81.9),Vector2(-5.3,-89.),-32.,.14,8.5,Action.TIRED)
	_actor(Kit.AWAY, 3, Vector2(1.87,-74.7),Vector2(.94,-81.3),110.,1.4,9.5,Action.RUN)
	_actor(Kit.AWAY, 10, Vector2(14.6,-104.),Vector2(5.3,-97.5),83.,.12,11.4,Action.TIRED)
	_actor(Kit.AWAY, 7, Vector2(-11.1,-122.1),Vector2(-10.2,-108.8),-176.,.51,10.6,Action.RUN)
	_actor(Kit.AWAY, 11, Vector2(8.,-116.5),Vector2(3.2,-104.2),182.,.93,10.3,Action.RUN)
	_actor(Kit.AWAY_KEEPER, 1, Vector2(2.4,-36.8),Vector2(3.48,-38.75),32.,1.06,5.9,Action.TIRED)
	_actor(Kit.OFFICIAL, 0, Vector2(11.25,-62.36), Vector2(12.,-70.1),1.,1.24,8.25,Action.CALL)
	_ball()
	tick(0.,-1.)

func _shadow_material() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.,.20,.42,.76,1.])
	gradient.colors = PackedColorArray([Color(.004,.016,.02,.78),Color(.014,.019,.02,.58),Color(.014,.026,.032,.31),Color(.02,.04,.05,.11),Color(.04,.04,.06,0.)])
	var tex := GradientTexture2D.new()
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(.5,.5)
	tex.fill_to = Vector2(.5,0.)
	tex.gradient = gradient
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = tex
	contact = PlaneMesh.new()
	contact.size = Vector2.ONE
	contact.material = mat

func _shadow(parent:Node3D, size:float, y := .016) -> MeshInstance3D:
	var shadow := MeshInstance3D.new()
	shadow.mesh = contact
	shadow.scale = Vector3(1.44,.05,1.06)*size
	shadow.rotation.y = .436
	shadow.position = Vector3(.055*size,y,.067*size)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(shadow)
	return shadow

func _actor(team:int,id:int,start:Vector2,end:Vector2,face:float,delay:float,length:float,pose:int) -> void:
	var path := Route.new()
	path.player = Player.new()
	path.player.name = "Kit%d_Shirt%02d" % [team,id]
	path.player.dress(team,id,wardrobe)
	add_child(path.player)
	path.origin = Vector3(start.x,0,start.y)
	path.arrive = Vector3(end.x,0,end.y)
	path.facing = deg_to_rad(face)
	path.delay = delay
	path.duration = length
	path.action = pose
	_shadow(path.player,1.08)
	for i in 2:
		path.boot_shadows.append(_shadow(path.player,.45,.014))
	roster.append(path)
	if id > 0:
		var bib := Label3D.new()
		bib.text = str(id)
		bib.position = Vector3(0,.29,.145)
		bib.font_size = 82
		bib.outline_size = 3
		bib.font = preload("res://assets/nunito.ttf")
		bib.pixel_size = .0032
		bib.modulate = Color("10222a") if team == Kit.AWAY else Color("f5e8d2")
		bib.outline_modulate = Color("30261c")
		path.player.body.add_child(bib)

func _ball() -> void:
	add_child(ball)
	var obj := Shape.new()
	obj.sides = 18
	obj.orb(Vector3.ZERO,Vector3.ONE*ROLL,Color("f7f0dc"),14)
	obj.sides = 5
	for i in 12:
		var y := 1. - (i+.5)/6.
		var r := sqrt(1.-y*y)
		var a := i*2.39996323
		var point := Vector3(r*cos(a),y,r*sin(a))
		obj.orb(point*.109,Vector3(.04,.011,.04),Color("282535"),3,Basis(Quaternion(Vector3.UP,point)))
	var leather := MeshInstance3D.new()
	leather.mesh = obj.make(.48)
	leather.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ball.add_child(leather)
	_shadow(ball,.35,-.102)

func tick(clock:float, elapsed:float) -> void:
	var beat := maxf(0.,elapsed-BEAT)
	for path in roster:
		var d := path.arrive-path.origin
		var len := d.length()
		var t := clampf((beat-path.delay)/path.duration,0.,1.)
		# Скруглить первые и последние 16% бега, сохранить линейную середину.
		var eased := (t-.08)/.84
		if t < .16:
			eased = t*t/.2688
		elif t > .84:
			eased = 1.-(1.-t)*(1.-t)/.2688
		var stride := minf(1.,minf(t,1.-t)/.16)
		var speed := stride*len/(.84*path.duration)
		var who := path.player
		who.position = path.origin+d*eased
		var bearing := atan2(-d.x,-d.z)
		var start := bearing if who.kit < Kit.AWAY or who.kit == Kit.HOME_KEEPER else path.facing+PI
		var yaw := lerp_angle(start,bearing,smoothstep(.0,.11,t))
		who.rotation.y = lerp_angle(yaw,path.facing,smoothstep(.83,1.,t))
		var amount := smoothstep(.0,.6,beat-.79*path.delay)
		if who.kit == Kit.OFFICIAL:
			amount = smoothstep(1.91,2.34,elapsed)*(1.-smoothstep(2.86,3.47,elapsed))
		who.pose(clock,len*eased,speed,path.action,amount)
		for i in 2:
			var ankle := who.legs[3*i+2].position
			var weight := 1.-smoothstep(.082,.29,ankle.y)
			var card := path.boot_shadows[i]
			card.position = Vector3(ankle.x,.015,ankle.z-.051)
			card.rotation.y = who.legs[3*i+2].rotation.y
			card.scale = Vector3(.279,.02,.56)*maxf(.04,weight)
	# После пробежки тройка за плечи. Четвёртый догоняет со стороны поля.
	var scorer := roster[0].player
	var right := roster[1].player
	var left := roster[2].player
	var back := roster[4].player
	right.embrace(1,scorer.body,Vector3(-.129,.494,.069),smoothstep(5.58,6.21,elapsed))
	left.embrace(0,scorer.body,Vector3(-.036,.542,.069),smoothstep(6.39,7.14,elapsed))
	scorer.embrace(1,left.body,Vector3(.034,.32,.115),smoothstep(6.54,7.18,elapsed))
	back.embrace(0,right.body,Vector3(.188,.425,.043),smoothstep(9.06,9.71,elapsed))
	back.embrace(1,left.body,Vector3(-.175,.431,.091),smoothstep(9.06,9.71,elapsed))
	# Свободный мяч докатывается после остановки игры.
	var roll := clampf((elapsed-.88)/6.7,0.,1.)
	var s := 1.-(1.-roll)*(1.-roll)
	ball.position = Vector3(-1.54+5.96*s,ROLL,-51.43+8.54*s)
	ball.get_child(0).rotation = Vector3(8.54*s/ROLL,0.,-5.96*s/ROLL)
