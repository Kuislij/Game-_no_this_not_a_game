extends SceneTree
## Fixed-rate side, orbit and follow test. Run with --fixed-fps 30 --write-movie out.avi
## Add -- --clay for untextured joint review, -- --sheet for a contact sheet in user://
const Hero := preload("res://memory/cat/hero.tscn")
var cat:Node3D
var camera:Camera3D
var sheet := Image.create_empty(1440,1440,false,Image.FORMAT_RGBA8)
var speed := 0.0
var heading := 0.0

func _initialize() -> void:
	study.call_deferred()

func study() -> void:
	var clay := "--clay" in OS.get_cmdline_user_args()
	var contact_sheet := "--sheet" in OS.get_cmdline_user_args()
	var turns := "--turn" in OS.get_cmdline_user_args()
	var velocity := Vector3.ZERO
	var actor := CharacterBody3D.new()
	root.add_child(actor)
	cat = Hero.instantiate()
	actor.add_child(cat)
	if clay:
		var matte := StandardMaterial3D.new()
		matte.albedo_color = Color("99a1aa")
		for part in cat.rig.get_children():
			if part is MeshInstance3D:
				part.visible = not part.name in [&"Tufts",&"Silk"]
				part.material_override = matte
	camera = Camera3D.new()
	camera.near = .011
	camera.fov = 34.0
	camera.environment = Environment.new()
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = Color("c6d1de")
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("e1e8fa")
	camera.environment.ambient_light_energy = .41
	root.add_child(camera)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-46., 131., 0)
	key.light_color = Color("fff3dc")
	key.light_energy = .97
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 3.5
	key.shadow_bias = .015
	key.shadow_normal_bias = .66
	root.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-23.,-48.,0)
	fill.light_color = Color("d1e4ff")
	fill.light_energy = .64
	root.add_child(fill)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("abb4bf")
	var plane := PlaneMesh.new()
	plane.size = Vector2(32.,32.)
	plane.material = mat
	var ground := MeshInstance3D.new()
	ground.mesh = plane
	root.add_child(ground)
	var stripe := BoxMesh.new()
	stripe.size = Vector3(3,.0005,.0025)
	for i in range(-39,46):
		var stripe_node := MeshInstance3D.new()
		stripe_node.mesh = stripe
		stripe_node.position = Vector3(0,0,i*.16)
		root.add_child(stripe_node)
	var sample := 0
	for k in 220:
		var dt := 1./30.
		var jump := -1.0
		var goal := 0.0
		if k<35: goal = .75
		elif k<73: goal = 1.35
		elif k<106: goal = 3.4
		elif k>=121 and k<142: jump = (k-121)/21.
		elif k>=151 and k<205: goal = 1.35
		speed = move_toward(speed,goal,dt*(10 if goal>speed else 15))
		heading = smoothstep(153.,178.,k)*PI*.57
		if turns:
			jump = -1.
			var aim:float = [.0,PI/6.,PI*.68,PI*1.68,PI*1.18,PI*.18][mini(k/36,5)]
			var direction := Vector3.FORWARD.rotated(Vector3.UP,aim)
			var top := 0. if k>=207 else 1.35
			velocity = velocity.move_toward(top*direction,dt*(10 if top else 15))
			speed = velocity.length()
			if speed>.02:
				cat.rotation.y = lerp_angle(cat.rotation.y,atan2(-velocity.x,-velocity.z),1.-exp(-dt*17.))
			actor.position += velocity*dt
		else:
			cat.rotation.y = heading
			actor.position += Vector3.FORWARD.rotated(Vector3.UP,heading)*speed*dt
		if jump>=0:
			actor.position.y = 1.3*jump*(1-jump)
			actor.position.z -= .082
		else:
			actor.position.y = 0
		cat.pose(dt,speed,jump,"" if turns else "crouch" if k in range(117,121) else "land" if k in range(142,149) else "")
		var orbit := smoothstep(149.,188.,k)
		var offset := Vector3(.94,.241,.042).lerp(Vector3(0,.69,1.34),orbit)
		camera.global_position = actor.position+offset.rotated(Vector3.UP,heading)
		if turns:
			camera.global_position = actor.position+Vector3(.34,1.53,.61)
		camera.look_at(actor.position+Vector3(0,.212,.04))
		await RenderingServer.frame_post_draw
		if contact_sheet and (k in [13,17,21,26,38,41,44,47,51,54,57,60,78,80,82,84,86,88,90,92,113,120,122,126,129,132,135,138,141,144,167,192]):
			var shot := root.get_texture().get_image()
			shot.resize(360,216,Image.INTERPOLATE_LANCZOS)
			shot.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(shot,Rect2i(0,18,360,180),Vector2i((sample%4)*360,(sample/4)*180))
			sample += 1
	if contact_sheet:
		var path := "user://cat-study.png"
		print("Contact sheet at ",ProjectSettings.globalize_path(path))
		sheet.save_png(path)
	quit()
