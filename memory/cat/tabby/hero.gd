extends Node3D
## Ember, the park photographer. Model space is metres, +Y up, -Z forward.
## One immutable Blender rest pose, no animation tracks writing over the IK.
const Paw=preload("res://memory/cat/tabby/paw.gd")
@onready var coat_root:Node3D=$Ember
@onready var rig:Skeleton3D=$Ember/EmberRig/Skeleton3D
var pendant=preload("res://memory/cat/tabby/suspension.gd").new()
var coat:ShaderMaterial
var index:Dictionary={}
var home:Dictionary={}
var rest:Array[Transform3D]=[]
var pose_now:Array[Transform3D]=[]
var legs:Array=[]
var body_shadow:MeshInstance3D
var motion:=Transform3D.IDENTITY
var correction:=Basis.IDENTITY
var heading:=0.
var intention:=Vector3.ZERO
var turning:=0.
var remaining:=.0
var previous:=Vector3.ZERO
var travel:=Vector3.ZERO
var pace:=0.
var speed:=0.
var stride:=.61
var advance:=0.
var stance:=.6
var cycle:=.14
var trot:=0.
var gallop:=0.
var turn_speed:=.0
var curve:=.0
var pivot:=.0
var sprint:=.0
var braking:=0.
var surge:=0.
var lead:=0.
var shift:=0.
var stopped:=0.
var time:=0.
var crouch:=0.
var touch:=.0
var voice:=0.
var sleepy:=0.
var previous_jump:=-1.
var after_landing:=100.
var landing:=Vector3.ZERO
var airborne:=0.
var surface_level:=.0
var head_delta:=Basis.IDENTITY
var torso:=Transform3D.IDENTITY
var haunch:=Transform3D.IDENTITY
var throat:=Transform3D.IDENTITY
var neck:=Transform3D.IDENTITY
var skull:=Transform3D.IDENTITY

func contact(size:Vector2, opacity:float) -> MeshInstance3D:
	var patch:=MeshInstance3D.new()
	var shape:=PlaneMesh.new()
	shape.size=size
	var material:=ShaderMaterial.new()
	material.shader=preload("res://memory/cat/contact.gdshader")
	material.set_shader_parameter("opacity",opacity)
	patch.mesh=shape
	patch.material_override=material
	patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(patch)
	return patch

func _ready():
	coat=ShaderMaterial.new()
	coat.shader=preload("res://memory/cat/tabby/coat.gdshader")
	coat.set_shader_parameter("pattern",preload("res://memory/cat/tabby/Marmalade.jpg"))
	coat.set_shader_parameter("satin",preload("res://memory/cat/tabby/Satin.jpg"))
	for part:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
		if part.name==&"Coat":part.material_override=coat
		else:
			var thread:=ShaderMaterial.new()
			if part.name==&"Fringe":
				thread.shader=preload("res://memory/cat/tabby/fringe.gdshader")
				thread.set_shader_parameter("pattern",preload("res://memory/cat/tabby/Marmalade.jpg"))
				part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif part.name==&"Cord":
				thread.shader=preload("res://memory/cat/tabby/cord.gdshader")
			else:
				thread.shader=preload("res://memory/cat/tabby/whisker.gdshader")
				part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.material_override=thread
		part.extra_cull_margin=.51
	for i in rig.get_bone_count():
		var key:=String(rig.get_bone_name(i))
		var t:=rig.get_bone_global_rest(i).orthonormalized()
		rest.append(t)
		home[key]=t.origin
		index[key]=i
	pose_now=rest.duplicate()
	pendant.fit(self)
	body_shadow=contact(Vector2(.33,.686),.33)
	for s in [1.,-1.]:
		for front in [true,false]:
			var paw:=Paw.new()
			paw.setup(self,s,front)
			legs.append(paw)
	pose(0.,0.,-1.,"")

func bone(key:String,where:Vector3,rotation_delta:Basis):
	var i:int=index[key]
	pose_now[i]=Transform3D(correction*rotation_delta*rest[i].basis,correction*where)

func align(key:String,where:Vector3,frame:Basis,a:Vector3,b:Vector3):
	var turn:=Quaternion((frame*a).normalized(),b.normalized())
	bone(key,where,Basis(turn)*frame)

func flush():
	for i in rest.size():
		var parent:=rig.get_bone_parent(i)
		var tr:=pose_now[i]
		if parent>=0:tr=pose_now[parent].inverse()*tr
		rig.set_bone_pose(i,tr)

