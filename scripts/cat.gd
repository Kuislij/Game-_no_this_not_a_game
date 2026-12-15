extends Node3D
## A small, jointed photographer. The controller owns this node's position and yaw.
## Each moving part uses one vertex-coloured mesh, including its little accessories.

const FUR := Color("ff922c")
const STRIPE := Color("c34c18")
const MILK := Color("fff1cc")
const RED := Color("e72240")
const GOLD := Color("ffca4c")
const INK := Color("211c34")
const HEAD := Vector3(0.731, 0.522, 0.574)

var _body: MeshInstance3D
var _head: MeshInstance3D
var _eyes: MeshInstance3D
var _camera: MeshInstance3D
var _tail: MeshInstance3D
var _scarf: MeshInstance3D
var _arms: Array[MeshInstance3D] = []
var _feet: Array[MeshInstance3D] = []
var _clock := 0.0
var _step := 0.0
var _stride := 0.0
var _jump := 0.0
var _surface := SurfaceTool.new()
var _paint := StandardMaterial3D.new()


func _ready() -> void:
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.roughness = 0.78
	_build_body()
	_build_face()
	_build_tail()
	_build_camera()
	animate(0.0, 0.0)


func celebrate() -> void:
	_jump = 1.0


func animate(delta: float, speed: float) -> void:
	_clock += delta
	_stride = move_toward(_stride, clampf(speed / 4.5, 0.0, 1.0), delta * 6.5)
	_step = fmod(_step + delta * speed * 3.42, TAU)
	_jump = maxf(0.0, _jump - delta / 0.74)
	var joy := maxf(0.0, sin((_jump - 0.12) * PI / 0.88))
	var hop := 0.68 * joy * joy
	var bounce := absf(sin(_step)) * _stride
	var sway := cos(_step) * _stride
	var idle := sin(_clock * 2.85) * (1.0 - _stride)

	_body.position.y = 0.56 + idle * 0.015 + bounce * 0.075 + hop
	_body.rotation = Vector3(0.09 * _stride - joy * 0.19, sway * 0.085, joy * 0.12 - 0.06 * sway)
	_head.rotation = Vector3(-0.27 - 0.08 * bounce - 0.04 * idle,
		0.085 * sin(_clock * 1.4) - sway * 0.08, idle * 0.044 - joy * 0.25)
	_eyes.scale.y = maxf(0.075, minf(1.0 - joy, absf(fmod(_clock, 3.83) - 2.3) * 11.0))
	_camera.rotation.x = -0.23 + 0.15 * bounce - 0.32 * joy
	_tail.rotation = Vector3(0.12 * idle + 0.09 * bounce,
		sin(_clock * 3.25) * 0.31, 0.19 * cos(_clock * 2.4) + joy * 0.6)
	_scarf.rotation.x = 0.16 * idle + 0.98 * _stride + 0.21 * sin(_step * 2.0) * _stride + joy

	for i in 2:
		var side := 2.0 * i - 1.0
		_arms[i].rotation = Vector3(side * 0.74 * sway, 0, side * (0.18 + 1.97 * joy))
		var lift := 0.195 * maxf(side * sin(_step), 0.0) * _stride
		_feet[i].position = Vector3(side * 0.217, hop + lift, side * (sway * 0.24 + joy * 0.15))
		_feet[i].rotation.x = side * (-0.23 * sway - 0.24 * joy)


func _build_body() -> void:
	_begin()
	_oval(Vector3.ZERO, Vector3(0.428, 0.452, 0.375), FUR)
	_oval(Vector3(0, -0.07, 0.174), Vector3(0.316, 0.362, 0.255), MILK)
	_oval(Vector3(0, 0.345, 0), Vector3(0.53, 0.163, 0.485), RED)
	_oval(Vector3(0, 0.404, 0), Vector3(0.51, 0.124, 0.501), Color("ff4352"))
	_oval(Vector3(-0.28, 0.348, -0.343), Vector3(0.178, 0.158, 0.17), RED)
	for side in [-1, 1]:
		_rod(Vector3(side * 0.32, 0.31, 0.278), Vector3(side * 0.215, 0.135, 0.45), 0.035, INK)
	_body = _finish(self, "Coat")

	for i in 2:
		var side := 2.0 * i - 1.0
		_begin()
		_oval(Vector3(0, -0.119, 0), Vector3(0.137, 0.237, 0.144), FUR)
		_oval(Vector3(0, -0.27, 0.043), Vector3(0.149, 0.139, 0.164), MILK)
		_arms.append(_finish(_body, "Arm%d" % i, Vector3(side * 0.385, 0.142, 0.028)))

		_begin()
		_oval(Vector3(0, 0.241, 0), Vector3(0.16, 0.234, 0.16), FUR)
		_oval(Vector3(0, 0.125, 0.053), Vector3(0.195, 0.125, 0.224), MILK)
		_feet.append(_finish(self, "Boot%d" % i))

	_begin()
	for i in 2:
		var start := Vector3(-0.09 * i, 0.0, 0.0)
		var end := Vector3(-0.18 - 0.31 * i, -0.63 + 0.26 * i, -0.26 - 0.11 * i)
		var rot := Basis.looking_at(end - start, Vector3.RIGHT)
		_box((start + end) / 2.0, Vector3(0.088, 0.212, start.distance_to(end)), RED, rot)
		_box(start.lerp(end, 0.83), Vector3(0.101, 0.217, 0.056), GOLD, rot)
	_scarf = _finish(_body, "Scarf", Vector3(-0.26, 0.33, -0.426))


