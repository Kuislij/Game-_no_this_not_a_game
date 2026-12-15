extends SceneTree
## Per-pose linear blend skinning on the actual imported hand vertices.
const Holder:=preload("res://memory/arena/first/captain.gd")
const Field:=preload("res://memory/arena/field.gd")
const SHAPE:=[Vector2(-.05,.102),Vector2(-.048,.107),Vector2(-.044,.11),Vector2(-.035,.112),
	Vector2(-.033,.114),Vector2(-.03,.114),Vector2(0,.119),Vector2(.019,.12),Vector2(.028,.114),
	Vector2(.035,.124),Vector2(.04,.125),Vector2(.043,.124),Vector2(.052,.109),Vector2(.07,.103)]
var holder:=Holder.new()
var failed:=false

func _initialize():
	call_deferred("_start")

func clearance(p:Vector3) -> float:
	var r:=Vector2(p.x,p.z).length()
	var edge:=0.
	for i in range(1,SHAPE.size()):
		var low:Vector2=SHAPE[i-1]
		var high:Vector2=SHAPE[i]
		var delta:=(p.y-low.x)/(high.x-low.x)
		if delta<=1.:
			edge=lerpf(low.y,high.y,maxf(delta,0.))
			break
	if p.y<-.05:return maxf(-.05-p.y,r-edge)
	if p.y>.07:return r-.091
	return r-edge

func _start():
	root.add_child(holder)
	holder.dress(0,33,{})
	var skin:=holder.suit.skin
	var data:=holder.suit.mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var blend:PackedInt32Array=data[Mesh.ARRAY_BONES]
	var weights:PackedFloat32Array=data[Mesh.ARRAY_WEIGHTS]
	var labels:=PackedInt32Array()
	var channels:=PackedInt32Array()
	var picks:=PackedInt32Array()
	for i in skin.get_bind_count():
		var label:=skin.get_bind_name(i)
		labels.append(holder.ids[label])
		channels.append(int(str(label)[6]) if label.begins_with("finger") else (0 if label.begins_with("wrist") or label.begins_with("meta") else -1))
	for i in positions.size():
		if channels[blend[i*4]]>=0:picks.append(i)
	var worst_stretch:=0.
	var smallest:=0.
	var widest:=0.
	for frame in range(73):
		var t:=frame/24.
		holder.pose(t,0.,0.,0,smoothstep(.5,1.92,t))
		var tr:Array[Transform3D]=[]
		var inv:=holder.cup_pose.affine_inverse()
		for i in labels.size():
			tr.append(inv*holder.skeleton.get_bone_global_pose(labels[i])*skin.get_bind_pose(i))
		var pads:=[1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.,1.]
		for i in picks:
			var p:=Vector3.ZERO
			for k in range(i*4,i*4+4):
				if weights[k]>0.:p+=(tr[blend[k]]*positions[i])*weights[k]
			var index:=channels[blend[i*4]]+(6 if positions[i].x<0 else 0)
			pads[index]=minf(pads[index],clearance(p))
		for s:String in [".L",".R"]:
			var lo:="lowerarm01"+s
			var key:="wrist"+s
			var error:=holder._at(key).distance_to(holder._at(lo))-holder._origin(key).distance_to(holder._origin(lo))
			worst_stretch=maxf(worst_stretch,absf(error))
		smallest=minf(smallest,pads.min())
		widest=maxf(widest,maxf(pads.slice(0,6).min(),pads.slice(6).min()))
		if frame%18==0:
			print("Cup ",t," mm ",pads.map(func(x):return snappedf(x*1000,.1)))
	print("Max wrist deviation / max penetration / max separation (mm) ",Vector3(worst_stretch,-smallest,widest)*1000.)
	if widest>.001 or smallest<-.001 or worst_stretch>.001 or picks.is_empty():
		push_error("Hand contact outside tolerance")
		failed=true
	var field:=Field.new()
	root.add_child(field)
	field.build()
	var m:=field.roster
	for t:float in [6.25,7.27,8.7,9.81,10.43,12.,15.]:
		field.tick(4.5+t,t)
		var table:=[]
		for c in [[1,1,0,0,Vector3(-.092,.083,-.045)],[2,0,0,1,Vector3(.078,.087,-.045)],[0,1,2,0,Vector3(-.054,-.082,-.134)],[0,0,1,1,Vector3(.032,-.054,-.121)],[4,0,1,1,Vector3(-.082,.071,-.056)],[4,1,2,0,Vector3(.042,-.13,-.126)],[3,1,1,0,Vector3(-.039,.068,-.054)]]:
			table.append(roundi(1000.*m[c[0]].player.palm_center(c[1]).distance_to(m[c[2]].player.shoulder(c[3],c[4]))))
		var expected:=[6.21,7.14,7.18,6.52,9.71,9.71,8.52]
		for i in table.size():
			if t>=expected[i] and table[i]>30:
				push_error("Arm %d missed shoulder at %.3f" % [i,t])
				failed=true
		print("Hug mm ",t," ",table)
	_stop_and_turn(field)
	_supporters()
	for speed:float in [.85,2.1,3.8,4.5]:
		_plant(m[0].player,speed)
	_transition(m[0].player)
	quit(1 if failed else 0)

