extends SceneTree
## Slow inspection of real CharacterBody3D movement under the arcade.
## A side camera follows the controller root, never the pose bones.
const DT:=1./60.
var episode
var player
var camera:Camera3D
var out:String
var log_file:FileAccess
var shots:=true
var errors:=0
var slip:=.0
var contact:={}
var clip_contact:={}
var clip_count:=0
var clip_slip:=.0
var clip_drift:=.0
var surface
var toes:={}
var roll:=0.
var bone_failures:=0
var peak:=.0
var minimum:=1.
var count:=0
var history:={}
var trace:FileAccess

func _initialize():
	play.call_deferred()

func take(tag:String,k:int,side:Vector3,aim:Vector3,fov:float):
	if not shots:return
	camera.global_position=player.position+side
	camera.look_at(player.position+aim)
	camera.fov=fov
	camera.make_current()
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	if pic.save_jpg(out.path_join("%s-%03d.jpg"%[tag,k]),.97)!=OK:errors+=1

func measure(tag:String,k:int):
	var cat=player.hero
	var rig:Skeleton3D=cat.rig
	if trace:
		var sample:=PackedFloat32Array()
		var native:Skeleton3D=surface.skeleton
		for idx in native.get_bone_count()+2:
			var t:Transform3D=cat.global_transform
			if idx==native.get_bone_count():t=cat.pendant.plate
			elif idx<native.get_bone_count():t=surface.coat.transform*native.get_bone_global_pose(idx)*surface.coat.skin.get_bind_pose(idx)
			for v in [t.basis.x,t.basis.y,t.basis.z,t.origin]:
				sample.append_array(PackedFloat32Array([v.x,v.y,v.z]))
		trace.store_buffer(sample.to_byte_array())
	for paw in cat.legs:
		var pose:Transform3D=rig.get_bone_global_pose(paw.pad)
		var orientation:Basis=pose.basis*cat.rest[paw.pad].basis.transposed()
		var anchor:Vector3=cat.to_global(pose.origin+orientation*Vector3(0.,-.014,-.011))
		var toe:Vector3=surface.coat.to_global(surface.centroid(toes[paw.pad]))
		# The IK anchor is not the final foot position during a GLB cycle.
		if paw.fixed and cat.preview.weight==0.:
			if paw.pad in contact:
				count+=1
				var distance:float=anchor.distance_to(contact[paw.pad])
				slip=maxf(slip,distance)
				if distance>.002:errors+=1
			else:contact[paw.pad]=anchor
		else:contact.erase(paw.pad)
		# Measure the visible toe during the loaded part of TROT on a straight.
		# Flight and toe-off are intentional motion in the source clip.
		if tag=="trot" and cat.preview.player.current_animation=="TROT" and k>16 and k<76:
			var player_anim:AnimationPlayer=cat.preview.player
			var phase:=fposmod(player_anim.current_animation_position/player_anim.current_animation_length+(.5 if paw.side<0. else .0),1.)
			var loaded:=phase>.05 and phase<.27 if paw.front else phase>.58 and phase<.75
			if loaded:
				if paw.pad in clip_contact:
					clip_count+=1
					var drift:Vector3=toe-clip_contact[paw.pad]
					clip_slip=maxf(clip_slip,Vector2(drift.x,drift.z).length())
					clip_drift=maxf(clip_drift,drift.length())
				else:clip_contact[paw.pad]=toe
			else:clip_contact.erase(paw.pad)
		if paw.pad in history:peak=maxf(peak,toe.distance_to(history[paw.pad])/DT)
		history[paw.pad]=toe
		if not toe.is_finite():bone_failures+=1
		if player.jump<.0:minimum=minf(minimum,toe.y-player.global_position.y)
		log_file.store_csv_line(PackedStringArray([tag,str(k),str(player.jump),str(player.speed),paw.joints[3],str(int(paw.fixed and cat.preview.weight==0.)),
			str(toe.x),str(toe.y),str(toe.z),str(paw.overload),str(paw.elbow.y),str(paw.ankle.y),str(cat.heading)]))

