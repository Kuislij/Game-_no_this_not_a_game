extends Node3D
## Авторская зимняя миниатюра по мотивам донецкого Парка кованых фигур.
## Все координаты локальны. Вместо отдельных узлов для каждого прута
## собираем повторяющиеся детали одного материала в одну статическую сетку.

const IRON := Color("172b49")
const STEEL := Color("34587a")
const BLUE := Color("426991")
const ICE := Color("b9d8ee")
const SNOW := Color("f5fcff")
const BRASS := Color("d69247")
const GOLD := Color("ffc162")
const LIGHT := Color("ffe6a1")
const PINE := Color("185268")
const JADE := Color("24968a")
const MINT := Color("6dcfba")
const RUBY := Color("9e0e37")
const RED := Color("ef2046")
const CORAL := Color("ff596b")

var _shapes := {}
var _batches := {}
var _lit_count := 0
var _sparks := {}
var _petals := {}


func _ready() -> void:
	_shapes = {
		"box": BoxMesh.new(),
		"rod": _cylinder(6, 1.0),
		"disk": _cylinder(24, 1.0),
		"cone": _cylinder(9, 0.0),
		"foot": _cylinder(8, 0.72),
		"orb": _sphere(),
		"petal": _petal(),
	}
	_terrace()
	_arch(-2.2, 0.81)
	_arch(1.05, 1.0)
	_bouquet()
	_hourglass(Vector3(-6.48, 0.47, 1.7))
	_horseshoe(Vector3(6.48, 0.47, 1.55))
	_commit()
	set_lit_buds(_lit_count)


## В мини-игре бутоны загораются слева направо. Ноль сбрасывает индикацию.
func set_lit_buds(count: int) -> void:
	_lit_count = clampi(count, 0, 3)
	for index: int in _sparks:
		_sparks[index].visible = index < _lit_count
	for mat: StandardMaterial3D in _petals:
		var lit: bool = _petals[mat] < _lit_count
		mat.emission = mat.albedo_color.lerp(GOLD, 0.41 if lit else 0.0)
		mat.emission_energy_multiplier = 0.72 if lit else 0.25


