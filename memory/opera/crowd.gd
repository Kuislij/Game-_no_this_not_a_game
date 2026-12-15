extends Node3D
## Each group has a reason to be here. Distances are measured from the side
## of the theatre, and no actor moves on the player's behalf.
const Visitor=preload("res://memory/opera/patrons/patron.gd")
const Tracks=preload("res://memory/opera/footfall/footfall.gd")
const Ambient=preload("res://memory/opera/square_sound/square.gd")
var tracks:=Tracks.new()
var audio:=Ambient.new()
var people:Array[Dictionary]=[]
var moving:Array[Dictionary]=[]
var watched:={}
var steps:=0
var cycle:=0
var closest:=100.
var time:=0.
var _player:CharacterBody3D
var wind:=.0
var breath_material:=ShaderMaterial.new()
var breath:=MultiMesh.new()
var rng:=RandomNumberGenerator.new()

func build(player:CharacterBody3D):
	_player=player
	add_child(tracks)
	add_child(audio)
	# Director advances this explicitly, including during the opening dolly.
	tracks.set_process(false)
	rng.seed=12122026
	# Ticket check at the doors and a loose queue on the terraces.
	for row in [
		[1,-5.27,1.35,8],[0,-4.36,1.61,18],[3,.47,1.48,-17],[5,-.35,1.69,23],
		[4,4.7,1.99,2],[2,5.55,2.38,34],[1,1.21,2.78,97],[2,.03,3.,-74],
		[5,-3.87,3.54,57],[4,-5.13,3.32,2],[3,4.04,3.44,-24]]:
		stand(row[0],row[1],row[2],row[3],"talk","",.84)
	for row in [[0,2.9,5.59,14,.28],[3,3.64,5.27,13,.42],[1,-.65,4.92,0,.56],[1,-4.32,5.95,8,.14]]:
		stand(row[0],row[1],row[2],row[3],"idle","",row[4])
	for row in [
		[4,-8.6,7.35,-80],[0,-7.51,7.22,107],[5,-7.83,8.35,15],
		[3,-3.21,7.14,146],[0,-2.61,8.31,23],[2,-3.67,8.03,-56],
		[1,.9,6.99,3],[2,2.13,7.89,51],[4,4.19,7.01,6],[5,4.8,7.68,27],
		[2,8.26,6.13,-104],[3,9.37,6.78,57],[4,10.36,6.18,97],
		[0,13.43,8.48,-26],[1,14.16,7.36,153],[5,15.92,6.9,-153],
		[3,16.56,8.24,34],[4,17.34,7.66,79],[1,18.68,6.41,-122],[0,19.58,7.11,47],
		[4,19.07,12.41,-50],[5,20.13,11.86,120]]:
		stand(row[0],row[1],row[2],row[3],"talk","umbrella" if row[1] in [-8.6,4.19,16.56] else "flowers" if row[1] in [-2.61,13.43] else "")
	# People at the edge of the path. Alternating shoulders frame the bench.
	stand(2,21.36,12.84,117,"listen","flowers")
	stand(3,20.53,13.69,-31,"talk")
	stand(1,23.89,12.36,-121,"talk","umbrella")
	stand(0,24.68,12.94,43,"listen")
	stand(4,24.93,11.99,133,"wave")
	stand(0,21.82,10.34,171,"cat")
	stand(1,20.91,10.63,-85,"talk","umbrella")
	stand(5,23.42,10.25,-85,"listen","flowers")
	stand(3,24.59,10.10,98,"talk")
	stand(2,25.53,10.68,39,"listen")
	stand(4,23.29,8.42,148,"cat")
	stand(1,22.02,8.25,45,"listen")
	stand(5,21.15,7.38,-124,"talk","flowers")
	stand(4,20.54,6.72,-43,"idle")
	stand(3,24.38,6.07,-70,"listen","umbrella")
	stand(2,25.39,5.93,125,"talk")
	stand(0,24.86,7.01,-1,"listen")
	stand(5,23.66,5.22,137,"cat")
	stand(1,24.21,2.82,-161,"listen")
	# A stream towards the main doors, a late arrival and an opposing pair.
	for row in [[0,16.,9.2,-6.8,8.83,.77],[5,18.7,9.06,5.7,9.27,.91],
			[2,20.55,9.66,5.4,10.13,.77],[3,13.3,9.61,-2.4,10.69,.67],
			[4,-8.,11.1,17.6,10.59,1.17],[1,-12.1,10.83,17.9,10.33,.98],
			[5,4.3,14.46,-.63,7.02,.92],[0,-10.,13.18,-5.62,6.92,.88],
			[3,25.74,9.37,10.,9.26,1.04],[2,26.24,9.66,13.11,9.91,.85],
			[4,24.49,18.37,18.,13.61,1.09],[5,23.82,18.86,17.3,14.22,.96]]:
		walker(row)
	# Late pairs come from a side street and cross in front of the player.
	for delay in [.0,12.4,27.2,43.7]:
		# Enter behind the player and round the end of the rail. The two
		# narrow lanes converge where latecomers join the queue.
		walker([int(delay*.47+3.)%6,26.24,9.13,7.4-delay*.19,9.21,1.13],delay,11.21)
		walker([int(delay*.47+5.)%6,26.36,9.53,4.2-delay*.21,9.84,1.06],delay+.22,12.41)
	for v in people:
		if v.from.y>.01:continue
		if v.from.x<16. and rng.randf()>.33:continue
		var point:Vector3=v.from
		var drift:Vector3=Vector3(rng.randf_range(-4.2,4.2),0.,rng.randf_range(3.,6.))
		tracks.trail(PackedVector3Array([point+drift,point+drift*.51+Vector3.RIGHT*rng.randf_range(-1.,1.),point]),rng.randf_range(.52,.67),rng.randf_range(.27,.54),v.actor.stature)
	# The camera arm ignores layer 2, the player's body still meets the boots.
	# Two short shapes leave room to navigate in between groups.
	for v in people:
		var actor=v.actor
		if v.stride==0. and v.from.y<.03:
			var body:=StaticBody3D.new()
			body.collision_layer=2
			body.collision_mask=0
			actor.add_child(body)
			for side in [-1,1]:
				var shape:=CapsuleShape3D.new()
				shape.radius=.103
				shape.height=.41
				var col:=CollisionShape3D.new()
				col.position=actor.to_local(actor.sole(side))+Vector3.UP*.195
				col.shape=shape
				body.add_child(col)
				if actor.guest==47:actor.register_boot(col)
		if actor.prop!="":
			v.prop=preload("res://memory/opera/keepsake.gd").new()
			add_child(v.prop)
			v.prop.make(actor,v.id)
	_setup_breath()
	print("Opera street: ",people.size()," patrons, including late arrivals")

