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
	for speed:float in [.85,2.1,3.8,4.5]:
		_plant(m[0].player,speed)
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
