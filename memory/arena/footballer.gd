extends Node3D
## HM08 and the two Actions share a bind pose. All IK targets are in rig space
## (+Z forward). The field uses -Z forward and converts at the scene boundary.
enum Kit { HOME, AWAY, HOME_KEEPER, AWAY_KEEPER, OFFICIAL }
enum Action { RUN, OPEN, ARMS_UP, FIST, CLAP, EMBRACE, CALL, TIRED, WAIVE, DIVE, HOLD }

const FLIP := Basis(Vector3.UP,PI)
const CLIPS := preload("res://memory/arena/squad/Stride.glb")
const SIDES := [".L",".R"]
const FABRIC := preload("res://memory/arena/squad/dress.gd")

var kit:int
var actor:int
var phase:float
var skeleton:Skeleton3D
var suit:MeshInstance3D
var rest:Dictionary={}
var ids:Dictionary={}
var stride:=2.5
var stature:=1.
var focus:=0.
var press:=0.
var tier:=0
var ceremony:=false
var hold:=Vector2.ZERO
var to_stop:=INF
var finish_pose:=Transform3D.IDENTITY
var post_pose:=Transform3D.IDENTITY
var runway:=1.
var support:=1.
var rig:Node3D
var run:Animation
var idle:Animation
var tracks:PackedInt32Array
var keys:PackedInt32Array
var soles: Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]

func dress(style:int,number:int,wardrobe:Dictionary,model:="Hero0",variant:=0) -> void:
	kit=style
	actor=number
	tier=2 if model.begins_with("Far") else (1 if model.begins_with("Mid") else 0)
	phase=fposmod(actor*2.35+kit*.314,TAU)
	stature=.983+.041*cos(phase)
	if style in [Kit.HOME_KEEPER,Kit.AWAY_KEEPER]: stature=1.054
	if number==33: stature=1.
	if not wardrobe.has(model):
		wardrobe[model]=load("res://memory/arena/squad/"+model+".glb")
	rig=wardrobe[model].instantiate()
	add_child(rig)
	rig.basis=FLIP.scaled(Vector3.ONE*stature)
	skeleton=rig.get_node("Athlete/Skeleton3D")
	suit=skeleton.get_node("Strip")
	suit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	suit.extra_cull_margin=.58
	FABRIC.apply(suit,kit,actor,variant)
	if not wardrobe.has("Run"):
		var lib:=CLIPS.instantiate()
		var anim:=lib.get_node("AnimationPlayer") as AnimationPlayer
		wardrobe.Run=anim.get_animation("Run")
		wardrobe.Idle=anim.get_animation("Idle")
		lib.free()
		for i in skeleton.get_bone_count():
			var label:=skeleton.get_bone_name(i)
			ids[label]=i
			rest[label]=skeleton.get_bone_global_rest(i)
		wardrobe.ids=ids
		wardrobe.rest=rest
	ids=wardrobe.ids
	rest=wardrobe.rest
	run=wardrobe.Run
	idle=wardrobe.Idle
	for i in range(1,run.get_track_count()):
		var bone:=run.track_get_path(i).get_subname(0)
		if tier>0 and (bone.begins_with("finger") or i>=56):continue
		keys.append(ids[bone])
		tracks.append(i)

func _origin(key:String) -> Vector3:
	return rest[key].origin

func _at(key:String) -> Vector3:
	return skeleton.get_bone_global_pose(ids[key]).origin

func _delta(key:String) -> Basis:
	return (skeleton.get_bone_global_pose(ids[key]).basis*rest[key].basis.transposed()).orthonormalized()

func _rotate(key:String,delta:Basis) -> void:
	skeleton.set_bone_global_pose(ids[key],Transform3D(delta*rest[key].basis,_at(key)))

func _joint_point(a:Vector3,c:Vector3,hint:Vector3,upper:float,lower:float) -> Vector3:
	var d:=c-a
	var span:=maxf(.001,d.length())
	var axis:=d/span
	var reach:=(upper*upper-lower*lower+span*span)/(span*2.)
	var sideways:=(hint-axis*hint.dot(axis)).normalized()
	return a+axis*reach+sideways*sqrt(maxf(.00001,upper*upper-reach*reach))

