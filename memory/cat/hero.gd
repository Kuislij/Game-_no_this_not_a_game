extends Node3D
## ChamberSu's Maggie, CC BY 4.0. See docs/CAT.md.
## Sample the authored gait by distance, then solve the ground constraints.
@onready var coat_root:Node3D = $Maggie
@onready var rig:Skeleton3D = $Maggie/Maggie/Skeleton3D
@onready var camera = $Camera
var joints := {}
var rest:Array[Transform3D]=[]
var pose_now:Array[Transform3D]=[]
static var walk_cache:Array[Array]=[]
var legs:Array[Dictionary]=[]
var body_shadow:MeshInstance3D
var time:=0.
var phase:=.18
var yaw:=0.
var yaw_velocity:=0.
var turn:=0.
var pace:=0.
var stride:=.49
var blend:=0.
var crouch:=0.
var impact:=0.
var reach:=0.
var voice:=0.
var sleeping:=0.
var last_jump:=-1.
var previous:=Vector3.ZERO
var arc:=0.
var gallop:=0.

func _contact(size:Vector2, opacity:float) -> MeshInstance3D:
	var patch := MeshInstance3D.new()
	var shape := PlaneMesh.new()
	shape.size = size
	var material := ShaderMaterial.new()
	material.shader = preload("res://memory/cat/contact.gdshader")
	material.set_shader_parameter("opacity",opacity)
	patch.mesh = shape
	patch.material_override = material
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(patch)
	return patch

func _ready():
	for part:MeshInstance3D in rig.find_children("*","MeshInstance3D"):
		var mat:StandardMaterial3D=part.mesh.surface_get_material(0)
		var m:=ShaderMaterial.new()
		m.shader=preload("res://memory/cat/marmalade.gdshader")
		m.set_shader_parameter("part",{"FurSkin":0,"CatFurPlane":1,"EyeBall":2}.get(String(part.name),3))
		m.set_shader_parameter("tint",mat.albedo_color)
		if mat.albedo_texture: m.set_shader_parameter("tabby",mat.albedo_texture)
		part.material_override=m
		if part.name!=&"FurSkin":
			part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in rig.get_bone_count():
		joints[String(rig.get_bone_name(i)).trim_prefix("DEF-").trim_prefix("ORG-")]=i
		rest.append(rig.get_bone_global_rest(i))
	pose_now=rest.duplicate()
	# Cache the global transforms once. No running AnimationPlayer writes over IK.
	var clip:AnimationPlayer=$Maggie/AnimationPlayer
	if walk_cache.is_empty():
		clip.play("walk")
		for frame in 60:
			clip.seek(frame/60.,true)
			var sample:Array[Transform3D]=[]
			for i in rest.size():sample.append(rig.get_bone_global_pose(i).orthonormalized())
			walk_cache.append(sample)
	clip.stop()
	body_shadow=_contact(Vector2(.32,.68),.26)
	for suffix in [".L",".R"]:
		for front in [true,false]:
			var sign_x:float=-1. if suffix==".L" else 1.
			var chain:=[ "shoulder","upper_arm","forearm","hand","f_toe"] if front else ["pelvis","thigh","shin","foot","r_toe"]
			var idx:=[]
			for joint in chain:
				idx.append(joints[joint+suffix])
				if joint in ["upper_arm","forearm","hand","thigh","shin","foot"]:
					idx.append(joints[joint+suffix+".001"])
			var pad:=rest[idx[7]].origin
			pad.z+=sign_x*(-.019 if front else .015)
			legs.append({"front":front,"sign":sign_x,"id":idx,"pad":idx[7],"neutral":pad,
				"patch":_contact(Vector2(.125,.136),.59),"last":pad,"anchor":Vector3.ZERO,
				"fixed":false,"held":0.,"azimuth":0.,"angle":0.,"recover":0.,"source":pad,
				"l1":rest[idx[1]].origin.distance_to(rest[idx[3]].origin),
				"l2":rest[idx[3]].origin.distance_to(rest[idx[5]].origin)})
	yaw=rotation.y
	pose(0.,0.,-1.,"")

func _sample(i:int,cycle:float,mix:float)->Transform3D:
	var f:=fposmod(cycle,1.)*60.
	var j:=int(f)%60
	var a:Transform3D=walk_cache[j][i]
	var b:Transform3D=walk_cache[(j+1)%60][i]
	return rest[i].interpolate_with(a.interpolate_with(b,f-floorf(f)),mix)