func reset(at:Vector3):
	contact.clear()
	history.clear()
	player.spawn(at,.0)
	player.position=at
	player.hero.pose(0.,0.,-1.,"")

func play():
	var options:=OS.get_cmdline_user_args()
	shots=DisplayServer.get_name()!="headless"
	var folder:="footfalls"
	for arg in options:
		if arg.begins_with("--frames="):folder=arg.substr(9)
	out=ProjectSettings.globalize_path("res://build").path_join(folder)
	DirAccess.make_dir_recursive_absolute(out)
	if "--skin" in options:
		trace=FileAccess.open(out.path_join("skin.bin"),FileAccess.WRITE)
	log_file=FileAccess.open(out.path_join("motion.csv"),FileAccess.WRITE)
	log_file.store_line("tag,k,jump,speed,bone,fixed,tx,ty,tz,overload,knee,hock,yaw")
	if shots:
		root.mode=Window.MODE_WINDOWED
		root.borderless=true
		root.size=Vector2i(1280,720)
	seed(12041941)
	episode=load("res://memory/episode.tscn").instantiate()
	episode.test_inputs=true
	root.add_child(episode)
	current_scene=episode
	episode.set_physics_process(false)
	episode.set_process(false)
	episode.set_process_input(false)
	episode._enter("wide")
	episode._enter("climb")
	player=episode.player
	surface=preload("res://tests/cat_surface.gd").new(player.hero)
	if trace:
		var keys:=FileAccess.open(out.path_join("keys.txt"),FileAccess.WRITE)
		for i in surface.skeleton.get_bone_count():keys.store_line(surface.skeleton.get_bone_name(i))
		keys.close()
	for paw in player.hero.legs:
		toes[paw.pad]=surface.pad(paw)
	camera=episode.cine
	episode.hud.hide()
	episode.optics.hide()
	episode.optics.screen.hide()
	camera.make_current()
	await physics_frame
	for tag in ["walk","trot","run","turn","bench"]:
		reset(Vector3(22.65,.48,1.3) if tag=="bench" else Vector3(22.65,.0025,8.35))
		await physics_frame
		if tag=="bench":
			player.leap(episode.place.steps[1])
			if player.jump<0.:
				push_error("No jump from bench")
				errors+=1
		var amount:=105 if tag!="turn" else 164
		for k in amount:
			await physics_frame
			var desired:=Vector2(0.,-1.)
			if tag=="turn":
				if k>=35:desired=Vector2.RIGHT
				if k>=74:desired=Vector2.LEFT
				if k>=120:desired=Vector2.ZERO
			if tag=="bench" or (tag!="turn" and k>76):desired=Vector2.ZERO
			player.walk(DT,desired,tag=="run",tag=="walk")
			measure(tag,k)
			if not shots:continue
			var capture:=k%3==0 and k<=98
			if tag=="bench":capture=k<68
			if tag=="turn":capture=k%3==0
			if capture:
				var pos:=Vector3(1.14,.229,.064)
				var aim:=Vector3(0.,.213,.0)
				if tag=="bench":pos=Vector3(1.31,.217,.113)
				if tag=="turn":pos=Vector3(.34,.605,1.246)
				await take(tag,k,pos,aim,31.)
		if tag=="bench":
			if player.position.distance_to(episode.place.steps[1])>.009:errors+=1
			print("Second support ",player.position)
	log_file.close()
	if trace:trace.close()
	print("TROT contacts ",clip_count,", worst horizontal toe centroid drift mm ",clip_slip*1000.,", 3D mm ",clip_drift*1000.)
	if clip_count<20 or clip_drift>.004:errors+=1
	print("Contacts ",count,", drift mm ",slip*1000.,", max m/s ",peak,", minimum floor pad ",minimum,", errors ",errors+bone_failures)
	episode.queue_free()
	await process_frame
	await create_timer(.43).timeout
	quit(1 if errors+bone_failures>0 else 0)