func _frame(along:Vector3,hint:Vector3) -> Basis:
	var z:=along.normalized()
	var x:=hint.cross(z).normalized()
	return Basis(x,z.cross(x),z)

func _sample(t:float,cycle:float,mix_in:float) -> void:
	var a:=fposmod(t+phase,idle.length)
	var b:=cycle*run.length
	skeleton.set_bone_pose_position(0,idle.position_track_interpolate(0,a).lerp(run.position_track_interpolate(0,b),mix_in))
	for j in keys.size():
		var track:=tracks[j]
		var q:=idle.rotation_track_interpolate(track,a)
		if mix_in>0.:
			q=q.slerp(run.rotation_track_interpolate(track,b),mix_in)
		skeleton.set_bone_pose_rotation(keys[j],q)
	for tag in SIDES:
		skeleton.set_bone_pose_rotation(ids["clavicle"+tag],skeleton.get_bone_rest(ids["clavicle"+tag]).basis.get_rotation_quaternion())

# Predict the final footprint in the moving rig, including a change of yaw.
# This is a per-sample hint. Ceremony poses and arbitrary replay seeks do not
# depend on what was rendered on the preceding frame.
func brake(seconds:float, destination:Vector3, heading:float, course:Vector3) -> void:
	to_stop=seconds
	if seconds<=0. or tier>=2:return
	var zone:=clampf(stride*.392,.358,.878)
	var remaining:=destination-position
	runway=sqrt(remaining.length()/zone)
	if runway>=1.:return
	# Roll off the penultimate planted boot first. Choose it from the
	# incoming gait, independently of frame rate and of the final yaw.
	var phase_at_plant:=fposmod((course.length()-.624*zone)/stride+.11*cos(phase)+1.,1.)
	support=1. if phase_at_plant<.303 or phase_at_plant>.803 else -1.
	var yaw:=Basis(Vector3.UP,heading)
	var bearing:=Basis(Vector3.UP,atan2(-course.x,-course.z))
	var rig_space:=(basis*rig.basis).inverse()
	var post:=remaining-course.normalized()*(.395*zone)
	finish_pose=Transform3D(rig_space*yaw*rig.basis,rig_space*remaining)
	post_pose=Transform3D(rig_space*bearing.slerp(yaw,.28)*rig.basis,rig_space*post)