func _reset():
	previous=global_position
	heading=global_rotation.y
	intention=Vector3.ZERO
	turning=.0
	remaining=.0
	turn_speed=0.
	curve=0.
	pivot=0.
	pace=0.
	cycle=.14
	gallop=0.
	trot=0.
	travel=Vector3.ZERO
	stopped=0.
	sprint=0.
	braking=0.
	surge=0.
	lead=0.
	shift=0.
	time=0.
	crouch=0.
	voice=0.
	touch=0.
	sleepy=0.
	previous_jump=-1.
	after_landing=100.
	airborne=0.

func steer(desired:Vector3):
	intention=desired

func locomotion(dt:float,target:float,jump:float,action:String):
	var next:=global_rotation.y
	var anticipation:=intention.length_squared()>.0001 and jump<0. and action!="crouch"
	if anticipation:next=atan2(-intention.x,-intention.z)
	intention=Vector3.ZERO
	var turn:=angle_difference(heading,next)
	var swept:=turn
	if anticipation:swept=turn*(1.-exp(-dt*13.4))
	swept=clampf(swept,-11.95*dt,11.95*dt)
	remaining=turn-swept
	turning=smoothstep(.35,1.8,absf(turn))
	if jump>=0.:swept=turn
	heading=wrapf(heading+swept,-PI,PI)
	turn_speed=lerpf(turn_speed,swept/maxf(.001,dt),1.-exp(-dt*24.))
	curve=lerpf(curve,clampf(turn_speed/10.,-1.,1.),1.-exp(-dt*16.5))
	pivot=lerpf(pivot,curve,1.-exp(-dt*10.))
	motion=Transform3D(Basis(Vector3.UP,heading),global_position)
	correction=global_basis.inverse()*motion.basis
	var displacement:=global_position-previous
	displacement.y=0.
	previous=global_position
	travel=displacement/maxf(.001,dt)
	# Anticipate a turn before the trunk catches up. Heading stays independent
	# of the spring arm. Limit lift at 180 degrees to a comfortable neck yaw.
	var intent:=clampf(remaining*1.24,-.52,.52) if anticipation else 0.
	lead=lerpf(lead,intent,1.-exp(-dt*(32. if anticipation else 13.)))
	var acceleration:float=(target-speed)/maxf(dt,.001)
	var ground:=jump<0. and action!="crouch" and after_landing>.14
	var braking_target:=smoothstep(2.,14.,-acceleration) if ground else 0.
	braking=lerpf(braking,braking_target,1.-exp(-dt*(29. if braking_target>.0 else 8.)))
	surge=lerpf(surge,clampf(acceleration/10.,0.,1.) if ground else 0.,1.-exp(-dt*12.))
	speed=maxf(0.,target)
	if target>.0 and travel.length()<.001:
		travel=motion.basis*Vector3.FORWARD*target
	pace=lerpf(pace,speed,1.-exp(-dt*(19. if speed>pace else 12.)))
	sprint=lerpf(sprint,smoothstep(.04,.77,speed),1.-exp(-dt*17.))
	# Match measured cycle distances of the four supplied gaits near their
	# native speeds. Interpolate stride length, not playback time.
	trot=smoothstep(.954,1.375,pace)
	gallop=smoothstep(2.12,3.06,pace)
	stride=lerpf(.396,.418,smoothstep(.35,.57,pace))
	stride=lerpf(stride,.618,smoothstep(.54,1.32,pace))
	stride=lerpf(stride,.771,smoothstep(1.22,2.01,pace))
	stride=lerpf(stride,1.224,gallop)
	stance=lerpf(.632,.531,smoothstep(.51,1.38,pace))
	stance=lerpf(lerpf(stance,.419,trot),.241,gallop)
	advance=(dt*speed+absf(swept)*.088)/stride
	cycle=fposmod(cycle+advance,1.)
	stopped=stopped+dt if speed<.048 else .0
	time+=dt
	# A held shift onto one forelimb between two quiet intervals.
	var watch:=fposmod(time,12.76)
	shift=(smoothstep(1.37,2.42,watch)-smoothstep(4.09,5.14,watch)
		-.78*(smoothstep(7.46,8.33,watch)-smoothstep(10.21,11.38,watch)))
	shift*=smoothstep(.38,1.04,stopped)*(1.-airborne)*(1.-touch)
	if jump>=0.:
		if previous_jump<0.:
			var host:=get_parent()
			if host is CharacterBody3D and "goal" in host:
				landing=host.goal
			else:
				landing=global_position
		after_landing=0.
	elif previous_jump>=0.:
		after_landing=0.
	else:
		after_landing+=dt
	previous_jump=jump
	var spring:=1.-exp(-dt*20.)
	crouch=move_toward(crouch,1. if action=="crouch" else .0,dt*10.2)
	touch=lerpf(touch,1. if action=="touch" else .0,1.-exp(-dt*8.))
	voice=lerpf(voice,1. if action=="meow" else .0,spring)
	sleepy=lerpf(sleepy,1. if action=="sleep" else .0,1.-exp(-dt*5.2))
	airborne=smoothstep(.0,.13,jump)*(1.-smoothstep(.88,1.,jump)) if jump>=0. else .0

