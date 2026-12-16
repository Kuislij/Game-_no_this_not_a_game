extends RefCounted
## Отдельная постановка болельщиков, которых кот видит вблизи.
## Угол сгиба голени, поворот корпуса и точки рук привязаны к часам матча.
const Terrace := preload("res://memory/arena/terrace.gd")
const Loom := preload("res://memory/arena/knit.gd")
const CAST := preload("res://memory/arena/bleachers/tailor.glb")
const WHISTLE := 2.35
const JERSEY := [2,4,0,3,5,1,2,4,0,1,3,5,2,3,1,0,3]
const RESPONSE := [0,2,1,3,0,2,1,2,0,3,1,2,3,0,1,3,0]
const HEIGHT := [.991,1.036,.947,1.077,.978,1.005]
const BUILD := [.892,1.046,.878,.991,1.044,1.]
const FRONT := [1,3,5,0,2,1,4,0,3,5,2,4,1,4,5,0,1]
const GESTURE := [3,0,2,0,3,2,2,0,3,0,2,3,2,0,2,1,3]
var library := {}
var individual: Array[ShaderMaterial] = []
var sleeves := {}
var pair := {}
var lower := ShaderMaterial.new()
var contact := ShaderMaterial.new()

func _init() -> void:
	var model := CAST.instantiate()
	for child in model.get_children():
		if child is MeshInstance3D:
			library[str(child.name)]=child.mesh
	model.free()
	contact.shader=preload("res://memory/arena/bleachers/contact.gdshader")
	lower.shader=preload("res://memory/arena/bleachers/lower.gdshader")
	lower.set_shader_parameter("hide_dr",preload("res://memory/arena/bleachers/hide_dr.jpg"))
	lower.set_shader_parameter("hide_n",preload("res://memory/arena/bleachers/hide_n.jpg"))
	lower.set_shader_parameter("twill_dr",preload("res://memory/arena/bleachers/twill_dr.jpg"))
	lower.set_shader_parameter("twill_n",preload("res://memory/arena/bleachers/twill_n.jpg"))

func cast(at:Vector3,id:int,pose:int) -> Vector2i:
	var seat := roundi(at.x/.6)
	if seat>=Terrace.FIRST_DETAIL and seat<=Terrace.LAST_DETAIL:
		var index := seat-Terrace.FIRST_DETAIL
		if at.y>.4:
			return Vector2i(JERSEY[index],RESPONSE[index])
		if at.y==0:
			return Vector2i(FRONT[index],GESTURE[index])
	if at.y< -1. and absi(seat)<=4:
		return Vector2i(3 if seat==-4 else id,pose if absi(seat)!=3 else (3 if seat>0 else 2))
	return Vector2i(-1,-1)

func dress(f,id:int,clothes:ShaderMaterial,legs:MeshInstance3D) -> void:
	var at:Vector3=f.pivot.position
	var seat:=roundi(at.x/.6)
	f.variant=id
	f.row=signi(roundi(at.y*2.))
	f.stall=seat
	f.starts_seated=f.row==0 and seat<=2
	if not sleeves.has(id):
		var sleeve:ShaderMaterial=clothes.duplicate()
		sleeve.set_shader_parameter("style",float(id))
		sleeve.set_shader_parameter("canvas_dr",preload("res://memory/arena/bleachers/twill_dr.jpg"))
		sleeve.set_shader_parameter("canvas_n",preload("res://memory/arena/bleachers/twill_n.jpg"))
		individual.append(sleeve)
		sleeves[id]=sleeve
	f.anim=sleeves[id]
	f.head.material_override=f.anim
	for i in [0,1,3,4]:
		f.arms[i].material_override=f.anim
	if f.starts_seated:
		f.anim=f.anim.duplicate()
		individual.append(f.anim)
	f.torso.material_override=f.anim
	var gesture:String=["Salute","Grasp","Applause","Fist"][f.activity]
	for k in [2,5]:
		f.arms[k].mesh=library[gesture]
		f.arms[k].material_override=sleeves[id]
	if f.row<0:
		if seat in [3,4]:
			pair[seat]=f
			f.arms[5 if seat==3 else 2].mesh=library["Salute"]
		# Keep the front pair's silhouettes and the open centre of the frame.
		f.pivot.position.z=-3.11+.019*cos(f.phase)
		return
	f.pivot.position.x=seat*.6+.016*sin(f.phase)
	if f.row>0:
		# Allow toes to overhang the chair while keeping both feet on the tread.
		f.pivot.position.z=Terrace.ROW_Z+.974+.012*sin(f.phase*.711)
		f.pivot.rotation.y=.122*sin(f.phase)
	else:
		f.pivot.position.z=Terrace.ROW_Z-(.367 if f.starts_seated else .391)
		f.pivot.rotation.y=.081*sin(f.phase)
	f.pivot.scale=Vector3(1.,1.,1.)*(.974+.028*sin(f.phase*4.))
	f.pivot.scale.y=1. if f.starts_seated else HEIGHT[id]+.018*cos(f.phase)
	f.pants=lower.duplicate() if f.starts_seated else lower
	legs.mesh=library["Tailor"+str(id)]
	legs.material_override=f.pants
	legs.extra_cull_margin=.482 if f.starts_seated else .012
	var shadow:=MeshInstance3D.new()
	shadow.mesh=library["Contact"+str(id)]
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.material_override=contact
	f.pivot.add_child(shadow)