func _trunk():
	var pulse:=sin(time*2.35)
	var beat:=phase*TAU
	var pitch:=.42*sin(clampf(last_jump,0.,1.)*TAU)*arc
	var spring:=.046*sin(PI*impact)
	var coil:=cos(beat)*gallop*blend
	var turn_curve:=turn*.25
	# Rotate the spine around a moving centre. The shoulder girdle leads the hips.
	for key in ["spine","spine.001","spine.002","spine.003","spine.004","spine.005","spine.006","Breast.C","belly.C","pelvis.C"]:
		var id:int=joints[key]
		var p:=_sample(id,phase+.5,.77*blend)
		var z:=p.origin.z
		var forward:=smoothstep(.15,-.17,z)
		var look:=smoothstep(-.116,-.265,z)
		var nod:=(.045*sin(time*1.4)+.034*pulse)*(1.-blend)
		var compression:=.062*crouch+spring*lerpf(.73,1.10,forward)
		var attentive:=(.053-.026*blend+.005*pulse-.017*sleeping+.012*voice)*look
		p.origin.y+=-compression+attentive+.003*pulse-.011*blend*forward
		p.origin.y+=-z*sin(pitch)+(.021-absf(z)*.18)*coil
		p.origin.z+=-.021*coil*(1.-2.*forward)+.019*crouch*forward
		p.origin.x-=turn_curve*z*z*2.2
		p.basis=Basis.from_euler(Vector3(pitch*(1.-.52*look)+look*(nod+.132*blend-.09*sleeping+.14*voice)+coil*(forward-.5)*.24,
			turn_curve*(forward-.45)*1.6+look*.16*sin(1.34*time)*cos(.6*time)*(1.-blend),-.089*turn+look*.045*sin(time*1.82)))*p.basis
		pose_now[id]=p
	var head:=pose_now[joints["spine.006"]]
	var around:=head*rest[joints["spine.006"]].affine_inverse()
	var jaw:=joints["jaw"] as int
	pose_now[jaw]=around*rest[jaw]
	pose_now[jaw].basis*=Basis(Vector3.RIGHT,-.31*voice)
	pose_now[joints.tongue]=pose_now[jaw]*rest[jaw].affine_inverse()*rest[joints.tongue]
	pose_now[joints.nose]=around*rest[joints.nose]
	var close:=maxf(sleeping,1.-smoothstep(.018,.14,absf(fposmod(time,4.87)-2.51)))
	for suffix in [".L",".R"]:
		var s:float=-1. if suffix==".L" else 1.
		var ear:int=joints["ear"+suffix]
		var eye:int=joints["eye"+suffix]
		var twitch:=exp(-22.*pow(fposmod(time+.12*s,4.24)-1.,2))*sin(21.*time)
		pose_now[ear]=around*rest[ear]
		pose_now[ear].basis*=Basis.from_euler(Vector3(.23*arc-.18*twitch,.16*s*twitch+.079*s*sin(2.1*time),.08*turn))
		pose_now[eye]=around*rest[eye]
		pose_now[eye].basis*=Basis(Vector3.UP,.055*tanh(4.*sin(1.35*time))+.067*turn)
		for upper in [true,false]:
			var lid:int=joints[("lid.T" if upper else "lid.B")+suffix]
			pose_now[lid]=around*rest[lid]
			pose_now[lid].origin+=head.basis*Vector3(0.,(-.011 if upper else .004)*close,-.0017*close)
	# Carry the tail as a continuous curve, preserving each skinned segment.
	var prev:int=joints.spine
	for k in range(1,5):
		var id:int=joints["tail.00"+str(k)]
		var t:=k*.25
		var curl:=(-.51+1.79*t)*(.95-.62*blend)+.12*sin(2.2*time-t*2.)-.36*arc
		var sweep:=.22*sin(time*1.91-3.*t)+.19*cos(time*.9)-.63*turn+.13*blend*sin(beat-3.*t)
		var bend:=Basis(Vector3.UP,sweep)*Basis(Vector3.RIGHT,-curl)
		var dir:=pose_now[prev].basis.slerp(bend,.48)
		pose_now[id]=Transform3D(bend,pose_now[prev].origin+dir*(rest[id].origin-rest[prev].origin))
		prev=id