func _orient(position:Vector3,rotation_delta:Basis,at:Vector3) -> Transform3D:
	return Transform3D(rotation_delta,position-rotation_delta*at)

func core(jump:float):
	var phase:=TAU*cycle
	var gait:=sprint*(1.-crouch)*(1.-airborne)
	var walk:=gait*(1.-gallop)*(.63+.37*smoothstep(.35,1.17,pace))
	var bound:=gait*gallop
	var breath:=sin(time*2.73+.26*sin(time*1.52))*.0023
	var settle:=braking*(1.-airborne)
	var rib_beat:=sin(2.*phase-1.08)
	var rear_beat:=sin(2.*phase-3.18)
	# Ribcage high when a paw passes beneath the shoulder, low at contact.
	var mid:=Vector3(.007*walk*sin(phase-.9),breath+walk*(.006*rib_beat-.009),0.)
	var hip:=Vector3(.008*walk*cos(phase-1.49),.006*walk*rear_beat,0.)
	var front_tilt:=Vector3(.027*rib_beat*walk,.044*walk*cos(phase+1.1),-.038*walk*sin(phase))
	var back_tilt:=Vector3(-.022*walk*rear_beat,.059*walk*cos(phase-1.2),.042*walk*cos(phase))
	# Leading forefoot lands near phase .47. Compress after contact,
	# then retract the hindquarters toward the chest before push-off.
	var fold:=bound*cos(phase+1.50)
	mid.y+=bound*(.023*sin(phase+.84)-.013)
	hip.y+=bound*(.025*sin(phase-1.47)-.006)
	mid.z+=.016*fold
	hip.z-=.018*fold
	front_tilt.x-=fold*.132
	back_tilt.x+=fold*.164
	mid+=Vector3(.007*shift,-.013*settle+.005*surge,-.014*settle)
	hip+=Vector3(-.004*shift,.007*settle-.009*surge,.008*surge)
	front_tilt.x+=.056*surge-.065*settle
	back_tilt.x+=.038*settle
	front_tilt.z+=.026*shift
	mid.y-=.003*absf(shift)
	# Shoulders lead the pelvis. Banking, side-step and heading lag are
	# independent of the orbit camera and never turn the collision shape.
	mid.x-=.014*curve
	hip.x-=.031*pivot
	front_tilt.y+=.153*curve+.14*lead
	back_tilt.y-=.24*pivot
	front_tilt.z+=.096*curve
	back_tilt.z+=.054*pivot
	var compress:=crouch
	var recover:=.0
	var stretch:=0.
	if jump>=0.:
		compress=1.-smoothstep(.0,.128,jump)
		var rise:=smoothstep(.0,.17,jump)*(1.-smoothstep(.32,.68,jump))
		var catch:=smoothstep(.47,.81,jump)*(1.-smoothstep(.87,1.,jump))
		stretch=sin(PI*smoothstep(.095,.79,jump))
		front_tilt.x+=.246*rise-.258*catch
		back_tilt.x+=.23*rise-.145*catch
		mid+=Vector3(0.,.044*rise-.029*catch,-.027*stretch)
		hip+=Vector3(0.,-.043*rise+.021*catch,.028*stretch)
		# Let the hips remain low until the rear pads leave the takeoff.
		hip.y-=.068*sin(PI*smoothstep(.0,.171,jump))
		mid.y-=.054*smoothstep(.861,.965,jump)
	elif after_landing<.24:
		recover=sin(PI*pow(after_landing/.24,.62))
		mid.y-=.054*(1.-smoothstep(.0,.073,after_landing))
	mid+=Vector3(0.,-.059*compress-.042*recover,.017*compress)
	hip+=Vector3(0.,-.073*compress-.039*recover,-.012*compress)
	if jump<0. and after_landing<.24:
		hip.y+=.016*(1.-smoothstep(.025,.079,after_landing))
		hip.y-=.012*sin(PI*smoothstep(.048,.205,after_landing))
	front_tilt.x+=.121*compress-.105*recover
	back_tilt.x+=.132*compress
	var hip_basis:=Basis.from_euler(back_tilt)
	var chest_basis:=Basis.from_euler(front_tilt)
	haunch=_orient(home.Sacrum+hip,hip_basis,home.Sacrum)
	torso=_orient(home.Ribs+mid,chest_basis,home.Ribs)
	for key:String in ["Sacrum","Waist","Spine","Ribs","Brisket"]:
		var here:Vector3=home[key]
		var along:=clampf((.137-here.z)/.237,0.,1.)
		var t:=smoothstep(.0,1.,along)
		var center:Vector3=(haunch*here).lerp(torso*here,t)
		var flex:=4.*along*(1.-along)
		center.y+=flex*(.013*compress+.019*fold-.006*stretch)
		bone(key,center,hip_basis.slerp(chest_basis,t))
	body_shadow.visible=airborne<.112
	body_shadow.scale=Vector3.ONE*(1.-.999*airborne)
	body_shadow.rotation.y=angle_difference(global_rotation.y,heading)

