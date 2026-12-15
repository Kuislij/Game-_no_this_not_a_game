extends RefCounted
## Two hand-tied bouquets, from a single coloured mesh per guest.
const X:=Vector3.RIGHT
const Y:=Vector3.UP
const Z:=Vector3.BACK
var surface:=SurfaceTool.new()
var rng:=RandomNumberGenerator.new()
var winter:=false

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,pigment:Color,tone:Color):
	var axis:=(d-a).cross(b-a).normalized()
	surface.set_normal(axis)
	surface.set_color(pigment)
	surface.add_vertex(a)
	surface.add_vertex(b)
	surface.set_color(tone)
	surface.add_vertex(c)
	surface.add_vertex(c)
	surface.add_vertex(d)
	surface.set_color(pigment)
	surface.add_vertex(a)

func _ring(up:Vector3,a:float)->Vector3:
	var across:=X.slide(up).normalized()
	return across*cos(a)+across.cross(up)*sin(a)

func _stem(dir:Vector3,at:Vector3):
	var path:=[-dir*.026-Y*rng.randf_range(.119,.155),-dir*.009,Y*.065+dir*.009,at]
	var color:=Color("567147") if winter else Color("476045")
	for j in 3:
		var axis:Vector3=(path[j+1]-path[j]).normalized()
		for i in 7:
			var a:=_ring(axis,i*TAU/7)*.003
			var b:=_ring(axis,(i+1)*TAU/7)*.003
			_quad(path[j]+a,path[j]+b,path[j+1]+b,path[j+1]+a,color,color.lightened(.025))
	var base:=at*.63
	var width:=dir.cross(Y)
	var dark:=Color("244338")
	for i in 8:
		var u:=i/8.
		var v:=(i+1)/8.
		var here:=base+dir*(.077*u)+Y*(.156*u-.087*u*u)
		var next:=base+dir*(.077*v)+Y*(.156*v-.087*v*v)
		for s:int in [-1,1]:
			var n:=width*.025*s-Y*.006
			_quad(here,here+n*sin(PI*u),next+n*sin(PI*v),next,dark,dark.lightened(.086))

func _rose(origin:Vector3,axis:Vector3,shade:Color):
	# A close spiral of petals, gradually opening and curling at the rim.
	var twist:=rng.randf_range(0.,TAU)
	for i in 17:
		var progress:=i/16.
		var angle:=twist+i*2.39996
		var radius:=.006+.026*progress
		var width:=1.94-.99*progress
		var depth:=.043-.017*progress
		var tint:=shade.darkened((1.-progress)*.19)
		var previous:=PackedVector3Array()
		for j in 5:
			var u:=j*.25
			var row:=PackedVector3Array()
			for k in 8:
				var across:=2.*k/7.-1.
				var a:=angle+width*across+u*.36
				var distance:=radius*(.21+.62*sin(u*PI*.52)+.23*u*u*u)
				var lip:=smoothstep(.66,1.,u)
				var h:=depth*(.034+u)+.005*(1.-across*across)*u-.005*across*across*u
				h+=.003*sin(4.1*across+twist+angle)*lip-.005*lip*progress
				distance+=.006*lip*progress
				row.append(origin+axis*h+_ring(axis,a)*distance)
				if j>0 and k>0:
					_quad(previous[k-1],previous[k],row[k],row[k-1],tint.darkened(.24*(1.-u)),tint.lightened(.12*u*u))
			previous=row

