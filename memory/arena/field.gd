extends Node3D
## Пантомима после финального свистка. Позиции ниже принадлежат эпизоду
## воспоминания и не воспроизводят реальную расстановку игроков.
const Player := preload("res://memory/arena/footballer.gd")
const Ball := preload("res://memory/arena/silver/Matchball.glb")
const LINEUP := [33,7,8,11,5,17,18,22,26,27,30]
const MODELS := ["Hero0","Hero1","Hero2","Hero3","Hero4","Hero5","Mid0","Mid1","Mid2","Far1","Keeper",
	"Mid4","Mid5","Mid6","Far2","Far3","Far4","Far5","Far6","Far7","Far8","FarGK","Mid7"]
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
var last_clock:=-1.
var last_beat:=-2.

func build() -> void:
	position.y = GRASS_Y
	_shadow_material()
	# Пара в центре, двое с флангов, подбегающие партнёры и вратарь.
	_actor(Kit.HOME, 9, Vector2(-4.4,-52), Vector2(-2.0,-48.9),164.,.0,2.1,Action.ARMS_UP)
	_actor(Kit.HOME, 7, Vector2(.9,-56),Vector2(-1.347,-48.776),149.,.10,3.54,Action.FIST)
	_actor(Kit.HOME, 8, Vector2(-13.1,-48.3),Vector2(-2.616,-49.02),-148.,.13,4.52,Action.EMBRACE)
	_actor(Kit.HOME, 3, Vector2(8.2,-59.2),Vector2(-.776,-49.046),151.,.48,5.51,Action.OPEN)
	_actor(Kit.HOME, 5, Vector2(-4.7,-69.7),Vector2(-1.966,-49.408),-174.,.56,6.53,Action.CLAP)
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
	var index:=roster.size()
	var number:int=LINEUP[index] if index<11 else id
	path.player.name = "Kit%d_Shirt%02d" % [team,number]
	add_child(path.player)
	var model:String=MODELS[index]
	path.player.dress(team,number,wardrobe,model,index%6)
	var speed:=start.distance_to(end)/(.84*length)
	path.player.stride=clampf(.755*speed+.34,1.1,3.24)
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

func _ball() -> void:
	add_child(ball)
	var leather:=Ball.instantiate()
	ball.add_child(leather)
	_shadow(ball,.35,-.102)

func tick(clock:float, elapsed:float) -> void:
	var beat := maxf(0.,elapsed-BEAT)
	# In the aisle and during the screen close-up, the field is outside the
	# lens. At the wide end only the closest group needs 30 independent poses/s.
	var previous:=last_clock
	var cut:=last_beat<4.2 and elapsed>=4.2
	last_clock=clock
	last_beat=elapsed
	if elapsed<4.2 and previous>=0. and floori(clock*6.)==floori(previous*6.):return
	var near:=elapsed>=4.2 and elapsed<10.
	var update_group:=cut or near or floori(clock*30.)!=floori(previous*30.)
	var index:=-1
	for path in roster:
		index+=1
		var distance_rate:=24. if path.player.tier==1 else 15.
		if index<6:
			if not update_group:continue
		elif not cut and floori(clock*distance_rate+index*.417)==floori(previous*distance_rate+index*.417):
			continue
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
		who.locked=0
		if index<5:
			match index:
				0:who.locked=(1 if elapsed>=6.52 else 0)+(2 if elapsed>=7.18 else 0)
				1:who.locked=2 if elapsed>=6.21 else 0
				2:who.locked=1 if elapsed>=7.14 else 0
				3:who.locked=2 if elapsed>=8.52 else 0
				4:who.locked=3 if elapsed>=9.71 else 0
		who.press=0.
		who.focus=0.
		if who.kit==Kit.HOME:
			match who.actor:
				33:
					who.press=smoothstep(5.58,6.21,elapsed)
					who.focus=.84*who.press-1.42*smoothstep(6.6,7.44,elapsed)
				7,11:
					who.press=smoothstep(.86,1.,t)
					who.focus=-.709*who.press
				8,17:
					who.press=smoothstep(.85,1.,t)
					who.focus=.716*who.press
		who.pose(clock,len*eased,speed,path.action,amount)
		for i in 2:
			var ankle := who.soles[i] if who.tier<2 else Vector3(.138-.276*i,0.,0.)
			var weight := 1.-smoothstep(.082,.29,ankle.y)
			var card := path.boot_shadows[i]
			card.position = Vector3(ankle.x,.015,ankle.z)
			card.rotation.y = .124-.248*i
			card.scale = Vector3(.279,.02,.56)*maxf(.04,weight)
	if update_group:
		# После пробежки тройка за плечи. Четвёртый догоняет со стороны поля.
		var scorer := roster[0].player
		var right := roster[1].player
		var left := roster[2].player
		var back := roster[4].player
		right.embrace(1,scorer,0,Vector3(-.092,.083,-.045),smoothstep(5.58,6.21,elapsed))
		left.embrace(0,scorer,1,Vector3(.078,.087,-.045),smoothstep(6.39,7.14,elapsed))
		scorer.embrace(1,left,0,Vector3(-.054,-.082,-.134),smoothstep(6.54,7.18,elapsed))
		scorer.embrace(0,right,1,Vector3(.032,-.054,-.121),smoothstep(5.81,6.52,elapsed))
		back.embrace(0,right,1,Vector3(-.082,.071,-.056),smoothstep(9.06,9.71,elapsed))
		back.embrace(1,left,0,Vector3(.042,-.13,-.126),smoothstep(9.06,9.71,elapsed))
		roster[3].player.embrace(1,right,0,Vector3(-.039,.068,-.054),smoothstep(7.86,8.52,elapsed))
	# Свободный мяч докатывается после остановки игры.
	var roll := clampf((elapsed-.88)/6.7,0.,1.)
	var s := 1.-(1.-roll)*(1.-roll)
	ball.position = Vector3(-1.54+5.96*s,ROLL,-51.43+8.54*s)
	ball.get_child(0).rotation = Vector3(8.54*s/ROLL,0.,-5.96*s/ROLL)
