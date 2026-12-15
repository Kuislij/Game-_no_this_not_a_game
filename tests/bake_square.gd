extends SceneTree
# Bake only the visual heightfield. Five parts cull independently along the path.
func _init():
	var f:=FileAccess.open("res://build/square.dat",FileAccess.READ)
	var parts:=Node3D.new()
	parts.name="Snowline"
	while f.get_position()<f.get_length():
		var nv:=f.get_32()
		var ni:=f.get_32()
		var data:=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=f.get_buffer(12*nv).to_vector3_array()
		data[Mesh.ARRAY_NORMAL]=f.get_buffer(12*nv).to_vector3_array()
		data[Mesh.ARRAY_INDEX]=f.get_buffer(4*ni).to_int32_array()
		var chunk:=MeshInstance3D.new()
		chunk.name="Field%d"%parts.get_child_count()
		chunk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		chunk.mesh=m
		parts.add_child(chunk)
		chunk.owner=parts
	var assembled:=PackedScene.new()
	assembled.pack(parts)
	var e:=ResourceSaver.save(assembled,"res://memory/opera/craft/square.scn",ResourceSaver.FLAG_COMPRESS)
	parts.free()
	quit(e)
