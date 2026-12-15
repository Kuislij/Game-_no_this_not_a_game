extends RefCounted
## Отдельные установки повторяющихся пролётов боковой галереи и выходов.
## Ось +Z всех сборок направлена к полю. Длина пролёта следует дуге чаши.
const PARTS := preload("res://memory/arena/structure/Concourse.glb")
var transforms := {"Suite":[],"Marquee":[],"Portal":[]}
var attributes := {"Suite":[],"Marquee":[],"Portal":[]}
var finish := ShaderMaterial.new()

func span(part: String, a: Vector3, b: Vector3, i: int, level: int, h := 1., depth := 1.) -> void:
	var right := a-b
	var toward := right.cross(Vector3.UP).normalized()
	var pose := Basis(right/2.5,Vector3.UP*h,toward*depth)
	transforms[part].append(Transform3D(pose,(a+b)*.5))
	var variation := fposmod((i*73+level*13)*.02319,1.)
	var stripe := posmod(i,8)
	attributes[part].append(Color(variation,stripe/8.,level*.5,0.))

func mount(parent: Node3D) -> void:
	var kit := PARTS.instantiate()
	finish.shader = preload("res://memory/arena/structure/concourse.gdshader")
	for member in kit.get_children():
		var tag := str(member.name)
		if member is MeshInstance3D and tag in transforms:
			var bank := MultiMesh.new()
			bank.transform_format = MultiMesh.TRANSFORM_3D
			bank.use_colors = true
			bank.use_custom_data = true
			bank.mesh = member.mesh
			bank.instance_count = transforms[tag].size()
			for i in bank.instance_count:
				bank.set_instance_transform(i,transforms[tag][i])
				bank.set_instance_color(i,Color.WHITE)
				bank.set_instance_custom_data(i,attributes[tag][i])
			var item := MultiMeshInstance3D.new()
			item.name = tag
			item.multimesh = bank
			item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			item.material_override = finish
			parent.add_child(item)
	kit.free()
	transforms.clear()
	attributes.clear()
