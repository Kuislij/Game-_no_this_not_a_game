extends RefCounted
## Model-space key pose for the launch portrait. All offsets are in metres,
## measured on the fitted Freeuxx skeleton, before the portrait is turned.
const AXES:=Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)
var rig:Skeleton3D
var rest:Array[Transform3D]=[]
var pose:Array[Transform3D]=[]
var joints:Dictionary={}
var delta:Dictionary={}
var cat

func fit(host):
	cat=host
	cat.coat.shader=preload("res://memory/title/eyes.gdshader")
	cat.coat.set_shader_parameter("pattern",preload("res://memory/cat/tabby/Marmalade.jpg"))
	cat.coat.set_shader_parameter("satin",preload("res://memory/cat/tabby/Satin.jpg"))
	rig=cat.preview.rig
	rig.reset_bone_poses()
	var cord:MeshInstance3D=cat.rig.get_node("Cord")
	cord.position.z=-.012
	cord.transform.basis=cord.transform.basis.scaled(Vector3(.99,1.,1.))
	for i in rig.get_bone_count():
		joints[String(rig.get_bone_name(i))]=i
		rest.append(Transform3D(AXES,Vector3.ZERO)*rig.get_bone_global_rest(i))
	pose.resize(rest.size())
	cat.body_shadow.position=Vector3(0,.0027,.018)
	for i in 6:
		var under:=Vector3(.126,.0026,.028-.031*i)
		if i>=4:under=Vector3(.115-.041*(i-4),.0026,-.114-.023*(i-4))
		cat.contact(Vector2(.071,.101),.36).position=under
	cat.body_shadow.scale=Vector3(1.,1.,.55)
	for leg in cat.legs:
		leg.patch.position=Vector3(leg.side*(.023 if leg.front else .059),.00255,-.116 if leg.front else -.025)

func _joint(key:String,at:Vector3,basis:Basis):
	var i:int=joints[key]
	if key.begins_with("Spine_") or key.begins_with("chest_") or key.begins_with("neck_"):
		var width:=lerpf(1.16,1.18,smoothstep(.101,.238,at.y))
		basis=basis.scaled(Vector3(width,1.,1.))
	if key.begins_with("elbow") or key.begins_with("wrist") or key.begins_with("shoulder"):
		basis=basis.scaled(Vector3.ONE*1.12)
	if key.begins_with("hand_") or key.begins_with("fingerbase_"):
		basis=basis.scaled(Vector3.ONE*1.035)
	delta[i]=Transform3D(basis,at-basis*rest[i].origin)

func _link(key:String,next:String,at:Vector3,end:Vector3):
	var source:Vector3=rest[joints[next]].origin-rest[joints[key]].origin
	_joint(key,at,Basis(Quaternion(source.normalized(),(end-at).normalized())))

func _spine(key:String,y:float,z:float,pitch:float):
	_joint(key,Vector3(0,y,z),Basis(Vector3.RIGHT,pitch))

func _legs(side:float,breath:float):
	var a:="_l" if side<0. else "_r"
	var b:="Left_" if side<0. else "Right_"
	var blade:=Vector3(.031*side,.221+breath,-.043)
	var shoulder:=Vector3(.018*side,.167+breath,-.085)
	var elbow:=Vector3(.012*side,.128,-.081)
	var wrist:=Vector3(.022*side,.039,-.08)
	var toe:=Vector3(.0231*side,.014,-.112)
	_link("clavicle"+a,"shoulder"+a,blade,shoulder)
	_link("shoulder"+a,"elbow"+a,shoulder,elbow)
	_link("elbow"+a,"wrist"+a,elbow,wrist)
	_joint("wrist"+a,wrist,Basis.IDENTITY)
	_joint("hand"+a,Vector3(.0223*side,.024,-.093),Basis.IDENTITY)
	_joint("fingerbase"+a,toe,Basis.IDENTITY)
	var upper:=delta[joints["shoulder"+a]] as Transform3D
	var twist:="shoulderTwist"+a
	_joint(twist,upper*rest[joints[twist]].origin+Vector3(-.002*side,-.001,-.012),upper.basis)
	var seat:=Vector3(.068*side,.063,.029)
	var knee:=Vector3(.039*side,.10,-.020)
	var ankle:=Vector3(.057*side,.023,.051)
	var pad:=Vector3(.052*side,.017,-.016)
	_link(b+"Thigh",b+"Knee",seat,knee)
	_link(b+"Knee",b+"Ankle",knee,ankle)
	_link(b+"Ankle",b+"ToeBase",ankle,pad)
	_joint(b+"ToeBase",pad,Basis.IDENTITY)

