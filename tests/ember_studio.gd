extends SceneTree
## Same metric stage, camera and trajectory for both rigs. Run with --fixed-fps 30.
## -- --out=study [--film] [--probe=60]. The four clip speeds are authored speeds.
var actor
var cat
var cam:Camera3D
var dest:="res://build/study"
var film:=false
var fps:=60
var measure:=false
var serial:=0
var report:FileAccess
var coat:MeshInstance3D
var real_rig:Skeleton3D
var points:PackedVector3Array
var ids:PackedInt32Array
var weights:PackedFloat32Array
var bones:=PackedInt32Array()
var inverse:Array[Transform3D]=[]
var contacts:=[]
var width:int
var alternative:bool
var bind_keys:=[]
var skin:Array[Transform3D]=[]
var speed:=Vector3.ZERO
var trials:=[["idle",2.,0.],["slow",2.,.37],["walk",2.,.55],["trot",2.,1.98],["run",2.,3.28],["brake",1.,0.],["turn",2.5,1.35],["jump",1.5,0.],["follow",2.,1.35],["halt",1.,0.]]
var step_start:Vector3
var pivot:=.0

func _initialize():
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):dest="res://build/"+arg.substr(6)
		if arg=="--film":film=true
		if arg.begins_with("--probe="):
			fps=int(arg.substr(8))
			measure=true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dest))
	seed(12152026)
	run.call_deferred()

func stage():
	root.mode=Window.MODE_WINDOWED
	root.borderless=true
	root.size=Vector2i(1920,1080)
	var sky:=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("657586")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("fff9ee")
	env.ambient_light_energy=.37
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	sky.environment=env
	root.add_child(sky)
	for key in [[Vector3(-42,-130,0),.76,Color("fff5e7")],[Vector3(-28,39,0),.43,Color("d9e8ff")],[Vector3(-70,-30,0),.18,Color.WHITE]]:
		var light:=DirectionalLight3D.new()
		light.rotation_degrees=key[0]
		light.light_energy=key[1]
		light.light_color=key[2]
		light.shadow_enabled=key[1]>.6
		light.shadow_bias=.013
		light.directional_shadow_max_distance=4.
		root.add_child(light)
	var ground:=MeshInstance3D.new()
	var plane:=PlaneMesh.new()
	plane.size=Vector2(90,90)
	ground.mesh=plane
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code="""shader_type spatial;
		varying vec2 world;
		void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;}
		void fragment(){
			vec2 cells=abs(fract(world*4.+.5)-.5);
			vec2 line=1.-smoothstep(vec2(.002),vec2(.004)+fwidth(world*4.),cells);
			ALBEDO=mix(vec3(.246,.293,.344),vec3(.195,.238,.295),max(line.x,line.y));
			ROUGHNESS=.88;
		}"""
	ground.material_override=mat
	root.add_child(ground)
	cam=Camera3D.new()
	cam.near=.012
	cam.far=32.
	root.add_child(cam)
	cam.make_current()

func shot(label:String,pos:Vector3,aim:Vector3,fov:float):
	cam.global_position=actor.position+pos
	cam.look_at(actor.position+aim)
	cam.fov=fov
	await process_frame
	await RenderingServer.frame_post_draw
	var pic:=root.get_texture().get_image()
	var result:int
	if label.is_empty():
		result=pic.save_jpg(dest.path_join("%05d.jpg"%serial),.964)
		serial+=1
	else:result=pic.save_png(dest.path_join(label+".png"))
	if result!=OK or pic.get_size()!=Vector2i(1920,1080):
		push_error("Capture failed at "+label)
		quit(1)

func photos():
	var clay:=StandardMaterial3D.new()
	clay.albedo_color=Color("a7a5a2")
	clay.roughness=.66
	clay.cull_mode=BaseMaterial3D.CULL_DISABLED
	var saves:={}
	for prefix in ["","clay-"]:
		if prefix:
			for mesh:MeshInstance3D in cat.rig.find_children("*","MeshInstance3D",true,false):
				saves[mesh]=mesh.material_override
				mesh.material_override=clay
		for data in [["front",Vector3(.0,.24,-1.03)],["side",Vector3(-1.01,.24,0.)],["rear",Vector3(.0,.24,1.03)],["above",Vector3(-.69,.99,-.67)],["three",Vector3(-.64,.315,-.78)]]:
			await shot(prefix+data[0],data[1],Vector3(0,.234,.026),38. if data[0]=="rear" else 33.)
		await shot(prefix+"face",Vector3(-.109,.319,-.66),Vector3(0,.273,-.216),33.)
		await shot(prefix+"chest",Vector3(.245,.184,-.554),Vector3(0,.19,-.2),27.)
		await shot(prefix+"paws",Vector3(-.274,.043,-.27),Vector3(0,.057,-.132),24.)
	for mesh in saves:mesh.material_override=saves[mesh]