var tail_vectors:Array[Vector3]=[]

func expression(_dt:float,jump:float):
	var watch:=fposmod(time,12.76)
	var glance:=smoothstep(1.47,1.64,watch)-smoothstep(3.24,3.62,watch)
	var noise:=smoothstep(6.78,6.94,watch)-smoothstep(8.67,9.20,watch)
	var looking:=.193*glance-.248*noise+.027*sin(time*1.3)
	var lift:=.0
	if jump>=.0:
		lift=.147*sin(TAU*jump+.1)
	var idle:=(1.-sprint)*(1.-airborne)
	var scanning:=idle*looking
	var nod:=.012*cos(time*1.54)+idle*(.032*glance-.056*noise)-.071*braking
	var talk:=voice*(.6+.4*sin(time*9.1))
	var rotation_delta:=Vector3(nod-.072-.093*sprint+.092*crouch+lift-.23*sleepy+.132*touch+.13*talk,
		scanning+.274*curve+lead+.027*sprint*sin(cycle*TAU),-.051*curve-.042*idle*sin(time*.78))
	head_delta=Basis.from_euler(rotation_delta)
	var back:Vector3=torso*home.Neck
	var skull_origin:Vector3=torso*home.Head
	var movement:Vector3=skull_origin-home.Head
	movement.y*=lerpf(.69,.93,crouch+airborne*.25)
	movement.y-=sprint*.018+.008*trot-.007*gallop
	movement.y-=.005*braking
	movement.z-=.022*sprint+.006*crouch+.010*gallop
	movement.x-=.034*rotation_delta.y
	movement.y+=.005*idle*sin(time*1.78)+.012*talk
	var aim:Vector3=home.Head+movement
	skull=_orient(aim,head_delta,home.Head)
	var nape:=back.lerp(aim,.56)+Vector3(0.,-.001,.0)
	var up:=torso.basis.slerp(head_delta,.32)
	var root:=torso.basis.slerp(head_delta,.69)
	neck=_orient(back,up,home.Neck)
	throat=_orient(nape,root,home.Atlas)
	bone("Neck",back,up)
	bone("Atlas",nape,root)
	bone("Head",aim,head_delta)
	bone("Jaw",skull*home.Jaw,head_delta*Basis(Vector3.RIGHT,-.242*talk))
	for s in [1.,-1.]:
		var suffix:=".R" if s>0 else ".L"
		var key:="Ear"+suffix
		var clock:float=fposmod(time*(1. if s>0 else .87)+(3.1 if s>0 else .16),5.41)
		var flick:=sin(PI*smoothstep(.0,.31,clock))*(1.-.7*sprint)
		var ear:=Vector3(.108*idle-.14*sprint-.21*flick,-s*(.154+.136*sprint+.3*flick),-s*(.055+.094*flick))
		ear.y-=scanning*.41+.14*curve+.42*lead
		ear.x+=.15*braking-.10*surge-.1*noise*s
		bone(key,skull*home[key],head_delta*Basis.from_euler(ear))
		key="Fan"+suffix
		var fan:=Vector3(.033*cos(time*2.7)+.096*talk,s*(.064*sprint+.148*talk),.021*sin(time*2.3))
		bone(key,skull*home[key],head_delta*Basis.from_euler(fan))
	var clock:=fposmod(time,9.382)
	var lid:=maxf(_blink(clock-2.67),_blink(clock-7.92))
	var blink_left:=maxf(_blink(clock-2.677),_blink(clock-7.909))
	coat.set_shader_parameter("blink",Vector2(lid,blink_left).lerp(Vector2.ONE,sleepy))
	coat.set_shader_parameter("head_axes",motion.basis*head_delta)
	coat.set_shader_parameter("gaze",Vector2(-1.24*curve-2.31*lead-idle*(glance-noise)*.67,.28+.65*lift+.17*cos(time*2.4)-.4*braking))
	coat.set_shader_parameter("alertness",.486+.18*sprint+.168*airborne-.047*cos(time*1.95))
	coat.set_shader_parameter("pupil",.68-.041*cos(time*1.24)+.045*sprint)

