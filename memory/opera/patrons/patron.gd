extends Node3D
## Single skinned pedestrian. Caller moves the node before tick(), in metres, facing -Z.
## stance speed drives heel contact. The scene director owns both time and yaw.
signal foot(at:Vector3, heading:float, side:int)

const FOREGROUND := preload("res://memory/opera/patrons/front/Near.glb")
const Wardrobe := preload("res://memory/opera/patrons/front/wardrobe.gd")
const SIZES := {37:.945,39:1.052,42:.931,44:.979,47:1.116,48:1.031,54:.924,69:.999}
const CAST := preload("res://memory/opera/patrons/people.glb")
const CLOTH := preload("res://memory/opera/patrons/snowcoat.gdshader")
const HEIGHT := [.937, 1.036, .964, 1.058, .99, .949]
const FWD := Vector3.FORWARD
const UP := Vector3.UP
const RT := Vector3.RIGHT

var guest:=-1
var close:=false
var wind:=.0
var prop := "" # "umbrella" or "flowers" occupies the right hand.
var stature := 1.
var fade := 1. # 0 = occluding the cat and fully dissolved
var kind := 0
var actor: MeshInstance3D
var cloth: ShaderMaterial
var rig: Skeleton3D
var _full: Mesh
var _coarse: Mesh
var _reduced:=false
var _bones := {}
var _bone_pose: Array[Transform3D]=[]
var _phase := .0
var _time := .0
var _seed_phase := .0
var _stride := .98
var _walk := .0
var _talk := .0
var _listen := .0
var _wave := .0
var _kneel := .0
var _umbrella := .0
var _flowers := .0
const STANCE := .588
var _walking:=false
var _closing:=0.
var _pace:=0.
var _last_heading:=.0
var _curve:=.0
var _yaw:=[0.,0.]
var _boots:Array[Basis]=[Basis.IDENTITY,Basis.IDENTITY]
var _holding := [false,false]
var _anchors: Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var _grips: Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var _soles: Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var _initial := true

# Only the man with the spectacles makes room. He moves away from the
# approaching animal, transfers weight and brings the other boot across.
# The step is one-shot. It never relocates the player or pushes a collider
# into the lane. The two short shapes continue to follow the actual soles.
const ASIDE:=Vector3(.191,0.,-.042)
var _yield:=-1.
var _transfer:=.0
var _lifted:=[false,false]
var _look:=.0
var _watch:=.0
var _shoulder:=.0
var _solids:Array[CollisionShape3D]=[]
var _coat_lag:=.0
var _flutter_lag:=.0
var _balance:=.0
var _foot_shift:=-1.
var _rest_side:=-1
var _reach:=.0
var _attention:=.0
var _delay:=.0

func register_boot(collider:CollisionShape3D) -> void:
	_solids.append(collider)

func _make_room(dt:float,cat:Vector3):
	var gap:=cat-global_position
	if _yield<.0 and gap.x<-.19 and gap.x> -1.32 and gap.z>.31 and gap.z<2.11 and absf(gap.y)<.38:
		_yield=.0
	if _yield>=.0 and _yield<1.:
		_yield=minf(1.,_yield+dt/1.01)
		var transfer:=smoothstep(.076,.893,_yield)
		position+=ASIDE*(transfer-_transfer)
		_transfer=transfer

func _aside_foot(j:int,p:Vector3) -> Vector3:
	var t:=clampf((_yield-.098-.429*j)/.39,.0,1.)
	var u:=smoothstep(0.,1.,t)
	var local:=basis.inverse()*ASIDE/stature
	var lift:float=sin(PI*t)*(.043 if j==0 else .035)
	p+=local*(u-_transfer)
	if t>0. and t<1.:_lifted[j]=true
	if t>=1. and _lifted[j]:
		_lifted[j]=false
		foot.emit(to_global(p*stature),global_rotation.y,1 if j else -1)
	p.y+=lift
	if _solids.size()==2:
		_solids[j].position=p*stature+UP*.195
	return p

