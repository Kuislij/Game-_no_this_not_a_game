extends SceneTree
## Render actual route landmarks and ensure each jump lands on the surface it advertises.
const Hall := preload("res://memory/opera/hall.gd")
var camera := Camera3D.new()
var screenshots := DisplayServer.get_name() != "headless"
var failed := false

class Outside:
	extends "res://memory/opera/outside.gd"
	var faces := PackedVector3Array()
	var headless := DisplayServer.get_name()=="headless"

	func _collect(mesh: Mesh, world: Transform3D) -> void:
		var corridor := AABB(window-Vector3(.32,4,.4),Vector3(.64,4.6,spawn.z-window.z+.8))
		if corridor.intersects(world*mesh.get_aabb()):
			faces.append_array(world*mesh.get_faces())

	func flush(target: Node3D = self) -> void:
		# The dummy renderer returns identity for every MultiMesh transform.
		# In that case use the same instances immediately before upload.
		if headless:
			for group in _batches.values():
				for t: Transform3D in group[2]:
					_collect(group[0],target.global_transform*t)
		super.flush(target)

	func route_mesh() -> TriangleMesh:
		if not headless:
			for node: MultiMeshInstance3D in find_children("*","MultiMeshInstance3D",true,false):
				var batch := node.multimesh
				for i in batch.instance_count:
					_collect(batch.mesh,node.global_transform*batch.get_instance_transform(i))
		for node: MeshInstance3D in find_children("*","MeshInstance3D",true,false):
			# Window light is an additive projection 4 mm above the square.
			if node.is_visible_in_tree() and node.material_override!=_glint:
				_collect(node.mesh,node.global_transform)
		var triangles := TriangleMesh.new()
		if not triangles.create_from_faces(faces):
			return null
		return triangles

func _supports(out: Outside) -> void:
	var geometry := out.route_mesh()
	if not geometry:
		printerr("No theatre geometry on the route")
		failed = true
		return
	var probes: Array[Vector3]=[]
	# Check the centre and the footprint of all four paws at each landing.
	for point: Vector3 in [out.spawn] + out.steps + [out.window]:
		probes.append(point)
		for x in [-.125,.125]:
			for z in [-.224,.224]:
				probes.append(point+Vector3(x,0,z))
	for i in range(1,54):
		var centre := out.steps[-1].lerp(out.window,float(i)/54.)
		for x in [-.15,0.,.15]:
			probes.append(centre+Vector3.RIGHT*x)
	var space := out.get_world_3d().direct_space_state
	var worst := 0.
	for point in probes:
		var a := point+Vector3.UP*.52
		var b := point-Vector3.UP*.08
		var solid := space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1))
		var mesh := geometry.intersect_segment(a,b)
		if not solid or not mesh or not is_equal_approx(solid.position.y,point.y):
			printerr("Missing support at ",point," collision ",solid," visible ",mesh)
			failed = true
			continue
		var error := absf(mesh.position.y-solid.position.y)
		worst=maxf(worst,error)
		if error>.001:
			printerr("Visible surface offset at ",point," by ",error," m")
			failed = true
	print("Opera supports ",probes.size()," probes, maximum collision/mesh offset ",worst*1000.," mm")

func _initialize() -> void:
	call_deferred("_exercise")

func _view(file: String, from: Vector3, at: Vector3, fov: float) -> void:
	if not screenshots:
		return
	camera.fov = fov
	camera.position = from
	camera.look_at(at)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var result := image.save_png("res://build/opera/"+file+".png")
	if result != OK:
		failed = true

