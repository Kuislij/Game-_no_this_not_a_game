extends Node3D
## A short-lived portrait in the existing alley, with its own lights and lens.
## It never moves the photographer, or writes to the park's environment.
const SPOT := Vector3(-1.78,.005,2.4)
const TURN := .082
const Avenue := preload("res://memory/winter/boulevard/avenue.gd")
var model = preload("res://memory/cat/tabby/hero.tscn").instantiate()

func mount(cam:Camera3D):
	model.position=SPOT
	model.rotation.y=2.36+TURN
	add_child(model)
	_light(Vector3(-.44,.456,.416),"ffdaaa",.31)
	_light(Vector3(.067,.489,-.07),"ffb359",1.24)
	_light(Vector3(.03,.144,.423),"d6e8ff",.145)
	var screen:=MeshInstance3D.new()
	screen.mesh=QuadMesh.new()
	screen.mesh.size=Vector2.ONE*2.
	screen.extra_cull_margin=900.
	screen.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lens:=ShaderMaterial.new()
	lens.shader=preload("res://memory/title/twilight.gdshader")
	lens.set_shader_parameter("planes",Vector2(cam.near,cam.far))
	lens.render_priority=-119
	screen.material_override=lens
	add_child(screen)
	_garlands()

func _light(offset:Vector3,tint:String,energy:float):
	var lamp:=OmniLight3D.new()
	lamp.light_energy=energy
	lamp.light_color=Color(tint)
	lamp.position=SPOT+offset
	lamp.omni_range=.94
	add_child(lamp)

func _garlands():
	var lamps:=MultiMeshInstance3D.new()
	var bulbs:=MultiMesh.new()
	bulbs.transform_format=MultiMesh.TRANSFORM_3D
	bulbs.use_colors=true
	bulbs.use_custom_data=true
	bulbs.mesh=QuadMesh.new()
	bulbs.mesh.material=ShaderMaterial.new()
	bulbs.mesh.material.shader=preload("res://memory/title/garland.gdshader")
	var rng:=RandomNumberGenerator.new()
	rng.seed=1204
	var coords:Array[Vector3]=[]
	for side in [-1,1]:
		for z in [-4,-12]:
			coords.append(Vector3(side*2.42,2.293,z+.24))
	var lanterns:=coords.size()
	for z in Avenue.ARBORS.slice(0,3):
		for n in 26:
			var a:=PI*n/25.
			coords.append(Vector3(1.88*cos(a),1.423+1.88*sin(a),z+.22))
	for i in 2:
		for n in 23:
			var u:=float(n)/22.
			coords.append(Vector3(-4.45+u*.44,3.8-.57*i-1.32*sin(u*PI),.45-u*10.))
	bulbs.instance_count=coords.size()
	for i in coords.size():
		bulbs.set_instance_transform(i,Transform3D(Basis.IDENTITY,coords[i]))
		bulbs.set_instance_color(i,Color(1.,.87,.65,1. if i<lanterns else rng.randf_range(.32,.82)))
		bulbs.set_instance_custom_data(i,Color((10. if coords[i].z>-6. else 4.1) if i<lanterns else rng.randf_range(1.2,3.5),0,0))
	lamps.multimesh=bulbs
	lamps.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamps.extra_cull_margin=2.
	add_child(lamps)

func frame(g,dt:float):
	model.pose(dt,0.,-1.,"")
	var cursor:Vector2=g.hud.cursor.limit_length()
	var pan:=sin(g.t*.28)*.016+cursor.x*.011
	var tilt:=cos(g.t*.33)*.004+cursor.y*.007
	var start:=.036*exp(-g.t*1.1)
	g._look(SPOT+Vector3(-.266+pan,.186+tilt,.556+start).rotated(Vector3.UP,TURN),
		SPOT+Vector3(-.266,.253,.17).rotated(Vector3.UP,TURN),36.)