func _cylinder(sides: int, top: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.height = 1.0
	mesh.top_radius = top
	mesh.bottom_radius = 1.0
	mesh.radial_segments = sides
	mesh.rings = 0
	return mesh


func _sphere() -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 8
	mesh.rings = 3
	return mesh


func _add(shape: String, color: Color, pos: Vector3, size: Vector3, rotation := Basis.IDENTITY, bud := -1) -> void:
	var key := [color, bud]
	if not _batches.has(key):
		var batch := SurfaceTool.new()
		batch.begin(Mesh.PRIMITIVE_TRIANGLES)
		_batches[key] = batch
	var transform_3d := Transform3D(rotation.scaled_local(size), pos)
	_batches[key].append_from(_shapes[shape], 0, transform_3d)


func _commit() -> void:
	for key in _batches:
		var color: Color = key[0]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		if color == LIGHT:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		elif color in [BRASS, GOLD, STEEL, IRON, JADE, RUBY, RED, CORAL]:
			mat.metallic = 0.22
			mat.roughness = 0.32
		if color in [RUBY, RED, CORAL, GOLD]:
			mat.emission_enabled = true
			mat.emission = color
			mat.emission_energy_multiplier = 0.25
		if color in [RUBY, RED, CORAL]:
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			_petals[mat] = key[1]
		var node := MeshInstance3D.new()
		node.mesh = _batches[key].commit()
		node.material_override = mat
		add_child(node)
	_batches.clear()
	_shapes.clear()


func _box(center: Vector3, size: Vector3, color: Color) -> void:
	_add("box", color, center, size)


func _ball(center: Vector3, radius: float, color: Color) -> void:
	_add("orb", color, center, Vector3.ONE * radius)


func _disk(center: Vector3, radius: float, height: float, color: Color) -> void:
	_add("disk", color, center, Vector3(radius, height, radius))


func _up(direction: Vector3) -> Basis:
	return Basis(Quaternion(Vector3.UP, direction.normalized()))


func _rod(a: Vector3, b: Vector3, radius: float, color: Color) -> void:
	_add("rod", color, a.lerp(b, 0.5), Vector3(radius, a.distance_to(b) + 0.018, radius), _up(b - a))


func _terrace() -> void:
	for layer in [
		[0.125, 0.25, 17.80, 9.40, STEEL],
		[0.24, 0.07, 17.84, 9.44, BRASS],
		[0.32, 0.12, 17.74, 9.34, BLUE],
		[0.42, 0.10, 17.78, 9.38, SNOW]
	]:
		_box(Vector3(0, layer[0], 0), Vector3(layer[2], layer[1], layer[3]), layer[4])
	for i in 3:
		_box(Vector3(0, 0.075 + 0.13 * i, 4.77 - 0.14 * i), Vector3(4.3 - 0.3 * i, 0.15, 0.38), ICE)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			_box(Vector3(side * (2.92 + 1.63 * i), 0.49, 4.12), Vector3(1.56, 0.07, 0.86), ICE)
		for tree in [
			Vector3(7.42, 4.86, -2.94), Vector3(5.43, 3.19, -2.81),
			Vector3(3.64, 4.15, -3.48), Vector3(8.06, 2.57, -1.32)
		]:
			_fir(Vector3(side * tree.x, 0.47, tree.z), tree.y)
		for i in 6:
			var p := Vector3(side * (2.72 + i * 1.05), 0.61, 3.71)
			var spread := 0.51 + sin(i * 5.2) * 0.08
			_add("orb", PINE, p, Vector3(spread, spread, 0.54))
			_add("orb", SNOW, p + Vector3.UP * 0.25, Vector3(spread, spread * 0.64, 0.56))
			_ball(p + Vector3(0.0, 0.07, 0.53), 0.082, LIGHT)
	for j in 4:
		for i in 5:
			_box(Vector3((i - 2) * 1.16, 0.48, -3.9 + j * 1.21), Vector3(1.10, 0.05, 1.15), ICE)


func _fir(base: Vector3, height: float) -> void:
	_rod(base, base + Vector3.UP * height * 0.4, height * 0.042, IRON)
	for i in 4:
		var y := 0.34 + 0.162 * i
		var radius := height * (0.288 - 0.047 * i)
		var rot := Basis(Vector3.UP, 0.6 * i)
		_add("cone", PINE, base + Vector3.UP * (height * y), Vector3(radius, height * 0.442, radius), rot)
		_add("cone", SNOW if i > 0 else ICE, base + Vector3.UP * (height * (y + 0.052)), Vector3(0.945 * radius, height * 0.394, 0.945 * radius), rot)


func _arch(z: float, scale_factor: float) -> void:
	var base := Vector3(0, 0.47, z)
	var outer := 4.12 * scale_factor
	var spring := 3.02 * scale_factor
	var crown := 3.18 * scale_factor
	for sign_x: float in [-1.0, 1.0]:
		var bottom := base + Vector3.RIGHT * sign_x * outer
		var shoulder := bottom + Vector3.UP * spring
		_add("foot", STEEL, bottom + Vector3.UP * 0.32, Vector3(0.50, 0.64, 0.50))
		_disk(bottom + Vector3.UP * 0.62, 0.40, 0.10, GOLD)
		_rod(bottom, shoulder, 0.175, IRON)
		_rod(bottom + Vector3.BACK * 0.145, shoulder + Vector3.BACK * 0.145, 0.042, BRASS)
		for d in [0.0, 0.26]:
			_disk(shoulder - Vector3.UP * d, 0.255, 0.105, GOLD)
		_rod(shoulder, shoulder + Vector3.UP * 0.74, 0.082, IRON)
		_ball(shoulder + Vector3.UP * 0.74, 0.155, LIGHT)
		_scroll(shoulder + Vector3(-sign_x * 0.79, 0.39, 0.0), sign_x, 0.77)
		_scroll(shoulder + Vector3(-sign_x * 0.50, -0.75, 0.0), sign_x, 0.50)
		_rod(shoulder + Vector3(-sign_x * 0.87, -0.40, 0), shoulder, 0.059, IRON)
		_rod(shoulder, shoulder + Vector3(-sign_x * 0.8, 1.37, 0), 0.065, IRON)

	var prev_out := Vector3.ZERO
	var prev_in := Vector3.ZERO
	var bars := 36
	for i in range(bars + 1):
		var angle := PI * i / bars
		var point := base + Vector3(outer * cos(angle), spring + crown * sin(angle), 0)
		var inner := point - Vector3(cos(angle), sin(angle), 0) * 0.48
		if i > 0:
			_rod(prev_out, point, 0.135, IRON)
			_rod(prev_in, inner, 0.08, STEEL)
			if i >= 5 and i < bars - 3:
				_rod(prev_out + Vector3.UP * 0.113, point + Vector3.UP * 0.113, 0.082, SNOW)
			if i % 2 == 1:
				_rod(prev_out, inner, 0.045, BRASS)
			else:
				_rod(prev_in, point, 0.045, BRASS)
				_ball(point + Vector3.BACK * 0.14, 0.085, LIGHT)
		prev_out = point
		prev_in = inner
	var apex := base + Vector3.UP * (spring + crown)
	_disk(apex + Vector3.UP * 0.12, 0.235, 0.16, GOLD)
	_add("orb", LIGHT, apex + Vector3.UP * 0.41, Vector3(0.175, 0.265, 0.175))


func _scroll(center: Vector3, sign_x: float, radius: float) -> void:
	var prev := center
	for i in 26:
		var t := i / 25.0
		var angle := TAU * 1.27 * t
		var point := center + Vector3(sign_x * cos(angle), -sin(angle), 0) * radius * (1.0 - 0.86 * t)
		if i > 0:
			_rod(prev, point, 0.058, IRON)
		prev = point
	_ball(prev, 0.098, GOLD)


func _plinth(base: Vector3, radius: float) -> void:
	_disk(base + Vector3.UP * 0.115, radius, 0.23, BLUE)
	_disk(base + Vector3.UP * 0.245, radius - 0.04, 0.05, BRASS)
	_disk(base + Vector3.UP * 0.345, radius - 0.10, 0.15, IRON)
	_disk(base + Vector3.UP * 0.45, radius - 0.04, 0.10, SNOW)
	_disk(base + Vector3.UP * 0.51, radius - 0.26, 0.045, STEEL)
	for i in 12:
		var a := i * TAU / 12
		_ball(base + Vector3(radius * cos(a), 0.135, radius * sin(a)), 0.064, LIGHT)


func _bouquet() -> void:
	var base := Vector3(0, 0.47, 1.65)
	_plinth(base, 2.22)
	var stem := base + Vector3.UP * 0.53
	_add("foot", BRASS, stem + Vector3.UP * 0.18, Vector3(0.57, 0.36, 0.57))
	_rod(stem, stem + Vector3.UP * 3.38, 0.17, PINE)
	for sign_x: float in [-1.0, 1.0]:
		var branch := stem + Vector3(sign_x * 1.695, 1.64, 0.31)
		_rod(stem + Vector3.UP * 0.30, branch, 0.13, JADE)
		_rod(branch, branch + Vector3.UP * 0.5, 0.11, PINE)
		_rose(branch + Vector3.UP * 0.41, 0.795, sign_x * 0.38, 0 if sign_x < 0 else 2)
		for j in 3:
			var start := stem + Vector3(0, 0.77 + 0.62 * j + 0.13 * sign_x, 0)
			_leaf(start, start + Vector3(sign_x * (1.22 - 0.18 * j), 0.56, 0.61 - 0.39 * j))
		_leaf(branch, branch + Vector3(sign_x * 0.82, 0.50, -0.04))
		_leaf(branch, branch + Vector3(sign_x * 0.23, -0.59, 0.60))
	_rose(stem + Vector3.UP * 3.38, 1.295, 0.13, 1)
	_disk(stem + Vector3.UP * 0.49, 0.31, 0.19, GOLD)
	for j in 16:
		var dir := Vector3.RIGHT.rotated(Vector3.UP, j * TAU / 16.0)
		var rot := Basis(Vector3.UP, j * TAU / 16.0)
		_add("orb", BRASS, stem + dir * 1.34, Vector3(0.52, 0.055, 0.095), rot)
		_ball(stem + dir * 1.79, 0.07, LIGHT)


func _leaf(start: Vector3, end: Vector3) -> void:
	var center := start.lerp(end, 0.5)
	var width := start.distance_to(end)
	_add("orb", JADE, center, Vector3(0.190, 0.54, 0.19) * width, _up(end - start))
	_rod(start, center + Vector3(0, 0.117, 0.16), 0.038, MINT)
	_rod(center + Vector3(0, 0.117, 0.16), end, 0.038, MINT)


func _rose(center: Vector3, radius: float, lean: float, bud: int) -> void:
	var axis := Basis(Vector3.BACK, -lean) * Basis(Vector3.RIGHT, 0.87)
	for ring in 3:
		var count := 7 - ring
		var size := Vector3(1.0 - 0.285 * ring, 1.0 - 0.10 * ring, 1.0 - 0.285 * ring)
		var offset := center + axis.y * (0.18 * ring * radius)
		for i in count:
			var turn := TAU * i / count + 0.72 * ring
			var orientation := axis * Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -0.06 * ring)
			var color: Color = [[RED, RUBY], [CORAL, RED], [RED, CORAL]][ring][i % 2]
			_add("petal", color, offset, size * radius, orientation, bud)
	_add("orb", RUBY, center + axis.y * (0.02 * radius), Vector3(0.625, 0.44, 0.625) * radius, axis, bud)
	_add("orb", RUBY, center + axis.y * (0.69 * radius), Vector3.ONE * (0.184 * radius), axis, bud)
	_sparks[bud] = _sparkles(center, radius, axis)


