extends RefCounted
## The two arrivals share the same curl. The spine unwinds against planted
## haunches, then the forepaws take weight and the hindquarters follow.
const STREET := 5.55
const SEAT := .47
const DURATION := 5.05
const TURN := Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)
var cat
var rig:Skeleton3D
var t:=0.
var floor_y:=0.
var blend:=0.
var stadium:=false

func _init(actor):
	cat=actor
	rig=cat.preview.rig

func play(g,dt:float):
	stadium=g.phase=="arena_wake"
	t=g.t-(SEAT if stadium else STREET)
	blend=1.-smoothstep(3.50,4.24,t)
	floor_y=g.place.spawn.y-g.player.position.y+.00042
	cat.pose(dt,0.,-1.,"",_pose if blend>0. else Callable())
	g.player.orbit(dt)

func _rest(key:String)->Vector3:
	return TURN*rig.get_bone_global_rest(rig.find_bone(key)).origin

func _place(key:String,at:Vector3,rotation:Basis):
	var i:=rig.find_bone(key)
	var tr:=Transform3D(TURN.transposed()*rotation*TURN*rig.get_bone_global_rest(i).basis,
			TURN.transposed()*(at+Vector3.UP*floor_y))
	if blend<1.:
		var idle:Transform3D=cat.preview._output[i]
		tr=idle.interpolate_with(tr,blend)
	rig.set_bone_global_pose(i,tr)

func _pose():
	floor_y=lerpf(cat.surface_level,floor_y,blend)
	var breath:=.0026*sin(3.4*t-.6)
	var look:=smoothstep(.77,1.68,t)
	var turn:=smoothstep(1.11,2.52,t)
	var stretch:=smoothstep(1.34,2.19,t)*(1.-smoothstep(2.23,3.16,t))
	var push:=smoothstep(2.19,3.18,t)
	var rise:=smoothstep(2.64,3.57,t)
	var curl:=1.-turn
	var hip:=Vector3(-.029*curl,lerpf(.104,.245,rise),.141-.045*curl+.005*stretch)
	var chest_y:=lerpf(.110+breath+.025*look-.009*stretch,.235+breath,push)
	var start:=-1.32*curl
	var finish:=1.48*curl
	var back:=Basis(Vector3.UP,start)*Basis(Vector3.BACK,-.24*curl)
	_place("Hip",hip,back)
	var chest:=hip
	var chest_rot:=Basis.IDENTITY
	# Arc length is measured on the fitted rig. Integrate the tangent at
	# each segment midpoint, so partially straight poses keep a round back.
	for key:String in ["Spine_1","Spine_2","Spine_3","Spine_4","Spine_5","Spine_6","Spine_7","Spine_8","chest_01","chest_02"]:
		var rel:=_rest("Hip").z-_rest(key).z
		var u:=rel/.24563
		var yaw:=lerpf(start,finish,u)
		var half:=(yaw-start)*.5
		var chord:=rel*(sin(half)/half if absf(half)>.0001 else 1.)
		var h:=lerpf(hip.y,chest_y,u)+(.006*curl-.005*stretch+.003)*sin(PI*u)
		var at:=hip+Basis(Vector3.UP,start+half)*Vector3.FORWARD*chord
		at.y=h
		var tilt:=atan2(chest_y-hip.y,.24563)
		var rot:=Basis.from_euler(Vector3(tilt,yaw,lerpf(-.24,.15,u)*curl))
		_place(key,at,rot)
		if key=="chest_02":
			chest=at
			chest_rot=rot
	_head(chest,chest_rot,look,turn,stretch,push)
	for s in [-1.,1.]:
		_fore(s,chest,chest_rot,turn,stretch,push)
		_hind(s,hip,back,turn,rise)
	_tail(hip,back,rise)
	cat.body_shadow.scale=Vector3(1.+.70*curl,1.,1.-.12*curl)
	cat.body_shadow.position=Vector3(-.034*curl,floor_y+.002,.0)
	for leg in cat.legs:
		var key:String=("fingerbase_l" if leg.side<0. else "fingerbase_r") if leg.front else ("Left_ToeBase" if leg.side<0. else "Right_ToeBase")
		var pad:=TURN*rig.get_bone_global_pose(rig.find_bone(key)).origin
		var contact:float=1.-smoothstep(.017,.041,pad.y-floor_y)
		pad.y=floor_y+.002
		leg.patch.position=pad.lerp(leg.patch.position,1.-blend)
		leg.patch.scale=Vector3.ONE*(1.+.48*blend)
		leg.patch.material_override.set_shader_parameter("opacity",.55*contact)