func stand(k:int,x:float,z:float,degrees:float,action:String,prop:="",y:=0.)->Dictionary:
	var actor:=Visitor.new()
	actor.name="Guest"+str(people.size())
	add_child(actor)
	actor.position=Vector3(x,y,z)
	actor.rotation.y=deg_to_rad(degrees)
	actor.prop=prop
	actor.build(k,people.size())
	var data:={"actor":actor,"from":actor.position,
		"id":people.size(),"pose":action,"stride":0.,"travel":0.,"speed":0.,"delay":0.,
		"offset":rng.randf_range(0.,15.),"period":rng.randf_range(3.21,5.01),
		"reaction":0.,"prop":null,"elapsed":0.,"path":null,"distance":0.}
	people.append(data)
	actor.foot.connect(_step.bind(k,actor.stature))
	return data

func walker(row:Array,delay:=.0,approach:=.0):
	var direction:=Vector3(row[3]-row[1],0.,row[4]-row[2])
	var v:=stand(row[0],row[1],row[2],rad_to_deg(atan2(-direction.x,-direction.z)),"idle")
	var path:=Curve3D.new()
	path.bake_interval=.04
	if approach>0.:
		var corner:Vector3=v.from
		var start:Vector3=corner+Vector3.BACK*approach
		path.add_point(start)
		path.add_point(corner+Vector3.BACK*.91,Vector3.ZERO,Vector3.FORWARD*.508)
		path.add_point(corner+direction.normalized()*.91,-direction.normalized()*.508)
		v.actor.position=start
		v.actor.rotation.y=.0
	else:
		path.add_point(v.from)
	path.add_point(v.from+direction)
	v.path=path
	v.distance=path.get_baked_length()
	v.stride=row[5]
	moving.append(v)
	v.delay=delay
	v.actor.visible=delay<=0.

func _step(point:Vector3,yaw:float,side:int,kind:int,size:float):
	if absf(point.y)>.05:return
	steps+=1
	tracks.stamp(Vector3(point.x,0.,point.z),yaw,side,size,.69,kind%4)
	audio.step(point,.93*size)
	tracks.set_process(false)

func _setup_breath():
	breath.transform_format=MultiMesh.TRANSFORM_3D
	breath.use_colors=true
	breath.use_custom_data=true
	breath.mesh=QuadMesh.new()
	breath.instance_count=people.size()
	breath_material.shader=preload("res://memory/opera/breath.gdshader")
	breath_material.set_shader_parameter("turbulence",preload("res://memory/winter/december.gd").clouds())
	var mist:=MultiMeshInstance3D.new()
	mist.multimesh=breath
	mist.material_override=breath_material
	mist.extra_cull_margin=72.
	mist.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mist)

func _breath(v:Dictionary):
	var actor=v.actor
	var j:int=v.id
	var age:=fposmod(time+v.offset,v.period)
	var a:=age/1.53
	if not actor.visible or actor.fade<=.3 or a>=1.:
		breath.set_instance_custom_data(j,Color(0,0,0,0))
		return
	var face:Vector3=actor.rig.to_global(actor.rig.get_bone_global_pose(actor.rig.find_bone("Head"))*Vector3(0.,.042,-.13))
	var origin:Vector3=face-actor.basis.z*.26*(1.-exp(-a*4.))+Vector3(a*a*(.24+.56*wind),a*.19,0.)
	breath.set_instance_transform(j,Transform3D(Basis.IDENTITY,origin))
	breath.set_instance_custom_data(j,Color(a,actor.fade,wind,fposmod(v.offset,1.)))