func _near_response(dt:float,cat:Vector3):
	if guest==47:_make_room(dt,cat)
	var local:=to_local(cat)
	var away:=Vector2(local.x,local.z)
	var front:float=smoothstep(-.84,.025,-local.z)
	var interest:float=1.-smoothstep(.91,2.38,away.length())
	var limit:=.73
	if guest==69:limit=.52
	if guest in [39,37]:interest*=.48
	if guest==48:interest*=.72
	var target:=clampf(atan2(-local.x,-local.z),-limit,limit)
	# Keep the last gaze while the animal passes directly behind the head.
	if front>.08:_look=move_toward(_look,target,dt*1.72)
	_watch=lerpf(_watch,interest*front,1.-exp(-dt*(4.4 if guest==69 else 3.1)))
	_shoulder=lerpf(_shoulder,_look*_watch,1.-exp(-dt*3.4))
	_coat_lag=lerpf(_coat_lag,wind,1.-exp(-dt*4.2))
	_flutter_lag=lerpf(_flutter_lag,_coat_lag,1.-exp(-dt*2.7))
	# Eye, shoulder, and hip respond in order. Distribute weight in longer
	# irregular holds, then briefly unweight one foot before it settles back.
	_delay=lerpf(_delay,_watch,1.-exp(-dt*3.2))
	var pulse:=sin(_time*.731+_seed_phase)+.37*cos(_time*1.83+_seed_phase*2.)
	var base:=2.*smoothstep(-.44,.52,pulse)-1.
	_attention=lerpf(_attention,base,1.-exp(-dt*4.8))
	if _rest_side>=0:
		if _foot_shift<0. and _watch>.184:_foot_shift=0.
		if _foot_shift>=0.:
			_foot_shift=minf(1.,_foot_shift+dt/(1.14 if guest==54 else .903))
			var loading:=smoothstep(.0,.236,_foot_shift)*(1.-smoothstep(.667,.995,_foot_shift))
			base=lerpf(base,1. if _rest_side==0 else -1.,loading)
	_balance=lerpf(_balance,base,1.-exp(-dt*6.8))
	_reach=lerpf(_reach,_delay,1.-exp(-dt*4.6))

func build(variant:int, seed_id:int=0) -> void:
	guest=seed_id
	close=guest in SIZES
	_rest_side=0 if guest==42 else (1 if guest in [44,54] else -1)
	kind=3 if guest==69 else posmod(variant,6)
	var rng:=RandomNumberGenerator.new()
	rng.seed=2267+kind*734+seed_id*7111
	_seed_phase=rng.randf()*TAU
	_phase=rng.randf()
	_time=rng.randf_range(0.,13.)
	_stride=rng.randf_range(.94,1.083)
	stature=HEIGHT[kind]*rng.randf_range(.979,1.016)
	var id:=guest if close else kind
	if close:stature=SIZES[guest]
	var ensemble=FOREGROUND.instantiate() if close else CAST.instantiate()
	var model=ensemble.get_node("Winter"+str(id))
	model.get_parent().remove_child(model)
	ensemble.free()
	model.transform=Transform3D.IDENTITY
	model.scale=Vector3.ONE*stature
	add_child(model)
	rig=model.get_node("Skeleton3D")
	actor=rig.get_node("Person"+str(id))
	actor.extra_cull_margin=.45 if close else .26
	actor.lod_bias=1.64 if close else .62
	if close:
		cloth=Wardrobe.material(guest)
	else:
		# Keep one skinned draw. Both surfaces share the same named binds,
		# colour groups and UV conventions, so accessories and eyes persist.
		var proxy:=rig.get_node_or_null("Distant"+str(id)) as MeshInstance3D
		if proxy:
			_full=actor.mesh
			_coarse=proxy.mesh
			proxy.free()
		cloth=ShaderMaterial.new()
		cloth.shader=CLOTH
		cloth.set_shader_parameter("hide_map",Wardrobe.LEATHER)
		cloth.set_shader_parameter("rime_map",Wardrobe.RIME)
		cloth.set_shader_parameter("tint",Vector3(rng.randf_range(.82,1.16),rng.randf_range(.87,1.14),rng.randf_range(.84,1.18)))
		cloth.set_shader_parameter("flurries",rng.randf_range(.62,1.31))
		cloth.set_shader_parameter("dye",rng.randf_range(-.75,.75))
	actor.material_override=cloth
	for i in rig.get_bone_count():
		_bones[str(rig.get_bone_name(i))]=i
		_bone_pose.append(rig.get_bone_global_rest(i))
	tick(.0,.0,global_position+Vector3(0,40.,0))
	_initial=true

