extends Node3D
## Локальный ноль — площадка у выхода на трибуну. Ось Z идёт вдоль поля.

var spawn := Vector3(-5.4, 0.46, 0.0)
var seat := Vector3(0.0, 0.46, 0.0)
var eye := Vector3(0.0, 0.82, -0.22)
var look := Vector3(0.0, -4.5, -87.5)
var bowl := preload("res://memory/arena/bowl.gd").new()
var screen := preload("res://memory/arena/screen.gd").new()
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

func celebrate() -> void:
	after_goal = 0.0

func _light() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("10192f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b8c5e1")
	env.ambient_light_energy = 0.57
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -153, 0)
	sun.light_color = Color("fff3dc")
	sun.light_energy = 1.14
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 13.0
	add_child(sun)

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
		_solid(Vector3(-2.7, 0.38, 0.74 * sign_x), Vector3(7.5, 1.3, 0.1), 2)
	var terrace := preload("res://memory/arena/terrace.gd").new()
	add_child(terrace)
	terrace.build()
	for at in [spawn, seat]:
		var p := Vector3(at.x, 0.41, 0.0)
		var size := Vector3(0.57, 0.10, 0.53)
		_solid(p, size)
		_solid(p + Vector3(0.0, 0.21, 0.305), Vector3(0.57, 0.47, 0.075))

func _scenery() -> void:
	add_child(bowl)
	bowl.build()
	add_child(screen)
	screen.build()

