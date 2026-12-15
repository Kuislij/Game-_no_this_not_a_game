extends RefCounted
## Профили для деталей ближнего плана. Радиусы по двум осям и
## сдвиг кольца позволяют выгнуть спинки кресел и шить одежду по фигуре.
var xyz := PackedVector3Array()
var normal := PackedVector3Array()
var rgb := PackedColorArray()
var idx := PackedInt32Array()
var sides := 16

func _pow(v: float, e: float) -> float:
	return signf(v)*pow(absf(v),e)

# Vector4(высота, полуось X, полуось Z, смещение центра вдоль Z).
func loft(p: Vector3, rings: Array, col: Color, power := 1., axis := Basis.IDENTITY, palette: Array = []) -> void:
	var start := xyz.size()
	for j in rings.size():
		var ring: Vector4 = rings[j]
		for i in sides:
			var a := i*TAU/sides
			var x := _pow(sin(a),power)*maxf(.0001,ring.y)
			var z := _pow(cos(a),power)*maxf(.0001,ring.z)
			xyz.append(p+axis*Vector3(x,ring.x,z+ring.w))
			var hue: Color = col if palette.is_empty() else palette[j]
			rgb.append(hue)
	for j in rings.size():
		for i in sides:
			var n := start+j*sides
			var v := n+i
			var f := n+(i+1)%sides
			var prev := n+(i+sides-1)%sides
			var down := v-sides if j>0 else v
			var up := v+sides if j<rings.size()-1 else v
			var tangent := (xyz[f]-xyz[v]).normalized()+(xyz[v]-xyz[prev]).normalized()
			var rising := (xyz[up]-xyz[v]).normalized()+(xyz[v]-xyz[down]).normalized()
			normal.append(tangent.cross(rising).normalized())
			if j < rings.size()-1:
				idx.append(v)
				idx.append(v+sides)
				idx.append(f)
				idx.append(f)
				idx.append(v+sides)
				idx.append(f+sides)

func orb(p: Vector3, radius: Vector3, col: Color, strips := 6, axis := Basis.IDENTITY) -> void:
	var rings := []
	for i in strips+1:
		var a := (i/float(strips)-.5)*PI
		rings.append(Vector4(radius.y*sin(a),radius.x*cos(a),radius.z*cos(a),0))
	loft(p,rings,col,1.,axis)

func rod(a: Vector3, b: Vector3, r: float, col: Color, power := 1.) -> void:
	var h := a.distance_to(b)
	var axis := Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	loft(a,[Vector4(0.,0.,0.,0.),Vector4(0.,r,r,0.),Vector4(h,r,r,0.),Vector4(h,0.,0.,0.)],col,power,axis)

func make(roughness := .67, metal := .0) -> ArrayMesh:
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = xyz
	data[Mesh.ARRAY_NORMAL] = normal
	data[Mesh.ARRAY_COLOR] = rgb
	data[Mesh.ARRAY_INDEX] = idx
	var res := ArrayMesh.new()
	res.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = roughness
	mat.metallic = metal
	res.surface_set_material(0,mat)
	return res
