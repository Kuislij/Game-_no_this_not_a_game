extends Node3D
## «Донбасс Арена». Миниатюра из двух поверхностей и вывески у южного входа.
## Контуры заданы полуосями X и Z, высотой и долей наклона кровли.

const BAYS := 96
const STEP := TAU / BAYS
const NIGHT := Color("102146")
const STEEL := Color("4a6890")
const ICE := Color("93c7e4")
const SNOW := Color("f5fcff")
const CYAN := Color("80f5ff")
const GOLD := Color("ffbe59")
const GLASS_FOOT := Vector4(7.84, 3.98, 1.27, 0.0)
const GLASS_HEAD := Vector4(8.44, 4.48, 3.24, 1.0)
const ROOF := Vector4(8.6, 4.66, 3.74, 1.0)
const OPENING := Vector4(5.77, 2.80, 3.49, 1.0)

var _body := SurfaceTool.new()
var _lit := SurfaceTool.new()


func _ready() -> void:
	_body.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lit.begin(Mesh.PRIMITIVE_TRIANGLES)
	_gallery()
	_facade()
	_canopy()
	_bowl()
	_entrance()
	var shell := MeshInstance3D.new()
	shell.name = "Stadium"
	var mesh := ArrayMesh.new()
	for tool in [_body, _lit]:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.85
		if tool == _lit:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tool.set_material(mat)
		tool.index()
		tool.commit(mesh)
		tool.clear()
	shell.mesh = mesh
	add_child(shell)


func _point(ring: Vector4, angle: float) -> Vector3:
	var x := sin(angle) * ring.x
	var z := cos(angle) * ring.y
	return Vector3(x, ring.z - ring.w * (0.089 * x + 0.08 * z), z)


# Сначала идём вдоль контура, затем по профилю от цоколя к кровле.
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, glow := false) -> void:
	var tool := _lit if glow else _body
	tool.set_normal((b - a).cross(d - a).normalized())
	tool.set_color(color)
	if c != d:  # В центре поля панели сходятся в одну точку.
		tool.add_vertex(a)
		tool.add_vertex(d)
		tool.add_vertex(c)
	tool.add_vertex(a)
	tool.add_vertex(c)
	tool.add_vertex(b)


func _panel(lo: Vector4, hi: Vector4, a: float, b: float, color: Color, glow := false) -> void:
	_quad(_point(lo, a), _point(lo, b), _point(hi, b), _point(hi, a), color, glow)


func _band(a: Vector4, b: Vector4, color: Color, glow := false) -> void:
	for i in BAYS:
		_panel(a, b, i * STEP, (i + 1) * STEP, color, glow)


func _gallery() -> void:
	var curb := Vector4(8.38, 4.42, 0.26, 0.0)
	var base := Vector4(7.36, 3.72, 0.26, 0.0)
	var ceiling := Vector4(7.36, 3.72, 1.10, 0.0)
	var rim := Vector4(7.89, 4.02, 1.10, 0.0)
	_band(Vector4(8.38, 4.42, 0, 0), curb, STEEL)
	_band(curb, base, SNOW)
	_band(ceiling, rim, STEEL)
	_band(rim, GLASS_FOOT, NIGHT)
	_band(rim, rim + Vector4(0, 0, 0.055, 0), CYAN, true)
	var tint := [Color("ff9856"), Color("ffe6a1"), Color("2a6b93"), Color("368bb4")]
	for i in BAYS:
		var a := i * STEP
		var b := a + STEP
		var glass: Color = tint[(i >> 2) % 4]
		_panel(base, ceiling, a, b, NIGHT)
		_panel(base + Vector4(0.02, 0.02, 0.06, 0), ceiling + Vector4(0.02, 0.02, -0.12, 0),
			a + 0.004, b - 0.004, glass, true)
		if i % 3 == 0:
			_panel(curb, rim, a - 0.008, a + 0.008, ICE)


func _facade() -> void:
	var blue := [Color("1c65ad"), Color("269fda"), Color("46cde8"), Color("217ac5")]
	for row in 4:
		var low := GLASS_FOOT.lerp(GLASS_HEAD, row * 0.25)
		var high := GLASS_FOOT.lerp(GLASS_HEAD, (row + 1) * 0.25)
		for i in BAYS:
			var a := i * STEP
			var b := a + STEP
			var shade: Color = blue[row]
			var reflection := sin(7 * a + row * 0.47) * 0.15 + cos(11 * a) * 0.13
			shade = shade.lerp(CYAN, reflection + 0.10)
			if (i + row) % 13 < 2:
				shade = shade.lerp(NIGHT, 0.34)
			_panel(low, high, a, b, shade, true)
		var rail := low + Vector4(0.013, 0.013, 0, 0)
		_band(rail, rail + Vector4(0.014, 0.014, 0.036, 0), Color("254979"))
	var offset := Vector4(0.036, 0.036, 0, 0)
	for i in BAYS:
		var a := i * STEP
		var major := i % 4 == 0
		var w := 0.0065 if major else 0.0025
		_panel(GLASS_FOOT + offset, GLASS_HEAD + offset, a - w, a + w, ICE if major else NIGHT)


