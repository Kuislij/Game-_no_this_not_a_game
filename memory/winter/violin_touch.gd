extends RefCounted
## The sculpture's bow descends tip first. Meet it on the near forepaw,
## let the tip yield to the toes, then follow the light back to the strings.
const TIP := Vector3(-.483,1.261,.45) # Serenade.glb, Bow mesh space
const PAD := Vector3(.0069,.0002,-.03288) # leading edge in fingerbase_l space
const MEET := Vector3(-.291,.099,.337)
const MARK := Vector3(-.227,.002,.710)
const NOTE := 2.11

static func play(g, dt:float):
	var t:float=g.t
	var base:Vector3=g.park.VIOLIN
	var dest:=base+MARK
	var cat=g.player.hero
	if t<1.53 or (cat.preview and cat.preview.weight>0.):
		# Decelerate to a complete stop before the foot leaves its support.
		var turn:=smoothstep(.85,1.38,t)
		var walk:Vector3=g.action_from.lerp(dest,smoothstep(.04,1.30,t))
		var direction:Vector3=dest-g.action_from
		var yaw:=atan2(-direction.x,-direction.z) if direction.length()>.02 else .0
		cat.rotation.y=lerp_angle(cat.rotation.y,lerp_angle(yaw,0.,turn),maxf(turn,1.-exp(-dt*9.)))
		g._direct(walk,dt)
	else:
		_pose(cat,t,dt)
	var point:=base+MEET
	if t>=1.99 and t<2.86:
		# A local landmark on Freeuxx's toe follows all the wrist rotation,
		# not just the end effector of the old control skeleton.
		var contact:=smoothstep(1.99,NOTE,t)*(1.-smoothstep(2.57,2.86,t))
		if cat.preview and cat.preview.rig.find_bone("fingerbase_l")>=0:
			var coat:MeshInstance3D=cat.rig.get_node("Coat")
			var rig:Skeleton3D=cat.preview.rig
			var toe:=rig.get_bone_global_pose(rig.find_bone("fingerbase_l"))
			point=point.lerp(coat.to_global(toe*PAD)+Vector3.FORWARD*.0005,contact)
	_bow(g.park.figures.bow,point,t)
	_light(g.emerge,g.park.figures.bow.to_global(TIP),base+Vector3(-.09,1.35,.057),t)

static func _light(emerge,tip:Vector3,gold:Vector3,t:float):
	emerge.visible=t>NOTE and t<4.64
	if not emerge.visible:return
	var spark:=smoothstep(NOTE,2.24,t)*(1.-smoothstep(2.28,2.71,t))
	var rise:=smoothstep(2.61,4.36,t)
	var settle:=smoothstep(.50,1.,rise)
	var center:=tip.lerp(gold,settle)
	var thread:=smoothstep(2.35,3.04,t)*(1.-smoothstep(4.09,4.64,t))
	emerge.sparks.position=center
	emerge.flare.position=center+Vector3(-.020,.024,-.016)*spark
	emerge.flare.light_energy=.105*spark+.194*thread
	var mm:MultiMesh=emerge.sparks.multimesh
	for i in mm.instance_count:
		var seed:Vector3=emerge.seeds[i]
		var angle:=seed.z*TAU+2.7*t
		var v:=Vector3(cos(angle),sin(angle),seed.y-.5)
		var d:=.005+.082*smoothstep(NOTE,2.66,t)*seed.x
		var height:=(seed.y-.65)*thread*.34
		var pos:=v*d+Vector3.UP*height
		var size:=.010+seed.y*.016+thread*(.048 if i%7==0 else .012)
		var glow:=.115*spark+.215*thread*(.44+.56*seed.y)
		mm.set_instance_transform(i,Transform3D(Basis.from_scale(Vector3.ONE*size),pos))
		mm.set_instance_color(i,Color(1.,.58+.32*seed.y,.3+.35*seed.y,glow))

static func _pose(cat,t:float,dt:float):
	# A single stationary gesture on the existing controls. The other three
	# pads stay planted in world space while the shoulders carry the load.
	var shift:=smoothstep(1.53,1.85,t)*(1.-smoothstep(2.81,3.39,t))
	var lift:=smoothstep(1.67,1.96,t)*(1.-smoothstep(2.76,3.25,t))
	var reach:=smoothstep(1.79,NOTE,t)*(1.-smoothstep(2.65,3.05,t))
	var press:=smoothstep(NOTE,2.27,t)*(1.-smoothstep(2.45,2.72,t))
	var fitted:bool=cat.preview and cat.preview.rig.find_bone("fingerbase_l")>=0
	var lean:=Vector3(.010*shift,-.012*shift-.005*press,-.019*reach)
	cat.locomotion(dt,0.,-1.,"")
	cat.core(-1.)
	cat.torso.origin+=lean
	for key in ["Spine","Ribs","Brisket"]:
		var joint:int=cat.index[key]
		var amount:=.44 if key=="Spine" else 1.
		cat.pose_now[joint].origin+=lean*amount
	cat.expression(dt,-1.)
	_watch(cat,t,press)
	for leg in cat.legs:
		var aim:Vector3=leg.update(cat,dt,-1.,"")
		var reaching:bool=leg.front and leg.side<0.
		if reaching and not fitted:
			# Optional control-rig previews have no fitted foreleg.
			aim.x=lerpf(aim.x,-.068,lift)
			aim.y+=.088*lift-.007*press+.008*sin(PI*reach)*lift
			aim.z=lerpf(aim.z,-.347,reach)
			leg.lift+=.088*lift-.007*press
			leg.pitch+=lift*(.2+.22*reach)
			leg.loaded=1.-lift
		var body:Transform3D=cat.torso if leg.front else cat.haunch
		leg.solve(cat,body*leg.rest[0],aim,body.basis,0.)
		if reaching and fitted and lift>0.:
			leg.lift+=.09*lift
			leg.shadow(cat,aim,0.)
	cat.tail(dt,-1.)
	if cat.preview:
		cat.preview.advance(dt,.0,true)
		cat.preview.apply_pose(cat)
		if fitted and lift>0.:
			_extend(cat.preview,lift,reach,press)
	cat.pendant.update(cat,dt)
	cat.flush()

