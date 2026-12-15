extends SceneTree
## Skeletal regression checks without display, audio device or recorded voice lines.

var errors := 0

func _initialize() -> void:
	exercise.call_deferred()

func check(ok:bool,what:String) -> void:
	if not ok:
		if errors<10:
			push_error(what)
		errors += 1

func check_limb(cat:Node3D, leg:Dictionary) -> void:
	var rig:Skeleton3D = cat.rig
	for i in 3:
		var rest_length:float = leg.p[i].distance_to(leg.p[i+1])
		var start := rig.get_bone_pose(cat.joints[leg.name[i]]).origin
		var end := rig.get_bone_pose(cat.joints[leg.name[i+1]]).origin
		check(absf(start.distance_to(end)-rest_length)<.00015,"Limb stretch "+leg.name[i])

func exercise() -> void:
	for name in ["meow","step","fabric","wind"]:
		var sample:AudioStream = load("res://audio/"+name+".ogg")
		check(sample!=null and sample.get_length()>.1,"Empty audio "+name)
		if name=="wind" and sample:
			check(sample.loop and is_equal_approx(sample.get_length(),32.0),"Wind must loop at 32 seconds")
	var cat := preload("res://memory/cat/hero.tscn").instantiate()
	root.add_child(cat)
	var rig:Skeleton3D = cat.rig
	check(rig.get_bone_count()==58,"Incomplete rig")
	check(cat.legs.size()==4,"Incomplete gait")
	for fps in [30,60,144]:
		var dt := 1.0/float(fps)
		for speed in [.87,1.35,3.4]:
			var contact := {}
			var highest := {}
			for frame in 2*fps:
				cat.pose(dt,speed,-1,"")
				for leg in cat.legs:
					check_limb(cat,leg)
					var key:String = leg.name[3]
					var pad := rig.get_bone_pose(cat.joints[key]).origin
					check(pad.y>=.016,"Foot inside floor "+key)
					highest[key] = maxf(highest.get(key,0),pad.y)
					if pad.y < .01701:
						if frame>fps and key in contact:
							var slip:float = absf(pad.z-contact[key]-speed*dt)
							check(slip<.002,"Slip "+key+" "+str(slip))
						contact[key] = pad.z
					else:
						contact.erase(key)
			for key in highest:
				check(highest[key]>.052,"Paw never lifted "+key)
		for i in roundi(.11*fps):
			cat.pose(dt,0.,-1.,"crouch")
		check(cat.crouch>.85,"Missing takeoff")
		var frames := roundi(.6*fps)
		for i in frames+1:
			cat.pose(dt,0,float(i)/frames,"")
			for leg in cat.legs:
				check_limb(cat,leg)
			for bone in rig.get_bone_count():
				check(rig.get_bone_pose(bone).is_finite(),"Invalid jump transform")
		for action in ["land","touch","sleep","meow",""]:
			for frame in fps:
				cat.pose(dt,0,-1,action)
				for i in range(1,15):
					var a := rig.get_bone_pose(cat.joints["Tip"+str(i-1)]).origin
					var b := rig.get_bone_pose(cat.joints["Tip"+str(i)]).origin
					check(absf(a.distance_to(b)-.023)<.0001,"Tail segment length")
				check(absf(cat.camera_tilt)<.53,"Unstable camera strap")
	cat.queue_free()
	await process_frame
	print("Cat rig and outdoor audio checks, failures = ",errors)
	quit(1 if errors else 0)