func _motion(v:Dictionary,dt:float,cat:Vector3):
	var actor=v.actor
	var path:Curve3D=v.path
	var remaining:float=v.distance-v.travel
	if remaining<.006:
		v.speed=.0
		return
	var dir:Vector3=actor.position.direction_to(path.sample_baked(minf(v.distance,v.travel+.26)))
	var gap:Vector3=cat-actor.position
	# Anticipate the crossing and pause on the last planted foot. Do not
	# slide sideways or change the player's velocity to clear the path.
	var closing:Vector3=dir*v.stride-_player.velocity.limit_length(2.9)
	var encounter:=clampf(gap.dot(closing)/maxf(.001,closing.length_squared()),0.,1.14)
	var predicted:=gap-encounter*closing
	var pace:=1.
	if gap.dot(dir)>.035 and absf(gap.y)<.49:
		pace=smoothstep(.56,.85,predicted.length())
		if gap.dot(dir)<.47 and _player.speed>.5 and gap.length()>.73:pace=1.
	if actor.position.x>18. and actor.position.z<12.5:
		for other in moving:
			if other.id>=v.id:break
			var offset:Vector3=other.actor.position-actor.position
			if offset.dot(dir)>.15 and offset.length_squared()<1.66:
				pace=minf(pace,smoothstep(.64,1.14,offset.length()))
	var target:float=v.stride*minf(1.,remaining*2.7)*pace
	v.speed=move_toward(v.speed,target,dt*(3.87 if pace<.69 else 1.48))
	v.travel=minf(v.distance,v.travel+v.speed*dt)
	actor.position=path.sample_baked(v.travel)
	actor.rotation.y=lerp_angle(actor.rotation.y,atan2(-dir.x,-dir.z),1.-exp(-dt*10.))

func advance(dt:float,game,gust:float):
	var camera:=get_viewport().get_camera_3d()
	var eye:=camera.global_position
	cycle+=1
	var cat:Vector3=_player.position
	time+=dt
	wind=gust
	audio.tick(dt,eye,cat,game.phase,gust,game.sound.voice.playing or game.sound.subtitle!="")
	tracks._process(dt)
	for v in people:
		var actor=v.actor
		if v.delay>time:
			_breath(v)
			continue
		actor.visible=true
		if v.stride>0.:_motion(v,dt,cat)
		var d:float=actor.position.distance_to(cat)
		if d<.94:watched[v.id]=true
		closest=minf(closest,d)
		# Animate distant stationary groups less often. Keep real elapsed
		# time for their gestures, and update anyone near the lens every frame.
		v.elapsed+=dt
		var distance_sq:float=actor.position.distance_squared_to(eye)
		var interval:=5 if distance_sq>400. else (3 if distance_sq>169. else (2 if distance_sq>81. else 1))
		if d>4. and camera.is_position_behind(actor.position):interval=6
		# Keep root paths and stop distances at full rate. Only skip skinning
		# on distant walkers, preserving elapsed gait time and snow contact.
		if v.stride>0.:interval=mini(interval,2)
		if cycle>1 and d>3. and (cycle+v.id)%interval!=0:continue
		var elapsed:float=v.elapsed
		v.elapsed=.0
		var pose:String=v.pose
		var amount:=.76+.18*sin(time*1.53+v.offset)
		if pose=="cat" or v.stride>0. and d<1.38:
			pose="cat"
			var nearby:=1.-smoothstep(.77,1.91,d)
			v.reaction=lerpf(v.reaction,nearby,1.-exp(-elapsed*3.1))
			amount=.87*v.reaction
		elif pose=="talk" or pose=="listen":
			var speaking:=sin((time+v.offset)*.81)+.21*cos(1.47*time+v.offset)
			pose="talk" if speaking>.02 else "listen"
			amount*=smoothstep(.0,.48,absf(speaking))
		elif pose=="wave":
			amount*=smoothstep(.66,.93,cos((time-9.)*.72))
		# The wall and the recess shelter the queue. Close scarves and canopies
		# respond to the same gust with a small local eddy, not independent loops.
		var lee:=maxf(smoothstep(21.86,25.25,absf(actor.position.x)),smoothstep(.72,4.52,actor.position.z))
		var turbulence:float=.93+.07*sin(time*3.1+actor.position.z*.76+actor.position.x)
		actor.wind=wind*lerpf(.29,1.,lee)*turbulence
		actor.tick(elapsed,v.speed,cat,pose,amount)
		if v.prop:v.prop.update(time,actor.wind)
		if v.from.y<.01 and actor.position.distance_squared_to(eye)<256.:
			for side in [-1,1]:
				var toe:Vector3=actor.sole(side)
				tracks.support(v.id*2+(1 if side>0 else 0),Vector3(toe.x,0,toe.z),actor.rotation.y,toe.y,actor.stature,actor.fade)
		else:
			tracks.release(v.id*2)
			tracks.release(v.id*2+1)
		_breath(v)
