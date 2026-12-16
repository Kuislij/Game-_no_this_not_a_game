extends SceneTree
## Measure the real skinned paw against vertices on the end of the bow.
## Run with --headless --audio-driver Dummy --script res://tests/violin_touch.gd
const Violin := preload("res://memory/winter/violin_touch.gd")
var g
var surface
var paw:=PackedInt32Array()
var tip:=PackedVector3Array()
var failed:=false

func _initialize():
	run.call_deferred()

func check(ok:bool,msg:String):
	if not ok:
		failed=true
		push_error(msg)

func run():
	g=load("res://memory/episode.tscn").instantiate()
	g.test_inputs=true
	root.add_child(g)
	current_scene=g
	g.set_process(false)
	g.set_physics_process(false)
	g.set_process_input(false)
	await physics_frame
	surface=preload("res://tests/cat_surface.gd").new(g.player.hero)
	for i in surface.positions.size():
		var v:Vector3=surface.positions[i]
		if v.z<0. and v.y<.024 and v.x>.155:
			paw.append(i)
	var mesh:Mesh=g.park.figures.bow.mesh
	for s in mesh.get_surface_count():
		for v:Vector3 in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			if v.distance_to(Violin.TIP)<.005:tip.append(v)
	check(paw.size()>0 and tip.size()>0,"Missing physical contact samples")
	if not failed:
		for fps in [30,60,120]:
			sample(fps)
	g.queue_free()
	await process_frame
	quit(1 if failed else 0)

func sample(fps:int):
	g._enter("park")
	g.player.show()
	var pos:=Vector3(.32,0,1.12) if fps==30 else Vector3(.169,0,1.339)
	if fps==120:pos=Vector3(-.84,0,.62)
	g.player.spawn(g.park.VIOLIN+pos,.127)
	g._objective()
	g.key(KEY_E)
	check(g.phase=="bow","Missing bow cue")
	var bow:MeshInstance3D=g.park.figures.bow
	var worst:=0.
	var count:=0
	var pressure:=0.
	var initial_y:=0.
	var peak:=0.
	var rig:Skeleton3D=g.player.hero.preview.rig
	var shoulder:=rig.find_bone("shoulder_l")
	var elbow:=rig.find_bone("elbow_l")
	var wrist:=rig.find_bone("wrist_l")
	var hand:=rig.find_bone("hand_l")
	var bend:=0.
	var extension:=PI
	var touch_bend:=0.
	for frame in range(1,6*fps):
		g._process(1./fps)
		# Measure the visible skeleton after retargeting. The previous broken
		# wrist passed the contact and leg length tests at every frame rate.
		if g.t<1.67 or g.t>3.25:continue
		var joint:=rig.get_bone_global_pose(elbow).origin
		var carpus:=rig.get_bone_global_pose(wrist).origin
		var forearm:=carpus-joint
		var palm:=rig.get_bone_global_pose(hand).origin-carpus
		var angle:=forearm.angle_to(palm)
		bend=maxf(bend,angle)
		if g.t>=Violin.NOTE and g.t<=2.57:
			var upper:=rig.get_bone_global_pose(shoulder).origin-joint
			extension=minf(extension,upper.angle_to(forearm))
			touch_bend=maxf(touch_bend,angle)
			worst=maxf(worst,gap(bow))
			var at:=bow.to_global(Violin.TIP)
			if count==0:initial_y=at.y
			pressure=maxf(pressure,initial_y-at.y)
			count+=1
			for leg in g.player.hero.legs:peak=maxf(peak,leg.overload)
		if frame==2*fps:check(gap(bow)>.008,"Premature contact")
		if frame==3*fps:check(gap(bow)>.07,"Missing release")
	check(worst<.002 and count>fps*.40,"Lost contact with bow tip")
	check(pressure>.004,"Missing bow yield")
	check(peak<.001,"Overextended foreleg")
	check(bend<deg_to_rad(35.),"Bent wrist during lift or release")
	check(touch_bend<deg_to_rad(20.) and extension>deg_to_rad(110.),"Folded foreleg on contact")
	check(bow.transform.is_equal_approx(Transform3D.IDENTITY),"Bow failed to settle")
	print("Violin %d fps, %d contact frames, worst vertex gap %.2f mm, yield %.2f mm, overload %.3f mm, wrist %.1f° (contact %.1f°)"%
		[fps,count,worst*1000.,pressure*1000.,peak*1000.,rad_to_deg(bend),rad_to_deg(touch_bend)])

func gap(bow:MeshInstance3D)->float:
	var to_bow:Transform3D=bow.global_transform.affine_inverse()*surface.coat.global_transform
	var best:=INF
	for i in paw:
		var v:Vector3=to_bow*surface.skinned(i)
		for p in tip:
			best=minf(best,v.distance_squared_to(p))
	return sqrt(best)
