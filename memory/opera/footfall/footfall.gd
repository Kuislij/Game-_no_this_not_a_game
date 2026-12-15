extends Node3D
## World-space points on the snow. Forward is -Z at yaw=0. Distances in m.
## One support id per sole. Call release(id) when the shoe leaves the snow.

const TREAD := preload("res://memory/opera/footfall/track.gdshader")
const SHADOW := preload("res://memory/opera/footfall/support.gdshader")
const PLUME := preload("res://memory/opera/footfall/powder.gdshader")
const RELIEF := preload("res://memory/opera/footfall/relief.png")
const BOOT := Vector2(.192,.384)
const HALO := Vector2(.60,.78)
const PLUME_COUNT := 72
const SUPPORT_COUNT := 176

var _fresh:MultiMesh
var _old:MultiMesh
var _shadow:MultiMesh
var _dust:MultiMesh
var _fresh_next := 0
var _old_next := 0
var _next_puff := 0
var _used := {}
var _vacant := PackedInt32Array()
var _age := PackedFloat32Array()
var _cloud := PackedColorArray()
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 152618
	var soles := _sheet(BOOT)
	_old = _pool("OldSnow",soles,TREAD,448,-9)
	_fresh = _pool("Tracks",soles,TREAD,896,-8)
	_shadow = _pool("Underfoot",_sheet(HALO),SHADOW,SUPPORT_COUNT,-7)
	_dust = _pool("SnowDust",_sheet(Vector2(.8,.8),32),PLUME,PLUME_COUNT,2)
	_age.resize(PLUME_COUNT)
	_age.fill(2.)
	_cloud.resize(PLUME_COUNT)
	set_process(false)

