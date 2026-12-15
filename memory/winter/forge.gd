extends RefCounted
## Sweep a changing section along a smooth centreline. Parallel transport avoids kinks.
var verts := PackedVector3Array()
var normals := PackedVector3Array()
var indices := PackedInt32Array()

func sweep(points: Array, radii, sides:=10, smooth:=5, flat:=1.0):
	var spine := PackedVector3Array()
	var widths := PackedFloat32Array()
	for i in points.size()-1:
		var a: Vector3 = points[maxi(i-1,0)]
		var b: Vector3 = points[i]
		var c: Vector3 = points[i+1]
		var d: Vector3 = points[mini(i+2,points.size()-1)]
		for j in smooth:
			var u := float(j)/smooth
			spine.append(b.cubic_interpolate(c,a,d,u))
			widths.append(lerpf(radii[i],radii[i+1],u) if radii is Array else radii)
	spine.append(points.back())
	widths.append(radii.back() if radii is Array else radii)
	var axis := Vector3.BACK
	for i in spine.size():
		var dir := (spine[mini(i+1,spine.size()-1)]-spine[maxi(0,i-1)]).normalized()
		if absf(dir.dot(axis))>0.996:
			axis = Vector3.RIGHT if absf(dir.x)<0.8 else Vector3.UP
		axis = axis.slide(dir).normalized()
		var second := dir.cross(axis)
		var start := verts.size()
		for j in sides:
			var angle := TAU*j/sides
			var n := axis*cos(angle)*flat+second*sin(angle)
			verts.append(spine[i]+n*widths[i])
			normals.append((axis*cos(angle)/flat+second*sin(angle)).normalized())
			if i>0:
				var s := start+j
				var next := start+(j+1)%sides
				indices.append_array(PackedInt32Array([s-sides,s,next,next,next-sides,s-sides]))

func rod(a: Vector3,b: Vector3,r:float,end:=-1.0,n:=8):
	sweep([a,b],[r,r if end<0 else end],n,1)

func ring(center:Vector3,right:Vector3,up:Vector3,r:float,n:=36):
	var points: Array = []
	for i in n+1:
		points.append(center+right*cos(TAU*i/n)+up*sin(TAU*i/n))
	sweep(points,r,8,1)

func commit(parent:Node3D, mat:Material, at:=Vector3.ZERO) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var part := MeshInstance3D.new()
	part.mesh = m
	part.material_override = mat
	part.position = at
	parent.add_child(part)
	return part
