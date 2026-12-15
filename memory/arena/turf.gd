extends RefCounted
const C := Vector3(0,0,-87.5)
const GRASS_Y := -14.65
const UP := Vector3.UP
const WHITE := Color("d3dcdb")
const STEEL := Color("536581")
const ORANGE := Color("ec541c")

static func mount(parent: Node3D, geometry) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(90.0, 125.0)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://memory/arena/grass.gdshader")
	mat.set_shader_parameter("sward",preload("res://memory/arena/silver/sward.png"))
	plane.material = mat
	var grass := MeshInstance3D.new()
	grass.mesh = plane
	grass.position = C + UP*GRASS_Y
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(grass)
	for end: int in [-1,1]:
		var goal := C + Vector3(0,GRASS_Y,52.5 * end)
		var mount_point:=Node3D.new()
		parent.add_child(mount_point)
		mount_point.position=goal
		mount_point.rotation.y=0. if end>0 else PI
		_goal(mount_point)
		for edge: int in [-1,1]:
			var corner:=goal+Vector3.RIGHT*(34.*edge)
			geometry.beam(corner,corner+UP*1.52,.022,WHITE)
			for i in 8:
				var p:=corner+UP*1.53+Vector3(.058*i,-.003*i,.054*sin(i*.88))
				var q:=corner+UP*1.53+Vector3(.058*(i+1),-.003*(i+1),.054*sin((i+1)*.88))
				geometry.quad(p,q,q-UP*.304,p-UP*.304,ORANGE,ORANGE.darkened(.24))
				geometry.quad(p,q,q-UP*.038,p-UP*.038,WHITE)

static func _pipe(st:SurfaceTool,a:Vector3,b:Vector3,r:float,count:=16) -> void:
	var axis:=(b-a).normalized()
	var x:=axis.cross(Vector3.RIGHT if absf(axis.y)>.9 else UP).normalized()
	for i in count:
		var col:=Color("e9eef2") if r>.037 else Color("9ea9b7")
		var n:=x.rotated(axis,TAU*i/count)
		var m:=x.rotated(axis,TAU*(i+1)/count)
		for j:int in [0,1,2,2,1,3]:
			var normal:=n if j%2==0 else m
			st.set_normal(normal)
			st.set_color(col)
			st.add_vertex((a if j<2 else b)+normal*r)

static func _knot(a:float,b:float,zone:int) -> Vector3:
	var across:=2.*a-1.
	var sag:=.114*(1.-across*across)
	var tension:=4.*b*(1.-b)
	match zone:
		0: return Vector3(across*3.66,2.44-sag*b-.079*tension,1.81*b)
		1: return Vector3(across*3.66,(2.44-sag)*(1.-b),1.81+.38*b+.108*tension*(1.-across*across))
		_: return Vector3((3.66+.079*tension*a*(1.-a)*4.)*(1. if zone==2 else -1.),2.44*(1.-b),(1.81+.38*b)*a)

static func _goal(node:Node3D) -> void:
	var frame:=SurfaceTool.new()
	frame.begin(Mesh.PRIMITIVE_TRIANGLES)
	var net:=SurfaceTool.new()
	net.begin(Mesh.PRIMITIVE_TRIANGLES)
	for zone in 4:
		var w:=20 if zone<2 else 6
		var h:=6 if zone==0 else 8
		for i in w:
			for j in h:
				for k:int in [0,1,2,2,1,3]:
					var u:=(i+k%2)/float(w)
					var v:=(j+floori(k*.5))/float(h)
					net.set_uv(Vector2(u*(66 if zone<2 else 17),v*(17 if zone==0 else 22)))
					net.add_vertex(_knot(u,v,zone))
	for sign_x:int in [-1,1]:
		var post:=Vector3.RIGHT*3.66*sign_x
		_pipe(frame,post,post+UP*2.444,.059)
		_pipe(frame,post,post+UP*.088,.071)
		_pipe(frame,post+UP*2.37,post+UP*2.50,.061)
		_pipe(frame,post,post+Vector3.BACK*2.19,.024,10)
		var stake:=post+Vector3(sign_x*.236,0,2.31)
		_pipe(frame,stake,stake+UP*2.67,.031,10)
		_pipe(frame,stake+UP*2.61,post+Vector3(0,2.44,1.81),.009,6)
		_pipe(frame,post+UP*2.44,post+Vector3(0,2.44,1.81),.019,8)
		for j in 9:
			var p:=post+Vector3(0,.14+.245*j,.048)
			_pipe(frame,p,p+UP*.019,.021,8)
	var rail:=UP*2.44
	_pipe(frame,rail-Vector3.RIGHT*3.662,rail+Vector3.RIGHT*3.662,.06)
	_pipe(frame,Vector3(-3.66,.025,2.19),Vector3(3.66,.025,2.19),.023)
	var enamel:=StandardMaterial3D.new()
	enamel.cull_mode=BaseMaterial3D.CULL_DISABLED
	enamel.vertex_color_use_as_albedo=true
	enamel.vertex_color_is_srgb=true
	enamel.roughness=.29
	enamel.emission_enabled=true
	enamel.emission=Color("858f94")
	enamel.emission_energy_multiplier=.42
	var nylon:=ShaderMaterial.new()
	nylon.shader=preload("res://memory/arena/silver/cord.gdshader")
	for src:SurfaceTool in [frame,net]:
		var part:=MeshInstance3D.new()
		src.index()
		part.mesh=src.commit()
		part.material_override=enamel if src==frame else nylon
		part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(part)
