extends Node3D
## Only the little gifts and weather gear that appear in the front ranks.
const Wire=preload("res://memory/winter/forge.gd")
var holder
var canopy:=false
var seed_id:=0

func _mat(tint:String,metal:=0.,rough:=.73)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.albedo_color=Color(tint)
	m.metallic=metal
	m.roughness=rough
	return m

func make(person,index:int):
	holder=person
	canopy=person.prop=="umbrella"
	seed_id=index
	if canopy:
		_umbrella()
	elif person.close:
		preload("res://memory/opera/patrons/front/bouquet.gd").new().make(self,index)
	else:
		_roses()
	scale=Vector3.ONE*holder.stature

func _hood(t:float,u:float)->Vector3:
	# Stretched silk falls away from each spoke. The final centimetres
	# turn back toward the binding instead of ending in a straight disk.
	var slack:=pow(sin(u*5.),2.)
	var fold:=.008*sin(3.*u+7.*t+seed_id)+.0036*sin(14.*u+4.*t)
	var d:=.646*t*(1.-.076*slack*t)
	var h:=.929-.206*t*t-.041*t*t*t*t+.029*slack*t*t
	h+=t*t*(fold-.023*slack*(1.-smoothstep(.72,1.,t)))
	return Vector3(d*cos(u),h,d*sin(u))

func _umbrella():
	var rib:=Wire.new()
	var hem:=Wire.new()
	var grip:=Wire.new()
	var front:bool=holder.close or seed_id in [43,51]
	rib.rod(Vector3(0,-.074,0),Vector3(0,.977,0),.0056,.0048)
	grip.sweep([Vector3.UP*.079,Vector3.DOWN*.118,Vector3(.013,-.156,0),
		Vector3(.046,-.158,0),Vector3(.068,-.139,0),Vector3(.069,-.111,0)],
		[.015,.014,.013,.012,.012,.014],10,5)
	if front:
		# Ferrule, turned handle, runner and brass slip collars.
		for item in [[.072,.083,.016],[.087,.093,.009],[.557,.602,.012],
				[.595,.616,.020],[.893,.919,.017],[.938,.952,.013]]:
			hem.rod(Vector3.UP*item[0],Vector3.UP*item[1],item[2],item[2]*.94,12)
		hem.rod(Vector3(.069,-.118,0),Vector3(.069,-.109,0),.014,.011,10)
		rib.rod(Vector3.UP*.901,Vector3.UP*.948,.034,.014)
		rib.rod(Vector3.UP*.554,Vector3.UP*.593,.013,.016)
		for y in range(6):
			hem.ring(Vector3.UP*(-.098-.003*y),Vector3.RIGHT*.014,Vector3.BACK*.014,.0008,13)
		var loop:=[Vector3(.0,-.094,0),Vector3(-.031,-.135,.011),Vector3(-.046,-.231,.023),
			Vector3(-.027,-.248,.033),Vector3(-.009,-.224,.034),Vector3(0,-.094,.009)]
		grip.sweep(loop,.0036,6,5,.44)
	var fabric:=SurfaceTool.new()
	fabric.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps:=12 if front else 6
	var ink:=Color(String(["743739","164856","282340","302638"][seed_id%4]))
	if seed_id==43:ink=Color("2d4161")
	for k in 10:
		var a:=k*TAU/10.
		var points:=[]
		var boundary:=[]
		for j in steps+1:
			points.append(_hood(float(j)/steps,a)+Vector3.DOWN*.005)
			boundary.append(_hood(1.,a+j*TAU/(10.*steps)))
		rib.sweep(points,.0032 if front else .0025,5,1)
		var hub:=Vector3.UP*.607
		var knee:=_hood(.66,a)+Vector3.DOWN*.006
		rib.rod(hub,knee,.0034,.0027,6)
		hem.sweep(boundary,.0037,6,1)
		if front:
			var radial:=Vector3(cos(a),0,sin(a))
			var tip:=_hood(1.,a)
			var socket:=Vector3(.011*cos(a),-.013,.011*sin(a))
			hem.rod(tip-socket,tip+socket,.0043,.0055)
			hem.rod(knee-radial*.009,knee+radial*.009,.0054,.0054)
			rib.rod(_hood(.31,a)+Vector3.DOWN*.005,hub.lerp(knee,.61),.0025,.0019,5)
			for j in [3,6,9]:
				var pin:=_hood(float(j)/steps,a)
				hem.rod(pin+Vector3.DOWN*.009,pin,.0036)
		var offset:=k*(steps+1)*(steps+1)
		for j in steps+1:
			var v:=a+j*TAU/(10.*steps)
			for m in steps+1:
				var f:=maxf(.001,float(m)/steps)
				var p:=_hood(f,v)
				var da:=_hood(f,v+.006)-_hood(f,v-.006)
				var dr:=_hood(f+.006,v)-_hood(f-.006,v)
				var shade:=.84+.112*pow(sin(v*5.),2.)+.047*cos(float(k)*PI)
				fabric.set_color(Color(ink.r*shade,ink.g*shade,ink.b*shade))
				fabric.set_uv(Vector2(float(j)/steps,f))
				fabric.set_normal(da.cross(dr).normalized())
				fabric.add_vertex(p)
				if m>0 and j>0:
					var here:=offset+j*(steps+1)+m
					for q in [-steps-2,-steps-1,-1,-1,-steps-1,0]:
						fabric.add_index(here+q)
	var dome:=MeshInstance3D.new()
	dome.mesh=fabric.commit()
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://memory/opera/patrons/front/canopy.gdshader")
	finish.set_shader_parameter("shell",preload("res://memory/opera/patrons/front/shell.png"))
	finish.set_shader_parameter("rime",preload("res://memory/opera/patrons/front/rime.png"))
	dome.material_override=finish
	add_child(dome)
	grip.commit(self,_mat("63301c",.02,.37))
	hem.commit(self,_mat("b4905a",.43,.34))
	rib.commit(self,_mat("393639",.64,.35))


