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
	var d:=.646*t*(1.-.065*pow(sin(u*5.),2.)*t)
	return Vector3(d*cos(u),.929-.206*t*t-.041*t*t*t*t+.029*sin(u*5.)*sin(u*5.)*t*t,d*sin(u))

func _umbrella():
	var rib:=Wire.new()
	var hem:=Wire.new()
	var grip:=Wire.new()
	rib.rod(Vector3(0,-.074,0),Vector3(0,.977,0),.0056,.0048)
	grip.sweep([Vector3.UP*.079,Vector3.DOWN*.118,Vector3(.013,-.156,0),Vector3(.046,-.158,0),Vector3(.068,-.139,0),Vector3(.069,-.111,0)],.012,10,5)
	var fabric:=SurfaceTool.new()
	fabric.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 10:
		var a:=k*TAU/10.
		var points:=[]
		var boundary:=[]
		for j in 9:
			points.append(_hood(j/8.,a)+Vector3.DOWN*.003)
			boundary.append(_hood(1.,a+j*TAU/80.))
		rib.sweep(points,.0025,5,1)
		rib.rod(Vector3.UP*.607,_hood(.66,a),.0032,.0027,6)
		hem.sweep(boundary,.0042,6,2)
		for j in 8:
			for m in 8:
				for offset in [Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
					var v:float=a+(j+offset.x)*TAU/80.
					var f:float=(m+offset.y)*.125
					var p:=_hood(f,v)
					var snow:=1.-smoothstep(.0,.54,f+.098*sin(23.*v+f*26.))
					var ink:=Color(String(["743739","164856","282340","302638"][seed_id%4]))
					var c:=ink.lerp(Color("cad4df"),.82*snow)
					fabric.set_color(c)
					fabric.set_normal(Vector3(.81*f*cos(v),1.,.81*f*sin(v)).normalized())
					fabric.add_vertex(p)
	fabric.index()
	var dome:=MeshInstance3D.new()
	dome.mesh=fabric.commit()
	var finish:=_mat("ffffff",.03,.47)
	finish.vertex_color_use_as_albedo=true
	finish.vertex_color_is_srgb=true
	dome.material_override=finish
	add_child(dome)
	grip.commit(self,_mat("602d17",.02,.37))
	hem.commit(self,_mat("bd9760",.23,.4))
	rib.commit(self,_mat("3d3332",.7,.3))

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

func update(time:float,wind:float):
	visible=holder.fade>.44 and holder.visible
	if not visible:return
	var n:=sin(time*2.1+seed_id)
	position=holder.grip()
	var pose:=Basis.from_euler(Vector3(-.059+.026*n,0.,.21-.11*wind+.026*n)) if canopy else Basis.from_euler(Vector3(-.43+.06*n,0.,-.29))
	if holder.close:pose=holder.handle_basis()
	basis=holder.basis*pose.scaled(Vector3.ONE*holder.stature)