func _sprig(angle:float):
	# Blue-green eucalyptus, hollow behind the centre vein. Leaves emerge
	# beyond the paper edge and break the round silhouette of the bouquet.
	var axis:=Vector3(sin(angle),0,cos(angle))
	var width:=axis.cross(Y)
	var green:=Color("426452").lightened(rng.randf_range(.0,.09))
	var a:=axis*.041+Y*.151
	var b:=axis*rng.randf_range(.112,.141)+Y*rng.randf_range(.257,.326)
	for j in 5:
		var v:=_ring((b-a).normalized(),TAU*j/5.)*.0016
		var w:=_ring((b-a).normalized(),TAU*(j+1)/5.)*.0016
		_quad(a+v,a+w,b+w,b+v,green,green)
	for k in 6:
		var pivot:=a.lerp(b,.39+.112*k)
		var sign_x:=1 if k%2 else -1
		var ray:=width*sign_x*.044+axis*.018+Y*(.022+.004*k)
		for i in 6:
			var u:=float(i)/6.
			var v:=float(i+1)/6.
			var p:=pivot+ray*u+Y*.013*sin(u*PI)
			var q:=pivot+ray*v+Y*.013*sin(v*PI)
			for s in [-1,1]:
				var edge:Vector3=axis*.014*s-Y*.006
				var c:=green.darkened(.21 if s<0 else .03)
				_quad(p,p+edge*sin(PI*u),q+edge*sin(PI*v),q,c,c.lightened(.061))

func _wrapper():
	for i in 3:
		var phase:=i*TAU/3+.349
		var tint:=Color("d4b597") if winter else Color("8c4745")
		var previous:=PackedVector3Array()
		for j in 12:
			var u:=j/11.
			var row:=PackedVector3Array()
			for k in 27:
				var t:=k/13.-1.
				var crease:=.0057*sin(t*18.+phase+u*1.3)+.0032*cos(3.*t+6.*u)
				var h:=.045+u*(.122+.051*(1.-absf(t))+.026*t)
				var a:=phase+t*1.412+u*.68
				var r:=.015+.093*pow(u,1.29)+crease*(.25+.75*u)+.007*t*u
				row.append(Y*h+Vector3(sin(a),0,cos(a))*r)
				if k>0 and j>0:
					var c:=tint.darkened(.28*(1.-u)+.104*absf(t))
					_quad(previous[k-1],previous[k],row[k],row[k-1],c,c.lightened(.031))
					if j==11:
						var gold:=Color("d4a869")
						_quad(row[k-1],row[k],row[k]+Y*.003,row[k-1]+Y*.003,gold,gold.lightened(.16))
			previous=row
	var ribbon:=Color("924344") if winter else Color("d99569")
	for i in 24:
		var a:=_ring(Y,TAU*i/24.)*.031
		var b:=_ring(Y,TAU*(i+1)/24.)*.031
		_quad(Y*.052+a,Y*.052+b,Y*.075+b,Y*.075+a,ribbon,ribbon.lightened(.1))
	for sign_x:int in [-1,1]:
		var last:=Vector3(0,.068,-.024)
		for i in range(1,21):
			var t:=i/20.
			var next:=Vector3(sign_x*(.062*sin(t*PI)+.019*t),.069+.039*sin(TAU*t)*.56,-.027-.034*sin(t*PI*.5))
			var span:=Y*.006+X*.002*sign_x
			_quad(last-span,last+span,next+span,next-span,ribbon,ribbon.lightened(.09))
			last=next
		_quad(last-X*.006,last+X*.006,last+Vector3(.058*sign_x+.005,-.108,-.013),last+Vector3(.058*sign_x-.008,-.099,-.016),ribbon,ribbon.darkened(.12))

func make(target:Node3D,id:int):
	winter=id==44
	rng.seed=1234+id
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var a:=TAU*i/6+id*.36
		var radial:=Vector3(sin(a),0,cos(a))
		var at:=Y*(.248+rng.randf_range(-.017,.009))+radial*.071
		if i==6:at=Y*.278
		var color:=Color("d74050") if i%2 else Color("ad1128")
		if winter:color=Color("f2bb93") if i%3 else Color("ce5254")
		_stem(radial if i!=6 else Vector3.ZERO,at)
		_rose(at,(Y+radial*.53).normalized(),color)
		if i<6:_sprig(a+.47)
	_wrapper()
	surface.index()
	var model:=MeshInstance3D.new()
	model.name="WinterRoses"
	model.mesh=surface.commit()
	var mat:=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.685
	mat.rim_enabled=true
	mat.rim=.24
	mat.rim_tint=.86
	model.material_override=mat
	target.add_child(model)
