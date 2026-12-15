extends RefCounted
## CPU mirror of the fitted coat's vertex skinning, including JOINTS_1.
var coat: MeshInstance3D
var skeleton: Skeleton3D
var positions: PackedVector3Array
var joints: PackedInt32Array
var weights: PackedFloat32Array
var stride: int

func _init(cat):
	coat = cat.rig.get_node("Coat")
	skeleton = coat.get_node(coat.skeleton)
	var arrays := coat.mesh.surface_get_arrays(0)
	positions = arrays[Mesh.ARRAY_VERTEX]
	joints = arrays[Mesh.ARRAY_BONES]
	weights = arrays[Mesh.ARRAY_WEIGHTS]
	stride = weights.size() / positions.size()

func nearest(point: Vector3) -> int:
	var best := INF
	var index := -1
	for i in positions.size():
		var d := point.distance_squared_to(positions[i])
		if d < best:
			index = i
			best = d
	return index

func skinned(index: int) -> Vector3:
	var p := Vector3.ZERO
	for k in range(index*stride,(index+1)*stride):
		var bind := joints[k]
		var bone := coat.skin.get_bind_bone(bind)
		p += weights[k] * (skeleton.get_bone_global_pose(bone) * (coat.skin.get_bind_pose(bind) * positions[index]))
	return p

func pad(paw) -> PackedInt32Array:
	# Underside of the toes ahead of fingerbase / ToeBase, in bind space.
	# Follow the whole contact patch as individual toes curl and roll.
	var indices := PackedInt32Array()
	for i in positions.size():
		var v := positions[i]
		if v.z*paw.side <= 0. or v.y > .004:
			continue
		if (v.x >= .155 if paw.front else v.x < 0 and v.x >= -.129):
			indices.append(i)
	return indices

func centroid(indices: PackedInt32Array) -> Vector3:
	var result := Vector3.ZERO
	for index in indices:
		result += skinned(index)
	return result / indices.size()
