extends Node3D
const VIOLIN := Vector3(-1.6,0,-18)
const CUP := Vector3(1.7,0,-35)
const START := Vector3(0.7,0,0.27)
var lens := Vector3(-0.15,0.76,0.063)
var pendant := Node3D.new()
var prints := Node3D.new()
var photos := Node3D.new()
var spirit := Node3D.new()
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
	part(self,snow,Vector3.ZERO,preload("res://memory/winter/snow.tres"))
	for at in [Vector3.ZERO,VIOLIN,CUP]:
		solid(at+Vector3.UP*0.8,Vector3(0.54,1.6,0.15))
		box(self,at+Vector3.UP*0.75,Vector3(0.1,1.5,0.1),iron)
	box(pendant,lens,Vector3(0.13,0.08,0.05),iron)

func print_paw(p: Vector3,yaw: float):
	if not paw_mesh:
		var s := SphereMesh.new()
		s.radius=0.031
		s.height=0.006
		var m := StandardMaterial3D.new()
		m.albedo_color=Color("8799a6")
		s.material = m
		paw_mesh = s
	var item := part(prints,paw_mesh,p,null)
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
		var m := StandardMaterial3D.new()
		m.albedo_texture = shots[i]
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		part(paper,frame,Vector3(0,0.005,-0.008),m)

func clear():
	for root in [prints,photos]:
		for child in root.get_children():
			child.queue_free()
	pendant.show()
	photos.hide()

func animate(_phase: String, _time: float):
	pass