func _blink(t:float)->float:
	return smoothstep(.0,.059,t)*(1.-smoothstep(.068,.176,t))

func tail(dt:float,jump:float):
	var start:Vector3=haunch*home.Tail0
	var idle:=(1.-sprint)*(1.-airborne)
	var push:=.0
	if jump>=0.:push=sin(jump*TAU-PI*.09)
	var walk:=.113*sin(TAU*cycle-1.36)*sprint
	for i in 20:
		var t:=float(i)/19.
		# A damped yaw lag is bounded in body space. Interpolating world
		# directions across a 180 degree turn could fold the tip through
		# the flanks, or flip all the skin on the inside of a bend.
		var bend:=.32+1.23*smoothstep(.0,.68,t)+.8*smoothstep(.61,1.,t)
		var flow:float=-.157+.255*sin(PI*t)+.64*smoothstep(.72,1.,t)
		flow-=.25*trot-.17*gallop
		flow+=.29*braking-.115*surge
		var height:=lerpf(flow,bend,idle)
		height+=.044*sin(time*2.03-3.1*t)*(.12+t)
		height+=.16*shift*smoothstep(.63,1.,t)
		height+=airborne*(-.75*push-.2)+.18*crouch+.288*absf(curve)
		var wave:=.094*sin(time*1.67-2.14*t)+.21*shift+.088*sin(time*.78+.23)*idle
		var lateral:=wave*(.31+t)+walk-.31*curve
		var lag:float=-.072*turn_speed*t
		var desired:=Vector3(height,clampf(lateral+lag,-.27-t*1.09,.27+t*1.09),.0)
		if i>=tail_vectors.size():tail_vectors.append(desired)
		if dt<=0.:tail_vectors[i]=desired
		else:
			var response:=lerpf(22.,7.1,t)
			tail_vectors[i]=tail_vectors[i].lerp(desired,1.-exp(-dt*response))
		var v:=tail_vectors[i]
		var drape:=(-.409+.14*sin(time*1.483-1.15*t))*idle*smoothstep(.03,.62,t)
		var counter:=.107*gallop*cos(TAU*cycle+1.50)
		var axis:=haunch.basis*Basis(Vector3.RIGHT,-counter)*Basis(Vector3.BACK,drape)*Basis(Vector3.UP,v.y)*Basis(Vector3.RIGHT,-v.x)
		bone("Tail"+str(i),start,axis)
		start+=axis.z*.016

func has_support(except)->bool:
	if gallop>.41:return true
	for leg in legs:
		if leg!=except and leg.fixed:return true
	return false

func pose(dt:float,target:float,jump:float,action:String):
	if dt<=0. or global_position.distance_to(previous)>maxf(.38,dt*7.):
		_reset()
		dt=0.
	locomotion(dt,target,jump,action)
	core(jump)
	expression(dt,jump)
	# Resolve arriving feet before a supporting foot asks to lift.
	var targets:Array[Vector3]=[]
	var grounded:=[]
	for paw in legs:
		grounded.append(paw.fixed)
		targets.append(Vector3.ZERO)
	for pass_fixed in [false,true]:
		for i in legs.size():
			if grounded[i]==pass_fixed:targets[i]=legs[i].update(self,dt,jump,action)
	# Resolve contact decals against the same plane as the planted pads.
	# Re-enable after the iron-to-flesh dissolve has released control.
	surface_level=.0001
	for paw in legs:
		if paw.fixed:
			surface_level=paw.point.y-global_position.y
			break
	body_shadow.position=Vector3(0.,surface_level+.0016,0.)
	for i in legs.size():
		var paw=legs[i]
		var pad:Vector3=targets[i]
		var chest:Transform3D=torso if paw.front else haunch
		paw.solve(self,chest*paw.rest[0],pad,chest.basis,airborne)
	tail(dt,jump)
	pendant.update(self,dt)
	flush()
