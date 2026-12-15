extends "res://memory/arena/footballer.gd"
## Первый игрок с чашей. HM08 обращён к +Z, игровой манекен к -Z.
## Все позы ниже вычисляются в пространстве исходного скелета.
const KIT := preload("res://memory/arena/first/captain.glb")
const EYE := preload("res://memory/arena/first/kit.gdshader")
const FLIP := Basis(Vector3.UP,PI)
const LABELS := ["AthleteSkin","BrownEyes","Eyebrows","Lashes","CroppedHair","Teeth","HomeShirt","HomeShorts","Boots","HomeSocks","Sole","BootLaces"]

var skeleton:Skeleton3D
var suit:MeshInstance3D
var rest:Dictionary={}
var ids:Dictionary={}
var cup_pose:=Transform3D.IDENTITY
var rest_height:=0.
var former_scale:=1.

func dress(style:int,number:int,_wardrobe:Dictionary) -> void:
	kit=style
	actor=number
	phase=fposmod(actor*2.35+kit*.314,TAU)
	former_scale=.976+.049*(.5+.5*cos(actor*4.32+kit))
	body=Node3D.new()
	add_child(body)
	var rig:=KIT.instantiate() as Node3D
	add_child(rig)
	rig.basis=FLIP
	skeleton=rig.get_node("Athlete/Skeleton3D")
	suit=skeleton.get_node("Captain")
	suit.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	suit.extra_cull_margin=.65
	for surface in suit.mesh.get_surface_count():
		var src:=suit.mesh.surface_get_material(surface) as StandardMaterial3D
		var m:=ShaderMaterial.new()
		m.shader=EYE
		m.set_shader_parameter("layer",LABELS.find(src.resource_name))
		if src.albedo_texture:
			m.set_shader_parameter("dye",src.albedo_texture)
		suit.set_surface_override_material(surface,m)
	for i in skeleton.get_bone_count():
		var label:=skeleton.get_bone_name(i)
		ids[label]=i
		rest[label]=skeleton.get_bone_global_rest(i)
	rest_height=_origin("root").y

func _origin(key:String) -> Vector3:
	return rest[key].origin

func _at(key:String) -> Vector3:
	return skeleton.get_bone_global_pose(ids[key]).origin

func _rotate(key:String,delta:Basis) -> void:
	var tr:=Transform3D(delta*rest[key].basis,_at(key))
	skeleton.set_bone_global_pose(ids[key],tr)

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

func _leg(side:float,tag:String,hop:float) -> void:
	var hip:="upperleg01"+tag
	var shin:="lowerleg01"+tag
	var shoe:="foot"+tag
	var a:=_at(hip)
	var rest_upper:=_origin(shin)-_origin(hip)
	var rest_lower:=_origin(shoe)-_origin(shin)
	var b:=Vector3(.158*side,_origin(shoe).y+hop,-side*.044)
	var knee:=_joint_point(a,b,Vector3(side*.104,0,1),rest_upper.length(),rest_lower.length())
	_rotate(hip,Basis(Quaternion(rest_upper.normalized(),(knee-a).normalized())))
	_rotate(shin,Basis(Quaternion(rest_lower.normalized(),(b-knee).normalized())))
	_rotate(shoe,Basis(Vector3.UP,.099*side))

