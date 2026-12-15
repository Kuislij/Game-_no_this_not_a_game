extends SceneTree
## From the project root, run python tools/fit_cat.py /path/to/Cat-Locomotion.glb
## then godot --headless --script tools/import_cat_locomotion.gd

const DEST := "res://memory/cat/tabby/locomotion.scn"

func _initialize():
	_build.call_deferred()

func _build():
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var error := doc.append_from_file(ProjectSettings.globalize_path("res://build/EmberMotion.glb"), state)
	if error != OK:
		printerr(error_string(error))
		quit(1)
		return
	var source := doc.generate_scene(state, 60, false, false)
	var rig := source.find_child("Skeleton3D", true, false) as Skeleton3D
	var player := source.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if not rig or rig.get_bone_count() != 250 or not player or not player.has_animation("WALK") \
			or not player.has_animation("WALK_SLOW") or not player.has_animation("TROT") or not player.has_animation("RUN"):
		printerr("Expected the 250-joint Cat-Locomotion rig and all four gaits.")
		source.free()
		quit(1)
		return
	for piece in ["Coat", "Fringe", "Vibrissae", "Cord"]:
		var mesh := rig.get_node_or_null(NodePath(piece)) as MeshInstance3D
		if not mesh or not mesh.skin or mesh.skin.get_bind_count() != rig.get_bone_count():
			printerr("Missing fitted Ember mesh or skin for ", piece)
			source.free()
			quit(1)
			return
	root.add_child(source)
	preload("res://memory/cat/tabby/smooth_gait.gd").bake(rig, player)
	root.remove_child(source)
	var packed := PackedScene.new()
	error = packed.pack(source)
	if error == OK:
		error = ResourceSaver.save(packed, DEST, ResourceSaver.FLAG_COMPRESS)
	print(DEST, " ", player.get_animation_list(), " ", error_string(error))
	source.free()
	quit(error)