func _joint(node:Node3D,a:Vector3,b:Vector3) -> void:
	var d:=b-a
	var rotation:=Basis(Quaternion(Vector3.UP,d.normalized()))
	rotation.y*=d.length()
	node.transform=Transform3D(rotation,a)

func _shoulder(f,side:float) -> Vector3:
	return f.torso.transform*Vector3(.186*side*BUILD[f.variant],1.393,.0)

func _bend(f,j:int,hand:Vector3,wrist_basis:Basis,embrace:=.0) -> void:
	var side:=j*2.-1.
	var shoulder:=_shoulder(f,side)
	var palm_center:=Vector3(0,.061,-.002) if f.scarf else Vector3(0,.082,.022)
	var wrist:=hand-wrist_basis*palm_center
	var line:=wrist-shoulder
	var dir:=line.normalized()
	var pole:=Vector3(.59*side,-.822,.331)
	if not f.scarf:
		# Keep the elbow pointing out through the horizontal. A pole opposite
		# the raised forearm can invert a fully bent elbow in a single frame.
		pole=Vector3(.79*side,-.69,.06).lerp(Vector3(.77*side,-.044,.48),smoothstep(-.19,.41,line.y))
	if embrace>0.:
		var under:=Vector3(.34,-.169,1.12)
		var over:=Vector3(.19,.603,.93)
		pole=pole.lerp(over if j==1 else under,embrace)
	var bend:=(pole-dir*pole.dot(dir)).normalized()
	var elbow:=shoulder+line*.516+bend*sqrt(maxf(.0019,.307*.307-line.length_squared()*.25))
	if not f.scarf and f.activity!=2:
		# The cuff leads the upraised hand. Limit flexion at the wrist.
		var forearm:=(wrist-elbow).normalized()
		var follow:=Quaternion.IDENTITY.slerp(Quaternion(wrist_basis.y,forearm),.70*smoothstep(-.018,.304,line.y))
		wrist_basis=Basis(follow)*wrist_basis
		wrist=hand-wrist_basis*palm_center
		line=wrist-shoulder
		dir=line.normalized()
		bend=(pole-dir*pole.dot(dir)).normalized()
		# Keep some bend in long salutes without stretching a sleeve.
		line=line.limit_length(.606)
		wrist=shoulder+line
		elbow=shoulder+line*.516+bend*sqrt(maxf(.0019,.307*.307-line.length_squared()*.25))
	_joint(f.arms[j*3],shoulder,elbow)
	_joint(f.arms[j*3+1],elbow,wrist)
	var glove:Node3D=f.arms[j*3+2]
	glove.transform=Transform3D(wrist_basis,wrist)
	if j==0:
		glove.basis.x*=-1.

func _scarf(f,t:float,cheer:float,pulse:float) -> void:
	var y:=lerpf(1.259,1.923,cheer)
	# Move away from the face before lifting. The elbows stay bent below
	# the grips even at full extension. Loose ends lag in knit.gdshader.
	var z:=lerpf(-.39,-.204,cheer)-.144*sin(PI*cheer)
	var sway:=.055*sin(t*.71)+.021*pulse
	var center:=Vector3(sway,y+.032*cos(t)+pulse*.056,z+.027*cos(t*.76))
	f.scarf.position=center
	f.scarf.rotation=Vector3(-.093+.11*sin(t*.414),.068*sin(t),(.061+.036*cheer)*sin(t*.88+f.phase))
	# Limit the whole scarf, never detach either glove from the knitted grip.
	# Compute the highest common centre allowed by both elbow circles.
	var ceiling:=INF
	for side:float in [-1.,1.]:
		var delta:Vector3=f.scarf.transform*Vector3(side*Loom.GRIP,-.061,.002)-_shoulder(f,side)
		var height:=sqrt(maxf(.0,.605*.605-delta.x*delta.x-delta.z*delta.z))
		ceiling=minf(ceiling,center.y+height-delta.y)
	# Blend into the restraint to avoid a hard stop when an elbow unfurls.
	var gap:=ceiling-center.y
	if gap<.034:
		center.y=minf(center.y,ceiling)-.0085*pow(maxf(.0,1.-absf(gap)/.034),2.)
		f.scarf.position=center
	for j in 2:
		var hand:Vector3=f.scarf.transform*Vector3((j*2.-1)*Loom.GRIP,.0,.0)
		_bend(f,j,hand,f.scarf.basis)