func _leg(side:float,tag:String,p:float,move:float,hop:float) -> void:
	var hip:="upperleg01"+tag
	var shin:="lowerleg01"+tag
	var shoe:="foot"+tag
	var a:=_at(hip)
	var u:=_origin(shin)-_origin(hip)
	var l:=_origin(shoe)-_origin(shin)
	var b:=_at(shoe)
	var roll:=_delta(shoe)
	var active:=smoothstep(.0,.94,move)
	var step_size:=stride/stature
	var trot:=smoothstep(1.48,2.52,step_size)
	var end:=lerpf(.46,.37-.056*smoothstep(2.26,3.24,step_size),trot)
	var pitch:=roll.get_euler().x
	var fixed:=Vector3(.158*side,_origin(shoe).y,-side*.058)
	if trot<1. and p>end-.049:
		# Walking uses a longer double-support phase than the running Action.
		# The toe releases first, advances clear of the turf and lands on the heel.
		var swing:=maxf(.0,(p-end)/(1.-end))
		var walk_pitch:=.231+.267*sin(swing*TAU)-.287*smoothstep(.35,1.,swing)
		var h:=_origin(shoe).y
		var pivot:=.178 if walk_pitch>0. else -.052
		var rise:=sin(PI*swing)
		var clearance:=h*cos(walk_pitch)+pivot*sin(walk_pitch)+.096*pow(maxf(.0,rise),1.21)
		var walking_z:=step_size*(.185-.09*trot-p+smoothstep(.0,1.,swing))+pivot*(1.-cos(walk_pitch))+h*sin(walk_pitch)
		b=Vector3(side*(.081+.037*rise),clearance,walking_z).lerp(b,trot)
		roll=Basis.from_euler(Vector3(walk_pitch,.064*side,0.)).slerp(roll,trot)
	# Roll from heel to studs. Remove the displacement travelled by the
	# root while this boot is planted, in metres rather than animation time.
	if p<=end or p>.91:
		var s:=p-1. if p>.91 else p
		pitch=lerpf(-.056*(1.-smoothstep(.0,.09,s))+.231*smoothstep(end-.132,end,s),pitch,trot)
		var pivot:=.178 if pitch>0. else -.052
		var h:=_origin(shoe).y
		var contact:=h*cos(pitch)+pivot*sin(pitch)
		var z:=step_size*(.185-.09*trot-s)+pivot*(1.-cos(pitch))+h*sin(pitch)
		var opacity:=smoothstep(.91,1.,p) if p>.91 else 1.-smoothstep(end-.049,end,p)
		b=b.lerp(Vector3(side*.081,contact,z),opacity)
		roll=roll.slerp(Basis.from_euler(Vector3(pitch,.064*side,0.)),opacity)
	# The sole must clear the turf when the clip rolls off the toe. Test
	# against the rotated sole, not the height of the animated ankle.
	var release:=end-lerpf(.016,.064,trot)
	var air:=smoothstep(release,release+.14,p)*(1.-smoothstep(.74,.942,p))
	var clearance_floor:=lerpf(.034,.059,trot)*air*active
	var stance:=Basis(Vector3.UP,.115*side)
	if runway<1.:
		# Plant one boot on the approach, step onto the leading foot, then
		# draw up the other leg. Both anchors are fixed in the world.
		var post:=side==support
		var place:=1.-smoothstep(.793,1.,runway) if post else 1.-smoothstep(.394,.795,runway)
		var destination:=finish_pose*fixed
		var target_roll:=finish_pose.basis*stance
		clearance_floor=(clearance_floor+.193*place)*(1.-place)
		if post:
			var draw_up:=1.-smoothstep(.0,.387,runway)
			destination=(post_pose*Vector3(.108*side,fixed.y,.0)).lerp(destination,draw_up)
			target_roll=(post_pose.basis*stance).slerp(target_roll,draw_up)
			clearance_floor+=.196*draw_up*(1.-draw_up)
		b=b.lerp(destination,place)
		roll=roll.slerp(target_roll,place)
	else:
		b=fixed.lerp(b,active)
		roll=stance.slerp(roll,active)
	var lowest:=minf((roll*Vector3(0,-.09853,-.052)).y,(roll*Vector3(0,-.09853,.178)).y)
	b.y=maxf(-lowest+clearance_floor,b.y)+hop
	var k:=_joint_point(a,b,Vector3(side*.14,0,1),u.length(),l.length())
	_rotate(hip,Basis(Quaternion(u.normalized(),(k-a).normalized())))
	_rotate(shin,Basis(Quaternion(l.normalized(),(b-k).normalized())))
	_rotate(shoe,roll)
	soles[0 if side>0. else 1]=rig.basis*(_at(shoe)+roll*Vector3(0,-.09853,.061))