func handle_basis() -> Basis:
	var rock:=.026*sin(2.1*_time+guest)
	if prop=="umbrella":
		var gust:=_coat_lag if close else wind
		return Basis.from_euler(Vector3(-.067+rock-.047*_delay,.071*_attention,.21-.111*gust+rock))
	return Basis.from_euler(Vector3(-.36+rock+.119*_reach,.154*_attention,(-.19 if guest==44 else -.29)+.163*_reach))

func grip(side:int=1) -> Vector3:
	return to_global(_grips[1 if side>0 else 0]*stature)

func sole(side:int) -> Vector3:
	return to_global(_soles[1 if side>0 else 0]*stature)

func _joint(key:String,origin:Vector3,basis:Basis) -> void:
	var i:int=_bones[key]
	var parent:=rig.get_bone_parent(i)
	var world:=Transform3D(basis,origin)
	_bone_pose[i]=world
	rig.set_bone_pose(i,world if parent<0 else _bone_pose[parent].inverse()*world)

func _rest(key:String) -> Vector3:
	return rig.get_bone_global_rest(_bones[key]).origin

func _aim(a:Vector3,b:Vector3) -> Basis:
	return Basis(Quaternion(a.normalized(),b.normalized()))

func _hinge(a:Vector3,b:Vector3,bend:Vector3,first:float,second:float) -> Vector3:
	var d:=b-a
	var length:=maxf(.001,d.length())
	var axis:=d/length
	var along:=(length*length+first*first-second*second)/(2.*length)
	var normal:=(bend-axis*axis.dot(bend)).normalized()
	return a+axis*along+normal*sqrt(maxf(.00012,first*first-along*along))

# The sole and its heading stay in world space until the weight has left it.
# Short steps at low speed. On a pause finish the step in flight and bring the
# trailing foot in, even when the path follower has already reached zero speed.
func _advance_feet(dt:float,speed:float) -> void:
	if speed>.006:
		if not _walking and _closing<=0.:
			_last_heading=global_rotation.y
			if not _initial:
				_phase=.562 if _soles[0].z>=_soles[1].z else .062
				for j in 2:
					_anchors[j]=to_global(_soles[j]*stature)
					_yaw[j]=_last_heading+_boots[j].get_euler().y
					_holding[j]=true
		_walking=true
		_closing=.0
		var heading:=global_rotation.y
		var turning:=absf(angle_difference(_last_heading,heading))/maxf(dt,.001)
		_last_heading=heading
		_curve=lerpf(_curve,minf(2.4,turning),1.-exp(-dt*9.))
		var cadence:=maxf(speed,.87)+.177*_curve
		_pace=speed/cadence
		_phase=fposmod(_phase+dt*cadence/(stature*_stride),1.)
	elif _walking or _closing>0.:
		if _walking:
			_walking=false
			_closing=1.036-fposmod(_phase,.5)
		var d:=minf(dt*1.38,_closing)
		_phase=fposmod(_phase+d,1.)
		_closing-=d
		_pace=.0