func _roses():
	var stems:=Wire.new()
	var flowers:=Wire.new()
	var tips:=Wire.new()
	var leaf:=Wire.new()
	var bow:=Wire.new()
	for i in 7:
		var a:=TAU*i/6.
		var dir:=Vector3(sin(a),0,cos(a))
		var p:=Vector3.UP*(.272+.013*sin(5.*i))+.078*dir
		if i==6:p=Vector3.UP*.311
		stems.sweep([-dir*.016+Vector3.DOWN*.151,Vector3.UP*.025,p*.61,p],.0032,6,2)
		leaf.sweep([p*.36,p*.55+dir*.06,p*.87+dir*.046],[.002,.021,.0003],7,4,.28)
		flowers.sweep([p-Vector3.UP*.064,p-Vector3.UP*.029,p],[.004,.034,.023],11,4)
		for j in 9:
			var u:=j*2.39
			var edge:=Vector3(cos(u),0.,sin(u))
			var radial:=edge*(.012+j*.0024)
			var tangent:=edge.cross(Vector3.UP)*.018
			var h:=p+radial-Vector3.UP*.0017*j
			tips.sweep([h-tangent+Vector3.DOWN*.013,h+Vector3.UP*.007,h+tangent+Vector3.DOWN*.013],[.003,.009,.002],6,3,.45)
	for s in [-1,1]:
		bow.ring(Vector3(.04*s,.068,-.028),Vector3(.04*s,.008,0.),Vector3.UP*.021,.0052,16)
		bow.sweep([Vector3(.0,.075,-.02),Vector3(.054*s,.042,-.067),Vector3(.065*s,-.013,-.074),Vector3(.072*s,-.057,-.054)],.008,6,4,.35)
	stems.commit(self,_mat("425b2c"))
	leaf.commit(self,_mat("356342"))
	flowers.commit(self,_mat("9e0a27"))
	tips.commit(self,_mat("ee2847"))
	bow.commit(self,_mat("f8d196",.27,.52))

func update(_time:float,_wind:float):
	visible=holder.fade>.44 and holder.visible
	if not visible:return
	position=holder.grip()
	var pose:Basis=holder.handle_basis()
	basis=holder.basis*pose.scaled(Vector3.ONE*holder.stature)