func _grip(side:float,tag:String,amount:float) -> void:
	var arm:="upperarm01"+tag
	var forearm:="lowerarm01"+tag
	var hand:="wrist"+tag
	var index:=_origin("finger2-1"+tag)
	var little:=_origin("finger5-1"+tag)
	var palm:=_origin("finger3-1"+tag)-_origin(hand)
	var hand_rest:=_frame(palm,index-little)
	var hand_axis:=_frame(Vector3(-side*.147,.133,1.),Vector3.UP)
	var hand_delta:=cup_pose.basis*hand_axis*hand_rest.inverse()
	var wrist:=cup_pose*Vector3(side*.16256,-.0215,-.082)
	var a:=_at(arm)
	var upper:=_origin(forearm)-_origin(arm)
	var lower:=_origin(hand)-_origin(forearm)
	# Tuck the elbows behind the wrist on the way up. The shoulder turns
	# around a fixed hand target, without propagating its twist to the cup.
	var tucked:=smoothstep(.17,.98,amount)
	var pole:=Vector3(side*.665,-.733,-.042).lerp(
		Vector3(side*(.53+.04*side),-.49,-.392+.064*side),tucked)
	var elbow:=_joint_point(a,wrist,pole,upper.length(),lower.length())
	var to_elbow:=elbow-a
	var to_wrist:=wrist-elbow
	var upper_rot:=_frame(to_elbow,to_wrist)*_frame(upper,lower).inverse()
	var fore_rot:=_frame(to_wrist,to_elbow)*_frame(lower,upper).inverse()
	_rotate(arm,upper_rot)
	_rotate(forearm,fore_rot)
	# Roll the second forearm towards the palm at the ulna. Align the
	# segment with the wrist again so both metacarpals keep their contact.
	var ulna:="lowerarm02"+tag
	var aim:=(wrist-_at(ulna)).normalized()
	var along:=(_origin(hand)-_origin(ulna)).normalized()
	var twist:=Basis(Quaternion((hand_delta*along).normalized(),aim))*hand_delta
	var neutral:=Basis(Quaternion((fore_rot*along).normalized(),aim))*fore_rot
	_rotate(ulna,neutral.orthonormalized().slerp(twist.orthonormalized(),.747))
	skeleton.set_bone_global_pose(ids[hand],Transform3D(hand_delta*rest[hand].basis,wrist))
	palms[0 if side>0. else 1]=FLIP*wrist
	# Each knuckle follows the taper at its own height. Thumbs close behind
	# the socket, the other four fingers travel towards the viewer.
	for finger in range(1,6):
		var name_prefix:="finger"+str(finger)+"-"
		for j in range(1,4):
			var bone:=name_prefix+str(j)+tag
			var axis:Vector3=rest[bone].basis.y
			var start:Vector3=cup_pose.affine_inverse()*_at(bone)
			var length:=.021
			if j<3:length=_origin(name_prefix+str(j+1)+tag).distance_to(_origin(bone))
			var angle:=atan2(start.z,side*start.x)
			var radius:=.12375+.011*smoothstep(-.046,.009,start.y)
			if finger==5:radius=.11612
			# Fix each pad in cup space. The index lies on the upper lip and
			# the ring and little fingers curl under the taper.
			var dy:=.0026
			if finger==2:
				dy+=.00134+.00038*side
				radius-=.00104
			elif finger==4:
				dy-=.00132
				radius-=.00056
			elif finger==3:
				radius-=.0003
			if finger==1:
				length=-length
				radius=.13952
				dy=.0025
			angle+=length/radius
			var end:=Vector3(side*radius*cos(angle),start.y+dy,radius*sin(angle))
			var dir:=(cup_pose.basis*(end-start)).normalized()
			_rotate(bone,Basis(Quaternion((hand_delta*axis).normalized(),dir))*hand_delta)

func pose(t:float,_travel:float,_speed:float,_action:int,amount:float) -> void:
	var pulse:=.5+.5*sin(t*5.91+phase)
	var jump:=maxf(.0,2.2*(pulse-.55))*amount*(.085+.059*sin(phase))
	var lift:=.01*sin(t*3.+phase)+jump
	var lean:=-.089+.15*amount
	var twist:=.079*sin(t*3.2+phase)
	body.transform=Transform3D(Basis.from_euler(Vector3(lean,twist,0)),Vector3(.0,.953+lift,.0))
	var center:=FLIP*(body.transform*Vector3(.0,.443+.326+.193*amount,-.223)+Vector3.UP*.014)*former_scale
	# Finish extending the elbows under the plinth, clear of the temples.
	center.y+=(.068-.32*jump)*smoothstep(.05,1.,amount)
	center.z=maxf(center.z,lerpf(.376,.224,smoothstep(.467,.992,amount)))
	cup_pose=Transform3D(Basis(Vector3.BACK,.056*sin(t*3.)),center)
	var pelvis:Transform3D=rest["root"]
	pelvis.origin.y=rest_height-.027+.007*sin(t*3.+phase)+.563*jump
	skeleton.set_bone_global_pose(ids["root"],pelvis)
	_rotate("spine04",Basis.from_euler(Vector3(-lean*.48,twist*.5,.0)))
	_rotate("spine02",Basis.from_euler(Vector3(-lean,twist,.0)))
	_rotate("head",Basis.from_euler(Vector3(-.054-.17*amount+.046*sin(t*2.6+phase),.104*sin(t*1.61+phase),.047*cos(t*2.+phase))))
	for j in 2:
		var side:=1.-j*2.
		var tag:=".L" if j==0 else ".R"
		_leg(side,tag,.0)
		var raise_shoulder:=Basis(Vector3.BACK,side*(.236+.217*amount))
		_rotate("clavicle"+tag,Basis.from_euler(Vector3(-lean,twist,0.))*raise_shoulder)
		_grip(side,tag,amount)
