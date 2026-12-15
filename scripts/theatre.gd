extends Node3D
## Донбасс Опера. Пять арок лоджии, свет в фойе и зимние афиши на площади.
## Статическая геометрия объединяется в две поверхности одного меша.

const STONE := Color("e6c6a3")
const IVORY := Color("fff0d4")
const OCHRE := Color("c48c63")
const SHADOW := Color("93665d")
const SLATE := Color("465166")
const BRASS := Color("e7a744")
const LAMP := Color("ffdb88")
const GLASS := Color("ffac51")
const VELVET := Color("982341")
const BRONZE := Color("5b3235")
const ROOF := Color("286270")
const SNOW := Color("f0f9ff")
const SNOW_SHADE := Color("bad5ef")
const BAY := 2.24
const ARCH_Y := 5.02
const COLONNADE := 3.40

var _stone := SurfaceTool.new()
var _lit := SurfaceTool.new()


func _ready() -> void:
	_stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	_lit.begin(Mesh.PRIMITIVE_TRIANGLES)
	_build_shell()
	_build_portico()
	_build_parapet()
	_build_steps()
	var model := ArrayMesh.new()
	for tool in [_stone, _lit]:
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		if tool == _lit:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		tool.set_material(mat)
		tool.index()
		tool.commit(model)
		tool.clear()
	var building := MeshInstance3D.new()
	building.name = "Opera"
	building.mesh = model
	add_child(building)
	var sign := Label3D.new()
	sign.name = "Marquee"
	sign.text = "Д О Н Б А С С   О П Е Р А"
	sign.position = Vector3(0, 2.34, 3.96)
	sign.font_size = 64
	sign.pixel_size = 0.0058
	sign.outline_size = 0
	sign.modulate = Color("ffe9ab")
	add_child(sign)


func _build_shell() -> void:
	_box(Vector3(0, 0.14, -0.55), Vector3(17.68, 0.28, 8.6), SLATE)
	_box(Vector3(0, 0.31, -0.55), Vector3(17.74, 0.07, 8.68), SNOW)
	_box(Vector3(0, 3.25, -1.10), Vector3(16.6, 5.90, 6.84), STONE)
	# Горизонтальные пояса боковых крыльев.
	_box(Vector3(0, 0.54, -1.10), Vector3(16.9, 0.35, 7.10), SHADOW)
	_box(Vector3(0, 2.30, -1.10), Vector3(16.98, 0.21, 7.18), IVORY)
	_box(Vector3(0, 2.45, -1.10), Vector3(17.02, 0.09, 7.22), SNOW)
	_box(Vector3(0, 5.94, -1.10), Vector3(16.9, 0.12, 7.17), IVORY)
	_box(Vector3(0, 6.16, -1.10), Vector3(17.18, 0.25, 7.35), OCHRE)
	_box(Vector3(0, 6.32, -1.10), Vector3(17.5, 0.14, 7.52), ROOF)
	_box(Vector3(0, 6.47, -1.10), Vector3(17.55, 0.18, 7.55), SNOW_SHADE)
	_box(Vector3(0, 6.61, -1.10), Vector3(17.12, 0.14, 7.19), SNOW)
	for side: int in [-1, 1]:
		var side_turn := Basis(Vector3.UP, side * PI / 2)
		for j in 5:
			var z := -3.72 + j * 1.31
			_window(Vector3(side * 8.30, 4.12, z), side_turn)
			_window(Vector3(side * 8.30, 1.49, z), side_turn, 1.05)
		for i in 2:
			_window(Vector3(side * (6.59 + i * 1.03), 4.12, 2.32), Basis.IDENTITY)
		_poster(side * 7.10, side == 1)
	# Ступенчатый объём кровли и надстройка сцены с верхними окнами.
	_box(Vector3(0, 6.34, -0.13), Vector3(12.00, 0.7, 7.23), STONE)
	_box(Vector3(0, 6.56, -0.13), Vector3(12.3, 0.13, 7.55), IVORY)
	_box(Vector3(0, 6.69, -0.13), Vector3(12.68, 0.12, 7.64), ROOF)
	_box(Vector3(0, 6.84, -0.13), Vector3(12.73, 0.19, 7.70), SNOW)
	_box(Vector3(0, 6.99, -0.13), Vector3(12.15, 0.12, 7.28), SNOW_SHADE)
	_box(Vector3(0, 7.07, -0.13), Vector3(11.9, 0.09, 7.13), SNOW)
	_box(Vector3(0, 7.39, -2.72), Vector3(7.5, 1.53, 3.60), OCHRE)
	for x in range(-4, 5):
		_box(Vector3(x * 0.78, 7.56, -0.90), Vector3(0.61, 0.63, 0.08), ROOF)
		_box(Vector3(x * 0.78, 7.55, -0.85), Vector3(0.43, 0.42, 0.04), GLASS, true)
	_box(Vector3(0, 8.01, -2.72), Vector3(7.89, 0.15, 3.94), IVORY)
	_box(Vector3(0, 8.12, -2.72), Vector3(8.01, 0.12, 4.02), ROOF)
	_box(Vector3(0, 8.30, -2.72), Vector3(8.05, 0.24, 4.06), SNOW)