func _exercise() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://build/opera"))
	root.add_child(camera)
	camera.near = 0.02
	camera.current = true
	if not "--hall" in OS.get_cmdline_user_args():
		var out := Outside.new()
		root.add_child(out)
		var sky := preload("res://memory/winter/day.gd").new()
		sky.name = "Winter"
		out.add_child(sky)
		sky.build(true)
		var start := Time.get_ticks_msec()
		out.build()
		print("Opera street ready in ",Time.get_ticks_msec()-start," ms")
		await physics_frame
		await physics_frame
		_supports(out)
		await _view("wide",out.wide_from,out.wide_at,55)
		# Compare the silhouette and recess depth without the transition fog.
		sky.env.fog_depth_begin = 57
		sky.env.fog_depth_end = 118
		await _view("front",Vector3(0,2.1,43),Vector3(0,9,-2),39)
		await _view("capital",Vector3(3.83,12.79,1.91),Vector3(2.42,13.55,-0.535),37)
		await _view("corner",Vector3(44,2.5,26),Vector3(4,8,-9),35)
		sky.env.fog_depth_begin = 5
		sky.env.fog_depth_end = 36
		await _view("spawn",out.spawn+Vector3(0,0.87,1.3),out.steps[0]+Vector3.UP*0.72,59)
		await _view("print",Vector3(22.54,1.21,6.76),Vector3(21.3,1.32,4.72),62)
		await _view("printwall",Vector3(9.32,2.26,4.74),Vector3(9.35,2.43,0),46)
		await _view("supports",Vector3(25.71,1.19,1.32),Vector3(22.2,1.23,-1.92),46)
		await _view("bench",out.steps[0]+Vector3(0.35,0.67,1.96),out.steps[1],59)
		await _view("jump",out.steps[2]+Vector3(0.0,0.76,1.47),out.steps[3],59)
		await _view("ledge",out.steps[4]+Vector3(0,0.80,1.4),out.window+Vector3.UP*0.19,59)
		await _view("window",out.window+Vector3(0.41,0.5,1.27),out.window+Vector3(-0.15,0.46,0),58)
		out.free()
		await process_frame
	if not "--street" in OS.get_cmdline_user_args():
		var hall := Hall.new()
		root.add_child(hall)
		var start := Time.get_ticks_msec()
		hall.build()
		print("Opera hall ready in ",Time.get_ticks_msec()-start," ms")
		hall.tick(0.05)
		await _view("house",hall.eye,hall.look,54)
		for i in 231:
			hall.tick(1.0/60)
			if hall.age<3.52:
				var toe: Vector3 = hall._cast[0].limbs[3].global_transform*Vector3(0,-.563,.066)
				if not toe.is_equal_approx(Vector3(-1.155,.984,-1.47)):
					printerr("Soloist lost support at ",hall.age)
					failed = true
			if i==58:
				await _view("pirouette",Vector3(0.,2.05,4.6),Vector3(-.2,2.09,-1.7),27.)
			if i==84:
				await _view("whiskers",hall.eye+Vector3(0.09,0.07,0.23),hall.look,50)
		# The shutter can stay open indefinitely. No prop is allowed to
		# advance on a zero delta while the player is choosing a frame.
		var pose: Transform3D = hall._cast[0].actor.transform
		var hand: Transform3D = hall._baton.transform
		var bow: Transform3D = hall._bows[0].transform
		var snow: Transform3D = hall._snow.transform
		if hall._cast.size()!=5 or pose.origin.y<2.61:
			printerr("Soloist must be airborne during the photograph")
			failed = true
		hall.tick(0.0)
		if hall._cast[0].actor.transform!=pose or hall._baton.transform!=hand or hall._bows[0].transform!=bow or hall._snow.transform!=snow:
			printerr("A stage animation advanced during the photograph")
			failed = true
		await _view("finale",hall.eye,hall.look,50)
		await _view("stage",hall.eye,Vector3(0,2.85,-1.7),25)
		await _view("patrons",Vector3(0,2.3,9.1),Vector3(-0.19,1.52,6.65),41)
		await _view("orchestra",Vector3(2.4,2.86,5.1),Vector3(0,0.82,1.48),46)
		await _view("leap",Vector3(0.27,2.24,2.6),Vector3(0,2.55,-1.57),29)
		await _view("portrait",Vector3(0.51,3.376,-.746),Vector3(.228,3.238,-1.49),30)
		await _view("stalls",Vector3(-1.6,1.31,3.41),Vector3(-1.55,1.01,4.76),37)
		await _view("pit",Vector3(1.59,1.26,3.74),Vector3(1.37,.68,2.49),35)
		await _view("conductor",Vector3(.247,1.45,3.17),Vector3(0,1.243,1.93),35)
		await _view("reverse",Vector3(0,2,0),Vector3(0,6,9),67)
		await _view("balcony",Vector3(0,1.3,-1),Vector3(0,7.1,15),36)
		hall.free()
	quit(1 if failed else 0)
