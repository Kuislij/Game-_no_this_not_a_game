extends Node3D
## Локальный ноль — площадка у выхода на трибуну. Ось Z идёт вдоль поля.

var spawn := Vector3(-5.4, 0.0, 0.0)
var viewpoint := Vector3(0.0, 0.0, -0.34)
var eye := Vector3(0.0, 0.82, -0.22)
var look := Vector3(0.0, -4.5, -87.5)
var bowl := preload("res://memory/arena/bowl.gd").new()
var screen := preload("res://memory/arena/screen.gd").new()
var fans := preload("res://memory/arena/supporters.gd").new()
var paper := preload("res://memory/arena/confetti.gd").new()
var field := preload("res://memory/arena/field.gd").new()
var clock := 0.0
var after_goal := -1.0

func build() -> void:
	_light()
	_aisle()
	_scenery()

func tick(dt: float) -> void:
	clock += dt
	if after_goal >= 0.0:
		after_goal += dt
	bowl.tick(clock, after_goal)
	screen.tick(after_goal)
	fans.tick(clock, after_goal)
	paper.tick(after_goal)
	field.tick(clock,after_goal)

func celebrate() -> void:
	after_goal = 0.0

func _light() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	preload("res://memory/winter/december.gd").night(env,true)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("93abd9")
	env.ambient_light_energy = 0.33
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -153, 0)
	sun.light_color = Color("e8f1ff")
	sun.light_energy = .77
	sun.shadow_enabled = true
	# На уровне глаз в проходе значимы тени вдоль первой десятки метров.
	# Два каскада оставляют больше разрешения под лапами и на профилях.
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = .332
	sun.directional_shadow_max_distance = 10.0
	sun.shadow_normal_bias = .72
	sun.shadow_bias = .046
	sun.shadow_opacity = .81
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-24.,27.,0.)
	fill.light_color = Color("b9e5ff")
	fill.light_energy = .35
	add_child(fill)
	var accent := OmniLight3D.new()
	accent.position = Vector3(-.25,1.66,-.42)
	accent.light_color = Color("ffbf73")
	accent.light_energy = .351
	accent.omni_range = 1.98
	add_child(accent)

func _solid(p: Vector3, size: Vector3, layer := 1) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.collision_layer = layer
	body.add_child(cs)
	body.position = p
	add_child(body)

func _aisle() -> void:
	_solid(Vector3(-2.7, -0.16, 0), Vector3(7.5, 0.32, 1.8))
	for sign_x in [-1, 1]:
		_solid(Vector3(-2.7 + 3.55 * sign_x, 0.38, 0.0), Vector3(0.1, 1.3, 1.8), 2)
	# Лапы останавливаются перед обувью. Камере оставляем место до края
	# сиденья, иначе при повороте к полю она прижимается к спине кота.
	_solid(Vector3(-2.7, .38, -.73), Vector3(7.5, 1.3, .1), 2)
	_solid(Vector3(-2.7, .38, .34), Vector3(7.5, 1.3, .1), 2)
	_solid(Vector3(-2.7, .35, .725), Vector3(7.5, .92, .1))
	# При крутом взгляде сверху в кадр не должны попадать поднятые руки.
	_solid(Vector3(-2.7, 1.36, .51), Vector3(7.5, 1.14, .1))
	var terrace := preload("res://memory/arena/terrace.gd").new()
	add_child(terrace)
	terrace.build()

func _scenery() -> void:
	add_child(bowl)
	bowl.build()
	add_child(screen)
	screen.build()
	add_child(fans)
	fans.build()
	add_child(paper)
	paper.build()
	add_child(field)
	field.build()