func _lock(leg:Dictionary,p:Vector3,stance:bool,dt:float,allow:bool) -> Vector3:
	# Plant in world coordinates. On a tight reversal release early and lift
	# before transferring to the next contact, instead of twisting the wrist.
	var pivot:Vector3=leg.last
	var offsets:Vector3=coat_root.to_local(leg.anchor)-p
	if leg.fixed and (not stance or not allow or absf(offsets.x)>.044 or absf(offsets.z)>.067 or absf(angle_difference(yaw,leg.azimuth))>.48):
		leg.fixed=false
		leg.recover=1.
		leg.source=pivot
	if leg.recover>0.:
		leg.recover=maxf(0.,leg.recover-dt*(11.5+gallop*3.))
		var t:float=smoothstep(0.,1.,1.-leg.recover)
		p=leg.source.lerp(p,t)
		p.y+=.018*sin(t*PI)
	elif allow and stance:
		if not leg.fixed:
			leg.anchor=coat_root.to_global(p)
			leg.azimuth=yaw
		leg.fixed=true
		p=coat_root.to_local(leg.anchor)
	leg.angle=angle_difference(yaw,leg.azimuth) if leg.fixed else move_toward(leg.angle,0.,dt*8.)
	return p

func _leg(leg:Dictionary,dt:float,jump:float,moving:bool):
	var front:bool=leg.front
	var side:float=leg.sign
	var ids:Array=leg.id
	var lead:=lerpf(.18,.48,smoothstep(.86,1.67,pace)) if not front else 0.
	var step:=fposmod(phase+lead+(.5 if side>0. else 0.)-gallop*.34*side,1.)
	var contact:=lerpf(.56,.45,smoothstep(.65,1.33,pace))-.20*gallop
	var swing:=clampf((step-contact)/(1.-contact),0.,1.)
	var source:=.5*minf(1.,step/contact)+.5*swing
	var cycle:=source+(.5 if side<0. else 0.)+(.115 if not front else 0.)
	var lift:=pow(maxf(0.,sin(PI*swing)),1.57)*blend
	var extension:=stride*(step-contact*.5-smoothstep(0.,1.,swing))*blend*(1.-absf(turn)*.76)
	var home:Vector3=leg.neutral
	var pad:=home.lerp(rest[ids[7]].origin,blend)
	pad+=Vector3(side*.004*lift,(.048+.025*gallop)*lift,extension)
	var point:=reach if front and side>0 else 0.
	if jump>=0.:
		if front:
			var land:=smoothstep(.21,.70,jump)
			pad+=Vector3(side*.01,.135-.10*land,-.048-.122*land)*arc
		else:
			var push:=sin(PI*smoothstep(0.,.71,jump))
			var recover:=sin(PI*smoothstep(.45,1.,jump))
			pad+=Vector3(side*.013*arc,.048*push+.080*recover,.154*push-.067*recover)
	pad+=Vector3(.013,.149,-.147)*point
	var free:=jump<0. and point<.005 and crouch<.01 and moving
	if jump<0.:
		pad=_lock(leg,pad,swing==0.,dt,free)
	else:
		leg.fixed=false
		leg.recover=0.
		leg.angle=0.
	if not moving and jump<0. and not leg.fixed and leg.recover==0. and point<.001 and leg.last.distance_to(pad)>.01:
		pad=leg.last.move_toward(pad,dt*1.5)
	leg.last=pad
	var attach:int=joints["spine.003" if front else "spine"]
	var move:=pose_now[attach].origin-rest[attach].origin
	var base:=_sample(ids[1],cycle,blend)
	var start:=base.origin+move*.9
	start.z+=(-.03 if front else .03)*arc
	start.x+=.004*side*lift
	# Follow the artist's wrist path while preserving a flat contact patch.
	var wrist:=_sample(ids[5],cycle,blend)
	var toe:=_sample(ids[7],cycle,blend)
	var heel:=wrist.origin-toe.origin
	heel=heel.normalized()*rest[ids[5]].origin.distance_to(rest[ids[7]].origin)
	var wrist_point:=pad+heel
	var delta:=wrist_point-start
	var d:=maxf(.001,delta.length())
	var axis:=delta/d
	var a:float=leg.l1
	var b:float=leg.l2
	var stretch:=d-a-b+.0025
	var glide:=.5*(stretch+sqrt(stretch*stretch+.000045))
	start+=axis*glide
	d=maxf(absf(a-b)+.001,d-glide)
	var along:float=(a*a-b*b+d*d)/(2.*d)
	var pole:=Vector3.BACK
	var bend:=(pole-axis*axis.dot(pole)).normalized()
	var mid:=start+along*axis+sqrt(maxf(.0,a*a-along*along))*bend
	var girdle:=_sample(ids[0],cycle,.72*blend)
	girdle.origin+=move
	var out:=(start-girdle.origin).normalized()
	var old:=(rest[ids[1]].origin-rest[ids[0]].origin).normalized()
	girdle.basis=Basis(Quaternion(old,out))
	pose_now[ids[0]]=girdle
	var corners:=[start,mid,wrist_point,pad]
	for i in 3:
		var j:=1+i*2
		var p:Vector3=corners[i]
		var q:Vector3=corners[i+1]
		var before:Vector3=rest[ids[j+2]].origin-rest[ids[j]].origin
		var rotation_basis:=Basis(Quaternion(before.normalized(),(q-p).normalized()))
		pose_now[ids[j]]=Transform3D(rotation_basis,p)
		pose_now[ids[j+1]]=Transform3D(rotation_basis,p.lerp(q,.5))
	var fold:=(-.69*lift-.31*point-.85*arc*(1.-smoothstep(.23,.72,jump))) if front else (-.52*lift-.76*arc)
	pose_now[ids[7]]=Transform3D(Basis(Vector3.UP,leg.angle)*Basis(Vector3.RIGHT,fold),pad)
	var patch:MeshInstance3D=leg.patch
	patch.visible=jump<0. and point<.08
	patch.position=coat_root.basis*Vector3(pad.x,.0018,pad.z-.013)
	patch.material_override.set_shader_parameter("opacity",.58*(1.-smoothstep(.002,.059,pad.y-home.y)))