func _build_face() -> void:
	_begin()
	_oval(Vector3.ZERO, HEAD, FUR, Basis.IDENTITY, 24, 14)
	_oval(Vector3(0, -0.199, 0.365), Vector3(0.379, 0.214, 0.204), MILK)
	for side in [-1, 1]:
		_ear(side)
		_oval(Vector3(side * 0.135, -0.11, 0.501), Vector3(0.193, 0.131, 0.129), MILK)
		_oval(Vector3(side * 0.405, -0.1, 0.455), Vector3(0.084, 0.043, 0.027),
			Color("ff7450"), Basis(Vector3.UP, side * 0.52))
		for j in 2:
			_rod(Vector3(side * 0.431, -0.1 - j * 0.048, 0.394),
				Vector3(side * (0.886 - j * 0.059), -j * 0.198, 0.366), 0.016, MILK)
		_rod(Vector3(0, -0.127, 0.612), Vector3(side * 0.069, -0.17, 0.618), 0.014, INK)
		_rod(Vector3(side * 0.069, -0.17, 0.618), Vector3(side * 0.126, -0.145, 0.629), 0.014, INK)
	_oval(Vector3(0, -0.083, 0.615), Vector3(0.082, 0.055, 0.044), Color("69203a"))

	# Three tapered stripes that wrap across the crown and down the back.
	for i in [-1, 0, 1]:
		var tilt: float = i * 0.39
		var start := 0.39 + absf(tilt) * 0.41
		var prev := PackedVector3Array()
		for j in 17:
			var u := j / 16.0
			var pitch := lerpf(start, PI + 0.13 - absf(tilt) * 0.91, u)
			var width := 0.125 * pow(sin(u * PI), 0.56) + 0.002
			var pts := PackedVector3Array()
			for a in [tilt - width, tilt + width]:
				pts.append(Vector3(sin(a), cos(a) * sin(pitch), cos(a) * cos(pitch)) * HEAD * 1.016)
			if j > 0:
				_quad(prev[0], pts[0], pts[1], prev[1], STRIPE)
			prev = pts
	_head = _finish(_body, "Head", Vector3(0, 0.886, 0.032))

	_begin()
	for side in [-1, 1]:
		_oval(Vector3(side * 0.301, 0, 0.505), Vector3(0.103, 0.133, 0.071), INK)
		_oval(Vector3(side * 0.301 - 0.027, 0.041, 0.571), Vector3(0.031, 0.037, 0.019), Color.WHITE)
	_eyes = _finish(_head, "Eyes", Vector3(0, 0.036, 0))


func _ear(side: int) -> void:
	var a := Vector3(0.17, 0.342, 0.19)
	var b := Vector3(0.661, 0.119, 0.16)
	var c := Vector3(0.592, 0.768, 0.014)
	var back := Vector3(0.436, 0.231, -0.28)
	for p in [[a, c, b, FUR], [a, back, c, STRIPE], [b, c, back, FUR], [b, back, a, FUR],
			[Vector3(0.271, 0.369, 0.201), Vector3(0.558, 0.637, 0.075), Vector3(0.593, 0.245, 0.172), Color("ff6870")]]:
		var flip := Vector3(side, 1, 1)
		_tri(p[0] * flip, p[1 if side > 0 else 2] * flip, p[2 if side > 0 else 1] * flip, p[3])