func _canopy() -> void:
	# Три скоса плавно соединяют фасад со снежным краем крыши.
	var eave := Vector4(8.68, 4.73, 3.34, 1)
	var edge := Vector4(8.79, 4.82, 3.52, 1)
	_band(GLASS_HEAD, eave, NIGHT)
	_band(eave, edge, ICE)
	_band(edge, ROOF, SNOW)
	_band(edge, edge + Vector4(-0.02, -0.02, 0.08, 0), CYAN, true)
	var crest := Vector4(7.89, 4.24, 3.91, 1)
	var rim := Vector4(6.39, 3.19, 3.61, 1)
	_band(ROOF, crest, SNOW)
	for i in BAYS:
		var a := i * STEP
		var b := a + STEP
		var panel := Color("e1f1fc") if i % 4 < 2 else SNOW
		_panel(crest, rim, a, b, panel)
		_panel(rim, OPENING, a, b, Color("7db9d6"))
		if i % 2 == 0:
			var offset := Vector4(0, 0, 0.014, 0)
			_panel(crest + offset, rim + offset, a - 0.004, a + 0.004, ICE)
			_panel(rim + offset, OPENING + offset, a - 0.006, a + 0.006, SNOW)
	var inner := OPENING - Vector4(0, 0, 0.26, 0)
	_band(OPENING, inner, NIGHT)
	_band(OPENING, OPENING - Vector4(0.02, 0.02, 0.075, 0), SNOW, true)
	for i in range(0, BAYS, 3):
		var led := inner - Vector4(0.03, 0.03, 0, 0)
		_panel(led + Vector4(0, 0, 0.14, 0), led, i * STEP, (i + 1.8) * STEP, CYAN, true)
	_band(inner, GLASS_HEAD, STEEL)


func _bowl() -> void:
	# В миниатюре поле приподнято, чтобы оно было видно через проём в кровле.
	var top := Vector4(7.45, 3.93, 2.82, 0.66)
	var foot := Vector4(4.72, 2.21, 1.56, 0)
	_band(GLASS_HEAD, top, NIGHT)
	var seats := [Color("ff8638"), Color("e45f2d"), Color("ff9f3f"), NIGHT,
		Color("df572e"), Color("ff833d"), Color("f36627")]
	for row in seats.size():
		var high := top.lerp(foot, row / 7.0)
		var low := top.lerp(foot, (row + 1) / 7.0)
		for i in BAYS:
			var paint: Color = seats[row]
			if i % 8 == 0:
				paint = Color("34476b")
			elif row == 3 and i % 2 == 1:
				paint = Color("ffdb88")
			elif row == 4 and i % 8 == 1:
				paint = NIGHT
			_panel(high, low, i * STEP, (i + 1) * STEP, paint, true)
	var ads := foot - Vector4(0, 0, 0.13, 0)
	_band(foot, ads, GOLD, true)
	_band(ads, Vector4(0, 0, ads.z, 0), Color("2c9479"), true)
	for i in range(-4, 5, 2):
		_box(Vector3(i * 0.72, 1.435, 0), Vector3(0.72, 0.009, 2.64), Color("45ad82"), true)
	_box(Vector3(0, 1.45, 0), Vector3(0.044, 0.01, 2.66), SNOW, true)
	for side: int in [-1, 1]:
		_box(Vector3(0, 1.45, 1.33 * side), Vector3(7.2, 0.01, 0.042), SNOW, true)
		_box(Vector3(3.60 * side, 1.45, 0), Vector3(0.042, 0.01, 2.66), SNOW, true)
		_box(Vector3(2.77 * side, 1.45, 0), Vector3(0.04, 0.01, 1.59), SNOW, true)
		_box(Vector3(3.60 * side, 1.73, 0), Vector3(0.04, 0.04, 0.85), SNOW, true)
		for end: int in [-1, 1]:
			_box(Vector3(3.60 * side, 1.58, 0.4 * end), Vector3(0.04, 0.30, 0.04), SNOW, true)
			_box(Vector3(3.18 * side, 1.45, 0.78 * end), Vector3(0.83, 0.01, 0.04), SNOW, true)
	_band(Vector4(0.46, 0.46, 1.462, 0), Vector4(0.42, 0.42, 1.462, 0), SNOW, true)


func _box(center: Vector3, size: Vector3, color: Color, glow := false) -> void:
	var x := Vector3.RIGHT * size.x * 0.5
	var y := Vector3.UP * size.y * 0.5
	var z := Vector3.BACK * size.z * 0.5
	for i in 3:
		for side: float in [-1.0, 1.0]:
			var p := center + z * side
			_quad(p - x * side - y, p + x * side - y, p + x * side + y, p - x * side + y, color, glow)
		var tmp := x
		x = y
		y = z
		z = tmp


func _entrance() -> void:
	for step in 4:
		var height := (step + 1) * 0.069
		var depth := 1.18 - step * 0.19
		_box(Vector3(0, height * 0.5, 3.79 + depth * 0.5),
			Vector3(6.6 - step * 0.22, height, depth), ICE if step % 2 == 0 else SNOW)
	for side: float in [-1.0, 1.0]:
		_box(Vector3(side * 2.52, 0.79, 4.12), Vector3(0.19, 1.14, 0.26), STEEL)
		_box(Vector3(side * 2.52, 0.79, 4.26), Vector3(0.085, 1.14, 0.04), GOLD, true)
	_box(Vector3(0, 1.43, 4.02), Vector3(5.76, 0.65, 0.75), NIGHT)
	_box(Vector3(0, 1.78, 4.02), Vector3(5.85, 0.073, 0.85), SNOW)
	_box(Vector3(0, 1.10, 4.36), Vector3(5.76, 0.046, 0.105), GOLD, true)
	var sign := Label3D.new()
	sign.name = "SouthGate"
	sign.text = "ДОНБАСС  АРЕНА"
	sign.font_size = 100
	sign.pixel_size = 0.0058
	sign.outline_size = 0
	sign.modulate = Color("ffdc87")
	sign.position = Vector3(0, 1.45, 4.42)
	add_child(sign)
