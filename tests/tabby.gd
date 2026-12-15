extends SceneTree
## Measurement in skeleton space, after IK and local-to-world conversion.
## The saved anchor itself is intentionally not the point under test.
var actor:CharacterBody3D
var cat
var slide:=.0
var contacts:=0
var lengths:=.0
var speed_peak:=.0
var overload:=.0
var min_y:=1.
var highest:=.0
var toe_anchor:={}
var previous:={}
var run:=""
var details:=""
var failures:=0
var log_file:FileAccess

func _initialize():
	work.call_deferred()

func measure(i:int,dt:float):
	var rig:Skeleton3D=cat.rig
	for paw in cat.legs:
		var pad:Transform3D=rig.get_bone_global_pose(paw.pad)
		var thread:Basis=pad.basis*cat.rest[paw.pad].basis.transposed()
		var toe:Vector3=cat.to_global(pad.origin+thread*Vector3(0.,-.014,-.011))
		if not toe.is_finite():failures+=1
		min_y=minf(min_y,pad.origin.y)
		highest=maxf(highest,pad.origin.y)
		var key:int=paw.pad
		if paw.fixed:
			if key in toe_anchor:
				contacts+=1
				slide=maxf(slide,toe.distance_to(toe_anchor[key]))
			else:toe_anchor[key]=toe
		else:toe_anchor.erase(key)
		if key in previous:
			var speed:=toe.distance_to(previous[key])/dt
			if speed>speed_peak:
				details="%d %s"%[i,paw.joints[3]]
				speed_peak=speed
		previous[key]=toe
		overload=maxf(overload,paw.overload)
		for j in 3:
			var a:=rig.get_bone_global_pose(cat.index[paw.joints[j]]).origin
			var b:=rig.get_bone_global_pose(cat.index[paw.joints[j+1]]).origin
			lengths=maxf(lengths,absf(a.distance_to(b)-paw.lengths[j]))
		if log_file:
			log_file.store_csv_line(PackedStringArray([run,str(i),paw.joints[3],str(cat.speed),str(cat.cycle),str(paw.phase),
				str(int(paw.fixed)),str(paw.progress),str(paw.solved_pad.x),str(paw.solved_pad.y),str(paw.solved_pad.z),
				str(paw.overload),str(toe.x),str(toe.y),str(toe.z),str(paw.elbow.y),str(paw.ankle.y)]))

func report():
	print("%s / contacts %d / drift %.4f mm / stretch %.4f mm / max speed %.3f (%s) / root offset %.1f mm / pad %.1f - %.1f mm"%
		[run,contacts,slide*1000.,lengths*1000.,speed_peak,details,overload*1000.,min_y*1000.,highest*1000.])
	if slide>.002 or lengths>.00015 or min_y<.011 or highest<.048 or contacts<100:failures+=1
	contacts=0
	slide=0.
	speed_peak=0.
	highest=0.
	overload=0.
	min_y=1.
	lengths=0.
	toe_anchor.clear()
	previous.clear()

func sample(fps:int,goal:float,rotate:bool):
	var dt:=1./fps
	run="%d-%s"%[fps,"pivot" if rotate else str(goal)]
	var direction:=0.
	var velocity:=Vector3.ZERO
	actor.position=Vector3.ZERO
	cat.rotation.y=0.
	cat.pose(0.,0.,-1.,"")
	for i in 4*fps:
		if rotate and i%(fps/2)==0 and i>0:
			direction+=[PI*.5,-PI*.5,PI,-PI,PI*.49,-PI*.29,PI][(i*2/fps-1)%7]
		var speed:=goal if i<fps*3 else 0.
		if rotate and i>fps*2 and i<fps*3:speed=3.4
		var wish:=Vector3.FORWARD.rotated(Vector3.UP,direction)*speed
		cat.steer(wish)
		velocity=velocity.move_toward(wish,dt*(10 if speed>.05 else 15))
		actor.position+=velocity*dt
		if velocity.length()>.02:
			var target:=atan2(-velocity.x,-velocity.z)
			cat.rotation.y=lerp_angle(cat.rotation.y,target,1.-exp(-dt*17.))
		cat.pose(dt,velocity.length(),-1.,"")
		measure(i,dt)
	report()