# The two arm segments share the twist with the ulna. Turn the radius
# progressively into the hand frame before posing the fingers.
func _reach(j:int,target:Vector3,pole:Vector3,direction:Vector3,index_up:Vector3,curl:float,weight:float) -> void:
	if weight<=0.:return
	var tag:String=SIDES[j]
	var arm:="upperarm01"+tag
	var fore:="lowerarm01"+tag
	var hand:="wrist"+tag
	var a:=_at(arm)
	var upper:=_origin(fore)-_origin(arm)
	var lower:=_origin(hand)-_origin(fore)
	var d:=_at(hand).lerp(target,weight)-a
	var b:=a+d.limit_length(upper.length()+lower.length()-.001)
	var elbow:=_joint_point(a,b,(_at(fore)-a).normalized().lerp(pole,weight),upper.length(),lower.length())
	var bend:=elbow-a
	var lift:=b-elbow
	var ru:=_frame(bend,lift)*_frame(upper,lower).transposed()
	var rf:=_frame(lift,bend)*_frame(lower,upper).transposed()
	var palm:=_origin("finger3-1"+tag)-_origin(hand)
	var width:=_origin("finger2-1"+tag)-_origin("finger5-1"+tag)
	# Limit wrist extension, especially during the transition from a
	# running arm swing to a shoulder touch.
	var along_arm:=lift.normalized()
	var aim:=direction.normalized()
	var deviation:=along_arm.angle_to(aim)
	if deviation>.665:aim=along_arm.slerp(aim,.665/deviation)
	var hand_frame:=_frame(aim,index_up)*_frame(palm,width).transposed()
	var rh:=_delta(hand).slerp(hand_frame,weight)
	# Limit the interpolated wrist too. A blend between the downward idle
	# palm and the raised palm can otherwise pass through full extension.
	var axis_now:=(rh*palm).normalized()
	var angle_now:=axis_now.angle_to(along_arm)
	var limit:=.41+.255*smoothstep(.72,1.,weight)
	if angle_now>limit:
		var bent:=along_arm.slerp(axis_now,limit/angle_now)
		rh=Basis(Quaternion(axis_now,bent))*rh
	_rotate(arm,ru)
	_rotate(fore,rf)
	var ulna:="lowerarm02"+tag
	var along:=_origin(hand)-_origin(ulna)
	var twist:=Basis(Quaternion((rh*along).normalized(),(rf*along).normalized()))*rh
	_rotate(ulna,rf.slerp(twist,.73))
	_rotate(hand,rh)
	if tier!=0:return
	var side:=1.-j*2.
	var forward:=(rh*palm).normalized()
	var inside:=forward.cross(rh*width).normalized()*side
	var across:=inside.cross(forward)*side
	var flex:=lerpf(.29,curl,weight)
	for f in range(1,6):
		for k in range(1,4):
			var label:="finger%d-%d%s"%[f,k,tag]
			var axis:Vector3=rh*rest[label].basis.y
			var to:Vector3
			if f==1:
				to=forward*(.65+.16*k)+inside*(.89-.24*k)-across*(.32*k-.37)
			else:
				var angle:float=[.88,2.06,3.21][k-1]*flex*(.94+.05*(f-2))
				to=forward*cos(angle)+inside*sin(angle)+across*(3.28-f)*.078*(1.-flex)
			_rotate(label,Basis(Quaternion(axis.normalized(),to.normalized()))*rh)

