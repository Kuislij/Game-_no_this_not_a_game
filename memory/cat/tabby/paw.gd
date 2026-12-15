extends RefCounted
## One continuous footfall, in metres. Only swing targets follow the player.
## Anchors include heading, so the pad doesn't spin on the spot either.
var host:Node3D
var front:bool
var side:float
var joints:PackedStringArray
var pad:int
var rest:Array[Vector3]=[]
var lengths:=PackedFloat32Array()
var neutral:Vector3
var patch:MeshInstance3D
var phase:=.0
var fixed:=false
var at:=Vector3.ZERO
var point:=Vector3.ZERO
var angle:=.0
var pitch:=.0
var progress:=.0
var lift:=.0
var source:=Vector3.ZERO
var start_angle:=.0
var held:=.0
var swing:=.0
var seconds:=.18
var advancing:=false
var last_swing:=.0
var last_step:=.0
var loaded:=.0

func setup(cat,s:float,is_front:bool):
	host=cat
	side=s
	front=is_front
	var tag:=".R" if s>0 else ".L"
	var chain:=["Arm","Radius","Wrist","Forepaw","Foretoe"] if front else ["Thigh","Tibia","Heel","Hindpaw","Hindtoe"]
	for n:String in chain:
		joints.append(n+tag)
		rest.append(cat.home[n+tag])
	pad=cat.index[joints[3]]
	for i in 3:
		lengths.append(rest[i].distance_to(rest[i+1]))
	neutral=rest[3]
	neutral.y=.0
	patch=cat.contact(Vector2(.11,.131),.55)

func rest_point() -> Vector3:
	return neutral+Vector3(side*.002,0,side*(.011 if front else -.016))

func support(p:Vector3)->Vector3:
	# CharacterBody's safe margin can move a few millimetres between
	# physics ticks. Resolve only at touchdown and then keep the support.
	var world:=host.get_world_3d()
	var query:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.049,p-Vector3.UP*.054,1)
	var hit:=world.direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.normal.y>.84 and absf(hit.position.y-p.y)<.022:
		p.y=hit.position.y+.00042
	return p

func reset(cat):
	at=support(cat.motion*rest_point())
	point=at
	angle=cat.heading
	start_angle=angle
	pitch=0.
	source=point
	held=.5
	swing=0.
	progress=0.
	fixed=true
	advancing=false
	phase=offset(cat)
	loaded=1.

func offset(cat) -> float:
	var trotting:float=cat.trot
	var running:float=cat.gallop
	# Ipsilateral hind -> fore lag shortens to a diagonal pair in trot.
	# In gallop the two hind pushes and fore catches are each staggered.
	var lead:=.5 if side<0. else .0
	var walk:=lead+(lerpf(.19,.465,trotting) if front else 0.)
	var bound:=(.47 if front else 0.)+lead*.286
	return fposmod(cat.cycle-lerpf(walk,bound,running),1.)

func _release(duration:float):
	last_step=held
	held=0.
	start_angle=angle
	source=point
	seconds=duration
	advancing=true
	swing=.0
	fixed=false

func _plant(pos:Vector3,rotation:float):
	point=support(pos)
	at=point
	angle=rotation
	held=0.
	fixed=true
	advancing=false
	loaded=0.
	pitch=0.
	last_swing=swing
	swing=0.

