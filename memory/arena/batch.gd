extends RefCounted
## Один статический массив на группу материалов. Порядок обхода не важен
## для тонких элементов, видимых с обеих сторон.
var xyz := PackedVector3Array()
var rgb := PackedColorArray()
var idx := PackedInt32Array()

func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, other := Color.TRANSPARENT) -> void:
	var i := xyz.size()
	xyz.push_back(a)
	xyz.push_back(b)
	xyz.push_back(c)
	xyz.push_back(d)
	var second := other if other.a else col
	rgb.push_back(col)
	rgb.push_back(col)
	rgb.push_back(second)
	rgb.push_back(second)
	idx.push_back(i)
	idx.push_back(i+1)
	idx.push_back(i+2)
	idx.push_back(i)
	idx.push_back(i+2)
	idx.push_back(i+3)

func beam(a: Vector3, b: Vector3, r: float, col: Color) -> void:
	var dir := (b - a).normalized()
	var ortho := Vector3.RIGHT if absf(dir.y) > 0.9 else Vector3.UP
	var x := dir.cross(ortho).normalized() * r
	var y := dir.cross(x)
	quad(a-x, b-x, b+x, a+x, col.darkened(0.33), col)
	quad(a-y, b-y, b+y, a+y, col, col.lightened(0.15))

func mesh() -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = xyz
	data[Mesh.ARRAY_COLOR] = rgb
	data[Mesh.ARRAY_INDEX] = idx
	var res := ArrayMesh.new()
	res.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return res

func add(parent: Node3D, tag: String) -> void:
	var item := MeshInstance3D.new()
	item.name = tag
	item.mesh = mesh()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	item.material_override = mat
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(item)
