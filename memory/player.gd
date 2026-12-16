extends CharacterBody3D
## Metric controller. The camera tracks a smoothed point above the spine, never a bone.
signal foot(at: Vector3, heading: float)
signal landed(at: Vector3)
var hero
var arm := SpringArm3D.new()
var view := Camera3D.new()
var yaw := 0.0
var pitch := -0.22
var shake := 0.22
var impact := 0.0
var jump := -1.0
var anticipation:=0.0
var duration := 0.0
var origin := Vector3.ZERO
var goal := Vector3.ZERO
var travelled := 0.0
var action := ""
var action_left := 0.0
var side := 1.0
var speed := 0.0
var yaw_rate := 0.
var reach := 1.54
var shape := CapsuleShape3D.new()
var keys := Vector2.ZERO

func _ready():
	collision_layer = 4
	collision_mask = 3
	floor_snap_length = 0.12
	safe_margin = 0.002
	var col := CollisionShape3D.new()
	shape.radius = 0.112
	shape.height = 0.317
	col.shape = shape
	col.position.y = 0.159
	add_child(col)
	hero = preload("res://memory/cat/tabby/hero.tscn").instantiate()
	add_child(hero)
	add_child(arm)
	arm.top_level = true
	arm.add_child(view)
	arm.margin = 0.05
	arm.collision_mask = 1
	arm.add_excluded_object(get_rid())
	var ball := SphereShape3D.new()
	ball.radius = 0.082
	arm.shape = ball
	view.near = 0.032
	view.far = 460
	view.fov = 58

func spawn(p: Vector3, direction: float):
	position = p + Vector3.UP*0.005
	yaw = direction
	hero.rotation.y = yaw
	pitch = -0.21
	velocity = Vector3.ZERO
	speed = 0
	yaw_rate = 0.
	jump = -1
	action_left = 0
	impact = 0
	travelled = 0
	hero.pose(0.,0.,-1.,"")
	orbit(1.0)

func orbit(dt: float):
	var follow := position + Vector3.UP*(0.39 + 0.14*maxf(0,sin(jump*PI)))
	arm.position = arm.position.lerp(follow,1.0-exp(-dt*17.0))
	arm.rotation = Vector3(pitch+shake*impact*0.055,yaw,0)
	arm.spring_length = reach
	view.fov = lerpf(view.fov,58.0+1.6*speed,1.0-exp(-dt*4.0))
	impact = maxf(0,impact-dt*4.2)

func gesture(kind: String, seconds: float):
	action = kind
	action_left = seconds

func pose(dt: float, pace := 0.0):
	action_left = maxf(0,action_left-dt)
	hero.pose(dt,pace,jump,action if action_left > 0 else "")

func _arc(a: Vector3,b: Vector3,u: float) -> Vector3:
	# Lift before advancing, then pull the hind feet over the lip.
	var h := 0.28 + absf(b.y-a.y)*0.46
	return a.lerp(b, smoothstep(0,1,u))+Vector3.UP*(4.0*h*u*(1-u))

func can_land(p: Vector3) -> bool:
	var gap := p-position
	var horizontal := Vector3(gap.x,0,gap.z)
	if jump >= 0 or absf(gap.y)>0.98 or horizontal.length()>1.95:
		return false
	if horizontal.normalized().dot(Vector3.FORWARD.rotated(Vector3.UP,yaw)) < 0.05:
		return false
	var world := get_world_3d().direct_space_state
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = shape
	probe.collision_mask = 3
	for i in range(1,17):
		var at := _arc(position,p,i/16.0)
		probe.transform = Transform3D(Basis.IDENTITY,at+Vector3.UP*0.18)
		if not world.intersect_shape(probe,1).is_empty():
			return false
	for offset in [Vector3.ZERO,Vector3.LEFT*0.09,Vector3.RIGHT*0.09,Vector3.FORWARD*0.11,Vector3.BACK*0.11]:
		var at: Vector3 = p+offset
		var ray := PhysicsRayQueryParameters3D.create(at+Vector3.UP*0.05,at-Vector3.UP*0.065,1)
		var hit := world.intersect_ray(ray)
		if hit.is_empty() or hit.normal.y<0.92:
			return false
	return true

