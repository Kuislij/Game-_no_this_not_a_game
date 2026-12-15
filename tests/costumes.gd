extends SceneTree
## Inspect the imported meshes. These checks complement the stills from the actual EXE.
const Player:=preload("res://memory/arena/first/captain.glb")
const Dancer:=preload("res://memory/opera/prima/Aurore.glb")
const Swatch:=preload("res://memory/opera/prima/satin.png")
var failed:=false

func _initialize():
	call_deferred("_inspect")

func check(condition:bool,what:String):
	if not condition:
		push_error(what)
		failed=true

func _inspect():
	for src:PackedScene in [Player,Dancer]:
		var root3:=src.instantiate()
		root.add_child(root3)
		var rig:Skeleton3D=root3.find_children("*","Skeleton3D",true,false)[0]
		var mesh:MeshInstance3D=root3.find_children("*","MeshInstance3D",true,false)[0]
		check(rig.get_bone_count()>=100 and mesh.skin!=null,"Missing skeleton "+src.resource_path)
		for side in [".L",".R"]:
			for limb in ["foot","wrist","upperarm01","lowerarm01","lowerleg01","upperleg01","finger3-3"]:
				check(rig.find_bone(limb+side)>=0,"Missing "+limb+side)
		var pts:=0
		var field:=Mesh.ARRAY_FORMAT_BONES|Mesh.ARRAY_FORMAT_WEIGHTS|Mesh.ARRAY_FORMAT_TEX_UV|Mesh.ARRAY_FORMAT_TEX_UV2|Mesh.ARRAY_FORMAT_COLOR|Mesh.ARRAY_FORMAT_NORMAL|Mesh.ARRAY_FORMAT_TANGENT
		for i in mesh.mesh.get_surface_count():
			var fmt:int=mesh.mesh.surface_get_format(i)
			check((fmt&field)==field,"Import lost attributes "+src.resource_path+" surface "+str(i)+" missing bits "+str(field&~fmt))
			var arrays:=mesh.mesh.surface_get_arrays(i)
			var n:int=arrays[Mesh.ARRAY_VERTEX].size()
			pts+=n
			var weights:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
			var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
			var count:=int(weights.size()/n)
			check(count==4 or count==8,"Weight count")
			for v in n:
				var s:=0.
				for k in range(v*count,(v+1)*count):
					s+=weights[k]
					if weights[k]>0. and (bones[k]<0 or bones[k]>=mesh.skin.get_bind_count()):
						check(false,"Unbound vertex "+str(v))
						break
				if not is_finite(s) or absf(1.-s)>.0005:
					check(false,"Bad weights "+str(v)+" total "+str(s))
					break
		print(src.resource_path," ",pts," verts, ",rig.get_bone_count()," bones, ",mesh.mesh.get_surface_count()," surfaces")
		root3.free()
	var sheet:=Swatch.get_image()
	check(sheet!=null and sheet.has_mipmaps(),"Satin lost mip levels")
	if sheet!=null:
		if sheet.is_compressed():check(sheet.decompress()==OK,"Could not inspect fabric")
		var low:=Vector4.ONE
		var high:=Vector4.ZERO
		for y in range(0,sheet.get_height(),5):
			for x in range(0,sheet.get_width(),5):
				var pix:=sheet.get_pixel(x,y)
				var val:=Vector4(pix.r,pix.g,pix.b,pix.a)
				low=low.min(val)
				high=high.max(val)
		print("Silk RG normal, B roughness, A value ",low," to ",high)
		for i in 4:check(high[i]-low[i]>.02,"Dropped fabric data channel "+str(i))
	quit(1 if failed else 0)
