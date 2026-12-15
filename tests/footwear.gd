extends SceneTree
const Actor = preload('res://memory/opera/patrons/patron.gd')
## Imported heel and tread height, local +Y and moving grip position.
## Contact is evaluated on actual skinned vertices, not ankle locators.
const variants = [2,1,0,5,4,1,5,3]
const ids = [37,39,42,44,47,48,54,69]

func _initialize():
	probe.call_deferred()

func probe():
	var camera:=Camera3D.new()
	root.add_child(camera)
	camera.position=Vector3(0,1.3,-1.7)
	camera.current=true
	var failed:=false
	for kind in 8:
		var human:=Actor.new()
		root.add_child(human)
		if ids[kind] in [37,44]:human.prop="flowers"
		if ids[kind]==39:human.prop="umbrella"
		human.build(variants[kind],ids[kind])
		if not human.close or human.actor.name!="Person"+str(ids[kind]):
			push_error("Missing close garment "+str(ids[kind]))
			quit(1)
			return
		var mesh:Mesh=human.actor.mesh
		var vert:PackedVector3Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var uv:PackedVector2Array=mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var weights=mesh.surface_get_arrays(0)[Mesh.ARRAY_WEIGHTS]
		var indices=mesh.surface_get_arrays(0)[Mesh.ARRAY_BONES]
		var skin:Skin=human.actor.skin
		var target=[-1,-1]
		var heel=[PackedVector3Array(),PackedVector3Array()]
		var tips=[PackedVector3Array(),PackedVector3Array()]
		var samples=[PackedVector3Array(),PackedVector3Array()]
		for i in skin.get_bind_count():
			var n:=str(skin.get_bind_name(i))
			if n=="FootL":target[0]=i
			if n=="FootR":target[1]=i
		print(ids[kind]," vertices ",vert.size()," foot binds ",target)
		for k in vert.size():
			var p:=vert[k]
			if p.y>.04:continue
			var foot:=-1
			var rigid:=false
			for i in 4:
				if indices[k*4+i] in target and weights[k*4+i]>.9999:
					foot=target.find(indices[k*4+i])
					rigid=true
			if not rigid:
				push_error("A sole vertex is not rigidly weighted: "+str(p))
				quit(1)
				return
			samples[foot].append(p)
			if p.z>.04:heel[foot].append(p)
			if p.z<-.09:tips[foot].append(p)
		var penetration:=0.
		var worst_heel:=0.
		var worst_toe:=0.
		var peak:=0.
		var speed:=1.52 if ids[kind]==69 else .966
		var a:=.0
		var handle:=.0
		for f in 180:
			var rx:=f/60.*.41
			human.rotation.y=rx
			human.position-=human.basis.z*speed/60.
			human.wind=.46+.37*sin(.06*f)
			human.tick(1./60.,speed,Vector3(0,1.4,-5.7))
			if human.prop!="":
				var palm:=human.rig.get_bone_global_pose(human.rig.find_bone("PalmR"))
				var center:Vector3=human.rig.to_global(palm*Vector3(-.024,-.056,-.014))
				var axis:Vector3=(palm.basis*Vector3.FORWARD).normalized()
				handle=maxf(handle,center.distance_to(human.grip()))
				if absf(axis.dot(human.handle_basis().y))<.9999:failed=true
			for j in 2:
				var bind:int=target[j]
				var bone:=human.rig.find_bone(skin.get_bind_name(bind))
				var pose:Transform3D=human.rig.global_transform*human.rig.get_bone_global_pose(bone)*skin.get_bind_pose(bind)
				var min_y:=minimum(pose,samples[j])
				peak=maxf(min_y,peak)
				penetration=minf(min_y,penetration)
				if absf(human._soles[j].y)<.00001:
					a+=1.
					worst_heel=maxf(worst_heel,absf(minimum(pose,heel[j])))
					worst_toe=maxf(worst_toe,absf(minimum(pose,tips[j])))
		print("Grip error mm ",1000.*handle," contact ",ids[kind]," vertices ",samples[0].size()+samples[1].size()," probes ",int(a)," | min/toe/heel/peak (mm) ",Vector4(penetration,worst_toe,worst_heel,peak)*1000.)
		if handle>.0001 or peak<.04 or maxf(worst_toe,worst_heel)>.0005 or penetration<-.0005 or a<80:failed=true
		human.free()
	for hz in [30,60,120]:
		if not _walk_on_marks(hz):failed=true
	print("Boot and grip tests ","FAILED" if failed else "OK")
	quit(1 if failed else 0)

func minimum(pose:Transform3D, sample:PackedVector3Array) ->float:
	var low:=INF
	for p in sample:
		low=minf(low,(pose*p).y)
	return low

# A height-only test cannot catch a foot sliding along a perfectly flat floor.
# Measure the same two material points while the sole is flat. Allow heel and
# toe roll during weight transfer. Exercise a curve and a full stop separately.
func _walk_on_marks(hz:int) -> bool:
	var dt:=1./hz
	var slip:=0.
	var probes:=0
	var longest:=0.
	var worst_turn:=0.
	for id in [58,65,69]:
		for mode in 3:
			var guest:=Actor.new()
			root.add_child(guest)
			guest.build(5,id)
			var last:=[Transform3D.IDENTITY,Transform3D.IDENTITY]
			var planted:=[false,false]
			for frame in range(hz*5):
				var t:=frame*dt
				if mode==1:guest.rotation.y=1.56*smoothstep(.71,2.14,t)
				var speed:=1.06 if mode!=2 else 1.06*(1.-smoothstep(.97,1.31,t)+smoothstep(2.34,3.11,t))
				guest.position-=guest.basis.z*speed*dt
				guest.tick(dt,speed,Vector3(0,0,-10))
				for j in 2:
					var f:=guest.rig.find_bone("FootR" if j else "FootL")
					var h:=guest.rig.find_bone("ThighR" if j else "ThighL")
					var boot:=guest.rig.get_bone_global_pose(f)
					var hip:=guest.rig.get_bone_global_pose(h).origin
					longest=maxf(longest,hip.distance_to(boot.origin))
					var world:=guest.rig.global_transform*boot
					var holds:=absf(guest.sole(2*j-1).y)<.00001
					if holds and planted[j]:
						for point in [Vector3(0,-.09,.075),Vector3(0,-.09,-.14)]:
							var drift:float=(last[j]*point).distance_to(world*point)
							slip=maxf(slip,drift)
							if mode==1:worst_turn=maxf(worst_turn,drift)
							probes+=1
					planted[j]=holds
					last[j]=world
			guest.free()
	print("Soles ",hz," Hz, ",probes," probes. Peak slide mm ",slip*1000.,", turn mm ",worst_turn*1000.,", reach m ",longest)
	return slip<.001 and longest<.8161 and probes>hz*20
