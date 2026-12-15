extends RefCounted
## Модели собраны в Blender скриптом art/stands/atelier.py.
## Узлы в исходнике разложены на манекенах, для анимации нужны только сетки.
const CAST := preload("res://memory/arena/gallery.glb")
const COUNT := 6
var library := {}
var cloth := ShaderMaterial.new()

func _init() -> void:
	cloth.shader = preload("res://memory/arena/cloth.gdshader")
	var gallery := CAST.instantiate()
	for child in gallery.get_children():
		if child is MeshInstance3D:
			library[str(child.name)] = child.mesh
	gallery.free()

func look(variant: int, scarf: Mesh) -> Array:
	var row := []
	for part in ["Legs","Coat","Face","Arm","Cuff","Palm","Grip"]:
		var mesh: Mesh = library[part+str(variant)]
		mesh.surface_set_material(0,cloth)
		row.append(mesh)
	row.insert(6,scarf)
	return row