func _plant(player:Node3D,speed:float):
	player.stride=clampf(.755*speed+.34,1.1,3.24)
	var start:=Vector3.ZERO
	var drift:=0.
	var clearance_error:=0.
	# Boot is loaded across the sole during the flat portion of the stride.
	for i in range(6,17):
		var travel:float=(1.+i*.01-.11*cos(player.phase))*player.stride
		player.pose(.34,travel,speed,0,0.)
		var ankle:Vector3=player._at("foot.L")
		var basis:Basis=player._delta("foot.L")
		var toe:=ankle+basis*Vector3(0,-.09853,.178)+Vector3.BACK*travel
		if i==6:start=toe
		drift=maxf(drift,absf(start.z-toe.z))
		clearance_error=maxf(clearance_error,absf(toe.y))
	print("Loaded foot at ", speed," m/s, Z and Y error mm ",Vector2(drift,clearance_error)*1000.)
	if drift>.004 or clearance_error>.005:
		push_error("Boot lost contact")
		failed=true

func _stop_and_turn(field:Field):
	# Track both boots in world space while the front six decelerate and turn.
	var previous:Dictionary={}
	var contacts:=0
	var slide:=0.
	var step:=0.
	for i in range(252,600):
		var t:=i/60.
		field.tick(4.5+t,t)
		for j in 6:
			var who=field.roster[j].player
			for k in 2:
				var key:=j*2+k
				var bone:String="foot"+who.SIDES[k]
				var toe:Vector3=who.transform*(who.rig.transform*(who._at(bone)+who._delta(bone)*Vector3(0,-.09853,.178)))
				if previous.has(key):
					var old:Vector3=previous[key]
					if maxf(old.y,toe.y)<.006:
						slide=maxf(slide,old.distance_to(toe))
						contacts+=1
					if j==0 and i<=267:
						step=maxf(step,old.distance_to(toe))
				previous[key]=toe
	print("Turf contacts ",contacts," / max slide / first stop step (mm at 60 Hz) ",Vector2(slide,step)*1000.)
	if contacts<1900 or slide>.03 or step>.068:
		push_error("Boot slipped on the turf or snapped at the stop")
		failed=true

func _supporters():
	var fans:=preload("res://memory/arena/supporters.gd").new()
	root.add_child(fans)
	fans.build()
	var previous:Dictionary={}
	var travel:=0.
	var reach:=0.
	var gap:=0.
	var back_reach:=0.
	var back_elbow:=0.
	for i in range(-60,931):
		var t:=i/60.
		fans.tick(4.5+t,t)
		for f in fans.crowd:
			for j in 2:
				var joint:=f.arms[j*3+1]
				var palm:=f.arms[j*3+2]
				if previous.has(joint):
					var delta:=joint.position.distance_to(previous[joint])
					if f.variant>=0:travel=maxf(travel,delta)
					else:back_elbow=maxf(back_elbow,delta)
				previous[joint]=joint.position
				if f.scarf:
					var grip:Vector3=f.scarf.transform*Vector3((2.*j-1.)*fans.Loom.GRIP,0,0)
					var center:=Vector3(0,.061,-.002) if f.variant>=0 else Vector3(0,.047,.0)
					gap=maxf(gap,grip.distance_to(palm.transform*center))
					var length:=f.arms[j*3].position.distance_to(joint.position)+joint.position.distance_to(palm.position)
					if f.variant>=0:reach=maxf(reach,length)
					else:back_reach=maxf(back_reach,length)
	print("Near stands max elbow step / scarf arm length / all grips gap (mm at 60 Hz) ",Vector3(travel,reach,gap)*1000.)
	print("Back stands max elbow step / scarf arm length (mm at 60 Hz) ",Vector2(back_elbow,back_reach)*1000.)
	if previous.is_empty() or back_reach<.62 or back_elbow>.105 or back_reach>.662 or travel>.105 or reach<.58 or reach>.619 or gap>.0005:
		push_error("Elbow popped or scarf lost contact")
		failed=true
	fans.free()

func _transition(player:Node3D):
	# A 2 m cycle mixes the walk and run. Check the toe-off and the loop seam.
	player.stride=2.
	var previous:=Vector3.ZERO
	var step:=0.
	for i in range(1001):
		var travel:float=(1.+i*.001-.11*cos(player.phase))*player.stride
		player.pose(.34,travel,(player.stride-.34)/.755,0,.0)
		var toe:Vector3=player._at("foot.L")+player._delta("foot.L")*Vector3(0,-.09853,.178)
		if i>0:step=maxf(step,toe.distance_to(previous))
		previous=toe
	print("Walk to run blend max toe step (mm per 0.001 cycle) ",step*1000.)
	if step>.009:
		push_error("Discontinuous walk to run blend")
		failed=true