func _window(p: Vector3, turn: Basis, height := 2.50) -> void:
	_box(p + turn.z * 0.04, Vector3(0.92, height, 0.12), IVORY, false, turn)
	_box(p + turn.z * 0.11, Vector3(0.74, height - 0.18, 0.09), BRONZE, false, turn)
	_box(p + turn.z * 0.16, Vector3(0.58, height - 0.31, 0.05), GLASS, true, turn)
	_box(p + turn.z * 0.20, Vector3(0.045, height - 0.3, 0.03), BRONZE, false, turn)
	for y in [-0.16, 0.16]:
		_box(p + turn.z * 0.20 + Vector3.UP * height * y, Vector3(0.65, 0.055, 0.04), BRONZE, false, turn)
	_box(p + turn.z * 0.12 - Vector3.UP * height * 0.5, Vector3(1.0, 0.09, 0.32), SNOW, false, turn)


func _build_parapet() -> void:
	# Низкая балюстрада и лира над центральным пролётом.
	for side: int in [-1, 1]:
		for i in 3:
			var x := side * (1.11 + 2.37 * i)
			_box(Vector3(x, 7.16, 3.40), Vector3(0.35, 0.64, 0.42), IVORY)
			_box(Vector3(x, 7.51, 3.40), Vector3(0.44, 0.09, 0.48), SNOW)
		_box(Vector3(side * 3.5, 7.33, 3.40), Vector3(4.65, 0.07, 0.16), ROOF)
		_box(Vector3(side * 3.5, 7.40, 3.40), Vector3(4.65, 0.08, 0.18), SNOW)
		for i in 16:
			var x := side * (1.28 + 0.294 * i)
			_box(Vector3(x, 7.16, 3.40), Vector3(0.070, 0.35, 0.09), ROOF)
	_box(Vector3(0, 7.11, 3.34), Vector3(1.85, 0.57, 0.50), ROOF)
	_arc(Vector3(0, 7.39, 3.59), 0.0, 0.93, 0.5, ROOF)
	_arc(Vector3(0, 7.39, 3.61), 0.79, 0.86, 0.08, BRASS)
	_arc(Vector3(0, 7.39, 3.62), 0.88, 0.99, 0.58, SNOW)
	for i in range(-2, 3):
		_box(Vector3(i * 0.103, 7.59, 3.63), Vector3(0.039, 0.60, 0.037), LAMP, true)
	for side: int in [-1, 1]:
		_box(Vector3(side * 0.36, 7.62, 3.66), Vector3(0.12, 0.72, 0.11), BRASS, false, Basis(Vector3.BACK, -side * 0.27))
	_box(Vector3(0, 7.21, 3.66), Vector3(0.69, 0.16, 0.11), BRASS)
	_box(Vector3(0, 7.87, 3.66), Vector3(1.04, 0.09, 0.11), BRASS)


