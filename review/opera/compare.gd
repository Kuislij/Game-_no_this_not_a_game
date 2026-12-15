extends RefCounted
## Compare the two real theatre models using a single camera and light rig.
## before.gd is the unmodified outside.gd blob at e87326c. Both variants keep
## their actual material assignments, the common stairs and the side wings.
const Portico := preload("res://memory/opera/portico.gdshader")
const Foyer := preload("res://memory/opera/foyer.gdshader")
const Loggia := preload("res://memory/opera/loggia.gdshader")
const VIEWS := [
	["front", Vector3(0,3.15,45),Vector3(0,10.31,0),36.0],
	["corner",Vector3(35.9,3.31,36.8),Vector3(8.35,10.32,-4.55),38.5],
]

# Omit the climb, benches, street lamps and vegetation from both runs.
class Previous:
	extends "res://review/opera/before.gd"
	func _walkway() -> void: pass
	func _fittings() -> void: pass
	func _avenue() -> void: pass

class Current:
	extends "res://memory/opera/outside.gd"
	func _walkway() -> void: pass
	func _fittings() -> void: pass
	func _avenue() -> void: pass

func _daylight(node: Node3D) -> void:
	for light: Light3D in node.find_children("*","Light3D",true,false):
		light.hide()
	for geo: GeometryInstance3D in node.find_children("*","GeometryInstance3D",true,false):
		var mat := geo.material_override as ShaderMaterial
		if not mat:
			continue
		if mat.shader==Portico:
			mat.set_shader_parameter("facade_lamps",false)
		elif mat.shader==Loggia:
			mat.set_shader_parameter("lamps",0.0)
		elif mat.shader==Foyer:
			mat.set_shader_parameter("room_lamps",false)

func shoot(g, output: String) -> bool:
	if DisplayServer.get_name()=="headless":
		push_error("Opera comparison requires a rendering window.")
		return false
	if DirAccess.make_dir_recursive_absolute(output)!=OK:
		push_error("Cannot create comparison directory "+output)
		return false
	var camera: Camera3D = g.cine
	var tree: SceneTree = g.get_tree()
	var old_transform := camera.global_transform
	var old_fov := camera.fov
	var old_near := camera.near
	var old_env := camera.environment
	var old_camera := camera.get_viewport().get_camera_3d()
	var hidden := []
	for obj in [g.place,g.player,g.optics,g.optics.screen,g.hud]:
		if obj.visible:
			hidden.append(obj)
			obj.hide()
	var day := Environment.new()
	day.background_mode=Environment.BG_COLOR
	day.background_color=Color("e4edf5")
	day.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	day.ambient_light_color=Color("d4e4f7")
	day.ambient_light_energy=.371
	camera.environment=day
	camera.near=.25
	camera.make_current()
	var sun := DirectionalLight3D.new()
	g.add_child(sun)
	sun.rotation_degrees=Vector3(-33,-47,0)
	sun.light_energy=.316
	sun.light_color=Color("ffefda")
	sun.light_cull_mask=3
	sun.shadow_enabled=true
	sun.shadow_opacity=.93
	sun.shadow_bias=.022
	sun.shadow_normal_bias=.59
	sun.directional_shadow_max_distance=107.
	var passed := true
	for label in ["before","after"]:
		var model = Previous.new() if label=="before" else Current.new()
		g.add_child(model)
		model.build()
		_daylight(model)
		for view in VIEWS:
			camera.global_position=view[1]
			camera.look_at(view[2],Vector3.UP)
			camera.fov=view[3]
			await tree.process_frame
			await RenderingServer.frame_post_draw
			var frame := camera.get_viewport().get_texture().get_image()
			var file := output.path_join(view[0]+"-"+label+".png")
			if frame==null or frame.is_empty() or frame.save_png(file)!=OK:
				push_error("Cannot write "+file)
				passed=false
		model.free()
	sun.free()
	camera.global_transform=old_transform
	camera.fov=old_fov
	camera.near=old_near
	camera.environment=old_env
	if old_camera:
		old_camera.make_current()
	for obj in hidden:
		obj.show()
	return passed
