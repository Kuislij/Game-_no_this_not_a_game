extends RefCounted
## Steer the fitted Freeuxx skeleton in its own coordinates (+X forward).
## The source cycles remain untouched. Only the stance paws are anchored.
const BACK := ["Hip","Spine_1","Spine_2","Spine_3","Spine_4","Spine_5","Spine_6",
	"Spine_7","Spine_8","chest_01","chest_02","neck_01","neck_02","head"]
const LEGS := [["shoulder_l","elbow_l","wrist_l","fingerbase_l"],
	["shoulder_r","elbow_r","wrist_r","fingerbase_r"],
	["Left_Thigh","Left_Knee","Left_Ankle","Left_ToeBase"],
	["Right_Thigh","Right_Knee","Right_Ankle","Right_ToeBase"]]
var look:=0.
var lead:=0.
var bend:=0.
var follow:=0.
var trailing:=0.
var strength:=0.
var anchors:Dictionary={}

func advance(cat,dt:float,ground:bool)->float:
	var speed:float=cat.speed
	if not ground or dt<=0.:
		lead=.0
		bend=.0
		follow=.0
		trailing=.0
		look=.0
		strength=.0
		anchors.clear()
		return speed
	var turn:float=clampf(cat.turn_speed/6.7,-1.,1.)
	var cue:=clampf(look,-1.5,1.5)
	look=.0
	# The eyes find the destination, followed by the shoulders, hips and tail.
	# Ease out of the gaze before the shoulders finish aligning.
	lead=lerpf(lead,clampf(1.74*cue-.85*turn-.37*bend,-1.,1.),1.-exp(-dt*23.))
	bend=lerpf(bend,turn,1.-exp(-dt*15.))
	follow=lerpf(follow,bend,1.-exp(-dt*11.))
	trailing=lerpf(trailing,follow,1.-exp(-dt*7.))
	strength=smoothstep(.02,.52,maxf(absf(turn),absf(bend)))
	if strength<.001:anchors.clear()
	# The shoulders travel farther than the centre of the body around a bend.
	return sqrt(speed*speed+pow(turn*.91,2.)) if speed>.045 else speed

func apply(rig:Skeleton3D,world:Transform3D,weight:float)->bool:
	if weight<=0. or maxf(absf(lead),maxf(absf(bend),absf(trailing)))<.002:
		anchors.clear()
		return false
	var original:Array[Transform3D]=[]
	for name:String in BACK:
		original.append(rig.get_bone_global_pose(rig.find_bone(name)))
	for i in 17:
		original.append(rig.get_bone_global_pose(rig.find_bone("Tail_"+str(i+1))))
	# Bend the back along an arc. Transform each section from the unmodified
	# clip, so the cage, clavicles and camera harness share the same motion.
	var hip:=original[0].origin
	var base:=original[10].origin
	var k:=weight*(1.85*bend+1.35*follow)
	for i in BACK.size():
		var pose:=original[i]
		var at:=pose.origin
		var distance:=minf(at.x,base.x)
		var yaw:=k*distance
		var basis:=Basis(Vector3.UP,yaw)
		if absf(k)>.001:
			var curve:=Vector3(sin(yaw)/k,0.,(cos(yaw)-1.)/k)
			pose.origin=curve+basis*(at-Vector3.RIGHT*distance)
		var neck:=clampf((at.x-base.x)/.105,0.,1.)
		var gaze:=weight*lead*.54
		if neck>.0:
			var joint:=Vector3(base.x,at.y,base.z)
			pose.origin+=basis*((Basis(Vector3.UP,gaze*.57*neck)*(at-joint))-(at-joint))
			basis=basis*Basis(Vector3.UP,gaze*neck)
		var lean:=.097*bend*weight*smoothstep(-.16,.06,at.x)
		pose.basis=basis*Basis(Vector3.RIGHT,lean)*pose.basis
		rig.set_bone_global_pose(rig.find_bone(BACK[i]),pose)
	var tail:=rig.get_bone_global_pose(rig.find_bone("Hip")).origin
	var last:=hip
	for i in 17:
		var pose:=original[BACK.size()+i]
		var u:=(i+1.)/17.
		var lag:=-weight*(.45*follow+.85*trailing*u)
		var rot:=Basis(Vector3.UP,lag)
		tail+=rot*(pose.origin-last)
		last=pose.origin
		rig.set_bone_global_pose(rig.find_bone("Tail_"+str(i+1)),Transform3D(rot*pose.basis,tail))
	if strength>.001:
		for leg in LEGS:_stance(rig,world,leg,weight)
	return true

func _stance(rig:Skeleton3D,world:Transform3D,chain:Array,weight:float):
	var toe:=rig.find_bone(chain[3])
	var pad:=rig.get_bone_global_pose(toe).origin
	var height:=pad.y
	if height>.026 or weight<.32:
		anchors.erase(toe)
		return
	var contact:=world*pad
	if not anchors.has(toe):
		anchors[toe]=contact
		return
	var offset:Vector3=anchors[toe]-contact
	offset.y=.0
	var max_shift:=.048
	if offset.length()>max_shift:
		offset=offset.limit_length(max_shift)
		anchors[toe]=contact+offset
	offset*=strength*weight*(1.-smoothstep(.017,.026,height))
	if offset.length_squared()<.0000001:return
	var upper:=rig.find_bone(chain[0])
	var middle:=rig.find_bone(chain[1])
	var lower:=rig.find_bone(chain[2])
	var a:=rig.get_bone_global_pose(upper)
	var b:=rig.get_bone_global_pose(middle)
	var c:=rig.get_bone_global_pose(lower)
	var first:=b.origin-a.origin
	var second:=c.origin-b.origin
	var ray:=c.origin-a.origin
	# The carpus keeps its orientation while the elbow folds in the plane
	# of the original stride. Respect both segment lengths at full reach.
	var distal:=ray+world.basis.inverse()*offset
	var length:=clampf(distal.length(),absf(first.length()-second.length())+.0001,first.length()+second.length()-.0001)
	var forward:=distal.normalized()
	var along:=(length*length+first.length_squared()-second.length_squared())/(2.*length)
	var pole:=first.slide(ray.normalized()).slide(forward).normalized()
	var elbow:=forward*along+pole*sqrt(maxf(.0,first.length_squared()-along*along))
	a.basis=Basis(Quaternion(first.normalized(),elbow.normalized()))*a.basis
	b.origin=a.origin+elbow
	c.origin=a.origin+forward*length
	b.basis=Basis(Quaternion(second.normalized(),(c.origin-b.origin).normalized()))*b.basis
	rig.set_bone_global_pose(upper,a)
	rig.set_bone_global_pose(middle,b)
	rig.set_bone_global_pose(lower,c)