func _sheet(span:Vector2, count:int=1) -> Mesh:
	var points := PackedVector3Array()
	var coords := PackedVector2Array()
	var ids := PackedVector2Array()
	var triangles := PackedInt32Array()
	for i in count:
		var offset := 4*i
		for p in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			points.append(Vector3((p.x-.5)*span.x,0,(p.y-.5)*span.y))
			coords.append(p)
			ids.append(Vector2(i,float(i<9)))
		triangles.append_array(PackedInt32Array([0+offset,1+offset,2+offset,0+offset,2+offset,3+offset]))
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_TEX_UV] = coords
	data[Mesh.ARRAY_TEX_UV2] = ids
	data[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.custom_aabb = AABB(Vector3(-span.x*.5,-.001,-span.y*.5),
		Vector3(span.x,.35 if count>1 else .005,span.y))
	return mesh

func _pool(label:String, shape:Mesh, shader:Shader, limit:int, priority:int) -> MultiMesh:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = priority
	if shader==TREAD:
		material.set_shader_parameter("relief",RELIEF)
	var pool := MultiMesh.new()
	pool.transform_format = MultiMesh.TRANSFORM_3D
	pool.use_custom_data = true
	pool.mesh = shape
	pool.instance_count = limit
	pool.visible_instance_count = 0
	var batch := MultiMeshInstance3D.new()
	batch.name = label
	batch.multimesh = pool
	batch.material_override = material
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
	return pool

func _at(point:Vector3, yaw:float, factor:float, rise:float) -> Transform3D:
	var frame := Basis(Vector3.UP,yaw).scaled(Vector3.ONE*maxf(.05,factor))
	return global_transform.affine_inverse()*Transform3D(frame,point+Vector3.UP*rise)

func _put(pool:MultiMesh, slot:int, pose:Transform3D, data:Color) -> void:
	pool.set_instance_transform(slot,pose)
	pool.set_instance_custom_data(slot,data)
	if pool.visible_instance_count<=slot:
		pool.visible_instance_count = slot+1

func _print(point:Vector3, yaw:float, side:int, factor:float, strength:float, style:int, old:bool) -> void:
	var channel := (float(posmod(style,4))+.5)*.25
	var pressure := clampf(strength*_rng.randf_range(.86,1.05),0.,1.)
	var stamp_data := Color(channel,float(side>0),pressure,_rng.randf())
	var xf := _at(point,yaw,factor,.00084)
	if old:
		_put(_old,_old_next,xf,stamp_data)
		_old_next = (_old_next+1)%_old.instance_count
	else:
		_put(_fresh,_fresh_next,xf,stamp_data)
		_fresh_next = (_fresh_next+1)%_fresh.instance_count

func stamp(world_position:Vector3, yaw:float, side:int=1, foot_scale:float=1.,
		strength:float=1., style:int=-1) -> void:
	# A given walker has the same tread on both feet.
	var variant := roundi(foot_scale*39.) if style<0 else style
	_print(world_position,yaw,side,foot_scale,strength,variant,false)
	puff(world_position,yaw,foot_scale,strength)

func support(id:int, world_position:Vector3, yaw:float, sole_height:float=0.,
		foot_scale:float=1., visibility:float=1.) -> void:
	if not _used.has(id):
		var slot := _shadow.visible_instance_count
		if not _vacant.is_empty():
			slot = _vacant[-1]
			_vacant.resize(_vacant.size()-1)
		if slot>=SUPPORT_COUNT:
			return
		_used[id] = slot
	var lift := clampf(sole_height/(.36*maxf(.15,foot_scale)),0.,1.)
	_put(_shadow,_used[id],_at(world_position,yaw,foot_scale,.00062),Color(lift,clampf(visibility,0.,1.),0.))

func release(id:int) -> void:
	if not _used.has(id):
		return
	var slot:int = _used[id]
	_shadow.set_instance_custom_data(slot,Color(1.,0.,0.))
	_vacant.append(slot)
	_used.erase(id)

func puff(world_position:Vector3, yaw:float, scale_factor:float=.36, strength:float=1.) -> void:
	var viewer := get_viewport().get_camera_3d()
	if viewer and viewer.global_position.distance_squared_to(world_position)>49.:
		return
	var slot := _next_puff
	_next_puff = (slot+1)%PLUME_COUNT
	_age[slot] = 0.
	_cloud[slot] = Color(0.,clampf(strength,0.,1.),_rng.randf(),1.)
	_put(_dust,slot,_at(world_position,yaw,scale_factor,.001),_cloud[slot])
	set_process(true)

func _process(dt:float) -> void:
	var active := false
	for slot in _dust.visible_instance_count:
		if _age[slot]>=2.:
			continue
		_age[slot] += dt
		var mark := _cloud[slot]
		mark.r = minf(1.,_age[slot]*.5)
		_dust.set_instance_custom_data(slot,mark)
		active = active or _age[slot]<2.
	if not active:
		_dust.visible_instance_count = 0
		_next_puff = 0
		set_process(false)

func trail(points:PackedVector3Array, stride:float=.68, strength:float=.26, foot_scale:float=1.) -> void:
	if points.size()<2:
		return
	var path := Curve3D.new()
	path.bake_interval = .044
	# Round corners before stepping by arc length. Offset each side of the
	# curve independently to keep left and right lanes distinct on turns.
	for i in points.size():
		var handle := Vector3.ZERO
		if i>0 and i+1<points.size():
			var short := minf(points[i].distance_to(points[i-1]),points[i].distance_to(points[i+1]))
			handle = points[i-1].direction_to(points[i+1])*minf(.86,.29*short)
		path.add_point(points[i],-handle,handle)
	var end := path.get_baked_length()
	var t := minf(.14,end*.5)
	var side := 1 if _rng.randf()>.5 else -1
	var style := _rng.randi_range(0,3)
	while t<end:
		var a := path.sample_baked(maxf(0.,t-.15))
		var b := path.sample_baked(minf(end,t+.15))
		var heading := atan2(a.x-b.x,a.z-b.z)
		var point := path.sample_baked(t)
		point += Vector3.RIGHT.rotated(Vector3.UP,heading)*side*_rng.randf_range(.073,.123)*foot_scale
		var yaw := heading-side*_rng.randf_range(.022,.18)
		_print(point,yaw,side,foot_scale,strength*_rng.randf_range(.52,1.25),style,true)
		t += maxf(.24,stride)*_rng.randf_range(.88,1.12)
		side = -side

func clear() -> void:
	_old.visible_instance_count = 0
	_fresh.visible_instance_count = 0
	_shadow.visible_instance_count = 0
	_dust.visible_instance_count = 0
	_old_next = 0
	_fresh_next = 0
	_next_puff = 0
	_age.fill(2.)
	_used.clear()
	_vacant.clear()
	set_process(false)
