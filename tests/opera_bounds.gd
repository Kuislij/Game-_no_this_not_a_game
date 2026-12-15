extends SceneTree
# Compare every static shape and the layout of the deterministic initial crowd.
func _init(): check.call_deferred()

func check():
	var g=load("res://memory/episode.tscn").instantiate()
	root.add_child(g)
	g.test_inputs=true
	g._enter("wide")
	var entries:PackedStringArray=[]
	for col in g.place.find_children("*","CollisionShape3D",true,false):
		var obj:=col.get_parent() as CollisionObject3D
		var shape:=col.shape as Shape3D
		var aabb:=shape.get_debug_mesh().get_aabb()
		entries.append("%d %d %s %s %s %s"%[obj.collision_layer,obj.collision_mask,col.disabled,shape.get_class(),str(aabb),str(col.global_transform)])
	entries.sort()
	var data:="\n".join(entries)
	var out:=FileAccess.open("res://build/bounds.txt",FileAccess.WRITE)
	out.store_string(data)
	out.close()
	print("Collision shapes ",entries.size()," SHA256 ",data.sha256_text())
	quit()