func _boot(j:int) -> void:
	var s:=1. if j else -1.
	var u:=fposmod(_phase+.5*j,1.)
	var p:=Vector3(s*.098,.0,-.05+.045*s*sin(_seed_phase))
	var yaw:float=-s*.086
	var roll:=.0
	if _walking or _closing>0. or _holding[0] or _holding[1]:
		var heading:=global_rotation.y
		var advance:=_stride*_pace
		var stance:=Vector3(s*(.098-.019*_pace),0.,-.05+.045*s*sin(_seed_phase)*(1.-_pace))
		var angle:=heading-s*(.086-.048*_pace)
		if _initial or not _holding[j] and u<STANCE:
			_anchors[j]=to_global((stance+Vector3.BACK*(minf(u,STANCE)-STANCE*.5)*advance)*stature)
			_yaw[j]=angle
			if not _initial and _walk>.38:
				foot.emit(_anchors[j],heading,int(s))
			_holding[j]=true
		p=to_local(_anchors[j])/stature
		p.y=0.
		yaw=wrapf(_yaw[j]-heading,-PI,PI)
		if u<STANCE:
			roll=(.095*(1.-smoothstep(.0,.088,u))-.289*smoothstep(.408,STANCE,u))*_pace
		else:
			_holding[j]=false
			var t:=(u-STANCE)/(1.-STANCE)
			var part:=smoothstep(.0,1.,t)
			# Estimate the next footprint from the forward distance left
			# in the swing and half the next stance. No blending on the ground.
			var goal:=stance+FWD*(1.-u+STANCE*.5)*advance
			p=p.lerp(goal,part)
			yaw=lerp_angle(yaw,angle-heading,part)
			var swing:=sin(t*PI)
			roll=_pace*(lerpf(-.289,.095,smoothstep(.189,.84,t))-.064*swing)
			p.y=.057*pow(maxf(0.,swing),1.44)*(.29+.71*_walk)
	var heading_basis:=Basis(UP,yaw)
	var foot_basis:=heading_basis*Basis(RT,roll)
	if roll!=0.:
		# Rock around the heel strike or the curved toe box of the boot.
		var edge:=Vector3.BACK*(.136 if roll>.0 else -.098+.083*roll)
		p+=heading_basis*edge-foot_basis*edge
	if guest==47 and _yield>=.0:p=_aside_foot(j,p)
	if j==_rest_side and _foot_shift>=0.:
		# A boot comes straight off its own mark and sets down on the same
		# support. The planted sole and the original foot collider stay fixed.
		var phase:=clampf((_foot_shift-.219)/.493,0.,1.)
		var flex:=sin(PI*phase)
		if phase>0. and phase<1.:
			foot_basis=Basis(UP,s*flex*.117)*foot_basis*Basis(RT,-.069*flex)
			p+=Vector3(.013*s,.033,.036 if guest!=44 else -.019)*flex
	_soles[j]=p
	_boots[j]=foot_basis

func _step(j:int,hips:Transform3D) -> void:
	var s:=1. if j else -1.
	var suffix:="R" if j else "L"
	var leg:="Thigh"+suffix
	var calf:="Calf"+suffix
	var boot:="Foot"+suffix
	var foot_basis:=_boots[j]
	var ankle:=_soles[j]+foot_basis*Vector3(0,.09,.05)
	var hip:=hips*_rest(leg)
	var knee:=_hinge(hip,ankle,Vector3(.171*s,.0,-1.),.422,.394)
	_joint(leg,hip,_aim(_rest(calf)-_rest(leg),knee-hip))
	_joint(calf,knee,_aim(_rest(boot)-_rest(calf),ankle-knee))
	_joint(boot,ankle,foot_basis)

