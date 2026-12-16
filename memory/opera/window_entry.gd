extends RefCounted
## A low bound onto the walnut sill, followed by a walk into the lit passage.
## Positions are relative to the interaction marker on the snow.
const LIP := Vector3(.111,.002,0.)
const LANDING := Vector3(-.69,.139,0.)
const INSIDE := Vector3(-1.865,.139,-.14)
const LEAP := 1.59
const LAND := 2.12
const WALK := 2.36
const FADE := 3.49
const LENGTH := 4.26

static func start(g):
	g.place.open_casement()
	g.player.velocity=Vector3.ZERO
	g.player.action_left=0.
	g.player.goal=g.place.window+LANDING

static func play(g,dt:float):
	var p=g.player
	var t:float=g.t
	var launch:Vector3=g.place.window+LIP
	var to:Vector3=g.place.window+LANDING
	if t<LEAP:
		# Finish the last steps on the snow, then turn the shoulders
		# and transfer weight onto the hind paws before springing.
		var approach:Vector3=launch-g.action_from
		var yaw:=atan2(-approach.x,-approach.z) if approach.length()>.05 else PI*.5
		var turn:=smoothstep(.72,1.34,t)
		p.hero.rotation.y=lerp_angle(p.hero.rotation.y,lerp_angle(yaw,PI*.5,turn),maxf(turn,1.-exp(-dt*12.)))
		if t>=LEAP-.145:p.gesture("crouch",.20)
		g._direct(g.action_from.lerp(launch,smoothstep(.0,1.12,t)),dt)
		_roll(p.hero,g.place.window.y)
		return
	if t-dt<LEAP:g.sound.cue("fabric")
	if t<LAND:
		var u:=(t-LEAP)/(LAND-LEAP)
		p.hero.rotation.y=PI*.5
		p.position=launch.lerp(to,lerpf(u,smoothstep(.0,1.,u),.54))
		p.position.y=lerpf(launch.y,to.y,u)+.205*4.*u*(1.-u)
		p.hero.pose(dt,0.,u,"",_carry.bind(p.hero.preview,u))
		return
	if t-dt<LAND:
		p.gesture("land",.20)
		p.position=to
	# Leave just enough time to absorb the landing on the forefeet.
	var step:=smoothstep(WALK,3.91,t)
	p.hero.rotation.y=PI*.5-.118*step
	var walk:Vector3=to.lerp(g.place.window+INSIDE,step)
	var speed:=walk.distance_to(p.position)/maxf(dt,.001)
	p.position=walk
	p.pose(dt,speed)
	_roll(p.hero,g.place.window.y+.138)

# Let the toes roll off the hard surface. The native walk clips the floor
# at toe-off; lift from the shoulder or hip to preserve the joint angles.
static func _roll(cat,floor_y:float):
	if cat.preview.weight<=0.:return
	var rig:Skeleton3D=cat.preview.rig
	if rig.find_bone("middle_l_02")<0:return
	# Allow for the thin toe pad below the centre samples.
	var plane:float=floor_y+.0019-cat.rig.get_node("Coat").global_position.y
	for s in [-1,1]:
		var side:="_l" if s<0 else "_r"
		var rear:="Left_" if s<0 else "Right_"
		var front:=[
			["hand"+side,Vector3(.16,.0001,.048*s)],
			["middle"+side+"_02",Vector3(.166,.0015,.045*s)],
			["middle"+side+"_02",Vector3(.185,.003,.041*s)],
			["middle"+side+"_02",Vector3(.1884,.0089,.0375*s)],
			["ring"+side+"_02",Vector3(.185,.0043,.054*s)],
			["ring"+side+"_02",Vector3(.1875,.0092,.055*s)]]
		var back:=[
			[rear+"SetB_Bone_02",Vector3(-.087,.008,.045*s)],
			[rear+"SetC_Bone_02",Vector3(-.101,.0008,.054*s)]]
		_plant(rig,rig.find_bone("clavicle"+side),front,plane)
		_plant(rig,rig.find_bone(rear+"Thigh"),back,plane)

static func _plant(rig:Skeleton3D,pivot:int,samples:Array,plane:float):
	var pose:=rig.get_bone_global_pose(pivot)
	var lift:=.0
	for point in samples:
		var digit:=rig.find_bone(point[0])
		var bind:=rig.get_bone_global_rest(digit).affine_inverse()
		var pad:Vector3=rig.get_bone_global_pose(digit)*bind*point[1]
		lift=maxf(lift,plane-pad.y)
	if lift>.0:
		pose.origin.y+=minf(lift,.012)
		rig.set_bone_global_pose(pivot,pose)

# Drive the airborne forelegs in their own rest frames; the controls
# for a high jump would overfold both wrists across such a short gap.
# Start and end on the normal planted-foot solver.
const LIMB:=["clavicle","shoulder","elbow","wrist","hand","fingerbase"]
const FOLD:=[.33,.06,1.02,.37,-.24,-.31]
const EXTEND:=[.67,1.39,1.04,.61,.09,-.04]
const LOWER:=[.12,.54,.24,-.23,-.27,-.11]

static func _carry(preview,u:float):
	var rig:Skeleton3D=preview.rig
	if rig.find_bone("shoulder_l")<0:return
	var axes:Basis=preview.FORWARD
	var blend:=smoothstep(.0,.13,u)*(1.-smoothstep(.81,.939,u))
	var reach:=smoothstep(.14,.55,u)
	var lower:=smoothstep(.47,.878,u)
	for side in ["_l","_r"]:
		var parent:=rig.get_bone_parent(rig.find_bone("clavicle"+side))
		var basis:=axes*rig.get_bone_global_pose(parent).basis
		for k in LIMB.size():
			var pitch:=lerpf(FOLD[k],EXTEND[k],reach)
			pitch=lerpf(pitch,LOWER[k],lower)
			var i:=rig.find_bone(LIMB[k]+side)
			var target:=rig.get_bone_rest(i)
			var world:=Basis(Vector3.RIGHT,pitch)*axes*rig.get_bone_global_rest(i).basis
			target.basis=basis.inverse()*world
			rig.set_bone_pose(i,rig.get_bone_pose(i).interpolate_with(target,blend))
			basis=world

static func camera(g,_dt:float):
	var t:float=g.t
	var window:Vector3=g.place.window
	var approach:=smoothstep(.0,1.46,t)
	var follow:=smoothstep(LEAP-.12,LAND+.18,t)
	var through:=smoothstep(1.67,2.95,t)
	var inside:=smoothstep(2.42,LENGTH,t)
	var look:Vector3=g.player.position+Vector3(-.056,.186,-.014)
	var arc:=Vector3(.533,.518,1.119).lerp(Vector3(.568,.29,.868),approach)
	# Pan with the jump but keep the lens on its own smooth rail. Move
	# through the lace behind the tail and drift to the cat's right.
	arc=arc.lerp(Vector3(.116,.532,.244),through)
	arc.x-=.976*inside
	arc.z+=.253*smoothstep(3.21,LENGTH,t)
	arc.y+=.074*sin(PI*follow)+.072*inside
	look.y=window.y+lerpf(.186,.325,follow)+.099*sin(PI*follow)
	g._look(window+arc,look,lerpf(46.,36.,approach)+2.*through,smoothstep(.0,1.15,t))
