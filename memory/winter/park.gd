extends Node3D
const VIOLIN := Vector3(-1.6,0,-18)
const CUP := Vector3(1.7,0,-35)
const START := Vector3(0.7,0,0.27)
var lens := Vector3(-0.15,0.76,0.063)
var pendant := Node3D.new()
var prints := Node3D.new()
var photos := Node3D.new()
var spirit := Node3D.new()
var figures := preload("res://memory/winter/sculptures.gd").new()
var iron := Color("242f3c")
var paw_mesh: Mesh

func solid(p: Vector3,s: Vector3,layer := 1):
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size=s
	c.shape=shape
	b.add_child(c)
	b.position=p
	b.collision_layer=layer
	add_child(b)

func part(parent: Node3D,m: Mesh, p: Vector3,mat: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = m
	i.material_override = mat
	i.position = p
	parent.add_child(i)
	return i

func box(parent: Node3D, p: Vector3,s: Vector3, col: Color):
	var b := BoxMesh.new()
	b.size=s
	var mat := StandardMaterial3D.new()
	mat.albedo_color=col
	return part(parent,b,p,mat)

func build():
	for node in [pendant,photos,spirit,prints]:
		add_child(node)
	solid(Vector3(0,-0.25,-15),Vector3(110,0.5,150))
	for x in [-1,1]:
		solid(Vector3(6*x,1,-17),Vector3(0.2,3,60),2)
	for z in [-42,7]:
		solid(Vector3(0,1,z),Vector3(14,3,0.2),2)
	var snow := PlaneMesh.new()
	snow.size=Vector2(120,150)
	var lane:=ShaderMaterial.new()
	lane.shader=preload("res://memory/winter/walk.gdshader")
	lane.set_shader_parameter("powder",preload("res://memory/opera/thaw/loose_crh.jpg"))
	lane.set_shader_parameter("powder_n",preload("res://memory/opera/thaw/loose_n.jpg"))
	lane.set_shader_parameter("trodden",preload("res://memory/opera/thaw/press_crh.jpg"))
	lane.set_shader_parameter("trodden_n",preload("res://memory/opera/thaw/press_n.jpg"))
	part(self,snow,Vector3.ZERO,lane)
	for at in [Vector3.ZERO,VIOLIN,CUP]:
		solid(at+Vector3.UP*0.8,Vector3(0.54,1.6,0.15))
	add_child(figures)
	figures.build(self)
	var garden = preload("res://memory/winter/garden.gd").new()
	add_child(garden)
	garden.build(self)
	var alley=preload("res://memory/winter/alley.gd").new()
	add_child(alley)
	alley.build(self)

func print_paw(p: Vector3,yaw: float):
	if not paw_mesh:
		var plane:=PlaneMesh.new()
		plane.size=Vector2(.065,.072)
		var m:=ShaderMaterial.new()
		m.shader=preload("res://memory/winter/print.gdshader")
		plane.material=m
		paw_mesh=plane
	var item:=part(prints,paw_mesh,Vector3(p.x,.0023,p.z),null)
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.rotation.y=yaw
	if prints.get_child_count()>420:
		prints.get_child(0).queue_free()

func develop(shots: Array):
	for i in 2:
		var at := Vector3((i-0.5)*0.358,0.006,0.365+i*0.03)
		var paper = box(photos,at,Vector3(0.325,0.009,0.217),Color("fff9e7"))
		paper.rotation.y = -0.12 if i==0 else 0.1
		var frame := PlaneMesh.new()
		frame.size = Vector2(0.301,0.169)
		var m:=ShaderMaterial.new()
		m.shader=preload("res://memory/winter/develop.gdshader")
		m.set_shader_parameter("capture",shots[i])
		m.set_shader_parameter("time_open",0.)
		var photo:=part(paper,frame,Vector3(0,.005,-.008),m)
		photo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pen:=Label3D.new()
		pen.text=[" I     /     Донбасс Опера"," II     /     Донбасс Арена"][i]
		pen.font=preload("res://memory/fonts/CormorantGaramond.ttf")
		pen.font_size=74
		pen.pixel_size=.000227
		pen.outline_size=0
		pen.modulate=Color("343330")
		pen.position=Vector3(0,.005,.091)
		pen.rotation.x=-PI/2
		paper.add_child(pen)

func clear():
	spirit.hide()
	for root in [prints,photos]:
		for child in root.get_children():
			child.queue_free()
	pendant.show()
	photos.hide()

func animate(phase:String, time:float):
	figures.eye.visible = phase=="wake" and time<2.4
	figures.flake.visible = phase=="iron"
	if phase=="iron":
		var u := 1-smoothstep(0,2.1,time)
		figures.flake.position = Vector3(sin(u*8)*.04,.031+u*.205,.047+.04*u)
		figures.flake.rotation.z = 5*u
	spirit.visible = phase in ["iron","wake","end","dawn"]
	figures.tail.rotation.z = 0.24*sin(time*4)*exp(-time*.8) if phase=="wake" else (.055*sin(time*2.7) if phase=="end" else 0.0)
	var pivot := Vector3(.285,.532,0)
	figures.tail.position = pivot-pivot.rotated(Vector3.BACK,figures.tail.rotation.z)
	var drop:=smoothstep(.37,2.13,time)*(1.-smoothstep(2.45,3.94,time)) if phase=="bow" else .0
	figures.bow.position=Vector3(0,-1.177,.31)*drop
	figures.bow.rotation.x=.037*drop+.023*sin(time*23)*drop*smoothstep(1.93,2.29,time)
	if phase=="dawn" and time>6.36:
		for i in photos.get_child_count():
			var paper:=photos.get_child(i) as Node3D
			var u:=smoothstep(6.36+i*.38,7.44+i*.38,time)
			var photo:=paper.get_child(0) as MeshInstance3D
			photo.material_override.set_shader_parameter("time_open",smoothstep(6.7+i*.52,10.38+i*.58,time))
			paper.position.y=.006+.086*(1.-u)
			paper.rotation.z=(1.-u)*(.29 if i==0 else -.28)
