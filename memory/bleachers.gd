extends Node3D
## Use actual spectator and lighting positions. Neither group advances on a still.
var pulses:=ShaderMaterial.new()
var lamps:=ShaderMaterial.new()
var rng:=RandomNumberGenerator.new()

func populate(marker:String,material:ShaderMaterial,points:PackedVector3Array):
	var group:=MultiMeshInstance3D.new()
	group.name=marker
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.extra_cull_margin=12.
	var stars:=MultiMesh.new()
	stars.transform_format=MultiMesh.TRANSFORM_3D
	stars.use_colors=true
	stars.use_custom_data=true
	stars.mesh=QuadMesh.new()
	stars.instance_count=points.size()
	for i in points.size():
		stars.set_instance_transform(i,Transform3D(Basis.IDENTITY,points[i]))
		stars.set_instance_color(i,Color.WHITE)
		stars.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	group.multimesh=stars
	group.material_override=material
	add_child(group)

func build(bowl:Node3D):
	rng.seed=16052009
	var points:=PackedVector3Array()
	var people:MultiMesh=bowl.get_node("Crowd").multimesh
	for i in range(0,people.instance_count,21):
		var place:=people.get_instance_transform(i).origin
		if place.z> -14. or absf(place.x)<6.: continue
		var forward:=place.direction_to(bowl.C)
		points.append(place+Vector3.UP*rng.randf_range(1.38,1.81)+forward*.71)
	pulses.shader=preload("res://memory/halation.gdshader")
	populate("Fans",pulses,points)
	points.clear()
	var banks:MultiMesh=bowl.get_node("Floodlights").multimesh
	for i in banks.instance_count:
		var place:=banks.get_instance_transform(i).origin
		points.append(place+place.direction_to(bowl.C)*.29)
	lamps.shader=pulses.shader
	lamps.set_shader_parameter("bank",true)
	populate("StarFilter",lamps,points)

func frame(clock:float,goal:float,motion:float):
	pulses.set_shader_parameter("clock",clock)
	pulses.set_shader_parameter("energy",(.43+.56*smoothstep(2.,5.,goal))*smoothstep(.0,.13,motion))