func _hands(f,t:float,cheer:float,pulse:float,seated:float,offset:Vector3,lean:float) -> void:
	# Each spectator accents a different beat with brief pauses between claps.
	var clap:=.0
	if f.activity==2:
		var beat:float=t*(1.76+.174*sin(f.phase))+.47*sin(.67*t+f.phase)
		var cadence:float=beat+.39*cheer*sin(.923*t)
		clap=smoothstep(.04,.93,.5+.5*cos(cadence))*(.75+.25*cos(.318*t+f.phase))
	for j in 2:
		var side:=j*2.-1.
		var target:=Vector3.ZERO
		var wrist:=Basis.IDENTITY
		if f.activity==2:
			# Fingers point up and forward, the palms face one another.
			var spread:float=.03515+clap*(.139+.058*cheer)
			var pitch:=.614-.2*cheer
			target=Vector3(side*spread,1.244+.228*cheer+.06*sin(t)+.112*pulse+(.002+.01*clap)*side,-.473+.059*cos(.41*t))
			wrist=Basis(Vector3.RIGHT,-pitch)*Basis(Vector3.BACK,side*(.246-.14*clap))*Basis(Vector3.UP,side*(PI*.5+.113*clap))
		else:
			var lift:=cheer if f.activity==0 or j==1 else .126+.105*cheer
			# One hand leads the other. The wrist clears the cheek on the way up.
			if j==0 and f.activity==0:
				lift-=.38*lift*(1.-lift)
			var wave:=sin(t+j+.726*f.phase)
			var low:=Vector3(side*(.077+.039*wave),1.035+.082*sin(t*.526+j),-.349)
			var high:=Vector3(side*(.221+.044*wave),1.844+.091*wave+.146*pulse,-.191-.046*cos(t*.5))
			if f.activity==3:
				low.y+=.159
				low.z-=.028
			target=low.lerp(high,lift)
			target+=Vector3(.093*side,.0,-.139)*sin(PI*lift)
			wrist=Basis(Vector3.RIGHT,-1.55*(1.-lift)-.095)*Basis(Vector3.UP,side*(.81+.257*wave))
		target+=offset
		target.y+=.087*seated
		# During the rise the shoulders move forward relative to the hip.
		target.z-=.49*sin(lean)
		_bend(f,j,target,wrist)

func _greeting(f,clock:float,look:float) -> void:
	# A brief glance down the aisle as the cat approaches.
	f.head.rotation=f.head.rotation.lerp(Vector3(-.413,1.18,.042*cos(clock*2.7)),look)
	var glove:Node3D=f.arms[2]
	var base:=glove.basis
	base.x*=-1.
	var hand:=glove.position+base*Vector3(0,.082,.022)
	var turn:=Basis(Vector3.UP,1.18)*Basis(Vector3.RIGHT,-.55+.41*sin(11.*clock))
	var salute:=Vector3(-.226,1.064+.046*sin(8.7*clock),-.163+.05*cos(11.*clock))
	_bend(f,0,hand.lerp(salute,look),base.slerp(turn,look))

