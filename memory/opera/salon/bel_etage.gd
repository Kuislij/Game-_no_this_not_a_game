extends RefCounted
## Load the Blender library once per visit. Keep linked geometry instanced
## through the scene import, even for hundreds of chairs and cartouches.
const HOUSE := preload("res://memory/opera/salon/BelEtage.glb")
const Finish := preload("res://memory/opera/salon/finish.gd")
var _groups := {}
var _kits := {}
var _materials := {}

func load_house(animated: Array[ShaderMaterial]) -> void:
	var model := HOUSE.instantiate()
	for node: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var label := str(node.name)
		var finish := label.get_slice("_",0)
		if not _materials.has(finish):
			var coat := Finish.cast_surface(finish)
			_materials[finish] = coat
			if finish in ["Curtain","Braid"]:
				animated.append(coat)
		var key := node.mesh.get_instance_id()
		if not _groups.has(key):
			_groups[key] = {"mesh":node.mesh,"label":label,"mat":_materials[finish],"poses":[]}
		if "_Kit" in label:
			var kit := label.get_slice("_Kit",1)
			if not _kits.has(kit):
				_kits[kit] = []
			_kits[kit].append(key)
		else:
			_groups[key].poses.append(node.transform)
	model.free()

func place(form: String, pose: Transform3D, block := -1) -> void:
	for key in _kits[form]:
		if block < 0:
			_groups[key].poses.append(pose)
		else:
			# Seat components use the same spatial partition as their owners.
			var id := "%s@%s"%[key,block]
			if not _groups.has(id):
				_groups[id] = _groups[key].duplicate()
				_groups[id].poses = []
				_groups[id].label += "_%s"%block
			_groups[id].poses.append(pose)

func bow(parent: Node3D) -> void:
	for key in _kits.Bow:
		var piece := MeshInstance3D.new()
		piece.mesh = _groups[key].mesh
		piece.material_override = _groups[key].mat
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(piece)

func install(parent: Node3D) -> void:
	for group in _groups.values():
		var poses: Array = group.poses
		if poses.is_empty():
			continue
		var draw: GeometryInstance3D
		if poses.size()==1:
			var piece := MeshInstance3D.new()
			piece.mesh = group.mesh
			piece.transform = poses[0]
			draw = piece
		else:
			var batch := MultiMesh.new()
			batch.transform_format = MultiMesh.TRANSFORM_3D
			batch.mesh = group.mesh
			batch.instance_count = poses.size()
			for i in poses.size():
				batch.set_instance_transform(i,poses[i])
			var copies := MultiMeshInstance3D.new()
			copies.multimesh = batch
			draw = copies
		draw.name = group.label
		draw.material_override = group.mat
		# Only performers occlude the crossed spots on stage.
		draw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(draw)
	_groups.clear()
	_kits.clear()
	_materials.clear()

func contacts(flooring: ShaderMaterial, cast_members: Array[Dictionary]) -> void:
	var points := PackedVector3Array()
	var centres := PackedVector3Array()
	for player in cast_members:
		var actor: Node3D = player.actor
		centres.append(actor.position)
		points.append(actor.pointe())
		points.append(actor.free_toe())
	flooring.set_shader_parameter("toes",points)
	flooring.set_shader_parameter("hips",centres)
