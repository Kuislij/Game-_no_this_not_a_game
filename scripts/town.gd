extends Node3D
## Bake the stationary scenery once per stop, grouping geometry by finish.
const SNOW := Color("f4faff")
const ICE := Color("afcee6")
const STEEL := Color("234267")
const GOLD := Color("ffb649")
const LIGHT := Color("ffecb6")
const WOOD := Color("bd6945")
const DARK := Color("193452")
const BALL := Vector3(4.65, 1.68, 2.3)
var _mesh := {}
var _parts := {}
var index := 0
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.seed = 1312 + index
	_mesh = {"block": BoxMesh.new(), "pine": _cone(8, 0.06),
		"pillar": _cone(10, 1.0), "round": _cone(40, 1.0)}
	for k in [8, 32]:
		var orb := SphereMesh.new()
		orb.radius = 1.0
		orb.height = 2.0
		orb.radial_segments = k
		orb.rings = k / 2
		_mesh["orb%d" % k] = orb
	_island()
	_decoration()
	if index == 1:
		_fountain()
	_commit()


func _cone(sides: int, top: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.height = 1.0
	m.bottom_radius = 1.0
	m.top_radius = top
	m.radial_segments = sides
	m.rings = 0
	return m


func _part(id: String, p: Vector3, size: Vector3, color: Color, glow := false, basis := Basis.IDENTITY) -> void:
	var key := [color, glow]
	if not _parts.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		_parts[key] = tool
	_parts[key].append_from(_mesh[id], 0, Transform3D(basis.scaled_local(size), p))


func _commit() -> void:
	var model := ArrayMesh.new()
	for key in _parts:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = key[0]
		mat.roughness = 0.88
		if key[1]:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_parts[key].set_material(mat)
		_parts[key].commit(model)
	var static_model := MeshInstance3D.new()
	static_model.mesh = model
	add_child(static_model)
	_parts.clear()
	_mesh.clear()


func _island() -> void:
	# Layers of the model railway table, with a thin strip of brass.
	_part("block", Vector3(0,-1.23,0), Vector3(29.35,0.44,23.35), DARK)
	_part("block", Vector3(0,-1,0), Vector3(29.65,0.11,23.65), GOLD)
	_part("block", Vector3(0,-0.65,0), Vector3(29.8,0.61,23.8), STEEL)
	_part("block", Vector3(0,-0.195,0), Vector3(30,0.39,24), SNOW)
	# Compressed snow on the walking paths.
	for x in [-11.4,11.4]:
		_part("block", Vector3(x,0.002,-1.7), Vector3(2.35,0.006,16.75), Color("c2dced"))
	for z in [5.15,6.12,7.09]:
		for i in 17:
			var x := (i - 8) * 1.45 + (0.25 if z > 6 and z < 7 else 0.0)
			_part("block", Vector3(x,0.008,z), Vector3(1.43,0.009,0.955),
				Color("c0daed").lerp(Color("e5f4ff"), rng.randf_range(0,0.6)))
	for i in 85:
		var x := rng.randf_range(-14.6,14.6)
		var z := rng.randf_range(-11.5,11.5)
		if absf(x) > 12.5 or z > 7.7 or z < 4.5:
			_part("orb8", Vector3(x,0,z), Vector3(0.18,0.055,0.13) * rng.randf_range(0.6,1.8), Color("daeef8"))
	# Small pools of frosty light behind the skyline.
	for j in 17:
		var x := j * 1.7 - 13.6
		_part("orb8", Vector3(x,0,-10.9), Vector3(1.6,0.7,1.2), SNOW)
		if j % 3 != 1:
			_tree(Vector3(x,0,-10.7), rng.randf_range(2.6,5.2))
	for s in [-1,1]:
		for j in 6:
			var p := Vector3(13.95 * s,0,-8.5 + j * 3.62)
			_part("orb8", p, Vector3(0.96,0.47,1.4), SNOW)
			if j != 3:
				_tree(p, rng.randf_range(3.2,5.3) if j < 3 else 2.8)
			else:
				_lamp(p,3.8)
		for j in 3:
			_part("orb8", Vector3(s*(10+j*1.7),0,11.1), Vector3(1.3,0.43,0.82), SNOW)
		_tree(Vector3(s*12.7,0,10.8), 3.4)


func _tree(p: Vector3, h: float) -> void:
	_part("pillar", p + Vector3.UP*h*0.2, Vector3(0.05,0.39,0.05)*h, Color("754641"))
	for i in 3:
		var r := 0.3 - 0.057*i
		var y := 0.36 + i*0.195
		var green := [Color("104a59"),Color("14636a"),Color("217672")][i] as Color
		_part("pine", p + Vector3.UP*h*y, Vector3(r,0.44,r)*h, green)
		_part("pine", p + Vector3.UP*h*(y+0.052), Vector3(r*0.92,0.425,r*0.92)*h, SNOW)
	if h > 3.1:
		for i in 14:
			var y := 0.19 + i*0.043
			var r := (1.0-y)*0.367*h
			var spot := p + Vector3(cos(i*1.9)*r, y*h, sin(i*1.9)*r)
			_part("orb8", spot, Vector3.ONE*0.069, GOLD if i%2 else LIGHT, true)


func _lamp(p: Vector3, h: float) -> void:
	var glow := OmniLight3D.new()
	glow.position = p + Vector3.UP*(h-0.18)
	glow.light_color = Color("ffbf76")
	glow.omni_range = h*1.67
	glow.omni_attenuation = 0.84
	glow.light_energy = 0.52
	add_child(glow)
	_part("round", p + Vector3.UP*0.12, Vector3(0.32,0.25,0.32), STEEL)
	_part("pillar", p + Vector3.UP*h*0.5, Vector3(0.083,h,0.083), DARK)
	_part("pillar", p + Vector3.UP*(h-0.44), Vector3(0.26,0.17,0.26), GOLD)
	_part("block", p + Vector3.UP*h, Vector3(0.47,0.72,0.47), LIGHT, true)
	for x in [-0.235,0.235]:
		for z in [-0.235,0.235]:
			_part("block", p + Vector3(x,h,z), Vector3(0.035,0.73,0.035), STEEL)
	_part("pine", p + Vector3.UP*(h+0.5), Vector3(0.5,0.33,0.5), STEEL)
	_part("pine", p + Vector3.UP*(h+0.62), Vector3(0.45,0.32,0.45), SNOW)
	_part("orb8", p + Vector3.UP*(h+0.81), Vector3.ONE*0.1, GOLD, true)


func _decoration() -> void:
	for s in [-1,1]:
		_lamp(Vector3(s*8.6,0,1.45), 3.3)
		_lamp(Vector3(s*8.9,0,10.9), 2.4)
		_bench(Vector3(s*6.25,0,11.06))
		# Garland across the snowy spruce trees in the back.
		for i in 26:
			var t := float(i)/25.0
			var at := Vector3(13.5*t*s, 4.25 + 1.05*cos(t*TAU), -10.6)
			var next := Vector3(13.5*(t+0.04)*s,4.25 + 1.05*cos((t+0.04)*TAU),-10.6)
			_part("orb8", at, Vector3.ONE*0.1, LIGHT if i%3 else GOLD, true)
			_part("pillar", (at+next)*0.5,Vector3(0.023, at.distance_to(next), 0.023), DARK,
				false,Basis(Quaternion(Vector3.UP,(next-at).normalized())))
	_part("pillar",Vector3(0,2.67,-10.6),Vector3(0.083,5.34,0.083),DARK)
	for x in [-13.5,13.5]:
		_part("pillar", Vector3(x,2.67,-10.6),Vector3(0.083,5.34,0.083),DARK)
	# Red letter box and two parcels with ribbons.
	var post := Vector3(-3.3,0,11.0)
	_part("pillar", post + Vector3.UP*0.77, Vector3(0.42,1.54,0.42), Color("dc394a"))
	_part("orb8", post + Vector3.UP*1.53, Vector3(0.47,0.22,0.47), SNOW)
	_part("block", post + Vector3(0,1.21,0.40), Vector3(0.42,0.12,0.05), DARK)
	for i in 2:
		var q := Vector3(2.3+i*0.83,0.33,10.96)
		_part("block",q,Vector3(0.77,0.66,0.74),[Color("ea455d"),Color("39a8b2")][i])
		_part("block",q,Vector3(0.785,0.676,0.16),GOLD)
		_part("block",q,Vector3(0.16,0.68,0.76),GOLD)


func _bench(p: Vector3) -> void:
	for x in [-1.12,1.12]:
		_part("block",p+Vector3(x,0.32,0),Vector3(0.12,0.64,0.65),DARK)
		_part("block",p+Vector3(x,0.88,0.32),Vector3(0.1,0.73,0.1),DARK)
	for k in 3:
		_part("block", p+Vector3(0,0.59,k*0.22-0.22), Vector3(2.84,0.13,0.185), WOOD)
		_part("block", p+Vector3(0,0.8+k*0.19,0.34), Vector3(2.84,0.145,0.1), WOOD)
	_part("block", p+Vector3(0,1.29,0.34), Vector3(2.88,0.095,0.16), SNOW)


func _fountain() -> void:
	var base := Vector3(BALL.x,0,BALL.z)
	for i in 3:
		_part("round",base + Vector3.UP*(0.1+0.19*i),Vector3(1.6-i*0.16,0.19,1.6-i*0.16),
			[STEEL,Color("65dff4"),DARK][i],i==1)
	_part("orb32", BALL, Vector3.ONE*1.15, Color("ceddea"))
	# Twelve dark pentagons at the vertices of an icosahedron.
	_mesh["pentagon"] = _cone(5,0.93)
	for i in 12:
		var n := Vector3.UP if i == 0 else Vector3.DOWN
		if i >= 2:
			var phi := TAU*(i-2)/10
			n = Vector3(cos(phi)*2,1.0 if i%2 == 0 else -1.0,sin(phi)*2).normalized()
		_part("pentagon", BALL+n*1.107, Vector3(0.378,0.094,0.378), DARK, false,
			Basis(Quaternion(Vector3.UP,n)))
