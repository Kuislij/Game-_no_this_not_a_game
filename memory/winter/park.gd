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

func build():
	for node in [pendant,photos,spirit,prints]:
		add_child(node)
	solid(Vector3(0,-0.25,-15),Vector3(110,0.5,150))
	for x in [-1,1]:
		solid(Vector3(6*x,1,-17),Vector3(0.2,3,60),2)
	for z in [-42,7]:
		solid(Vector3(0,1,z),Vector3(14,3,0.2),2)
	preload("res://memory/winter/snowfield/terrain.gd").mount(self)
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
	preload("res://memory/winter/snowfield/terrain.gd").imprint(self,p,yaw)

func develop(shots: Array):
	preload("res://memory/winter/statuary/album.gd").mount(self,shots)

func clear():
	spirit.show()
	figures.awaken("menu",0.,lens)
	figures.illuminate(0.)
	# Keep the pin light in the existing spark trail from saturating the snow.
	var director=get_parent()
	if director and director.get("emerge"):
		var glow:OmniLight3D=director.emerge.flare
		glow.omni_attenuation=.57
		glow.omni_range=.63
	for root in [prints,photos]:
		for child in root.get_children():
			child.queue_free()
	pendant.show()
	photos.hide()

func animate(phase:String, time:float):
	figures.awaken(phase,time,lens)
	figures.pulse(phase,time)
	figures.illuminate(smoothstep(3.84,12.12,time) if phase=="dawn" else (1. if phase=="end" else 0.))
	figures.flake.visible = phase=="iron"
	if phase=="iron":
		var u := 1-smoothstep(0,2.1,time)
		figures.flake.position = Vector3(sin(u*8)*.04,.031+u*.205,.047+.04*u)
		figures.flake.rotation.z = 5*u
	spirit.visible = true
	figures.tail.rotation.z = 0.126*sin(time*4)*exp(-time*.8) if phase=="wake" else (.055*sin(time*2.7) if phase=="end" else 0.0)
	var pivot := Vector3(.285,.690,0.) # Joint of the two iron bars at (378, 478).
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
			paper.position.y=.0021+.09*(1.-u)
			paper.rotation.z=(1.-u)*(.29 if i==0 else -.28)
			paper.rotation.x=.095*sin(PI*u)*(-1 if i==0 else 1)