func _build_portico() -> void:
	# Фриз с рельефным узором над арками и тёмная вывеска над дверями.
	_box(Vector3(0, 6.28, 3.51), Vector3(11.84, 0.38, 0.17), OCHRE)
	for i in range(-11, 12):
		_box(Vector3(i * 0.502, 6.29, 3.64), Vector3(0.17, 0.17, 0.10), IVORY, false, Basis(Vector3.BACK, PI / 4))
	_box(Vector3(0, 2.28, 2.96), Vector3(12.16, 0.46, 1.66), IVORY)
	_box(Vector3(0, 2.34, 3.81), Vector3(11.98, 0.44, 0.24), ROOF)
	_box(Vector3(0, 2.09, 3.81), Vector3(12.15, 0.058, 0.27), LAMP, true)
	_box(Vector3(0, 2.60, 3.81), Vector3(12.15, 0.11, 0.27), SNOW)
	for side: int in [-1, 1]:
		_box(Vector3(side * 4.08, 2.34, 3.94), Vector3(2.35, 0.034, 0.02), BRASS)
		_box(Vector3(side * 2.62, 2.34, 3.94), Vector3(0.13, 0.13, 0.02), LAMP, true, Basis(Vector3.BACK, PI / 4))
	for i in range(-2, 3):
		_arch_bay(i * BAY)
	for i in 6:
		var x := (i - 2.5) * BAY
		_box(Vector3(x, 1.25, 2.98), Vector3(0.61, 1.69, 1.34), STONE)
		_box(Vector3(x, 0.68, 3.07), Vector3(0.74, 0.44, 1.47), SHADOW)
		_box(Vector3(x, 1.56, 3.70), Vector3(0.21, 0.56, 0.17), BRASS)
		_box(Vector3(x, 1.56, 3.82), Vector3(0.13, 0.41, 0.1), LAMP, true)
		_box(Vector3(x, 3.80, COLONNADE), Vector3(0.52, 2.56, 0.52), IVORY)
		_box(Vector3(x, 3.79, 3.665), Vector3(0.29, 2.12, 0.03), STONE)
		_box(Vector3(x, 2.78, COLONNADE), Vector3(0.70, 0.3, 0.71), STONE)
		_box(Vector3(x, 4.84, COLONNADE), Vector3(0.61, 0.2, 0.61), BRASS)
		_box(Vector3(x, 4.97, COLONNADE), Vector3(0.76, 0.15, 0.74), IVORY)
		_box(Vector3(x, 5.22, 3.42), Vector3(0.49, 0.43, 0.4), STONE)


func _arch_bay(x: float) -> void:
	_box(Vector3(x, 1.23, 2.40), Vector3(1.66, 1.71, 0.22), BRONZE)
	for dx in [-0.38, 0.38]:
		_box(Vector3(x + dx, 1.38, 2.54), Vector3(0.61, 1.13, 0.1), GLASS, true)
		_box(Vector3(x + dx * 0.47, 1.08, 2.62), Vector3(0.07, 0.3, 0.08), BRASS)
	_box(Vector3(x, 1.75, 2.60), Vector3(1.45, 0.07, 0.1), BRONZE)

	# Застеклённый полукруг фойе за аркой и расходящиеся лучи переплёта.
	_box(Vector3(x, 4.34, 2.39), Vector3(2.24, 3.71, 0.14), SHADOW)
	_box(Vector3(x, 3.80, 2.50), Vector3(1.78, 2.45, 0.12), GLASS, true)
	var spring := Vector3(x, ARCH_Y, 2.56)
	_arc(spring, 0.0, 0.89, 0.10, GLASS, true)
	_arc(spring, 0.88, 0.95, 0.14, BRONZE)
	for j in range(1, 6):
		var basis := Basis(Vector3.BACK, j * PI / 6)
		_box(spring + basis.x * 0.46 + Vector3.BACK * 0.03, Vector3(0.92, 0.046, 0.04), BRONZE, false, basis)
	_box(Vector3(x, ARCH_Y, 2.61), Vector3(1.90, 0.10, 0.08), BRONZE)
	for side: int in [-1, 1]:
		_box(Vector3(x + side * 0.32, 3.84, 2.60), Vector3(0.06, 2.35, 0.06), BRONZE)
		_box(Vector3(x + side * 0.83, 4.47, 2.65), Vector3(0.39, 1.12, 0.16), VELVET, false, Basis(Vector3.BACK, side * 0.23))
		_box(Vector3(x + side * 0.82, 3.33, 2.65), Vector3(0.41, 1.32, 0.16), VELVET, false, Basis(Vector3.BACK, -side * 0.23))
	_box(Vector3(x, 4.6, 2.88), Vector3(0.046, 1.18, 0.046), BRASS)
	_box(Vector3(x, 4.14, 2.88), Vector3(0.34, 0.34, 0.34), LAMP, true, Basis(Vector3.BACK, PI / 4))
	_arc(Vector3(x, ARCH_Y, 3.56), 0.85, 1.11, 0.56, IVORY)
	_arc(Vector3(x, ARCH_Y, 3.58), 0.94, 1.0, 0.06, BRASS)
	_box(Vector3(x, 6.02, 3.59), Vector3(0.27, 0.42, 0.23), IVORY)
	for j in range(-3, 4):
		_box(Vector3(x + j * 0.22, 2.95, 3.50), Vector3(0.082, 0.69, 0.09), IVORY)
	_box(Vector3(x, 3.24, 3.50), Vector3(1.87, 0.10, 0.24), OCHRE)
	_box(Vector3(x, 3.33, 3.50), Vector3(1.87, 0.09, 0.24), SNOW)


