extends Node3D
## A short-lived portrait in the existing alley, with its own lights and lens.
## It never moves the photographer, or writes to the park's environment.
const SPOT := Vector3(-1.78,-.0006,2.4)
const TURN := .163
const PAN := .212
const DISTANCE := .926
var sitting:=preload("res://memory/title/sitting.gd").new()
const Avenue := preload("res://memory/winter/boulevard/avenue.gd")
var model = preload("res://memory/cat/tabby/hero.tscn").instantiate()

func mount(cam:Camera3D):
	model.position=SPOT
	model.rotation.y=PI+TURN-atan(PAN/DISTANCE)
	add_child(model)
	# Legacy --cat-animation previews have a different skeleton.
	if model.preview and model.preview.rig.find_bone("Hip")>=0:
		sitting.fit(model)
	else:
		sitting=null
	for part:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		part.layers=2
	_light(Vector3(-.145,.455,.481),"fff0dd",.34)
	_light(Vector3(.218,.467,-.257),"ffbd7e",.5)
	_light(Vector3(.18,.301,.453),"deebff",.17)
	_light(Vector3(-.045,.106,.347),"ffedd9",.064)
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
	lamp.light_cull_mask=2
	lamp.light_color=Color(tint)
	lamp.position=SPOT+offset
	lamp.omni_range=.617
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
	for z in Avenue.ARBORS.slice(0,2):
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
	var mouse:Vector2=g.hud.cursor.limit_length()
	var pan:=.005*sin(g.t*.31)+.002*mouse.x
	var eye:=Vector3(-PAN+pan,.19+.002*mouse.y,DISTANCE+.016*exp(-g.t*1.3))
	var target:=Vector3(-PAN,.18,.044)
	if sitting:sitting.animate(g.t)
	else:model.pose(dt,0.,-1.,"")
	g._look(SPOT+eye.rotated(Vector3.UP,TURN),SPOT+target.rotated(Vector3.UP,TURN),29.5)