func _hand(j:int,chest:Transform3D) -> void:
	var s:=1. if j else -1.
	var suffix:="R" if j else "L"
	var upper:="Upper"+suffix
	var lower:="Lower"+suffix
	var palm:="Palm"+suffix
	var has_bag:=not j and (guest in [37,48] if close else kind in [0,2,3,5])
	var side:=.339 if has_bag else (.27 if close else .245)
	var cadence:=cos(TAU*(_phase+.5*j-.037))
	var gesture:=sin(4.5*_time+s*_seed_phase)
	var shift:=.023*cos(2.4*_time+_seed_phase+s)
	var shoulder:=chest*(_rest(upper)+Vector3(-s*.022,0,0))
	var wrist:=Vector3(s*side,.845+shift,-.094+.162*cadence*_walk)
	var rest:=Vector3(s*(side-.057),1.007,-.308)
	wrist=wrist.lerp(rest,.27*_listen)
	var talk_target:=Vector3(s*(.233+.053*gesture),1.146+.084*cos(3.9*_time+s),-.341-.049*gesture)
	wrist=wrist.lerp(talk_target,_talk*(.63+.29*s*sin(2.4*_time)))
	var bend:=Vector3(s*(.27+.016*gesture),.72,-.34)
	if close:
		# Descriptive gestures settle back into a loose glove, with the
		# free hand clear of a bag, bouquet, and the lapel below the chin.
		var hold:=smoothstep(-.54,.48,_attention*s)
		wrist.y+=.018*_balance*s
		wrist.z-=.026*hold
		# A glance, a hand hovering over the coat, the umbrella drawn in.
		# Weight the upper-body response independently of the stance.
		match guest:
			42:
				if j:
					bend=Vector3(.198,.78,-.392)
					wrist=wrist.lerp(Vector3(.193,.853,-.325),.64*_reach)
				else:
					bend=Vector3(-.213,1.021,-.233)
					wrist=wrist.lerp(Vector3(-.211,.978,-.195),.53*(1.-_delay))
			47:
				if j:
					wrist=wrist.lerp(Vector3(.175,1.091,-.264),.26*hold+.66*_reach)
					bend=Vector3(.175,1.039,-.276)
				else:
					wrist=wrist.lerp(Vector3(-.274,.889,-.187),.63*_watch)
				if _yield>=.0:wrist.x+=s*.064*sin(PI*_yield)
			54:
				if j:
					wrist=wrist.lerp(Vector3(.086,1.213,-.316),.33*hold+.61*_reach)
					bend=Vector3(.117,1.118,-.317)
				else:bend=Vector3(-.212,.812,-.362)
			37:
				if not j:wrist=Vector3(-.337,.889+.024*hold,-.226)
			39:
				if not j:wrist=wrist.lerp(Vector3(-.124,1.155,-.291),.44*hold+.24*_watch)
			44:
				if not j:
					wrist=wrist.lerp(Vector3(-.092,1.043,-.313),.39*hold+.52*_reach)
			48:
				if not j:wrist=Vector3(-.335,.874+.032*hold,-.219)
				else:wrist=wrist.lerp(Vector3(.082,1.023,-.243),.5*hold+.32*_reach)
			69:
				wrist.x+=s*.019
				wrist.z-=.058
				wrist.y+=.076
	wrist=wrist.lerp(bend,_kneel)
	if j:
		wrist=wrist.lerp(Vector3(.387+.070*gesture,1.544+.038*cos(3.*_time),-.24),_wave)
		wrist=wrist.lerp(Vector3(.244-.026*_watch,1.194+.048*_watch,-.251),_umbrella)
		wrist=wrist.lerp(Vector3(.228-.094*_reach,1.082+.077*_watch,-.283-.032*_watch),_flowers)
	var elbow:=_hinge(shoulder,wrist,Vector3(s*.189,-.84,.71),.306,.286)
	var direction:=(wrist-elbow).normalized()
	var upper_basis:=_aim(_rest(lower)-_rest(upper),elbow-shoulder)
	var lower_basis:=_aim(_rest(palm)-_rest(lower),direction)
	var hand_basis:=_aim(Vector3.DOWN,direction)
	if close:
		hand_basis=hand_basis*Basis(UP,s*(.078+.121*_attention+.13*_watch))*Basis(RT,-.047-.11*_reach)
	if j:
		var raised:=Basis(RT,2.52)
		hand_basis=hand_basis.slerp(raised,_wave)
		hand_basis=hand_basis.slerp(Basis(RT,2.24),_umbrella)
		hand_basis=hand_basis.slerp(Basis(RT,1.69),_flowers)
		if prop!="":
			hand_basis=handle_basis()*Basis(RT,PI*.5)
	_joint(upper,shoulder,upper_basis)
	_joint(lower,elbow,lower_basis)
	_joint(palm,wrist,hand_basis)
	_grips[j]=wrist+hand_basis*Vector3(-s*.024,-.056,-.014)

func _occlusion(dt:float,cat_global:Vector3) -> void:
	var camera:=get_viewport().get_camera_3d()
	if not camera:return
	var a:=camera.global_position
	var b:=cat_global+UP*.218
	var line:=b-a
	var XZ:=Vector3(line.x,0,line.z)
	var q:=clampf((global_position-a).dot(XZ)/maxf(.00001,XZ.length_squared()),0.,1.)
	var p:=a+q*line-global_position
	var d:=Vector3(p.x,p.y-clampf(p.y,0.,1.78*stature),p.z).length()
	# At the lens a 30 cm margin already fills most of the picture. Keep
	# peripheral figures solid until a leg or the hem actually covers the cat.
	var frontal:=smoothstep(.15,1.14,(p+global_position-a).length())
	var margin:=lerpf(.198,.284,frontal)
	var wanted:=smoothstep(margin,margin+.142,d)
	if q>.98 and global_position.distance_to(b)>.408:wanted=1.
	var distance_sq:=a.distance_squared_to(global_position)
	if _coarse:
		# At eight metres the background actors fit in about 200 pixels.
		# Keep the more detailed mesh on all eight featured guests.
		var reduce:=distance_sq>(45.5625 if _reduced else 64.)
		if reduce!=_reduced:
			_reduced=reduce
			actor.mesh=_coarse if reduce else _full
	actor.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if distance_sq<(225. if close else 96.) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Finite traversal avoids the lingering screen-door pattern of a low-pass filter.
	fade=wanted if _initial else move_toward(fade,wanted,dt*(12.5 if wanted<fade else 8.6))
	cloth.set_shader_parameter("coverage",fade)
	actor.visible=fade>.004