# Reference surface heights in mm at phase 0 and 1/2 of the supplied GLB.
# These measure the withers, back, rump and tail tip, not the joint origins.
const PROFILE := {
	"WALK_SLOW":[[263.6,274.8,276.8,67.0],[262.8,274.3,276.5,64.2]],
	"WALK":[[269.5,269.1,276.7,70.4],[268.0,268.3,275.9,62.6]],
	"TROT":[[284.2,292.8,288.5,59.8],[283.9,292.8,288.4,61.9]],
	"RUN":[[264.7,304.5,266.2,159.9],[269.2,236.5,232.6,169.2]]
}
func check_surface():
	var surface:=preload("res://tests/cat_surface.gd").new(cat)
	if surface.stride!=8 or surface.coat.skin.get_bind_count()!=250:failures+=1
	var markers:=PackedInt32Array()
	for point in [Vector3(.105,.262,0),Vector3(0,.274,0),Vector3(-.120,.271,0),Vector3(-.438,.252,0)]:
		var i:=surface.nearest(point)
		if surface.positions[i].distance_to(point)>.005:failures+=1
		markers.append(i)
	var worst:=0.
	for speed in [.37,.87,1.35,3.4]:
		for i in 30:cat.pose(1./60.,speed,-1.,"")
		var player:AnimationPlayer=cat.preview.player
		for k in 2:
			player.seek(.5*k*player.current_animation_length,true)
			for i in markers.size():
				var h:=surface.skinned(markers[i]).y*1000.
				worst=maxf(worst,absf(h-PROFILE[player.current_animation][k][i]))
	print("Maximum GLB profile error at skinned markers (mm) ",worst)
	if worst>2.:failures+=1

func check_clips(fps:int):
	var motion=cat.preview
	var coat:MeshInstance3D=cat.rig.get_node("Coat")
	var dt:=1./fps
	actor.position=Vector3.ZERO
	cat.pose(0.,0.,-1.,"")
	var original:=coat.skin
	for row in [[.37,"WALK_SLOW",.37],[.87,"WALK",.55],[1.35,"TROT",1.98],[3.4,"RUN",3.28],[1.35,"TROT",1.98]]:
		var speed:float=row[0]
		for i in fps:
			actor.position.z-=speed*dt
			cat.pose(dt,speed,-1.,"")
		var player:AnimationPlayer=motion.player
		if player.current_animation!=row[1] or coat.get_node(coat.skeleton)!=motion.rig or motion.rig.get_bone_count()!=250:
			failures+=1
		var t:=player.current_animation_position
		actor.position.z-=speed*dt
		cat.pose(dt,speed,-1.,"")
		var elapsed:=fposmod(player.current_animation_position-t,player.current_animation_length)
		if absf(elapsed-dt*speed/row[2])>.00001:failures+=1
		if coat.skin!=original or not coat.transform.is_finite():failures+=1
	for i in fps/3:
		cat.pose(dt,0.,-1.,"crouch")
	if coat.get_node(coat.skeleton)!=motion.rig or coat.skin!=original or motion.weight!=0.:failures+=1
	print("GLB clips at ",fps," FPS, failures ",failures)

func work():
	if "--data" in OS.get_cmdline_user_args():
		log_file=FileAccess.open("res://build/locomotion.csv",FileAccess.WRITE)
		log_file.store_line("run,frame,bone,speed,cycle,phase,fixed,swing,x,y,z,offset,tx,ty,tz,knee,hock")
	actor=CharacterBody3D.new()
	root.add_child(actor)
	cat=preload("res://memory/cat/tabby/hero.tscn").instantiate()
	actor.add_child(cat)
	check_surface()
	for fps:int in [30,60,144]:check_clips(fps)
	# The original foot-lock and fixed segment-length checks exercise the
	# procedural solver alone. The 250-bone rig has different limb lengths.
	cat.preview=null
	print("Tabby ",cat.coat_root.scene_file_path,", ",cat.rig.get_bone_count()," bones")
	for fps:int in [30,60,144]:
		for velocity:float in [.87,1.35,3.4]:sample(fps,velocity,false)
		sample(fps,1.35,true)
	print("Failures ",failures)
	if log_file:log_file.close()
	actor.queue_free()
	await process_frame
	quit(1 if failures>0 else 0)