func _head(chest:Vector3,rot:Basis,look:float,turn:float,stretch:float,push:float):
	var cock:=sin(PI*look)
	var tuck:=1.-look
	var base:=chest+rot*(_rest("neck_01")-_rest("chest_02"))
	var yaw:=1.48*(1.-turn)+.60*tuck+.16*cock
	var pitch:=-.99*tuck+.30*look-.52*stretch-.30*push
	var nape:=Basis.from_euler(Vector3(pitch,yaw,-.08*tuck))
	var neck:=base+nape*(_rest("neck_02")-_rest("neck_01"))
	_place("neck_01",base,nape)
	_place("neck_02",neck,nape)
	var head:=neck+nape*(_rest("head")-_rest("neck_02"))
	var scan:=sin(PI*smoothstep(2.69,4.26,t))
	var face:=Basis.from_euler(Vector3(-.161*tuck+.08*look-.30*stretch-.08*push+.11*scan,
		yaw+.20*tuck+.18*cock+(.36 if stadium else -.23)*scan,-.23*tuck+.14*cock-.08*scan))
	_place("head",head,face)
	for s in [-1.,1.]:
		var name_:="ear_01_l_JNT" if s<0. else "ear_01_r_JNT"
		var flick:=sin(PI*smoothstep(.22+s*.11,.55+s*.11,t))
		var ear:=Vector3(.08-.29*flick,-s*(.12+.20*tuck+.3*flick),-s*(.14*tuck+.08*flick))
		_place(name_,head+face*(_rest(name_)-_rest("head")),face*Basis.from_euler(ear))
	var closed:=1.-smoothstep(.41,.97,t)+.81*sin(PI*smoothstep(1.07,1.38,t))
	var eyes:Vector2=cat.coat.get_shader_parameter("blink")
	cat.coat.set_shader_parameter("blink",eyes.lerp(Vector2.ONE*closed,blend))
	cat.coat.set_shader_parameter("gaze",Vector2(-.32*scan,.36+.21*look))

# Place a two-link chain from the actual fitted bone lengths.
func _pair(a:String,b:String,c:String,at:Vector3,end:Vector3,frame:Basis,pole:Vector3):
	var first:=_rest(b)-_rest(a)
	var second:=_rest(c)-_rest(b)
	var axis:=(end-at).normalized()
	var along:=(first.length_squared()-second.length_squared()+at.distance_squared_to(end))/(2.*maxf(.001,at.distance_to(end)))
	var center:=at+axis*along
	var radius:=sqrt(maxf(.0,first.length_squared()-along*along))
	var middle:=center+(frame*pole).slide(axis).normalized()*radius
	# The elbow can swivel outward but must not dip through the support.
	if middle.y<.032 and absf(axis.y)<.999:
		var up:=Vector3.UP.slide(axis).normalized()
		var side:=up.cross(axis)
		var h:=minf(radius,(.032-center.y)/up.y)
		middle=center+up*h+side*signf((frame*pole).dot(side))*sqrt(maxf(.0,radius*radius-h*h))
	_aim(a,at,frame,first,middle-at)
	_aim(b,middle,frame,second,end-middle)

func _aim(key:String,at:Vector3,frame:Basis,rest:Vector3,dir:Vector3):
	_place(key,at,Basis(Quaternion((frame*rest).normalized(),dir.normalized()))*frame)

func _fore(s:float,chest:Vector3,rot:Basis,turn:float,stretch:float,push:float):
	var side:="_l" if s<0. else "_r"
	var blade:="clavicle"+side
	var arm:="shoulder"+side
	var wrist:="wrist"+side
	var clavicle:=chest+rot*(_rest(blade)-_rest("chest_02"))
	var shoulder:=chest+rot*Vector3(s*(.036+.009*(1.-push)),lerpf(-.040,-.065,push),-.031-.009*stretch)
	_aim(blade,clavicle,rot,_rest(arm)-_rest(blade),shoulder-clavicle)
	var step:=smoothstep(1.22+s*.19,2.18+s*.19,t)
	var forward:=Basis(Vector3.UP,1.48*(1.-turn))
	var flat:=Basis(Vector3.UP,1.48*(1.-turn)+(.59+.22*s)*(1.-step))
	var at:=shoulder+forward*Vector3(-s*.010,0.,-.037-(.023 if stadium else .041)*stretch)
	at.y=lerpf(.030,.039,push)+.013*sin(PI*step)
	at=at.lerp(Vector3(s*.046,.039,-.126+s*.011),smoothstep(2.32+s*.10,3.09+s*.10,t))
	if stadium:
		# Stop on the gently raised front edge of the moulded seat.
		at.z=maxf(-.161,at.z)
		at.y+=.027*pow(maxf(.0,.051-at.z)/.257,4.)
	_pair(arm,"elbow"+side,wrist,shoulder,at,rot,Vector3(s*.21,0.,1.))
	var pad:=forward.slerp(flat,.52)*Basis(Vector3.RIGHT,.61*(1.-push))
	_place(wrist,at,pad)
	var hand:=at+pad*(_rest("hand"+side)-_rest(wrist))
	_place("hand"+side,hand,flat)
	_place("fingerbase"+side,hand+flat*(_rest("fingerbase"+side)-_rest("hand"+side)),flat)