func _build_camera() -> void:
	_begin()
	_box(Vector3.ZERO, Vector3(0.554, 0.313, 0.219), INK)
	_box(Vector3(0, 0.133, 0), Vector3(0.556, 0.074, 0.229), Color("a3cee2"))
	_box(Vector3(0, 0.197, 0.024), Vector3(0.201, 0.103, 0.154), INK)
	_box(Vector3(0.195, 0.182, 0), Vector3(0.086, 0.028, 0.111), RED)
	var axis := Vector3.BACK
	_rod(axis * 0.102, axis * 0.171, 0.162, GOLD, 16)
	_rod(axis * 0.17, axis * 0.224, 0.135, INK, 16)
	_rod(axis * 0.22, axis * 0.236, 0.094, Color("207493"), 16)
	_oval(Vector3(-0.026, 0.035, 0.242), Vector3(0.029, 0.027, 0.011), Color("a4fcff"))
	_camera = _finish(_body, "Camera", Vector3(0, -0.021, 0.477))


func _build_tail() -> void:
	_begin()
	var path := [Vector3.ZERO, Vector3(0.24, -0.056, -0.244), Vector3(0.436, -0.01, -0.392),
		Vector3(0.592, 0.092, -0.452), Vector3(0.688, 0.258, -0.475), Vector3(0.706, 0.434, -0.456),
		Vector3(0.654, 0.59, -0.378), Vector3(0.541, 0.679, -0.277)]
	var bands := [FUR, STRIPE, FUR, STRIPE, FUR, STRIPE, MILK]
	for i in bands.size():
		var radius := 0.104 + 0.005 * i
		_rod(path[i], path[i + 1], radius, bands[i])
		_oval(path[i + 1], Vector3.ONE * radius, bands[i], Basis.IDENTITY, 10, 6)
	_tail = _finish(_body, "Tail", Vector3(0.092, -0.112, -0.268))


# Geometry is batched once, never rebuilt during animation.
func _begin() -> void:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_surface.set_smooth_group(-1)


func _finish(parent: Node3D, part: String, offset := Vector3.ZERO) -> MeshInstance3D:
	_surface.generate_normals()
	_surface.index()
	var node := MeshInstance3D.new()
	node.mesh = _surface.commit()
	node.material_override = _paint
	node.name = part
	node.position = offset
	parent.add_child(node)
	return node


func _tri(a: Vector3, b: Vector3, c: Vector3, tint: Color) -> void:
	_surface.set_color(tint)
	_surface.add_vertex(a)
	_surface.add_vertex(b)
	_surface.add_vertex(c)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, tint: Color) -> void:
	_tri(a, b, c, tint)
	_tri(a, c, d, tint)


func _oval(at: Vector3, radii: Vector3, tint: Color, basis_ := Basis.IDENTITY, sides := 12, rings := 8) -> void:
	var prev := PackedVector3Array()
	for i in rings + 1:
		var pitch := PI * (float(i) / rings - 0.5)
		var pts := PackedVector3Array()
		for j in sides:
			var yaw := TAU * j / sides
			var pt := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
			pts.append(at + basis_ * (radii * pt))
		if i > 0:
			for j in sides:
				if i < rings:
					_tri(prev[j - 1], pts[j - 1], pts[j], tint)
				if i > 1:
					_tri(prev[j - 1], pts[j], prev[j], tint)
		prev = pts


func _box(at: Vector3, size: Vector3, tint: Color, basis_ := Basis.IDENTITY) -> void:
	for i in 3:
		var a: Vector3 = basis_[i] * size[i] * 0.5
		var b: Vector3 = basis_[(i + 1) % 3] * size[(i + 1) % 3] * 0.5
		var c: Vector3 = basis_[(i + 2) % 3] * size[(i + 2) % 3] * 0.5
		_quad(at + a - b - c, at + a - b + c, at + a + b + c, at + a + b - c, tint)
		_quad(at - a - b + c, at - a - b - c, at - a + b - c, at - a + b + c, tint)


func _rod(a: Vector3, b: Vector3, radius: float, tint: Color, sides := 8) -> void:
	var up := Vector3.RIGHT if absf((a - b).normalized().y) > 0.9 else Vector3.UP
	var basis_ := Basis.looking_at(a - b, up)
	var prev: Vector3 = basis_.y * radius
	for i in range(1, sides + 1):
		var angle := TAU * i / sides
		var pt := (basis_.x * sin(angle) + basis_.y * cos(angle)) * radius
		_quad(a + prev, a + pt, b + pt, b + prev, tint)
		_tri(b, b + prev, b + pt, tint)
		_tri(a, a + pt, a + prev, tint)
		prev = pt