func prepare():
	report=FileAccess.open(dest.path_join("steps-%d.csv"%fps),FileAccess.WRITE)
	report.store_line("section,k,t,speed,leg,x,y,z,low,root_x,root_z,head_y,case_y,case_z,twist,tail_y,rot,clip,phase")
	var arrays:=coat.mesh.surface_get_arrays(0)
	points=arrays[Mesh.ARRAY_VERTEX]
	weights=arrays[Mesh.ARRAY_WEIGHTS]
	ids=arrays[Mesh.ARRAY_BONES]
	width=weights.size()/points.size()
	for j in coat.skin.get_bind_count():
		var id:=coat.skin.get_bind_bone(j)
		if id<0:id=real_rig.find_bone(coat.skin.get_bind_name(j))
		assert(id>=0)
		bones.append(id)
		inverse.append(coat.skin.get_bind_pose(j))
		skin.append(Transform3D.IDENTITY)
	for paw in cat.legs:
		var subset:=PackedInt32Array()
		for i in points.size():
			var p:=points[i]
			if alternative:p=Vector3(p.z,p.y,-p.x)
			if p.x*paw.side<=0 or p.y>.005:continue
			if (p.z<-.155 if paw.front else p.z>0 and p.z<=.129):
				subset.append(i)
				for k in range(i*width,(i+1)*width):
					if weights[k]>.0 and ids[k] not in bind_keys:bind_keys.append(ids[k])
		print("Toe ",paw.joints[3]," ",subset.size())
		assert(subset.size()>0)
		contacts.append(subset)

func sample(section:String,k:int,t:float):
	var phase:float=cat.cycle
	var clip:="IK"
	if alternative and cat.preview.weight>0.:
		clip=cat.preview.player.current_animation
		if not clip.is_empty():phase=cat.preview.player.current_animation_position/cat.preview.player.current_animation_length
	var tail:=real_rig.find_bone("Tail_17" if alternative else "Tail19")
	var tip:Vector3=coat.to_global(real_rig.get_bone_global_pose(tail).origin)
	var head:Vector3=cat.pose_now[cat.index.Head].origin
	var plate:Vector3=cat.pendant.plate.origin
	for b in bind_keys:skin[b]=coat.global_transform*real_rig.get_bone_global_pose(bones[b])*inverse[b]
	for i in contacts.size():
		var center:=Vector3.ZERO
		var bottom:=INF
		for v:int in contacts[i]:
			var p:=Vector3.ZERO
			for b in range(v*width,(v+1)*width):
				if weights[b]>0.:p+=weights[b]*(skin[ids[b]]*points[v])
			center+=p
			bottom=minf(bottom,p.y)
		center/=float(contacts[i].size())
		report.store_line("%s,%d,%.5f,%.4f,%s,%.6f,%.6f,%.6f,%.6f,%.5f,%.5f,%.5f,%.5f,%.5f,%.6f,%.6f,%.6f,%s,%.6f"%[section,k,t,speed.length(),cat.legs[i].joints[3],center.x,center.y,center.z,bottom,actor.position.x,actor.position.z,head.y,plate.y,plate.z,cat.pendant.twist.length(),tip.y,cat.heading,clip,phase])

func simulate(section:String,t:float,v:float,dt:float):
	if section=="jump":
		cat.rotation.y=0.
		speed=Vector3.ZERO
		actor.goal=step_start+Vector3(0,0,-.96)
		var u:float=(t-.36)/.54
		if u<0.:cat.pose(dt,0.,-1.,"crouch" if t>.25 else "")
		elif u<1.:
			actor.position=actor._arc(step_start,actor.goal,u)
			cat.pose(dt,0.,u,"")
		else:
			actor.position=actor.goal
			cat.pose(dt,0.,-1.,"land" if t<1.14 else "")
		return
	if section=="turn":
		pivot=0. if t<.44 else PI*.25 if t<.84 else PI*.75 if t<1.28 else -PI*.25 if t<1.91 else 0.
		v=0. if t>=2.23 else v
	else:pivot=0.
	var wish:=Vector3.FORWARD.rotated(Vector3.UP,pivot)*v
	cat.steer(wish)
	speed=speed.move_toward(wish,dt*(10 if v>.0 else 15))
	actor.position+=speed*dt
	if speed.length()>.02:
		cat.rotation.y=lerp_angle(cat.rotation.y,atan2(-speed.x,-speed.z),1.-exp(-dt*17.))
	cat.pose(dt,speed.length(),-1.,"")

func run():
	actor=load("res://memory/player.gd").new()
	root.add_child(actor)
	cat=actor.hero
	actor.spawn(Vector3.ZERO,0.)
	actor.position=Vector3.ZERO
	cat.pose(0.,0.,-1.,"")
	coat=cat.rig.get_node("Coat")
	real_rig=coat.get_node(coat.skeleton)
	alternative=real_rig!=cat.rig
	print("Rig ",real_rig.get_bone_count()," / scale ",coat.global_basis.get_scale())
	if measure:prepare()
	else:
		stage()
		if not film:await photos()
	var dt:=1./fps
	for test in trials:
		var section:String=test[0]
		step_start=actor.position
		for i in roundi(test[1]*fps):
			var t:float=(i+1)*dt
			simulate(section,t,test[2],dt)
			if measure:
				sample(section,i,t)
				continue
			if film and i%2==0:continue
			if not film and i not in [int(test[1]*fps*.46),int(test[1]*fps*.73)]:continue
			var pos:=Vector3(-1.04,.201,.0)
			var aim:=Vector3(0,.222,.036)
			var fov:=32.
			if section=="idle":
				pos=Vector3(-.25,.331,-.726)
				aim=Vector3(0,.252,-.165)
				fov=32.
			elif section=="turn":
				pos=Vector3(-.76,.94,.33)
				fov=40.
			elif section=="jump":
				pos=Vector3(-1.58,.33,0)+step_start-actor.position+Vector3.FORWARD*.48
				aim=step_start-actor.position+Vector3(.0,.342,-.475)
				fov=39.
			elif section in ["follow","halt"]:
				pos=Vector3(-.244,.368,1.108)
				fov=33.
			await shot("" if film else "%s-%03d"%[section,i],pos,aim,fov)
	if measure:report.close()
	print("Complete ",fps," FPS, ",serial," movie frames")
	actor.queue_free()
	await process_frame
	quit()