func walk(cat,dt:float):
	var old_phase:=phase
	var speed:float=cat.speed
	var frame:Transform3D=cat.motion
	var moving:=speed>.047
	var target_phase:=offset(cat)
	var dp:float=cat.advance
	phase=fposmod(phase+dp+clampf(wrapf(target_phase-phase-dp,-.5,.5),-.42*dp,.42*dp),1.)
	var stance:float=cat.stance
	var turn:float=cat.turn_speed
	var drift:Vector3=frame.affine_inverse()*at-neutral
	drift.y=0.
	var angle_error:=absf(angle_difference(angle,cat.heading))
	var reach:=.147 if front else .158
	var breaking:=drift.z>reach or drift.z<-.198 or absf(drift.x)>(.061 if front else .086) or angle_error>(.485 if front else .987)
	var right_time:=phase>=stance and (old_phase<stance or (phase<.905 and held>.087) or held>.49)
	var settle:=not moving and (frame*rest_point()).distance_to(at)>.028
	var diagonal:=side*(1. if front else -1.)
	var pivot_step:bool=cat.turning>.43 and held>.057 and front and (diagonal<0. or absf(drift.x)>.021 or cat.turning>.79)
	var recover:bool=settle and cat.stopped>(.014 if diagonal<0 else .094)
	if fixed:
		held+=dt
		loaded=minf(1.,loaded+dt*21.)
		if (pivot_step or breaking or (held>.044 and ((moving and right_time) or recover))) and cat.has_support(self):
			var remaining:float=(1.-phase)*cat.stride/maxf(speed,.6)
			var duration:=clampf(remaining,.116,.295)
			if not moving:duration=.125
			if breaking:duration=minf(duration,.093 if angle_error>.46 else .159)
			duration=minf(duration,lerpf(.291,.078,maxf(cat.turning,smoothstep(1.1,6.1,absf(turn)))))
			_release(duration)
		else:
			point=at
			pitch=0.
			progress=0.
			return
	swing+=dt
	if cat.turning>.47 and swing>.045:
		seconds=move_toward(seconds,maxf(.077,swing),dt*.92)
	if moving and absf(turn)<2. and cat.turning<.4 and absf(phase-old_phase)<.5 and phase>stance-.04:
		# The first step shortens while accelerating. Bound the clock
		# correction so a change of gait can never skip a swing.
		var desired:float=swing+(1.-phase)*cat.stride/maxf(.86,speed)
		seconds=move_toward(seconds,clampf(desired,.115,.294),dt*.31)
	progress=minf(1.,swing/seconds)
	var t:=progress
	var s:=smoothstep(0.,1.,t)
	var dt_left:=maxf(0.,seconds-swing)
	var step_gain:=smoothstep(.064,.84,speed)
	var span:float=clampf(cat.stride*stance*.477,.098,.153 if front else .159)
	span*=lerpf(1.,.51,smoothstep(2.,11.,absf(turn)))
	var reach_point:=neutral+Vector3(side*(-.006+.011*cat.gallop),0.,-span)
	if front:reach_point.z-=.006
	var end:=rest_point().lerp(reach_point,step_gain)
	var predicted:=clampf(turn*(dt_left*.58+.035),-.87,.87)
	var final_angle:float=cat.heading+signf(predicted)*minf(absf(predicted),absf(cat.remaining))
	var future:Vector3=frame.origin+cat.travel*dt_left+end.rotated(Vector3.UP,final_angle)
	var height:float=lerpf(.024,.043 if front else .033,step_gain)+.018*cat.gallop
	# Flexion peaks slightly before the middle. Unfold the wrist first,
	# and let the soft toes approach the ground with zero vertical speed.
	var arc:=sin(PI*t)
	var rise:=arc*arc*(1.31-.68*t)
	var side_step:=side*arc*(.006 if front else .011)
	var aim:=source.lerp(future,s)+frame.basis.x*side_step
	var level:=lerpf(source.y,frame.origin.y,s)
	aim.y=level+rise*height*lerpf(1.,.72,smoothstep(3.,11.,absf(turn)))
	# A reversal must pick the paw up and put it back, never teleport it.
	var step:Vector3=aim-point
	point+=step.limit_length(dt*8.15)
	angle=lerp_angle(start_angle,final_angle,s)
	pitch=arc*(-.49*(1.-t)+.19*t) if front else arc*(-.32+.34*t)
	loaded=0.
	if t>=1. and point.distance_to(future)<.003:
		_plant(future,final_angle)

