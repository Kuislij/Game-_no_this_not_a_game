extends Node3D
var env := Environment.new()
var sun := DirectionalLight3D.new()
var snow:=preload("res://memory/winter/squall.gd").new()
var flakes := CPUParticles3D.new()

func build(outside: bool):
	var world := WorldEnvironment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("f5f7f9")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cee0ff")
	env.ambient_light_energy = 0.49
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("f5f7f9")
	env.fog_light_energy = 1.0
	env.fog_density = 1
	env.fog_depth_begin = 24 if outside else 1.5
	env.fog_depth_end = 70 if outside else 27
	env.fog_depth_curve = 1.1
	world.environment = env
	add_child(world)
	add_child(sun)
	sun.rotation_degrees = Vector3(-34,-37,0)
	sun.light_energy = 0.51
	sun.light_color = Color("ffe6bf")
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.83
	sun.shadow_bias = 0.028
	sun.shadow_normal_bias = 0.65
	sun.directional_shadow_max_distance = 34.0
	sun.directional_shadow_split_1 = 0.075
	sun.directional_shadow_split_2 = 0.2
	sun.directional_shadow_split_3 = 0.49
	var rim := DirectionalLight3D.new()
	add_child(rim)
	rim.rotation_degrees = Vector3(-15,156,0)
	rim.light_color = Color("afdcff")
	rim.light_energy = 0.13
	if not outside:
		env.background_color=Color("dfebf4")
		env.ambient_light_color=Color("b1cce8")
		env.ambient_light_energy=.41
		env.fog_light_color=Color("dfebf4")
		env.fog_depth_begin=2.4
		env.fog_depth_end=30.
		env.fog_depth_curve=1.27
		sun.rotation_degrees=Vector3(-23,-139,0)
		sun.light_energy=.48
		sun.light_color=Color("ffdcad")
		rim.rotation_degrees=Vector3(-23,17,0)
		rim.light_color=Color("d2e7ff")
		rim.light_energy=.12
	var flake:=QuadMesh.new()
	flake.size=Vector2.ONE*.017
	var frost:=ShaderMaterial.new()
	frost.shader=preload("res://memory/winter/powder.gdshader")
	flake.material=frost
	flakes.mesh = flake
	flakes.amount = 716
	flakes.lifetime = 8
	flakes.preprocess = 7
	flakes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flakes.emission_box_extents = Vector3(8,3,9)
	flakes.gravity = Vector3(0.05,-0.055,0.013)
	flakes.direction = Vector3(0.28,-1,0.04)
	flakes.initial_velocity_min = 0.5
	flakes.initial_velocity_max = 1.25
	flakes.spread = 16
	flakes.scale_amount_min = 0.2
	flakes.scale_amount_max = 1.55
	flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flakes)
	add_child(snow)

func sunrise(day:float):
	sun.rotation_degrees=Vector3(-23.-day*10.,-139.+day*14.,0)
	sun.light_energy=.48+.135*day
	sun.light_color=Color("ffdcad").lerp(Color("ffd299"),day)
	env.background_color=Color("dfebf4").lerp(Color("ffedd7"),day)
	env.fog_light_color=env.background_color
	env.ambient_light_color=Color("b1cce8").lerp(Color("d9dcf4"),day)
	env.ambient_light_energy=.41+.042*day

func scatter(at:Vector3,landing:bool):
	var puff:=CPUParticles3D.new()
	puff.emitting=false
	puff.mesh=flakes.mesh
	puff.amount=36 if landing else 11
	puff.lifetime=.44 if landing else .23
	puff.one_shot=true
	puff.explosiveness=.95
	puff.direction=Vector3.UP
	puff.gravity=Vector3(.32,-4.7,0)
	puff.initial_velocity_min=.28
	puff.initial_velocity_max=1.09 if landing else .62
	puff.spread=71.
	puff.scale_amount_min=.09
	puff.scale_amount_max=.72
	puff.scale_amount_curve=Curve.new()
	puff.scale_amount_curve.add_point(Vector2(0,1))
	puff.scale_amount_curve.add_point(Vector2(.57,.81))
	puff.scale_amount_curve.add_point(Vector2(1,0))
	puff.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	puff.emission_box_extents=Vector3(.1,.003,.104) if landing else Vector3(.03,.003,.04)
	puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	puff.position=at+Vector3.UP*.009
	add_child(puff)
	puff.finished.connect(puff.queue_free)
	puff.emitting=true
