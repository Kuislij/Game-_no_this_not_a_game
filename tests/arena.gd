extends SceneTree
## Изолированная проба коллизий, ракурсы арены и стоимость заполненной трибуны.
const Stand := preload("res://memory/arena/stand.gd")
var stand := Stand.new()
var camera := Camera3D.new()
var render := DisplayServer.get_name() != "headless"
var comparisons := "--compare" in OS.get_cmdline_user_args()

func _initialize() -> void:
	call_deferred("_start")

func _view(from: Vector3, to: Vector3, lens: float, tag: String) -> void:
	camera.look_at_from_position(from, to, Vector3.UP)
	camera.fov = lens
	await _still(tag)

func _still(tag: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var filename := "res://build/arena/%s_%d.png" % [tag, root.size.x]
	var frame := root.get_texture().get_image()
	if frame.save_png(filename) != OK:
		push_error("Не удалось сохранить снимок " + filename)
		quit(1)
	if comparisons and tag in ["refCorner","refSide","finder","pitch1","board","supporter","row"]:
		# A private kit may be active. Keep comparisons out of the art tree.
		frame.save_webp("res://build/arena/"+tag+".webp",true,.87)
		if tag in ["supporter","row"]:
			var before := "res://build/arena/before/%s_1280.png" % tag
			if FileAccess.file_exists(before):
				Image.load_from_file(before).save_webp("res://build/arena/previous_"+tag+".webp",true,.87)

func _full_rows() -> bool:
	var seats := {}
	for fan in stand.fans.crowd:
		var at:Vector3=fan.pivot.position
		if at.y < 0.:continue
		var place:=Vector2i(roundi(at.x/.6),roundi(at.y/.47))
		if seats.has(place) or absi(place.x)>19 or place.y not in [0,1]:return false
		seats[place]=true
	return seats.size()==78

func _walk() -> bool:
	var player := preload("res://memory/player.tscn").instantiate()
	root.add_child(player)
	player.spawn(stand.spawn,-PI/2)
	player.reach = 1.18
	player.pitch = -.29
	player.view.make_current()
	var dt := 1.0 / Engine.physics_ticks_per_second
	var reached := false
	for step in range(5*Engine.physics_ticks_per_second):
		await physics_frame
		stand.tick(dt)
		if step < 3:
			player.walk(dt,Vector2.ZERO,false,false)
			continue
		if render and step == 3:
			await _still("row")
		var offset:Vector3=(stand.viewpoint-player.position).rotated(Vector3.UP,-player.yaw)
		player.walk(dt,Vector2(offset.x,offset.z).normalized(),false,false)
		if player.jump>=0. or absf(player.position.y)>.01 or not player.is_on_floor():
			push_error("Кот потерял опору в проходе " + str(player.position))
			break
		if player.position.distance_to(stand.viewpoint)<.05:
			reached=true
			if render:await _still("viewpoint")
			break
	print("ARENA AISLE ", player.position, " reached ", reached)
	camera.make_current()
	player.queue_free()
	await process_frame
	return reached

func _start() -> void:
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920,1080) if "--hd" in OS.get_cmdline_user_args() else Vector2i(1280,720)
	var started := Time.get_ticks_msec()
	root.add_child(stand)
	root.add_child(camera)
	camera.position = Vector3(-6.42,1.12,-.02)
	stand.build()
	print("BUILD_MS ", Time.get_ticks_msec() - started, " FAR ", stand.bowl.distant_count, " NEAR ", stand.fans.crowd.size())
	await physics_frame
	await physics_frame
	if not _full_rows():
		push_error("В двух ближайших рядах ожидается по 39 зрителей, каждый на своём месте")
		quit(1)
		return
	for p in [stand.spawn,stand.spawn.lerp(stand.viewpoint,.5),stand.viewpoint]:
		var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN)
		var hit := stand.get_world_3d().direct_space_state.intersect_ray(ray)
		if hit.is_empty() or p.distance_to(hit.position) > 0.001:
			push_error("Нет опоры под лапами на %s" % p)
			quit(1)
			return
	print("ARENA FLOOR OK")
	if stand.field.roster.size()!=23 or not is_equal_approx(stand.screen.SIZE.x*stand.screen.SIZE.y,92.):
		push_error("Неверное количество участников матча либо неверный размер табло")
		quit(1)
		return
	if render:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/arena"))
	for track in ["arena","applause","whistle"]:
		var audio = load("res://audio/%s.ogg" % track)
		if not audio or audio.get_length()<.9:
			push_error("Ошибка импорта " + track)
			quit(1)
			return
	if "--frames" not in OS.get_cmdline_user_args() and not await _walk():
		quit(1)
		return
	stand.celebrate()
	stand.tick(2.5)
	var snapshot := stand.screen.replay.time
	await process_frame
	if snapshot != 2.5 or stand.screen.replay.time != snapshot:
		push_error("Табло вышло из синхронизации")
		quit(1)
		return
	if not render:
		if not _rehearsal():
			quit(1)
			return
		quit()
		return
	camera.near = 0.025
	camera.far = 305

	await _view(stand.eye, stand.screen.position, 3.65, "board")
	for j in 3:
		stand.tick(1.75 if j==0 else 2.775)
		var from := Vector3(7.5,-11.95,-38.5).lerp(Vector3(4.5,-12.55,-39.2),j*.5)
		await _view(from,Vector3(-1.6,-13.55,-49),30.,"pitch"+str(j))
	stand.tick(5.2)
	await _view(stand.eye, stand.look, 50.0, "frame")
	await _view(stand.eye, stand.look, 39.0, "finder")
	await _view(Vector3(-.44, .016,-4.43),Vector3(-1.22,.021,-3.11),28.0,"supporter")
	await _view(Vector3(-64,8.1,-28), Vector3(0,-5,-100), 66.0, "refCorner")
	await _view(Vector3(73,8.5,-87.5), Vector3(0,0,-87.5), 71.0, "refSide")
	camera.look_at_from_position(stand.eye, stand.look, Vector3.UP)
	camera.fov = 50
	started = Time.get_ticks_msec()
	for i in 90:
		stand.tick(1.0 / 60.0)
		await process_frame
	print("GPU ", RenderingServer.get_video_adapter_name(), " FRAME_MS ", (Time.get_ticks_msec() - started)/90.0, " DRAWS ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " PRIMS ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
# Контроль после свистка. В объятии кисть должна дойти до плеча,
# при движении не должно быть неопределённых разворотов в суставах.
func _rehearsal() -> bool:
	var start := stand.field.ball.position
	var team := stand.field.roster
	for frame in 150:
		stand.tick(.1)
		for path in team:
			var actor := path.player
			for i in actor.skeleton.get_bone_count():
				if not actor.skeleton.get_bone_global_pose(i).is_finite():
					push_error("Повреждённая поза " + str(actor.name))
					return false
		if frame == 56:
			var shoulder := team[0].player.shoulder(0,Vector3(-.092,.083,-.045))
			var palm := team[1].player.palm_center(1)
			if shoulder.distance_to(palm)>.068:
				push_error("Промах руки в сцене у штрафной " + str(shoulder.distance_to(palm)))
				return false
	if stand.field.ball.position.distance_to(start)<2.:
		push_error("Мяч не докатился до вратаря")
		return false
	print("ARENA REPLAY OK")
	return true
