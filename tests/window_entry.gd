extends SceneTree
## --headless --audio-driver Dummy --script res://tests/window_entry.gd
## Enter through the actual interaction, including a walk from the last ledge.
const Entry := preload("res://memory/opera/window_entry.gd")
var failed:=false

func _initialize():
	run.call_deferred()

func check(ok:bool,msg:String):
	if not ok:
		failed=true
		push_error(msg)

func run():
	var g=load("res://memory/episode.tscn").instantiate()
	g.test_inputs=true
	root.add_child(g)
	current_scene=g
	g.set_process_input(false)
	g.set_process(false)
	g.set_physics_process(false)
	g._enter("wide")
	g._enter("climb")
	var p=g.player
	var w:Vector3=g.place.window
	p.spawn(w+Vector3(0,0,1.05),0.)
	g.step=g.place.steps.size()
	await physics_frame
	g.controls=Vector2(0,-1)
	for i in 48:
		g._physics_process(1./60.)
		g._process(1./60.)
		if g.near:break
		await physics_frame
	g.key(KEY_E)
	check(g.phase=="curtain","E did not start the crossing")
	await physics_frame
	var space:PhysicsDirectSpaceState3D=p.get_world_3d().direct_space_state
	var a:=w+Vector3(0,.35,0)
	var b:=w+Vector3(-1.9,.35,0)
	check(space.intersect_ray(PhysicsRayQueryParameters3D.create(a,b,1)).is_empty(),"Solid wall across the opening")
	for name in ["House_Lime","Gallery_Joint"]:
		var node:MeshInstance3D=g.place.find_child(name,true,false)
		var triangles:=TriangleMesh.new()
		triangles.create_from_faces(node.global_transform*node.mesh.get_faces())
		check(triangles.intersect_segment(a,b).is_empty(),"Uncut facade "+name)
	var coat:=preload("res://tests/cat_surface.gd").new(p.hero)
	var points:=PackedInt32Array()
	for i in range(0,coat.positions.size(),7):
		var v:=coat.positions[i]
		if v.y<.03 or v.x<-.33:points.append(i)
	var clearance:=INF
	var worst:=0.
	var inside:=false
	var last:Vector3=p.position
	var yaw:float=p.hero.rotation.y
	var still:=.0
	var travel:=.0
	var rig:Skeleton3D=p.hero.preview.rig
	for frame in 300:
		g._process(1./60.)
		if g.phase!="curtain":break
		if g.t<Entry.LEAP:
			var move:=last.distance_to(p.position)
			var angle:=absf(angle_difference(yaw,p.hero.rotation.y))
			if move<.001:still+=angle
			yaw=p.hero.rotation.y
			last=p.position
			if yaw>deg_to_rad(15.) and yaw<deg_to_rad(75.):travel+=move
		elif g.t<Entry.LAND:
			for side in ["_l","_r"]:
				var elbow:=rig.get_bone_global_pose(rig.find_bone("elbow"+side)).origin
				var wrist:=rig.get_bone_global_pose(rig.find_bone("wrist"+side)).origin
				var hand:=rig.get_bone_global_pose(rig.find_bone("hand"+side)).origin
				worst=maxf(worst,(wrist-elbow).angle_to(hand-wrist))
		var back:=-INF
		var transform:=coat.coat.global_transform
		for j in points:
			var v:=transform*coat.skinned(j)
			back=maxf(back,v.x)
			if v.x<22.395:
				clearance=minf(clearance,v.y-3.518)
			elif v.x<22.477:
				clearance=minf(clearance,v.y-3.431)
		if g.t<Entry.FADE and back<21.52:inside=true
	check(g.phase=="show" and inside,"Fade began before the tail crossed the wall")
	check(still<deg_to_rad(5.) and travel>.11,"Cat pivots in place before jumping")
	check(clearance>-.002,"A foot clips the inner sill")
	check(worst<deg_to_rad(52.),"A foreleg folds back on itself in the air")
	print("Opera turn · %.1f cm between 15 and 75 degrees, %.1f degrees stationary"%[travel*100.,rad_to_deg(still)])
	print("Opera crossing · clearance %.1f mm, peak wrist bend %.1f deg, tail inside %s"%[clearance*1000.,rad_to_deg(worst),inside])
	g.queue_free()
	await process_frame
	quit(1 if failed else 0)
