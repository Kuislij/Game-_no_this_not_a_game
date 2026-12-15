extends SceneTree
## Exercise a moving CharacterBody3D through repeated changes of direction.
## Compare planted paw positions in world space, including visual turn lag.

var failures := 0
var contacts := 0
var maximum_slide := 0.0
var maximum_speed := 0.0

func _initialize() -> void:
	exercise.call_deferred()

func exercise() -> void:
	var actor := CharacterBody3D.new()
	root.add_child(actor)
	var cat := preload("res://memory/cat/hero.tscn").instantiate()
	actor.add_child(cat)
	var rig:Skeleton3D = cat.rig
	for fps:int in [30,60,144]:
		for angle:float in [PI/6.,-PI/2.,PI]:
			var dt := 1./float(fps)
			var direction := 0.
			var velocity := Vector3.ZERO
			var planted := {}
			var previous := {}
			for i in 6*fps:
				if i%(fps/2)==0:
					direction += angle
				var clock := i*dt
				var speed := 0. if fposmod(clock,2.)>1.55 else 1.35 if fposmod(clock,3.)<1.8 else 3.4
				var wish := Vector3.FORWARD.rotated(Vector3.UP,direction)*speed
				velocity = velocity.move_toward(wish,dt*(10 if speed>.05 else 15))
				actor.position += velocity*dt
				if velocity.length()>.02:
					var target := atan2(-velocity.x,-velocity.z)
					cat.rotation.y = lerp_angle(cat.rotation.y,target,1.-exp(-dt*17.))
				cat.pose(dt,velocity.length(),-1.,"")
				for leg in cat.legs:
					var key:String = leg.name[3]
					var pose := rig.get_bone_pose(cat.joints[key])
					var point:Vector3 = cat.coat_root.to_global(pose*Vector3(0,-.013,-.024))
					if not point.is_finite() or pose.origin.y<.016:
						failures += 1
					if previous.has(key):
						maximum_speed = maxf(maximum_speed,point.distance_to(previous[key])/dt)
					previous[key] = point
					if leg.fixed:
						if planted.has(key):
							maximum_slide = maxf(maximum_slide,point.distance_to(planted[key]))
							contacts += 1
						else:
							planted[key] = point
					else:
						planted.erase(key)
	# Detect both sliding contact and a skipped airborne step on acceleration.
	if maximum_slide>.002 or maximum_speed>10. or contacts<1000:
		failures += 1
	print("Pivot support samples ",contacts,", maximum slip ",maximum_slide*1000.,
		" mm, maximum airborne velocity ",maximum_speed," m/s, failures ",failures)
	actor.queue_free()
	await process_frame
	quit(1 if failures else 0)