func push(cat,dt:float):
	# A foot already in the air as the player presses jump finishes gathering.
	if not fixed:
		var frame:Transform3D=cat.motion
		var goal:=frame*rest_point()
		var now:=point.move_toward(goal,dt*4.)
		point=now
		angle=lerp_angle(angle,cat.heading,1.-exp(-dt*26.))
		pitch=move_toward(pitch,.0,dt*5.)
		if now.distance_squared_to(goal)<.00001:_plant(goal,cat.heading)
	else:
		point=at
	loaded=1.

func jump(cat,u:float):
	var frame:Transform3D=cat.motion
	var pose:=frame.affine_inverse()*at
	var aim:=Vector3.ZERO
	var facing:float=cat.heading
	if front:
		# Fold, reach, then catch the destination with forefeet first.
		var fold:=Vector3(side*.041,.113,-.188)
		var extend:=Vector3(side*.043,.115,-.326)
		var contact:=Vector3(side*.045,.0,-.157+side*.009)
		aim=fold.lerp(extend,smoothstep(.15,.55,u))
		aim=aim.lerp(Vector3(side*.044,-.035,-.237),smoothstep(.55,.849,u))
		var goal:Vector3=cat.landing+frame.basis*contact
		aim=aim.lerp(frame.affine_inverse()*goal,smoothstep(.855,.97,u))
		if u>=.969:
			if not fixed:_plant(goal,facing)
			return
		elif u<.12:
			aim=pose.lerp(aim,smoothstep(.0,.115,u))
		pitch=-.76*sin(PI*smoothstep(.018,.54,u))+.29*sin(PI*smoothstep(.4,.96,u))
	else:
		if u<.071:
			point=at
			return
		# The last part of the launch belongs to the hind toes.
		var kick:=Vector3(side*.043,-.064,.298)
		var tuck:=Vector3(side*.052,.074,.112)
		aim=kick.lerp(tuck,smoothstep(.205,.621,u))
		aim=aim.lerp(Vector3(side*.046,.031,.135),smoothstep(.62,1.,u))
		if u<.199:
			aim=pose.lerp(aim,smoothstep(.071,.159,u))
		pitch=-.81*sin(PI*smoothstep(.075,.69,u))-.24*sin(PI*smoothstep(.62,1.,u))
	point=frame*aim
	fixed=false
	advancing=false
	angle=facing
	loaded=0.

func land(cat,dt:float):
	if front:
		if not fixed:
			_plant(cat.motion*Vector3(side*.045,0.,-.157+side*.009),cat.heading)
	elif not fixed:
		var frame:Transform3D=cat.motion
		var now:=point.move_toward(frame*rest_point(),dt*.93)
		point=now
		pitch=move_toward(pitch,.0,dt*5.)
		if cat.after_landing>=.074 or now.distance_to(frame*rest_point())<.001:
			_plant(frame*rest_point(),cat.heading)
	if fixed:
		loaded=minf(1.,loaded+dt*21.)
		if cat.speed>.05 and cat.after_landing>.03:
			walk(cat,dt)

func update(cat,dt:float,u:float,action:String):
	if dt<=0.:reset(cat)
	elif u>=0.:jump(cat,u)
	elif action=="crouch":push(cat,dt)
	elif cat.after_landing<.115:land(cat,dt)
	else:walk(cat,dt)
	var local:Vector3=cat.motion.affine_inverse()*point
	if cat.touch>.004 and front and side<0.:
		local=local.lerp(Vector3(-.052,.128,-.256),cat.touch)
		pitch=-.46*cat.touch
		fixed=false
		advancing=true
		source=point
		swing=0.
	if u<0.:local.y=maxf(-.021 if fixed else .0,local.y)
	lift=local.y
	return local+Vector3.UP*(rest[3].y+.012*absf(sin(pitch)))

var overload:=.0
var elbow:=Vector3.ZERO
var ankle:=Vector3.ZERO
var solved_pad:=Vector3.ZERO