func embrace(clock:float,after:float) -> void:
	if after<9.3 or after>15.5 or pair.size()!=2: return
	# Both neighbours have already posed. Targets are in the opposite jacket's
	# space so the supporting palm follows the shoulder through a shared rock.
	for seat:int in [3,4]:
		var f=pair[seat]
		var neighbour=pair[7-seat]
		var high:=seat==3
		var j:=1 if high else 0
		var side:=1. if high else -1.
		var t:=after-(9.91 if high else 10.214)
		var hug:=smoothstep(.0,.673,t)*(1.-smoothstep(3.427,4.31,t))
		if hug<.001: continue
		var glove:Node3D=f.arms[3*j+2]
		var basis:=glove.basis
		basis.x*=side
		var hand:=glove.position+basis*Vector3(0,.082,.022)
		var reach:=Vector3(.026,1.366,.197) if high else Vector3(.014,1.119,.157)
		if high: reach.z+=.037*pow(.5+.5*sin(clock*13.),2.)
		var target:Vector3=neighbour.pivot.transform*(neighbour.torso.transform*reach)
		target=f.pivot.transform.affine_inverse()*target
		var pass_over:=4.*hug*(1.-hug)
		var arc:=Vector3(0,.236 if high else -.069,.223)*pass_over
		var goal:=Basis(Vector3.FORWARD,side*(1.912 if high else 1.459))
		_bend(f,j,hand.lerp(target,hug)+arc,basis.slerp(goal,hug),hug)

func act(f,clock:float,after:float,aisle_x:float=-10.) -> void:
	var phase:float=f.phase
	var t:=clock*(3.28+phase*.195)+phase
	var beat:=after-WHISTLE
	var start:=.041+absf(f.stall)*.038+.091*sin(phase)
	if f.scarf:
		if f.row<0:
			start=-.481 if f.stall<0 else .108
		elif f.stall==-2:
			start=-.298
	var length:=.586+.057*cos(phase*2.)
	if not f.scarf and f.activity!=2:length+=.241 if f.starts_seated else .128
	var cheer:=smoothstep(start,start+length,beat)
	var reaction:=smoothstep(start+.089,start+.421,beat)*(1.-smoothstep(start+.502,start+1.123,beat))
	# A second smaller surge follows the players reaching one another.
	var echo:=after-9.78-.176*sin(phase)
	var pulse:=reaction+.83*smoothstep(.15,.934,echo)*(1.-smoothstep(1.013,1.836,echo))
	var seated:=0.
	var lean:=0.
	if f.starts_seated:
		var delay:=.098+.091*sin(phase)+.029*absi(f.stall)
		var rise:=smoothstep(delay,delay+.614+.073*cos(phase),beat)
		seated=1.-rise
		lean=.222*seated+.36*sin(PI*rise)
		cheer*=rise
		f.pants.set_shader_parameter("angle",seated*1.382)
		f.anim.set_shader_parameter("seated",seated)
	var weight:=sin(.537*t+.6*phase)
	var rock:=.031*weight
	var bounce:=.006*sin(t)+.023*pulse
	var face_neighbour:=0.
	if f.row<0 and f.stall in [3,4]:
		var sign_x:=1. if f.stall==3 else -1.
		var time:=after-(9.49 if f.stall==3 else 9.79)
		var turn:=smoothstep(.0,.537,time)*(1.-smoothstep(2.747,3.669,time))
		var join:=smoothstep(.32,1.212,time)*(1.-smoothstep(3.561,4.806,time))
		face_neighbour=-sign_x*turn
		rock+=join*(-.153*sign_x+.06*sin(clock*4.85))
		bounce+=.016*join*sin(clock*7.7)
	var hip:=Vector3(.0,.895,.0)
	var bend:=1.382*seated
	var offset:=Vector3(.014*weight,bounce+.414*(cos(bend)-1.),.414*sin(bend))
	f.torso.rotation=Vector3(-lean-.036*cos(t*.4),.072*sin(t*.42+phase)+.263*face_neighbour,rock)
	f.torso.scale.z=1.+.014*sin(t*.614)
	f.torso.position=hip+offset-f.torso.basis*hip
	f.head.position=f.torso.transform*Vector3(.0,1.457,.0)
	f.head.rotation=Vector3(-.136+.05*sin(t*.7)+.143*cheer, .214*sin(.517*t)+.126*sin(.136*t),.05*cos(.47*t)+rock)
	# Look up at the board ahead of the lift, then track the players.
	var read_board:=smoothstep(-.25,.04,beat-start)*(1.-smoothstep(.47,1.48,beat-start))
	f.head.rotation.y+=face_neighbour*1.126+.147*read_board
	f.head.rotation.x+=.172*read_board-.107*reaction
	if f.scarf:
		_scarf(f,t,cheer,pulse)
	else:
		_hands(f,t,cheer,pulse,seated,offset,lean)
		if f.row==0 and f.stall==1 and after<.0:
			var look:=smoothstep(-5.3,-4.29,aisle_x)*(1.-smoothstep(-2.87,-1.69,aisle_x))
			if look>.0: _greeting(f,clock,look)
