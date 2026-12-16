extends SceneTree
## Exercise the actual controller, including the final skinned Freeuxx pose.
var failed:=false

func _initialize():
	run.call_deferred()

func check(ok:bool,message:String):
	if not ok:
		failed=true
		push_error(message)

func yaw(cat,name:String)->float:
	var rig:Skeleton3D=cat.preview.rig
	var idx:=rig.find_bone(name)
	var axes:Basis=cat.preview.FORWARD
	var basis:=axes*rig.get_bone_global_pose(idx).basis*rig.get_bone_global_rest(idx).basis.inverse()*axes.inverse()
	return atan2(basis.z.x,basis.z.z)

func run():
	var floor_body:=StaticBody3D.new()
	var shape:=CollisionShape3D.new()
	var box:=BoxShape3D.new()
	box.size=Vector3(20.,.2,20.)
	shape.shape=box
	floor_body.add_child(shape)
	floor_body.position.y=-.1
	root.add_child(floor_body)
	var p:=preload("res://memory/player.tscn").instantiate()
	root.add_child(p)
	var cat=p.hero
	await physics_frame
	for hz in [30,60,120]:
		Engine.physics_ticks_per_second=hz
		var dt:=1./float(hz)
		for running in [false,true]:
			p.spawn(Vector3.ZERO,0.)
			for i in int(.6*hz):
				await physics_frame
				p.walk(dt,Vector2.UP,running,false)
			var start:Vector3=p.position
			var peak:=0.
			var pace:=INF
			var width:=0.
			var lead:=0.
			var flex:=0.
			for i in hz:
				await physics_frame
				var previous:float=cat.heading
				p.walk(dt,Vector2.DOWN,running,false)
				var rate:=angle_difference(previous,cat.heading)/dt
				peak=maxf(peak,absf(rate))
				pace=minf(pace,p.speed)
				width=maxf(width,absf(p.position.x-start.x))
				if absf(rate)>3.:
					var chest:=yaw(cat,"chest_02")
					lead=maxf(lead,signf(rate)*(yaw(cat,"head")-chest))
					flex=maxf(flex,signf(rate)*(chest-yaw(cat,"Hip")))
			print("Reversal %d Hz run=%s, peak %.1f deg/s, arc %.3f m, min %.2f m/s, gaze %.1f, bend %.1f"%[hz,running,rad_to_deg(peak),width,pace,rad_to_deg(lead),rad_to_deg(flex)])
			check(peak<7. and absf(cat.heading)>PI-.02,"Sudden pivot or unfinished reversal")
			check(width>.14 and width<.65 and pace>.4,"Reversal stalled or drifted")
			check(lead>.19 and flex>.3,"The shoulders, hips and head turn as one rigid body")
			# The landing is ahead of the camera but behind the cat.
			var target:Vector3=p.position.slide(Vector3.UP)+Vector3.FORWARD*1.1
			p.leap(target)
			check(p.jump>=0.,"Valid jump was refused")
			for i in 2*hz:
				await physics_frame
				var previous:float=cat.heading
				p.walk(dt,Vector2.ZERO,false,false)
				check(absf(angle_difference(previous,cat.heading))<7.*dt,"Snapped towards landing")
				if p.jump<0.:break
			check(p.position.distance_to(target)<.01 and p.jump<0.,"Missed jump after reversal")
	p.queue_free()
	floor_body.queue_free()
	await process_frame
	quit(1 if failed else 0)