func tick(dt:float,speed:float,cat_global:Vector3,pose:String="idle",amount:float=1.) -> void:
	_time+=dt*(.932+.146*fposmod(guest*.381966,1.))
	var k:=1. if _initial else 1.-exp(-dt*8.)
	var power:=clampf(amount,0.,1.)
	if close:_near_response(dt,cat_global)
	if pose=="cat":
		if guest==69:power=.0
		elif guest==47:power*=.29
		elif guest==42:power*=.63
		elif guest==54:power*=.51
		elif speed>.05:power*=.24
	_walk=lerpf(_walk,smoothstep(.02,.51,speed),k)
	_talk=lerpf(_talk,power if pose=="talk" else .0,k)
	_listen=lerpf(_listen,power if pose=="listen" else .0,k)
	_kneel=lerpf(_kneel,power if pose=="cat" else .0,k)
	_wave=lerpf(_wave,power if pose=="wave" else .0,k)
	_umbrella=lerpf(_umbrella,1. if prop=="umbrella" else .0,k)
	_flowers=lerpf(_flowers,1. if prop=="flowers" else .0,k)
	_advance_feet(dt,speed)
	for j in 2:_boot(j)
	var swing:=sin(_phase*TAU)
	var step:=cos(_phase*TAU)
	var breath:=sin(_time*2.087+_seed_phase)
	var sway:=sin(_time*1.287+_seed_phase)
	# Keep the standing support nearly straight. Breathing belongs to the
	# torso and does not cause the knees to bounce in and out of extension.
	var dy:=.00065*breath-.001-.026*_walk-.017*cos(_phase*TAU*2.)*_walk
	var pivot:=_rest("Hips")
	var lean:=Vector3(-.022*swing*_walk+.01*sway,dy-.074*_kneel,-.028+.058*_kneel)
	var weight:=_balance*(1.-_walk)
	if close:
		lean+=Vector3(.041*weight,-.0028*absf(weight)-.002*_reach,.004*_reach)
	if guest==47 and _yield>=.0:
		lean+=Vector3(.039*sin(_yield*TAU),-.029*sin(PI*_yield),.017*sin(PI*_yield))
	var hips_basis:=Basis(UP,-.092*step*_walk+.084*_shoulder+.056*weight)*Basis(Vector3.BACK,.041*weight)
	if _walking or _closing>0. or _holding[0] or _holding[1]:
		# Transfer the pelvis down just enough for the longest reach.
		# Keep both lower legs at their authored length on a turn.
		for j in 2:
			var joint:=_rest("ThighR" if j else "ThighL")
			var hip:=pivot+lean+hips_basis*(joint-pivot)
			var ankle:=_soles[j]+_boots[j]*Vector3(0,.09,.05)
			var span:=hip-ankle
			var reach:=sqrt(maxf(.34,.814*.814-span.x*span.x-span.z*span.z))
			var excess:=span.y-reach
			# Let the knee soften before full extension, avoiding a sudden
			# snap into a straight leg as the heel rolls away.
			var cushion:=maxf(.0,.017-absf(excess))
			lean.y-=maxf(.0,excess)+cushion*cushion/.068
	var hips:=Transform3D(hips_basis,pivot+lean-hips_basis*pivot)
	_joint("Hips",pivot+lean,hips_basis)
	var chest_basis:=Basis.from_euler(Vector3(-.035-.043*_walk-.405*_kneel+.013*breath,.074*step*_walk+.044*sway+.332*_shoulder,.014*sway))
	if close:
		chest_basis=chest_basis*Basis.from_euler(Vector3(-.076*_delay,-.064*weight,.041*weight+.018*_look*_delay))
	var waist:=_rest("Chest")
	var chest:=Transform3D(chest_basis,hips*waist-chest_basis*waist)
	_joint("Chest",chest*waist,chest_basis)
	var local_cat:=to_local(cat_global)
	var turn:=clampf(atan2(-local_cat.x,-local_cat.z),-.76,.76)
	var nod:=.079*_talk*sin(_time*4.78)+.126*_listen*sin(_time*3.13)
	var tilt:float=-.029+.026*breath-.481*_kneel+nod
	if close:
		tilt=maxf(-.631,tilt-_watch*(.409 if guest==69 else .374)-.097*(_watch-_delay))
		turn=_look*_watch*.763+.125*_attention*(1.-_delay)
	else:turn*=_kneel
	var gaze:float=.177*sin(.84*_time+_seed_phase)+.041*sway+turn
	var head_basis:=Basis.from_euler(Vector3(tilt,gaze,.032*sway-.053*_watch))
	_joint("Head",chest*_rest("Head"),chest_basis*head_basis)
	# Pivot at the buckle. The bottom of a satchel must clear the flared
	# skirt, especially on the hip carrying the weight.
	var leather:=Basis(RT,.114*swing*_walk)
	if guest==37 or guest==48:
		var clearance:float=(.155 if guest==37 else .087)+.024*weight+.015*sway
		leather=leather*Basis(FWD,clearance)
	_joint("Bag",chest*_rest("Bag"),chest_basis*leather)
	if close:
		var sc:=_rest("Scarf")
		var fall:float=.026*sin(1.67*_time+_seed_phase)+.044*_walk*step
		var air:=global_basis.orthonormalized().transposed()*Vector3(.951,0.,-.309)
		var flutter:=sin(6.7*_time+_seed_phase+.68*sin(_time*2.9))
		var impulse:=clampf(_coat_lag-_flutter_lag,-.26,.26)
		var behind:float=.034*_walk+_coat_lag*(.119-.046*air.z+.044*flutter)+.24*_kneel+.036*_reach+.169*impulse
		var tug:float=air.x*_coat_lag
		var scarf_basis:=chest_basis*Basis.from_euler(Vector3(.015+behind+fall,.049*tug,tug*(.212+.059*flutter)))
		_joint("Scarf",chest*sc,scarf_basis)
		if _bones.has("Fringe"):
			# Delayed rotation about the fabric, independent of the collar.
			var tail:=_rest("Fringe")
			var flick:=sin(6.7*_time+_seed_phase-1.17+.68*sin(_time*2.9-.81))
			var curl:=_flutter_lag*(.062+.073*flick)+.177*impulse
			var offset:=Vector3(curl,.112*flick*_flutter_lag,air.x*_flutter_lag*(.079+.094*flick))
			_joint("Fringe",chest*sc+scarf_basis*(tail-sc),scarf_basis*Basis.from_euler(offset))
		if _bones.has("Plait"):
			# Counter-rotate below the nape, so a glance leaves the plait
			# hanging over the scarf instead of rigidly pointing into it.
			var root_pos:=_rest("Head")
			var knot:=chest*root_pos+chest_basis*head_basis*(_rest("Plait")-root_pos)
			var motion:=Vector3(-.052-.042*_coat_lag,.22*gaze,.07*tug-.16*(_look*_watch-_shoulder))
			_joint("Plait",knot,chest_basis*Basis.from_euler(motion))
		var edge:=_rest("Skirt")
		var push:=air.x*_flutter_lag
		_joint("Skirt",hips*edge,hips_basis*Basis.from_euler(Vector3(.032*_walk*step+.103*_kneel-.068*air.z*_flutter_lag,.026*sway+.064*push,.109*push+.014*flutter*tug)))
		cloth.set_shader_parameter("wind",wind)
	for j in 2:
		_step(j,hips)
		_hand(j,chest)
	cloth.set_shader_parameter("blink",smoothstep(.995,1.,sin(_time*1.72+_seed_phase)))
	_occlusion(dt,cat_global)
	_initial=false
