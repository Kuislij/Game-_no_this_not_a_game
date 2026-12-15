extends Node3D
## Два табло на торцевых трибунах. Площадь каждого 92 м².
const Replay := preload("res://memory/arena/scoreboard.gd")
const CASE := preload("res://memory/arena/structure/Display.glb")
const POSITION := Vector3(0,17.5,-182.)
const SIZE := Vector2(12.8,7.1875)
var replay := Replay.new()
var monitor := SubViewport.new()

func build() -> void:
	position = POSITION
	monitor.size = Vector2i(Replay.WIDTH,Replay.HEIGHT)
	monitor.own_world_3d = true
	monitor.msaa_3d = Viewport.MSAA_4X
	monitor.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(monitor)
	monitor.add_child(replay)
	replay.build(monitor)
	var panel := QuadMesh.new()
	panel.size = SIZE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://memory/arena/led.gdshader")
	mat.set_shader_parameter("live",monitor.get_texture())
	panel.material = mat
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://memory/arena/structure/housing.gdshader")
	finish.set_shader_parameter("steel_cra",preload("res://memory/arena/terrace/steel_cra.jpg"))
	finish.set_shader_parameter("steel_n",preload("res://memory/arena/terrace/steel_n.jpg"))
	for index in 2:
		var support := Node3D.new()
		support.name = "North" if index == 0 else "South"
		support.rotation.y = PI*index
		support.position.z = 189.*index
		add_child(support)
		var display := MeshInstance3D.new()
		display.mesh = panel
		display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		support.add_child(display)
		var casing := CASE.instantiate()
		casing.name = "Rigging"
		support.add_child(casing)
		for housing in casing.get_children():
			if housing is MeshInstance3D:
				housing.material_override = finish
				housing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func tick(elapsed: float) -> void:
	# At the stadium-wide end of the pan, the screen is only a few dozen pixels.
	var rate:=24. if elapsed<4.35 else 6.
	if floori(elapsed*rate) != floori(replay.time*rate):
		replay.tick(elapsed)
		monitor.render_target_update_mode = SubViewport.UPDATE_ONCE