func solve(cat,shoulder:Vector3,aim:Vector3,axis:Basis,air:float):
	var a:=lengths[0]
	var b:=lengths[1]
	var c:=lengths[2]
	var top:=shoulder
	if front:
		# A feline scapula slides freely along the chest wall. The upper arm
		# reaches with the foot, but the elbow stays caudal throughout.
		var wanted:Vector3=axis.transposed()*(aim-shoulder)
		var excursion:=clampf(wanted.z*.32,-.054,.058)
		var swivel:=clampf(wanted.x*.13,-.018,.018)
		var dip:=.016*smoothstep(.058,.171,absf(wanted.z))+.004*loaded
		top+=axis*Vector3(swivel,lift*.084-dip,excursion)
		var blade:=rest[0]+Vector3(side*.004,.051,.041)
		var base:Vector3=shoulder+axis*(blade-rest[0]+Vector3(0.,-.003,excursion*.48))
		var code:=".R" if side>0. else ".L"
		cat.align("Blade"+code,base,axis,rest[0]-blade,top-base)
	else:
		var step:Vector3=axis.transposed()*(aim-shoulder)
		var walk:float=cat.sprint*(1.-air)
		top+=axis*Vector3(0.,-.011*walk,clampf(step.z*.158,-.027,.027)*walk)
	var ab:=a+b
	var ray:=aim-top
	var length:=ray.length()
	overload=maxf(0.,length-(ab+c-.0005))
	if overload>0.:
		if not fixed and air>.001:
			aim-=ray.normalized()*overload
			overload=0.
		else:
			top+=ray.normalized()*overload
		ray=aim-top
		length=ray.length()
	var direction:=ray/maxf(length,.000001)
	var flex:=smoothstep(.72,.997,length/(ab+c))
	var foot_direction:=Vector3(0.,-.884,-.467) if front else Vector3(0.,-.909,-.417)
	if front and lift>.02:
		foot_direction=foot_direction.rotated(Vector3.RIGHT,-pitch*.53)
	var distal:Vector3=(axis*foot_direction).normalized().slerp(direction,flex).normalized()
	var wrist:=aim-distal*c
	# Limit the wrist cone analytically instead of clamping the pad or
	# scaling a bone. It still works in a crouch with a tucked carpus.
	if (wrist-top).length()>ab-.00013:
		var cosine:=clampf((length*length+c*c-pow(ab-.00013,2.))/(2.*maxf(length,.00001)*c),-1.,1.)
		var target_angle:=acos(cosine)
		var delta:=direction.angle_to(distal)
		distal=direction.slerp(distal,clampf(target_angle/maxf(.0001,delta),.0,1.)).normalized()
		wrist=aim-distal*c
	var span:=(wrist-top).length()
	var axis_ab:=(wrist-top)/maxf(span,.000001)
	var pole:Vector3=axis*Vector3(side*.056,0.,1. if front else -1.)
	var plane:=(pole-axis_ab*pole.dot(axis_ab)).normalized()
	var along:float=(span*span+a*a-b*b)/(2.*maxf(span,.000001))
	var middle:=top+axis_ab*along+plane*sqrt(maxf(.0,a*a-along*along))
	elbow=middle
	ankle=wrist
	solved_pad=aim
	cat.align(joints[0],top,axis,rest[1]-rest[0],middle-top)
	cat.align(joints[1],middle,axis,rest[2]-rest[1],wrist-middle)
	cat.align(joints[2],wrist,axis,rest[3]-rest[2],aim-wrist)
	var toe_angle:=angle_difference(cat.heading,angle)
	var bearing:=Basis(Vector3.UP,toe_angle)*Basis(Vector3.RIGHT,pitch)
	cat.bone(joints[3],aim,bearing)
	cat.bone(joints[4],aim+bearing*(rest[4]-rest[3]),bearing)
	shadow(cat,aim,air)

func shadow(cat,aim:Vector3,air:float):
	patch.visible=air<.16 and absf(lift)<.071
	patch.position=cat.correction*Vector3(aim.x,cat.surface_level+.0014,aim.z)
	patch.scale=Vector3.ONE*(1.+.22*smoothstep(.002,.043,lift))
	patch.material_override.set_shader_parameter("opacity",.56*(1.-smoothstep(.001,.048,lift)))