func pose(dt:float,speed:float,jump:float,action:String):
	time+=dt
	var delta:=angle_difference(yaw,rotation.y)
	var cut:=dt<=0. or previous.distance_to(global_position)>.28
	if cut or jump>=0. or action=="crouch":
		yaw=rotation.y
		yaw_velocity=0.
		for leg in legs:
			leg.fixed=false
			leg.recover=0.
	else:
		var change:=clampf(delta,-13.6*dt,13.6*dt)
		yaw=wrapf(yaw+change,-PI,PI)
		yaw_velocity=change/maxf(.0001,dt)
	previous=global_position
	coat_root.rotation.y=angle_difference(rotation.y,yaw)
	turn=lerpf(turn,clampf(yaw_velocity*.082,-1.,1.),1.-exp(-dt*20.))
	var rate:=Vector2(speed,.121*yaw_velocity).length()
	pace=lerpf(pace,rate,1.-exp(-dt*22.))
	crouch=move_toward(crouch,float(action=="crouch"),dt*(9.6 if jump<0. else 15.))
	if last_jump>=0. and jump<0.:impact=1.
	last_jump=jump
	impact=maxf(0.,impact-dt*4.8)
	arc=sin(PI*clampf(jump,0.,1.))
	reach=move_toward(reach,float(action=="touch"),dt*3.2)
	voice=move_toward(voice,float(action=="meow"),dt*5.2)
	sleeping=move_toward(sleeping,float(action=="sleep"),dt*3.8)
	gallop=smoothstep(1.7,3.35,pace)
	stride=.45+.104*smoothstep(.52,1.37,pace)+.357*gallop
	var moving:=rate>.025 and jump<0. and action!="crouch"
	if moving:
		phase=fposmod(phase+rate*dt/stride,1.)
	blend=move_toward(blend,1. if moving else 0.,dt*9.1)
	body_shadow.visible=jump<0.
	body_shadow.position.y=.001
	body_shadow.rotation.y=coat_root.rotation.y
	_trunk()
	for leg in legs:_leg(leg,dt,jump,moving)
	for i in pose_now.size():
		var parent:=rig.get_bone_parent(i)
		rig.set_bone_pose(i,pose_now[parent].affine_inverse()*pose_now[i] if parent>=0 else pose_now[i])
	camera.basis=coat_root.basis
	var neck:=pose_now[joints["spine.004"]]
	var chest:=pose_now[joints["spine.003"]]
	neck.origin.y-=.036
	chest.origin+=chest.basis*Vector3(0.,-.055,-.075)
	camera.pose(0. if cut else dt,neck,chest)