func _hind(s:float,hip:Vector3,rot:Basis,turn:float,rise:float):
	var side:="Left_" if s<0. else "Right_"
	var thigh:=hip+rot*(_rest(side+"Thigh")-_rest("Hip"))
	var flat:=Basis(Vector3.UP,-.83*(1.-turn))
	var ankle:=hip+Basis(Vector3.UP,-1.32*(1.-turn))*Vector3(.050*s-.010*(1.-turn),0.,.040-.018*(1.-turn))
	ankle.y=.030
	ankle=ankle.lerp(Vector3(.050*s,.056,.174-.016*s),rise)
	_pair(side+"Thigh",side+"Knee",side+"Ankle",thigh,ankle,rot,Vector3(.17*s,0.,-1.))
	var heel:=flat*Basis(Vector3.RIGHT,.48*(1.-rise))
	_place(side+"Ankle",ankle,heel)
	_place(side+"ToeBase",ankle+heel*(_rest(side+"ToeBase")-_rest(side+"Ankle")),flat)

func _tail(hip:Vector3,rot:Basis,rise:float):
	var at:=hip+rot*(_rest("Tail_1")-_rest("Hip"))
	for i in 17:
		var u:=float(i)/16.
		var release:=smoothstep(1.02+.47*u,2.66+.48*u,t)
		var yaw:=lerpf(-.953-2.88*u+.07*sin(3.9*t)*u*u,-.24,release)
		var down:=.94*(1.-smoothstep(.08,.52,u))
		var height:=lerpf(-down,-.20+.40*u,release)
		height=lerpf(height,.32+1.23*smoothstep(0.,.68,u)+.8*smoothstep(.61,1.,u),rise)
		height+=.14*smoothstep(.71,.95,u)*(1.-release)
		var frame:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-height)
		_place("Tail_"+str(i+1),at,frame)
		at+=frame.z*.02028
		at.y=maxf(.015,at.y)

func camera(g):
	var p=g.player
	var rise:=smoothstep(.58,2.77,t)
	var home:=smoothstep(3.12,DURATION-.06,t)
	var from:=Vector3(-.554,.286,.039).lerp(Vector3(-.865,.318,-.270),rise)
	var at:=Vector3(-.047,.062,-.002).lerp(Vector3(0.,.179,-.05),rise)
	if stadium:
		from+=Vector3(-.005,.047,-.034)
	else:
		from+=Vector3(-.026,.006,.052)
	var angle:Basis=p.hero.global_basis
	var eye:Vector3=p.position+angle*from
	var target:Vector3=p.position+angle*at
	var lens:=lerpf(36.,40.,rise)
	if not stadium and t<0.:
		var reveal:=1.-pow(1.-smoothstep(1.63,STREET,g.t),1.55)
		var origin:Vector3=g.place.wide_from.lerp(eye,reveal)
		origin.y+=.86*sin(PI*reveal)
		# Pass on the theatre side of the couple crossing the square.
		origin.z-=1.95*smoothstep(2.4,4.14,g.t)*(1.-smoothstep(4.14,5.24,g.t))
		var theatre:Vector3=(g.place.wide_at-g.place.wide_from).normalized()
		var direction:=theatre.slerp((target-origin).normalized(),smoothstep(1.63,3.98,g.t))
		g._look(origin,origin+direction,lerpf(55.,lens,reveal))
		return
	if home>0.:
		# Swing around the cat, without a straight camera path through its body.
		var dest:Vector3=angle.transposed()*(p.view.global_position-p.position)
		var yaw:=lerp_angle(atan2(from.x,from.z),atan2(dest.x,dest.z),home)
		var radius:=lerpf(Vector2(from.x,from.z).length(),Vector2(dest.x,dest.z).length(),home)
		eye=p.position+angle*Vector3(radius*sin(yaw),lerpf(from.y,dest.y,home),radius*cos(yaw))
		target=target.lerp(p.arm.global_position,home)
		lens=lerpf(lens,p.view.fov,home)
	g._look(eye,target,lens)