func _sparkles(center: Vector3, radius: float, axis: Basis) -> MeshInstance3D:
	var sparkles := SurfaceTool.new()
	sparkles.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a := i * TAU / 8.0
		var point := Vector3(cos(a), 0.0, sin(a)) * 1.16 + Vector3.UP * 0.59
		var size := 0.065 if i % 2 == 0 else 0.125
		for j in 4:
			var rot := Basis(Vector3.UP, j * PI * 0.5) * Basis(Vector3.BACK, PI / 2)
			var pos := point + rot.y * (size * 0.5)
			var basis := rot.scaled_local(Vector3(0.34, 1.0, 0.34) * size)
			sparkles.append_from(_shapes.cone, 0, Transform3D(basis, pos))
	var core := Basis.IDENTITY.scaled(Vector3.ONE * 0.172)
	sparkles.append_from(_shapes.orb, 0, Transform3D(core, Vector3.UP * 0.81))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = LIGHT
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var node := MeshInstance3D.new()
	node.mesh = sparkles.commit()
	node.material_override = mat
	node.transform = Transform3D(axis.scaled(Vector3.ONE * radius), center)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Три яруса лепестков собираются из одной гнутой металлической заготовки.
func _petal() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev: Array[Vector3] = []
	for j in 4:
		var row: Array[Vector3] = []
		for i in 7:
			var u := i / 3.0 - 1.0
			var angle := u * 0.72
			var r := float([0.11, 0.67, 0.83, 1.00][j]) * (1.0 - 0.09 * u * u + 0.105 * u)
			var y := float([-0.37, -0.11, 0.38, 0.48][j]) - 0.13 * u * u
			var p := Vector3(r * sin(angle), y, r * cos(angle))
			row.append(p)
			if i > 0 and j > 0:
				for v in [prev[i - 1], row[i - 1], p, prev[i - 1], p, prev[i]]:
					surface.add_vertex(v)
		prev = row
	surface.generate_normals()
	return surface.commit()