func _cheer(j:int,t:float,action:int,weight:float) -> void:
	var side:=1.-2.*j
	var tag:String=SIDES[j]
	var beat:=sin(t*(5.32+.34*cos(phase))+phase+side*.54)
	var pump:=.5+.5*beat
	var target:=Vector3(.32*side,.36+.084*beat,.207)
	var forward:=Vector3(.36*side,1.,.04)
	var index_up:=Vector3(-.26*side,0.,.9)
	var pole:=Vector3(.41*side,-.51,-.85)
	var grip:=.18
	var shrug:=.34
	match action:
		Action.FIST:
			if j==(actor%2):
				target=Vector3(.124*side,.238+.213*pump,.248-.144*pump)
				forward=Vector3(-.28*side,.9,.09)
				grip=.91
			else:
				target=Vector3(.109*side,-.274+.135*pump,.338)
				forward=Vector3(-.32*side,.065,.63)
				index_up=Vector3.UP
				shrug=.065
				grip=.79
		Action.EMBRACE, Action.OPEN:
			target=Vector3(.411*side,.058+.139*beat,.215)
			forward=Vector3(.84*side,.33+.38*beat,.34)
			index_up=Vector3(0,1,.28)
			shrug=.207
		Action.CLAP:
			var separation:=.044+.177*pow(.5+.5*cos(t*12.23+phase),1.2)
			target=Vector3((separation-.188)*side,.044+.098*beat-(.109 if ceremony else 0.),.377)
			forward=Vector3(-.207*side,.809,.55)
			index_up=Vector3(0,.66,-1.)
			pole=Vector3(.69*side,-1.,-.284)
			shrug=.103
		Action.WAIVE:
			target=Vector3(side*(.239+.134*beat),.363,.247)
			forward=Vector3(side*.78*beat,1.,.122)
		Action.CALL:
			shrug=.048
			if j==0:
				target=Vector3(-.121,.103,.21)
				forward=Vector3(-.64,.654,-.08)
				grip=.69
				pole=Vector3(.72*side,-.99,.23)
			else:
				target=Vector3(side*.44,.06,.24)
				forward=target
	if kit==Kit.HOME and ceremony:
		if actor==5 and j==0 or actor==17 and j==1:
			target=Vector3(side*.019,.313+.124*pump,.203)
			forward=Vector3(side*.18,1.,.04)
			grip=.896
			pole=Vector3(.58*side,-.51,-.47)
		elif actor==7 and j==1:
			target=Vector3(-.007,.304+.13*pump,.163)
			forward=Vector3(.155,.91,.01)
		elif actor==11 and j==0:
			target=Vector3(.049,.188+.205*pump,.289-.148*pump)
			forward=Vector3(-.15,.85,.132)
			grip=.92
			shrug=.26
	elif kit==Kit.HOME and press>.001:
		if actor==11 and j==0 or actor==8 and j==1:
			target=target.lerp(Vector3(.17*side,.193+.229*pump,.232-.12*pump),press)
			forward=forward.lerp(Vector3(.084*side,1.,.05),press)
			grip=lerpf(grip,.84,press)
	# Settle both clavicles before teammates look up their contact points.
	# Switching abruptly at full reach used to snap a raised elbow down.
	var relax:=1.-smoothstep(.24,.982,hold[j])
	var shoulder:=_delta("spine01")*Basis(Vector3.BACK,side*shrug*weight*relax)
	_rotate("clavicle"+tag,shoulder)
	_reach(j,_at("upperarm01"+tag)+target,pole,forward,index_up,grip,weight)

func _face(t:float,joy:float,look:float) -> void:
	var delta:=_delta("head")
	# Hold the shout on the exhale, leave an uneven pause for breath.
	var breath:=.5+.5*sin(t*(2.18+.26*cos(phase))+phase)
	var cry:=smoothstep(.087,.82,breath)*(.83+.17*sin(8.7*t+phase))
	_rotate("jaw",delta*Basis(Vector3.RIGHT,joy*(.028+.145*cry)))
	for j in 2:
		var s:=1.-2.*j
		var tag:String=SIDES[j]
		_rotate("eye"+tag,delta*Basis.from_euler(Vector3(-.04*joy,look*.32,0)))
		_rotate("oris03"+tag,delta*Basis.from_euler(Vector3(.139*joy,0,.26*s*joy)))
		_rotate("levator05"+tag,delta*Basis(Vector3.BACK,.24*s*joy))
		_rotate("risorius03"+tag,delta*Basis(Vector3.BACK,-.146*s*joy))