func _tail(t:float):
	var p:=Vector3(0,.041,.055)
	for i in 17:
		var s:=float(i)/16.
		var yaw:=1.41+1.73*smoothstep(.095,.395,s)+1.71*smoothstep(.56,.87,s)
		yaw+=.15*sin(t*1.63-s*2.)*smoothstep(.59,1.,s)
		var dip:=.251*(1.-smoothstep(.09,.38,s))+.034*smoothstep(.38,.86,s)
		var axis:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,dip)
		_joint("Tail_"+str(i+1),p,axis)
		p+=axis.z*.0252

func _apply():
	# Helpers, whiskers and the facial bones inherit the same rigid motion
	# as their parent. Leave their original local bind orientations intact.
	var inverse:=Transform3D(AXES.transposed(),Vector3.ZERO)
	for i in rig.get_bone_count():
		var parent:=rig.get_bone_parent(i)
		var prev:=pose[parent] if parent>=0 else Transform3D.IDENTITY
		if delta.has(i):
			var goal:Transform3D=inverse*delta[i]*rest[i]
			rig.set_bone_pose(i,prev.affine_inverse()*goal)
		pose[i]=prev*rig.get_bone_pose(i)

func animate(t:float):
	var breath:=.00175*sin(t*1.83)
	_spine("Hip",.054,.078,1.52)
	_spine("Spine_1",.058,.078,1.65)
	_spine("Spine_2",.087,.08,1.52)
	_spine("Spine_3",.114,.075,1.27)
	_spine("Spine_4",.139,.063,1.00)
	_spine("Spine_5",.161,.046,.88)
	_spine("Spine_6",.180+breath*.44,.027,.75)
	_spine("Spine_7",.199+breath*.75,.003,.73)
	_spine("Spine_8",.213+breath,-.020,.66)
	_spine("chest_01",.198+breath,.005,.68)
	_spine("chest_02",.223+breath,-.033,.68)
	_spine("neck_01",.25+breath,-.065,.60)
	_spine("neck_02",.271+breath,-.080,.35)
	# Compensate for the slight perspective tilt at the right of the frame.
	var head:=Basis.from_euler(Vector3(-.017+.009*sin(t*1.83),0.,.032))
	_joint("head",Vector3(0,.271+breath,-.116),head.scaled(Vector3(1.22,1.083,1.08)))
	for side in [-1,1]:
		var ear:="ear_01_l_JNT" if side<0 else "ear_01_r_JNT"
		var beat:=fposmod(t+(5.6 if side<0 else .0),11.75)
		var flick:=smoothstep(4.18,4.31,beat)*(1.-smoothstep(4.32,4.61,beat))
		var turn:=Basis.from_euler(Vector3(-.12,-.17*side,-.11*side)*flick)
		var frame:Transform3D=delta[joints.head]
		_joint(ear,frame*rest[joints[ear]].origin,frame.basis*turn)
	_legs(-1.,breath)
	_legs(1.,breath)
	_tail(t)
	_apply()
	var eyelids:=fposmod(t,7.36)
	var blink:=smoothstep(3.,3.107,eyelids)*(1.-smoothstep(3.15,3.37,eyelids))
	cat.coat.set_shader_parameter("blink",Vector2.ONE*blink)
	cat.coat.set_shader_parameter("head_axes",cat.global_basis*head)
	cat.coat.set_shader_parameter("gaze",Vector2(.08*sin(t*.71),-.38+.082*sin(t*1.12)))
	cat.coat.set_shader_parameter("alertness",.70+.017*sin(t*.97))
	cat.coat.set_shader_parameter("pupil",1.03+.012*sin(t*1.17))
	var center:=Vector3(0,.17+breath,-.143)
	var facing:=Basis(Vector3.RIGHT,-.074)
	cat.pendant.body.transform=Transform3D(facing.scaled(Vector3.ONE*cat.pendant.SIZE),center)
	cat.bone("Finder",center,facing*Basis(Vector3.RIGHT,-cat.pendant.REST))
	cat.preview.attach_case(cat)
