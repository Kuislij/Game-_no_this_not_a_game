extends RefCounted
## The two freestanding ornaments share finishes and receive the park's dawn.
const PEAFOWL := preload("res://memory/winter/filigree/Peafowl.glb")
const ROSEHEART := preload("res://memory/winter/filigree/Roseheart.glb")
const BIRD_SITE := Vector3(2.84, 0., -6.84)
const ROSE_SITE := Vector3(-3.02, 0., -12.97)


static func _finishes(park) -> Dictionary:
	var finishes := {
		"PeahenIron": park.figures.metal(Color("42484e"), .54, .70),
		"PeahenCopper": park.figures.metal(Color("a68766"), .48, .0),
		"PeahenGold": park.figures.metal(Color("edba70"), .76, .0),
		"PeahenPaint": park.figures.metal(Color("384e56"), .31, .0),
		"Graphite": park.figures.metal(Color("343e49"), .51, .65),
		"Blue": park.figures.metal(Color("34535c"), .57, .51),
	}
	for material: ShaderMaterial in finishes.values():
		material.set_shader_parameter("baked", true)
	var powder := ShaderMaterial.new()
	powder.shader = preload("res://memory/winter/boulevard/snow.gdshader")
	powder.set_shader_parameter("powder", preload("res://memory/opera/thaw/loose_crh.jpg"))
	powder.set_shader_parameter("powder_n", preload("res://memory/opera/thaw/loose_n.jpg"))
	finishes["Snow"] = powder
	return finishes


static func _install(parent: Node3D, source: PackedScene, site: Vector3, yaw: float, finishes: Dictionary) -> void:
	var model := source.instantiate() as Node3D
	parent.add_child(model)
	model.position = site
	model.rotation.y = yaw
	for piece: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		piece.material_override = finishes[String(piece.name)]
		piece.lod_bias = 1.14
		piece.visibility_range_end = 33.


static func place(parent: Node3D, park) -> void:
	var finishes := _finishes(park)
	_install(parent, PEAFOWL, BIRD_SITE, -.83, finishes)
	_install(parent, ROSEHEART, ROSE_SITE, .96, finishes)
	# Keep the original axis-aligned solids independent from the display angles.
	park.solid(BIRD_SITE + Vector3.UP * .47, Vector3(.51, .89, .53))
	park.solid(ROSE_SITE + Vector3.UP * .68, Vector3(.51, 1.35, .48))