func pose(t:float,travel:float,speed:float,action:int,amount:float) -> void:
	var cycle:=fposmod(travel/stride+.11*cos(phase)+1.,1.)
	var moving:=smoothstep(.0,.68,speed)
	var mix_in:=moving*clampf(speed*.205+.163,.21,1.)
	if runway<1.:mix_in*=smoothstep(.14,.88,runway)
	_sample(t,cycle,mix_in)
	var joy:=amount if kit in [Kit.HOME,Kit.HOME_KEEPER] else 0.
	var heavy:=amount if action==Action.TIRED else 0.
	var wave:=sin(t*(5.18+.36*sin(phase))+phase)
	var pulse:=smoothstep(.12,1.,wave)
	var spring:=joy*(1.-moving)*(1.-press)*(.5+.5*cos(phase)) if action in [Action.FIST,Action.ARMS_UP,Action.WAIVE] else 0.
	if to_stop<.52:spring*=smoothstep(.032,.341,-to_stop)
	var hop:=.108*spring*pulse
	var brace:=smoothstep(.0,.37,runway)*(1.-smoothstep(.56,1.,runway))
	var center:=skeleton.get_bone_pose_position(0)
	center.y+=hop-.034*spring*maxf(0.,-wave)-.018*(1.-mix_in)-.029*press-.026*brace
	center.x+=.028*sin(2.4*t+phase)*joy+.024*focus*press
	skeleton.set_bone_pose_position(0,center)
	if tier<2:
		for j in 2:
			_leg(1.-2.*j,SIDES[j],fposmod(cycle+.5*j,1.),moving,hop)
	to_stop=INF
	runway=1.
	var bow:=.263*heavy-.094*joy+.049*wave*joy+.091*press+.076*brace
	var sway:=.068*joy*sin(2.48*t+phase)-.116*focus*press
	_rotate("spine02",_delta("spine02")*Basis.from_euler(Vector3(bow,focus*.263,sway)))
	var look:=focus*.63+.235*sin(t*1.95+phase)*joy
	_rotate("head",_delta("head")*Basis.from_euler(Vector3(.216*heavy-.142*joy+.068*wave*joy,look,-.62*sway)))
	if tier==0:_face(t,joy,look)
	if amount>.0 and action not in [Action.RUN,Action.TIRED]:
		for j in 2:
			if hold[j]>=1.:continue
			var drive:=1.-mix_in*(.51+.16*sin(phase+j))
			# Overhead gestures clear the shoulders even during the sprint.
			# Blending a raised wrist halfway with a running arm looks like a shrug.
			var fist:=action==Action.FIST and j==actor%2
			if ceremony or fist or action in [Action.ARMS_UP,Action.WAIVE]:drive=1.
			var delay:=.146*j if action==Action.ARMS_UP else .04*j
			_cheer(j,t,action,smoothstep(delay,.9+.1*j,amount)*drive)

# Target a patch on the lateral deltoid or the upper back of the other
# skinned player. Coordinates follow their actual shoulder, including recoil.
func shoulder(j:int,offset:Vector3) -> Vector3:
	return rig.global_transform*(_at("upperarm01"+SIDES[j])+_delta("spine01")*offset)

func palm_center(j:int) -> Vector3:
	var tag:String=SIDES[j]
	return rig.global_transform*(_at("wrist"+tag).lerp(_at("finger3-1"+tag),.79))

func embrace(j:int,partner:Node3D,near_arm:int,offset:Vector3,weight:float) -> void:
	if weight<=0.:return
	var s:=1.-2.*j
	var dest:Vector3=rig.global_transform.affine_inverse()*partner.shoulder(near_arm,offset)
	var shoulder_pos:=_at("upperarm01"+SIDES[j])
	var d:=(dest-shoulder_pos).normalized()
	var back:=offset.z<-.068
	var approach:=Vector3(d.x,-.25 if not back else -.48,d.z+.39).normalized()
	var thumb:=Vector3(.0,1.,.04) if back else Vector3(.0,.11,1.)
	var pole:=Vector3(-.14*s,-.524 if back else .272,-.98)
	var upper:=(_origin("lowerarm01"+SIDES[j])-_origin("upperarm01"+SIDES[j])).length()
	var lower:=(_origin("wrist"+SIDES[j])-_origin("lowerarm01"+SIDES[j])).length()
	# Solve to the palm pad rather than the wrist. The hand can bend
	# slightly over the shoulder, without flexing back on itself.
	var elbow:=_joint_point(shoulder_pos,dest,pole,upper,lower+.086)
	var support:=(dest-elbow).normalized()
	var angle:=support.angle_to(approach)
	if angle>.405:approach=support.slerp(approach,.405/angle)
	_reach(j,dest-.089*approach,pole,approach,thumb,.129,weight)