func _hourglass(base: Vector3) -> void:
	_plinth(base, 1.59)
	var mid := base + Vector3.UP * 2.02
	for sign_y: float in [-1.0, 1.0]:
		var cap := mid + Vector3.UP * 1.37 * sign_y
		_disk(cap, 1.23, 0.19, STEEL)
		_disk(cap - Vector3.UP * 0.12 * sign_y, 1.11, 0.075, GOLD)
		_disk(cap + Vector3.UP * 0.115 * sign_y, 1.15, 0.07, SNOW)
		var sand := mid + Vector3.UP * (0.65 * sign_y)
		_add("cone", GOLD, sand, Vector3(0.69, 1.12, 0.69), _up(Vector3.DOWN * sign_y))
		for i in 7:
			var angle := i * TAU / 7
			_rod(mid, cap + Vector3(cos(angle), 0, sin(angle)) * 0.90, 0.054, BRASS)
	_ball(mid, 0.166, LIGHT)
	for i in 4:
		var angle := i * PI / 2 + 0.34
		var axis := mid + Vector3(cos(angle), 0, sin(angle)) * 1.07
		_rod(axis - Vector3.UP * 1.33, axis + Vector3.UP * 1.33, 0.101, IRON)
		for y in [-1.08, 0.0, 1.08]:
			_ball(axis + Vector3.UP * y, 0.146, BRASS)
		_ball(axis + Vector3.UP * 1.54, 0.117, LIGHT)


func _horseshoe(base: Vector3) -> void:
	_plinth(base, 1.59)
	var mid := base + Vector3.UP * 2.10
	var prev := Vector3.ZERO
	for i in 27:
		var a := lerpf(-2.51, 2.51, i / 26.0)
		var radial := Vector3(sin(a), -cos(a), 0)
		var p := mid + radial * 1.26
		if i > 0:
			_rod(prev, p, 0.32, BRASS)
			_rod(prev + Vector3.BACK * 0.122, p + Vector3.BACK * 0.122, 0.277, GOLD)
		if i % 3 == 1:
			_ball(p + Vector3.BACK * 0.345, 0.103, IRON)
		if i == 0 or i == 26:
			_add("box", STEEL, p, Vector3(0.76, 0.51, 0.70), Basis(Vector3.BACK, a - PI / 2))
			_ball(p + Vector3.BACK * 0.36, 0.123, LIGHT)
		prev = p
	var pendant := mid + Vector3.UP * 0.14
	for i in 4:
		var d := Vector3.RIGHT.rotated(Vector3.BACK, i * PI / 2)
		_add("cone", LIGHT, pendant + 0.29 * d, Vector3(0.245, 0.60, 0.245), _up(d))
	_ball(pendant, 0.21, GOLD)
	_rod(mid + Vector3.UP * 0.12, mid - Vector3.UP * 1.02, 0.046, BRASS)
