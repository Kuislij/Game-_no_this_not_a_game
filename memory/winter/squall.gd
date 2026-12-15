extends Node3D
## Time belongs to the director. Pausing and reading the album freeze the wind.
var strata:Array[ShaderMaterial]=[]
var spin:=ShaderMaterial.new()
var clock:=0.
var travel:=0.
var drift:Node3D
var on_square:=false

func _ready():
	on_square=get_parent().get_parent().has_method("weather")
	var dice:=RandomNumberGenerator.new()
	dice.seed=12041941
	for box in [Vector2(7.,1820),Vector2(17.,18340),Vector2(39.,25720)]:
		var set_of_flakes:=MultiMesh.new()
		set_of_flakes.transform_format=MultiMesh.TRANSFORM_3D
		set_of_flakes.use_colors=true
		set_of_flakes.use_custom_data=true
		set_of_flakes.mesh=QuadMesh.new()
		set_of_flakes.instance_count=int(box.y)
		for i in set_of_flakes.instance_count:
			set_of_flakes.set_instance_transform(i,Transform3D.IDENTITY)
			set_of_flakes.set_instance_color(i,Color.WHITE)
			set_of_flakes.set_instance_custom_data(i,Color(dice.randf(),dice.randf(),dice.randf(),dice.randf()))
		var layer:=MultiMeshInstance3D.new()
		layer.multimesh=set_of_flakes
		layer.extra_cull_margin=180.
		layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m:=ShaderMaterial.new()
		m.shader=preload("res://memory/opera/blizzard.gdshader") if on_square else preload("res://memory/winter/squall.gdshader")
		m.set_shader_parameter("volume",box.x)
		strata.append(m)
		layer.material_override=m
		add_child(layer)
		if not on_square:
			set_of_flakes.visible_instance_count=int(box.y*.65)
	# The square integrates spindrift directly up to the depth of each boot.
	if on_square:return
	drift=Node3D.new()
	add_child(drift)
	var noise:=FastNoiseLite.new()
	noise.seed=37
	noise.frequency=.026
	noise.fractal_octaves=5
	var field:=NoiseTexture2D.new()
	field.width=256
	field.height=256
	field.seamless=true
	field.noise=noise
	spin.shader=preload("res://memory/winter/spindrift.gdshader")
	spin.set_shader_parameter("turbulence",field)
	for i in 4:
		var sheet:=MeshInstance3D.new()
		var plane:=PlaneMesh.new()
		plane.size=Vector2.ONE*44.
		sheet.mesh=plane
		sheet.position.y=.024+.024*i+.009*i*i
		sheet.material_override=spin
		sheet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drift.add_child(sheet)

func move(dt:float,phase:String,age:float,eye:Vector3):
	clock+=dt
	var gust:=smoothstep(-.8,1.,sin(clock*.52)+sin(clock*1.391)*.39)
	var street:=phase in ["wide","climb","curtain"]
	var weather:=1.
	if street:
		gust=smoothstep(-.97,.91,sin(clock*.727-2.67)+.39*sin(clock*1.93)+.19*cos(clock*2.6))
	match phase:
		"wake","iron","dawn","end": weather=.31
		"menu": weather=.51
		"eyes","bow","curtain": weather=1.-.73*smoothstep(.0,1.5,age)
		"wide": weather=.69+.31*smoothstep(1.,4.,age)
		"park": weather=.39+.61*smoothstep(0.,3.18,age)
	var speed:=.62+weather*(1.17+2.31*gust)
	if street:speed*=1.24
	travel+=speed*dt
	for m in strata:
		m.set_shader_parameter("story_time",clock)
		m.set_shader_parameter("travel",travel)
		m.set_shader_parameter("strength",weather*(.73+.39*gust))
		if on_square:m.set_shader_parameter("gust",gust*weather)
		m.set_shader_parameter("breeze",speed)
	if on_square:return gust*weather
	drift.position=Vector3(eye.x,0,eye.z)
	spin.set_shader_parameter("travel",travel)
	spin.set_shader_parameter("street",street)
	spin.set_shader_parameter("strength",weather*(.41+gust*.76))
	return gust*weather
