extends SceneTree
## godot --headless --fixed-fps 30 --script res://tests/forecourt.gd
## Use the real episode physics, including the player's collision mask and jump arc.
var g
var failures:=0

func _initialize():
	_run.call_deferred()

func _check(ok:bool,what:String):
	if not ok:
		failures+=1
		push_error("Forecourt: "+what)

func _crowd_state() -> Array:
	var street=g.place.crowd
	var state:=[street.time,street.steps,g.player.position]
	for v in street.people:
		var actor=v.actor
		state.append(actor.global_transform)
		state.append(actor.sole(-1))
		state.append(actor.grip(1))
		state.append(actor.rig.get_bone_global_pose(actor.rig.find_bone("Head")))
		state.append(actor.fade)
	return state

func _pause():
	var street=g.place.crowd
	var snapshot:=_crowd_state()
	g.key(KEY_ESCAPE)
	_check(g.overlay=="pause","Escape did not open the pause panel")
	for frame in 15:
		await process_frame
		_check(snapshot==_crowd_state(),"crowd or cat moved while paused at frame "+str(frame))
	g.key(KEY_ESCAPE)
	for frame in 4:await process_frame
	_check(g.overlay=="" and snapshot!=_crowd_state() and street.time>snapshot[0],"crowd did not resume")
	print("Pause: ",street.people.size()," visitors, 15 frames checked, resumed at ",street.time)

func _passage(dx:float):
	var at:Vector3=g.place.spawn+Vector3.RIGHT*dx
	g._enter("climb")
	g.player.spawn(at,0.)
	g.controls=Vector2.UP
	var drift:=0.
	var subject=g.place.crowd.people[47].actor
	var still=g.place.crowd.people[44].actor
	var start_idle:Vector3=still.global_position
	var watch=g.place.crowd.people[69].actor
	var last:=[subject.sole(-1),subject.sole(1)]
	var height:=[.0,.0]
	var glide:=.0
	var crossing:=false
	var start:float=g.place.crowd.time
	for frame in 400:
		await process_frame
		if frame==34 and dx==0.:await _pause()
		if dx==.0:
			crossing=crossing or watch.global_position.x<g.player.global_position.x
			for i in 2:
				var p:Vector3=subject.sole(2*i-1)
				height[i]=maxf(height[i],p.y)
				if p.y<.0005 and last[i].y<.0005:
					glide=maxf(glide,last[i].distance_to(p))
				last[i]=p
		drift=maxf(drift,absf(g.player.position.x-at.x))
		if g.jump_ok:break
	g.controls=Vector2.ZERO
	if dx==.0:
		_check(still.global_position.is_equal_approx(start_idle),"stationary patron drift")
		_check(crossing,"missing pedestrian across the aisle")
		_check(height.min()>.025 and subject.position.x>23.44,"missing step aside")
		_check(glide<.001,"planted heel drift during sidestep")
		print("Stationary + crossing + yield OK, supported drift ",glide*1000.," mm, lift ",height)
	print("Offset ",dx," reached ",g.player.position," after ",g.place.crowd.time-start,
		" s, max lateral drift ",drift,", jump_ok=",g.jump_ok)
	_check(drift<.04,"straight path deflected at x offset "+str(dx))
	_check(g.jump_ok and g.step==0 and g.goal==g.place.steps[0],"bench inaccessible at x offset "+str(dx))
	if not g.jump_ok:return
	g.key(KEY_SPACE)
	_check(g.player.jump>=0.,"Space failed at x offset "+str(dx))
	for frame in 56:
		await process_frame
		if g.player.jump<0.:break
	_check(g.step==1 and g.player.jump<0. and g.player.position.distance_to(g.place.steps[0])<.025,
		"bench landing failed at x offset "+str(dx))
	print("Landed ",g.player.position," on step ",g.step)
	if g.step!=1:return
	await process_frame
	_check(g.jump_ok and g.goal==g.place.steps[1],"bench has no onward jump")
	if not g.jump_ok:return
	g.key(KEY_SPACE)
	for frame in 56:
		await process_frame
		if g.player.jump<0.:break
	_check(g.step==2 and g.player.jump<0. and g.player.position.distance_to(g.place.steps[1])<.025,
		"onward landing failed at x offset "+str(dx))
	print("Landed ",g.player.position," on step ",g.step)

func _boots():
	var target
	for v in g.place.crowd.people:
		if v.stride==0. and v.from.distance_to(Vector3(23.29,0,8.42))<.04:
			target=v.actor
			break
	_check(target!=null,"missing stationary visitor by the path")
	if target==null:return
	var body:StaticBody3D
	for child in target.get_children():
		if child is StaticBody3D:body=child
	_check(body!=null and body.get_child_count()==2,"visitor must have two solid boots")
	if body==null or body.get_child_count()!=2:return
	var contacts:=[]
	for side in [-1,1]:
		var foot:Vector3=target.sole(side)
		var axis:Vector3=target.sole(-side).direction_to(foot)
		var heading:=atan2(axis.x,axis.z)
		g.player.spawn(foot+axis*.46,heading)
		g.controls=Vector2.UP
		var index:=-1
		for frame in 17:
			await process_frame
			for n in g.player.get_slide_collision_count():
				var hit:KinematicCollision3D=g.player.get_slide_collision(n)
				if hit.get_collider()==body:
					index=hit.get_collider_shape_index()
			if index>=0:break
		g.controls=Vector2.ZERO
		var gap:float=g.player.position.distance_to(foot)
		_check(index>=0 and not contacts.has(index),"no unique collision against boot "+str(side))
		_check(gap>.185 and gap<.248,"cat crossed or missed the boot on side "+str(side))
		contacts.append(index)
		print("Boot ",side," on ",target.name,", touched shape ",index,", gap ",gap)

func _run():
	g=load("res://memory/episode.tscn").instantiate()
	g.test_inputs=true
	root.add_child(g)
	current_scene=g
	g.set_process_input(false)
	g._enter("wide")
	for frame in ceili(30.*(g.LENGTH.wide+1.)):
		await process_frame
		if g.phase=="climb":break
	_check(g.phase=="climb" and g.place.crowd.steps>0,"opening failed or no walking crowd")
	var featured:={}
	for visit in g.place.crowd.people:
		if visit.actor.close:
			featured[visit.actor.actor.mesh.get_rid()]=true
	_check(g.place.crowd.people.size()==76 and featured.size()==8,"wrong cast")
	for dx in [0.,-.20,.20]:await _passage(dx)
	g._enter("climb")
	await _boots()
	print("FORECOURT ","PASS" if failures==0 else "FAIL",", failures=",failures)
	quit(1 if failures else 0)