func _poster(x: float, is_music: bool) -> void:
	# Две афиши из простых форм. Золотая нота и восьмиконечная звезда.
	_box(Vector3(x, 1.48, 2.47), Vector3(1.69, 1.67, 0.18), BRASS)
	_box(Vector3(x, 1.48, 2.58), Vector3(1.54, 1.52, 0.08), VELVET if is_music else ROOF)
	if is_music:
		for side: int in [-1, 1]:
			var y := 1.33 + side * 0.085
			var dx := x + side * 0.42
			_box(Vector3(dx, y + 0.26, 2.65), Vector3(0.07, 0.8, 0.04), LAMP, true)
			_box(Vector3(dx - 0.11, y - 0.09, 2.65), Vector3(0.33, 0.24, 0.04), LAMP, true, Basis(Vector3.BACK, 0.32))
		_box(Vector3(x, 1.91, 2.65), Vector3(0.91, 0.14, 0.04), LAMP, true, Basis(Vector3.BACK, 0.20))
	else:
		for j in 4:
			_box(Vector3(x, 1.54, 2.65), Vector3(0.10, 1.06, 0.04), SNOW, true, Basis(Vector3.BACK, j * PI / 4))
	_box(Vector3(x, 0.91, 2.65), Vector3(1.1, 0.06, 0.04), LAMP, true)


func _build_steps() -> void:
	_box(Vector3(0, 0.39, 2.94), Vector3(12.03, 0.10, 0.99), IVORY)
	_box(Vector3(0, 0.47, 2.94), Vector3(2.58, 0.13, 0.99), VELVET)
	for i in 4:
		var z := 4.8 - i * 0.39
		var h := 0.13 * (i + 1)
		_box(Vector3(0, h * 0.5, z), Vector3(12.52, h, 0.39), Color("aea5ac"))
		_box(Vector3(0, h, z), Vector3(12.52, 0.027, 0.39), IVORY)
		_box(Vector3(0, h + 0.012, z), Vector3(2.58, 0.045, 0.39), VELVET)
		_box(Vector3(0, h - 0.05, z + 0.195), Vector3(2.58, 0.13, 0.008), VELVET)
		for side: int in [-1, 1]:
			_box(Vector3(side * 1.2, h + 0.041, z), Vector3(0.063, 0.016, 0.39), BRASS)
	for side: int in [-1, 1]:
		_box(Vector3(side * 6.42, 0.37, 4.00), Vector3(0.49, 0.74, 1.74), SHADOW)
		_box(Vector3(side * 6.42, 0.79, 4.00), Vector3(0.57, 0.10, 1.87), SNOW)
		_box(Vector3(side * 6.42, 1.0, 4.46), Vector3(0.33, 0.38, 0.33), LAMP, true)
		_box(Vector3(side * 6.42, 1.22, 4.46), Vector3(0.4, 0.07, 0.4), ROOF)


# Грани перечислены против часовой стрелки с внешней стороны.
func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, lit: bool) -> void:
	var tool := _lit if lit else _stone
	tool.set_color(color)
	tool.set_normal((b - a).cross(c - a).normalized())
	tool.add_vertex(a)
	tool.add_vertex(c)
	tool.add_vertex(b)
	if c != d:
		tool.add_vertex(a)
		tool.add_vertex(d)
		tool.add_vertex(c)


func _box(p: Vector3, size: Vector3, color: Color, lit := false, turn := Basis.IDENTITY) -> void:
	var x := turn.x * size.x * 0.5
	var y := turn.y * size.y * 0.5
	var z := turn.z * size.z * 0.5
	_quad(p-x-y+z, p+x-y+z, p+x+y+z, p-x+y+z, color, lit)
	_quad(p+x-y-z, p-x-y-z, p-x+y-z, p+x+y-z, color, lit)
	_quad(p+x-y+z, p+x-y-z, p+x+y-z, p+x+y+z, color, lit)
	_quad(p-x-y-z, p-x-y+z, p-x+y+z, p-x+y-z, color, lit)
	_quad(p-x+y+z, p+x+y+z, p+x+y-z, p-x+y-z, color, lit)
	_quad(p-x-y-z, p+x-y-z, p+x-y+z, p-x-y+z, color, lit)


func _arc(p: Vector3, inner: float, outer: float, depth: float, color: Color, lit := false) -> void:
	var dz := Vector3.FORWARD * depth
	for i in 16:
		var a := Vector3.RIGHT.rotated(Vector3.BACK, i * PI / 16)
		var b := Vector3.RIGHT.rotated(Vector3.BACK, (i + 1) * PI / 16)
		var r := p + a * outer
		var l := p + b * outer
		var u := p + a * inner
		var v := p + b * inner
		_quad(r, l, v, u, color, lit)
		_quad(l, r, r + dz, l + dz, color, lit)
		if inner > 0.0:
			_quad(u, v, v + dz, u + dz, color, lit)
