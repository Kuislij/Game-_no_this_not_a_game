extends "res://memory/arena/footballer.gd"

var cup_pose:=Transform3D.IDENTITY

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
			var radius:=.12565+.011*smoothstep(-.046,.009,start.y)
			if finger==5:radius=.11881
			# Fix each pad in cup space. The index lies on the upper lip and
			# the ring and little fingers curl under the taper.
			var dy:=.0026
			if finger==2:
				dy+=.00134+.00038*side
				radius+=.00063+.00048*side
			elif finger==4:
				dy-=.00132
				radius-=.00056
			elif finger==3:
				radius-=.0003
			if finger==1:
				length=-length
				radius=.13818
				dy=.0025
			angle+=length/radius
			var end:=Vector3(side*radius*cos(angle),start.y+dy,radius*sin(angle))
			var dir:=(cup_pose.basis*(end-start)).normalized()
			_rotate(bone,Basis(Quaternion((hand_delta*axis).normalized(),dir))*hand_delta)


func pose(t:float,_travel:float,_speed:float,_action:int,amount:float) -> void:
	var load_in:=smoothstep(.07,.53,t)*(1.-smoothstep(.54,.91,t))
	var settle:=smoothstep(1.48,1.81,t)*(1.-smoothstep(1.81,2.13,t))
	var rock:=sin(t*3.47-.43)
	var lean:=.117*load_in-.124*amount
	var twist:=.074*rock
	var dip:=-.064*load_in+.024*settle+.008*sin(t*3.)
	var shift:=.031*rock
	var center:=Vector3(shift+.013*twist,1.393+.548*amount+dip,.389-.181*smoothstep(.43,1.,amount))
	var side_hold:=1.-smoothstep(.21,.89,amount)
	center.x+=.152*side_hold
	center.y+=.014*sin(t*5.7)*amount-.061*side_hold
	cup_pose=Transform3D(Basis.from_euler(Vector3(.043*rock,.084*rock,-.116*side_hold+.046*sin(t*3.))),center)
	_sample(t,0.,0.)
	var pelvis:Transform3D=rest["root"]
	pelvis.origin+=Vector3(shift,-.04+.72*dip,-.031*(1.-amount))
	skeleton.set_bone_global_pose(ids["root"],pelvis)
	_rotate("spine04", Basis.from_euler(Vector3(lean*.48,twist*.5,0)))
	_rotate("spine02", Basis.from_euler(Vector3(lean,twist,0)))
	_rotate("head",Basis.from_euler(Vector3(.081-.364*amount+.046*sin(t*2.6),.104*sin(t*1.61)+.31*side_hold,.047*cos(t*2.))))
	_face(t,.47+.53*amount,.07*rock)
	for j in 2:
		var side:=1.-j*2.
		var tag:String=SIDES[j]
		_leg(side,tag,0.,0.,0.)
		var raise_shoulder:=Basis(Vector3.BACK,side*(.161+.333*amount))
		_rotate("clavicle"+tag,Basis.from_euler(Vector3(lean,twist,0.))*raise_shoulder)
		_grip(side,tag,amount)