func leap(p: Vector3):
	if not can_land(p):
		return
	origin = position
	goal = p+Vector3.UP*0.003
	jump = 0.0
	yaw_rate=0.
	anticipation=.11
	gesture("crouch",.12)
	duration = 0.38 + origin.distance_to(goal)*0.16
	velocity = Vector3.ZERO
	speed = 0.0

func face(p: Vector3, weight: float):
	var angle := atan2(position.x-p.x,position.z-p.z)
	hero.rotation.y = lerp_angle(hero.rotation.y,angle,weight)

# A reversal takes several steps. Brake into the arc, rather than reversing
# the velocity vector while the four feet and the camera stay in place.
func _steer(target:float,dt:float)->float:
	var delta:=angle_difference(hero.rotation.y,target)
	if absf(delta)>PI-.035 and absf(yaw_rate)>.6:
		delta=signf(yaw_rate)*(TAU-absf(delta))
	hero.corner.look=delta
	var desired:=clampf(10.5*delta,-6.7,6.7)
	yaw_rate=move_toward(yaw_rate,desired,dt*57.)
	var step:=yaw_rate*dt
	if signf(step)==signf(delta) and absf(step)>absf(delta):
		step=delta
		yaw_rate=.0
	hero.rotation.y=wrapf(hero.rotation.y+step,-PI,PI)
	return absf(delta)

func walk(dt: float, input: Vector2, run: bool, ledge: bool):
	if jump >= 0.0:
		# Step round on the support before compressing for the leap.
		var aim:=atan2(position.x-goal.x,position.z-goal.z)
		if anticipation>0. and absf(angle_difference(hero.rotation.y,aim))>.24:
			_steer(aim,dt)
			hero.pose(dt,.0,-1.,"")
			orbit(dt)
			return
		if anticipation>0.:
			yaw_rate=0.
			anticipation-=dt
			face(goal,1.-exp(-dt*27.))
			hero.pose(dt,0.,-1.,"crouch")
			orbit(dt)
			return
		face(goal,1.0)
		action_left=0.
		jump = minf(1,jump+dt/duration)
		position = _arc(origin,goal,jump)
		if jump >= 1:
			jump = -1.0
			impact = 1
			gesture("land",0.24)
			landed.emit(position)
		pose(dt)
		orbit(dt)
		return
	var dir := Vector3(input.x,0,input.y).rotated(Vector3.UP,yaw).limit_length()
	var next:=Vector3(velocity.x,0,velocity.z)
	if dir.length_squared()>.0001:
		var start:float=hero.rotation.y
		var error:=_steer(atan2(-dir.x,-dir.z),dt)
		var full:float=dir.length()*(.87 if ledge else (3.4 if run else 1.35))
		var corner:=smoothstep(.15,1.8,error)
		var limit:=lerpf(full,minf(full,.64 if not run else .96),corner)
		var pace:=move_toward(next.length(),limit,dt*(16. if corner>.16 and next.length()>limit else 10.))
		next=Vector3.FORWARD.rotated(Vector3.UP,lerp_angle(start,hero.rotation.y,.5))*pace
	else:
		yaw_rate=0.
		next=next.move_toward(Vector3.ZERO,dt*15.)
	if ledge and next.length()>0.01:
		# Allow motion along the cornice, gently cancel only the unsupported component.
		for axis in [0,2]:
			var ahead := position
			ahead[axis] += signf(next[axis])*0.145
			var ray := PhysicsRayQueryParameters3D.create(ahead+Vector3.UP*0.045,ahead-Vector3.UP*0.15,1)
			if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
				next[axis] = 0
	velocity = next+Vector3.UP*maxf(-9,velocity.y-15*dt)
	var was := position
	move_and_slide()
	var dist := Vector2(position.x-was.x,position.z-was.z).length()
	speed = dist/maxf(dt,0.0001)
	if speed > 0.02:
		tracks(dist,is_on_floor())
	pose(dt,speed)
	orbit(dt)

func tracks(dist:float,grounded:bool):
	travelled+=dist
	var stride:=.33 if speed>2. else .208
	if travelled>=stride and grounded:
		travelled=fmod(travelled,stride)
		side*=-1
		foot.emit(position+Vector3(side*.042,0,.087).rotated(Vector3.UP,hero.rotation.y),hero.rotation.y)
