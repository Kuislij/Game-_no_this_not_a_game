extends RefCounted
## Меняются только болельщики и кресла. Для обеих версий свет, дальние
## трибуны, камера, фаза движения и сам кот остаются общими.
const OldFans := preload("res://review/stands/supporters.gd")
const OldSeats := preload("res://review/stands/terrace.gd")
const Seats := preload("res://memory/arena/terrace.gd")
const CLOCK := 17.

func shoot(g, output: String) -> bool:
	if g.phase != "row" or DisplayServer.get_name() == "headless":
		return false
	var stage := g.place as Node3D
	var seats: Node3D
	for child in stage.get_children():
		if child is Seats:
			seats = child
			break
	if not seats or DirAccess.make_dir_recursive_absolute(output) != OK:
		push_error("Не удалось подготовить съёмку трибуны")
		return false

	var old_fans := OldFans.new()
	var old_seats := OldSeats.new()
	stage.add_child(old_fans)
	stage.add_child(old_seats)
	old_fans.build()
	old_seats.build()
	var was_visible: bool = g.player.visible
	var cam := g.cine as Camera3D
	var active := cam.get_viewport().get_camera_3d()
	var transform := cam.global_transform
	var fov := cam.fov
	var t: float = g.t
	g.t = 2.
	g.player.visible = true
	cam.make_current()
	g.optics.update(g)
	var ok := true
	for mark in ["row", "stands"]:
		if mark == "row":
			cam.look_at_from_position(Vector3(-6.54,1.19,.0),Vector3(-5.4,.84,.0),Vector3.UP)
			cam.fov = 58.
		else:
			cam.look_at_from_position(Vector3(-.73,.029,-4.56),Vector3(-1.36,.022,-3.11),Vector3.UP)
			cam.fov = 28.
		old_fans.tick(CLOCK,-1.0)
		g.place.fans.tick(CLOCK,-1.0)
		for before in [true, false]:
			old_fans.visible = before
			old_seats.visible = before
			seats.visible = not before
			g.place.fans.visible = not before
			var path := output.path_join(mark + ("-before.png" if before else "-after.png"))
			if not await _expose(cam, path):
				ok = false
	old_fans.free()
	old_seats.free()
	g.player.visible = was_visible
	cam.global_transform = transform
	cam.fov = fov
	g.t = t
	if active:
		active.make_current()
	g.optics.update(g)
	g.place.fans.tick(g.place.clock, g.place.after_goal)
	return ok

func _expose(cam: Camera3D, path: String) -> bool:
	for i in 3:
		await cam.get_tree().process_frame
	await RenderingServer.frame_post_draw
	var frame := cam.get_viewport().get_texture().get_image()
	if not frame or frame.is_empty() or frame.save_png(path) != OK:
		push_error("Не удалось сохранить " + path)
		return false
	return true
