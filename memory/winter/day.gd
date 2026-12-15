extends Node3D
var env := Environment.new()
var sun := DirectionalLight3D.new()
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
	var flake := SphereMesh.new()
	flake.radial_segments = 5
	flake.rings = 2
	flake.radius = 0.008
	flake.height = 0.01
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake.material = white
	flakes.mesh = flake
	flakes.amount = 2450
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
