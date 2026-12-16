extends SceneTree
## Exercise both arrivals on the fitted skeleton and the actual spring-arm camera.
## godot --headless --audio-driver Dummy --fixed-fps 30 --script res://tests/cat_wake.gd
const BONES := ["head","Hip","Tail_17","fingerbase_l","fingerbase_r","Left_ToeBase","Right_ToeBase"]
var g
var coat:MeshInstance3D
var rig:Skeleton3D
var indices:=PackedInt32Array()
var failed:=false

func _initialize():
	run.call_deferred()

func check(ok:bool,what:String):
	if not ok:
		failed=true
		push_error(g.phase+": "+what)

func run():
	g=load("res://memory/episode.tscn").instantiate()
	g.test_inputs=true
	root.add_child(g)
	current_scene=g
	g.set_process_input(false)
	coat=g.player.hero.rig.get_node("Coat")
	rig=coat.get_node(coat.skeleton)
	for name in BONES:
		indices.append(rig.find_bone(name))
	check(not indices.has(-1),"Missing joints on the visible cat")
	if not failed:
		await sample("wide","climb")
		await sample("arena_wake","row")
		if not failed:await aisle()
	g.queue_free()
	await process_frame
	quit(1 if failed else 0)

func joints()->PackedVector3Array:
	var points:=PackedVector3Array()
	for i in indices:
		points.append(coat.to_global(rig.get_bone_global_pose(i).origin)-g.place.spawn)
	return points

func sample(stage:String,next:String):
	g._enter(stage)
	var initial:=joints()
	var head:=rig.get_bone_global_rest(indices[0]).origin
	var hip:=rig.get_bone_global_rest(indices[1]).origin
	var length:=head.distance_to(hip)
	var gap:=initial[0].distance_to(initial[2])
	var blink:Vector2=g.player.hero.coat.get_shader_parameter("blink")
	check(g.player.visible and root.get_camera_3d()==g.cine,"Missing sleeping cat or cinematic camera")
	check(minf(blink.x,blink.y)>.9,"Eyes open at the start")
	check(initial[0].y>0. and initial[0].y<head.y*.65,"Sleeping head should be low above the surface")
	check(initial[1].y>0. and initial[1].y<hip.y*.65,"Haunches should rest on the surface")
	check(gap<length*.4,"Tail tip is far from the sleeping head")
	var head_up:=-1.
	var hip_up:=-1.
	var open:=0.
	var peak:=0.
	var previous:=initial
	var entry:Node3D=g.place
	var camera:=Transform3D.IDENTITY
	var lens:=0.
	var elapsed:=0.
	while elapsed<g.LENGTH[stage]+1.:
		camera=g.cine.global_transform
		lens=g.cine.fov
		var before:float=g.t
		await process_frame
		if g.phase!=stage:break
		elapsed+=g.get_process_delta_time()
		var points:=joints()
		var dt:float=g.t-before
		var step:=0.
		for i in indices.size():
			step=maxf(step,points[i].distance_to(previous[i]))
		# Allow a few millimetres of settling as the support ray first finds the ground.
		peak=maxf(peak,(step-.003)/maxf(dt,.001))
		previous=points
		blink=g.player.hero.coat.get_shader_parameter("blink")
		if maxf(blink.x,blink.y)<.2:open+=dt
		if head_up<0. and points[0].y>lerpf(initial[0].y,head.y,.23):head_up=g.t
		if hip_up<0. and points[1].y>lerpf(initial[1].y,hip.y,.23):hip_up=g.t
	check(open>.25,"Both eyes must open")
	check(head_up>0. and hip_up>head_up+.15,"Head should lift before the haunches")
	check(peak<length*4.,"Pose discontinuity while unfolding")
	check(g.phase==next and g.place==entry and g.waking==null,"Wrong state after waking")
	if g.phase!=next:return
	var view:=root.get_camera_3d()
	var shift:=view.global_position.distance_to(camera.origin)
	var angle:=camera.basis.get_rotation_quaternion().angle_to(view.global_basis.get_rotation_quaternion())
	check(view==g.player.view and shift<.04 and angle<deg_to_rad(2.) and absf(view.fov-lens)<1.,"Camera jumps at handoff")
	# The first controller update can still reset the rig after the camera switches.
	var pop:=0.
	for tick in 3:
		if tick>0:await physics_frame
		var idle:=joints()
		check(idle[0].y>head.y*.8 and idle[1].y>hip.y*.8,"Cat is still crouched at handoff")
		for i in indices.size():
			pop=maxf(pop,idle[i].distance_to(previous[i]))
		previous=idle
	check(pop<length*.06,"Pose jumps at handoff")
	var start:Vector3=g.player.position
	g.controls=Vector2.UP
	for i in 12:await physics_frame
	g.controls=Vector2.ZERO
	check((g.player.position-start).slide(Vector3.UP).length()>.05,"No movement after handoff")
	print("Wake %s, curled head-tail %.1f cm, head/hips rise %.2f/%.2f s, handoff pose %.1f mm, camera %.1f mm %.2f°"%
		[stage,gap*100.,head_up,hip_up,pop*1000.,shift*1000.,rad_to_deg(angle)])

func aisle():
	check(not g.near and g.goal==g.place.viewpoint,"Railing should be ahead of the spawn")
	g.key(KEY_E)
	check(g.phase=="row","The match started before reaching the railing")
	g.controls=Vector2.UP
	for i in 6*Engine.physics_ticks_per_second:
		await physics_frame
		if g.near or g.phase!="row":break
	g.controls=Vector2.ZERO
	check(g.phase=="row" and g.near,"Cannot reach the railing along the aisle")
	if failed:return
	g.key(KEY_SPACE)
	check(not g.jump_ok and g.player.jump<0.,"Unexpected stadium jump")
	g.key(KEY_E)
	check(g.phase=="pan","E did not open the match view")