# Rotate the fitted chain around its own joints. A positional target at
# the toes would let the elbow drop below the wrist as the cat reaches.
const FORELEG := ["clavicle_l","shoulder_l","elbow_l","wrist_l","hand_l","fingerbase_l"]

static func _extend(preview,lift:float,reach:float,press:float):
	var rig:Skeleton3D=preview.rig
	var arc:=sin(PI*reach)
	# Lift the radius first, let the toes trail, then soften into the bow.
	var pitch:=[
		.16+.24*reach,
		.12+1.14*reach,
		1.03+.23*arc+.035*reach-.035*press,
		.36+.28*reach+.18*arc-.04*press,
		-.11+.35*reach+.14*arc,
		-.19+.23*reach+.09*arc]
	var aim:=Basis(Vector3.UP,.085*reach)
	var axes:Basis=preview.FORWARD
	var root:=rig.get_bone_parent(rig.find_bone(FORELEG[0]))
	var parent:=axes*rig.get_bone_global_pose(root).basis
	for k in FORELEG.size():
		var i:=rig.find_bone(FORELEG[k])
		var target:=rig.get_bone_rest(i)
		var orientation:=Basis(Vector3.RIGHT,pitch[k])*axes*rig.get_bone_global_rest(i).basis
		if k>=2:orientation=aim*orientation
		if k==0:target.origin+=parent.inverse()*Vector3(-.023,.005,0.)
		target.basis=parent.inverse()*orientation
		rig.set_bone_pose(i,rig.get_bone_pose(i).interpolate_with(target,lift))
		parent=orientation

static func _watch(cat,t:float,press:float):
	var attention:=smoothstep(1.53,1.89,t)
	var rise:=smoothstep(2.63,3.91,t)
	var pitch:=lerpf(-.565-.050*press,.78,rise)
	var turn:=lerpf(.20,-.11,rise)
	var roll:=.103*sin(smoothstep(1.67,3.12,t)*PI)
	var aim:=Basis.from_euler(Vector3(pitch,turn,roll))
	var tilt:Basis=cat.correction*aim*cat.head_delta.inverse()*cat.correction.inverse()
	var pivot:Vector3=cat.pose_now[cat.index.Head].origin
	for key in ["Neck","Atlas","Head","Jaw","Ear.L","Ear.R","Fan.L","Fan.R"]:
		var amount:=.26 if key=="Neck" else (.60 if key=="Atlas" else 1.)
		var rot:=Basis.IDENTITY.slerp(tilt,attention*amount)
		var i:int=cat.index[key]
		var pose:Transform3D=cat.pose_now[i]
		pose.basis=rot*pose.basis
		if amount==1.:pose.origin=pivot+rot*(pose.origin-pivot)
		cat.pose_now[i]=pose
	var gaze:Vector2=cat.coat.get_shader_parameter("gaze")
	cat.coat.set_shader_parameter("gaze",gaze.lerp(Vector2(-.24,lerpf(-.68,.74,rise)),attention))

static func _bow(bow:MeshInstance3D,point:Vector3,t:float):
	var down:=smoothstep(.29,1.90,t)
	var up:=smoothstep(2.62,4.38,t)
	var low:=down*(1.-up)
	var arc:=sin(PI*low)
	var recoil:=sin((t-NOTE)*22.)*exp(-(t-NOTE)*6.) if t>NOTE else .0
	var rotation:=Basis.from_euler(Vector3(.43*low+.30*arc+.043*recoil*low,-.04*low-.15*arc,-.14*low))
	var parent:=bow.get_parent() as Node3D
	var tip:=TIP.lerp(parent.to_local(point),low)+Vector3(-.025,0,-.086)*arc
	bow.transform=Transform3D(rotation,tip-rotation*TIP)

static func camera(g):
	var t:float=g.t
	var base:Vector3=g.park.VIOLIN
	var push:=smoothstep(.53,2.56,t)
	var rise:=smoothstep(2.61,4.41,t)
	var drift:=smoothstep(4.09,6.20,t)
	var low:=base+Vector3(-.245,.164,.53).lerp(Vector3(-.243,.158,.421),push)
	var high:=base+Vector3(-.097,1.316,.064)
	var from:=low+Vector3(-1.04,.18,-.21).lerp(Vector3(-.449,.042,-.205),push)
	var to:=high+Vector3(-.83,.17,.75).lerp(Vector3(-.76,.24,.89),drift)
	var at:=low.lerp(high,rise)+Vector3(-.042,-.056,-.074)*sin(PI*rise)
	var enter:=smoothstep(.0,1.32,t)
	g._look(from.lerp(to,rise),at,lerpf(43.-4.*push,36.,rise),enter)
	if enter<1.:
		# During the orbit keep the walking cat clear of the subtitle band.
		var eye:Camera3D=g.cine
		var focus:Vector3=g.player.position+Vector3.UP*.15-eye.global_position
		if focus.x*focus.x+focus.z*focus.z>.01:
			eye.global_basis=eye.global_basis.slerp(Basis.looking_at(focus),.90*sin(PI*enter))
