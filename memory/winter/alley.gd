extends Node3D
## Forged ornaments, the winter peacock and clusters of frost along the path.
const Wire := preload("res://memory/winter/forge.gd")
const snow := preload("res://memory/winter/snow.tres")
const UP := Vector3.UP
const RT := Vector3.RIGHT
const BK := Vector3.BACK
var rand:=RandomNumberGenerator.new()
var f
var bronze
var painted
var plum
var embers
var berries:Array[Transform3D]=[]
var bloom_mesh:Mesh
var buds:Array[Transform3D]=[]

func build(park):
	f=park.figures
	rand.seed=2701
	bronze=f.metal(Color("a68766"),.48)
	plum=f.metal(Color("8e3434"),.36)
	painted=f.metal(Color("384e56"),.31)
	embers=StandardMaterial3D.new()
	embers.albedo_color=Color("902f18")
	embers.roughness=.29
	bloom_mesh=_rose()
	for z in [-6,-14,-23,-31,-39]:
		_roses(Vector3(0,0,z),z==-14 or z==-31)
	for side in [-1,1]:
		for i in 6:
			_heather(Vector3(3.64*side,0,6.1-i*8.15))
		_fence(side)
	var fruit:=SphereMesh.new()
	fruit.radial_segments=7
	fruit.rings=3
	_cluster(fruit,embers,berries,11.)
	_cluster(bloom_mesh,plum,buds,22.)
	_peacock(Vector3(2.84,0,-6.84),park)
	_screen(Vector3(-3.02,0,-12.97),park)

func _cluster(model:Mesh,mat:Material,arr:Array[Transform3D],limit:float):
	var group:=MultiMeshInstance3D.new()
	var multi:=MultiMesh.new()
	multi.transform_format=MultiMesh.TRANSFORM_3D
	multi.mesh=model
	multi.instance_count=arr.size()
	for i in arr.size():
		multi.set_instance_transform(i,arr[i])
	group.multimesh=multi
	group.material_override=mat
	group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.visibility_range_end=limit
	group.extra_cull_margin=1.
	add_child(group)

func _rose()->Mesh:
	var petals:=SurfaceTool.new()
	petals.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 13:
		var angle:=k*2.399
		var r:=.015+k*.0048
		for i in 9:
			for j in 3:
				for pair in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(1,1),Vector2(0,1),Vector2(0,0)]:
					var v:float=(pair.y+j)/3.
					var a:float=(pair.x+i)/9.
					var n:Vector3=RT.rotated(BK,angle+(a-.5)*1.66)
					var arc:=sin(PI*a)
					petals.add_vertex(n*(r*(.43+.4*v+.22*v*v)+arc*.009)+BK*(v*(.052+arc*.015-.0027*k)+.009*sin(a*PI*2.)*v))
	petals.generate_normals()
	petals.index()
	return petals.commit()

func _roses(at:Vector3,sparse:bool):
	var w:=Wire.new()
	var snowline:=Wire.new()
	for side in [-1,1]:
		var vine:=[]
		for i in 66:
			var u:=float(i)/65.
			var n:=Vector3(cos(u*1.52)*side,sin(u*1.52),0)
			var p:=n*Vector3(1.96,3.31,0)+BK*.062
			var offset:=n*(.102*sin(u*39.)-.075)
			vine.append(p+offset)
			if i>3 and i%(13 if sparse else 7)==3:
				var inward:Vector3= -n*.23
				var tangent:Vector3=n.cross(BK)*side
				var head:Vector3=p+inward+BK*.052
				w.sweep([p+offset,head+tangent*.064,head],[.007,.005,.006],6,4)
				for s in [-1,1]:
					var mid:Vector3=p+offset*.7+tangent*s*.073
					w.sweep([p+offset,mid+BK*.01,mid+n*.051+tangent*s*.084],[.005,.023,.0003],6,3,.28)
				var pose:=Basis.from_euler(Vector3(-.39,side*.37,rand.randf_range(-PI,PI)))
				buds.append(Transform3D(pose,at+head))
				snowline.rod(head+UP*.058,head+UP*.061+BK*.044,.021,.01,7)
		w.sweep(vine,.006,6,1)
	w.commit(self,painted,at).visibility_range_end=22
	snowline.commit(self,snow,at).visibility_range_end=21

func _heather(at:Vector3):
	var twig:=Wire.new()
	var hoar:=Wire.new()
	for i in 11:
		var root:=Vector3(rand.randf_range(-.29,.29),-.034,-i*.73)
		var height:=rand.randf_range(.27,.79)
		for j in 7:
			var b:=Vector3(rand.randf_range(-.27,.27),height*rand.randf_range(.45,1.35),rand.randf_range(-.33,.33))
			var tip:=root+b
			var bend:=root+b*.52+Vector3(rand.randf_range(-.07,.07),.05,.023)
			twig.sweep([root,bend,tip],[.007,.004,.001],5,2)
			for k in 3:
				var stem:=bend.lerp(tip,rand.randf_range(.0,.71))
				var end:=stem+Vector3(rand.randf_range(-.16,.16),rand.randf_range(.04,.19),rand.randf_range(-.13,.14))
				twig.rod(stem,end,.003,.001,4)
				if k==0 or j%3==0:
					hoar.rod(stem+UP*.005,end+UP*.004,.007,.002,5)
				if rand.randf()<.117:
					for h in 4:
						var r:=rand.randf_range(.015,.033)
						berries.append(Transform3D(Basis.from_scale(Vector3.ONE*r),at+end+Vector3(rand.randf_range(-.025,.025),rand.randf_range(-.024,.012),rand.randf_range(-.023,.022))))
	twig.commit(self,bronze,at).visibility_range_end=21.
	hoar.commit(self,snow,at).visibility_range_end=17.

func _fence(side:float):
	var rail:=Wire.new()
	var white:=Wire.new()
	for i in 52:
		var p:=Vector3(side*5.82,.0,7-i)
		rail.rod(p,p+UP*.88,.027)
		rail.rod(p+UP*.88,p+UP*.98,.036,.003)
		for h in [.22,.78]:
			rail.rod(p+UP*h,p+UP*h-BK,.021)
		white.rod(p+UP*.806,p+UP*.806-BK,.021)
		for j in 4:
			var s:=p+UP*.22-BK*(j*.25+.125)
			rail.rod(s,s+UP*.545,.009)
			rail.ring(s+UP*.31,BK*.114,UP*.154,.006,12)
	rail.commit(self,painted)
	white.commit(self,snow)

func _peacock(at:Vector3,park):
	var root:=Node3D.new()
	add_child(root)
	root.position=at
	root.rotation.y=-.83
	park.solid(at+UP*.47,Vector3(.51,.89,.53))
	var dark:=Wire.new()
	var details:=Wire.new()
	# Narrow breast, high neck, tapering train of curled steel feathers.
	dark.sweep([Vector3(.26,.41,.13),Vector3(-.08,.44,0),Vector3(-.22,.55,0),Vector3(-.241,.74,-.06),Vector3(-.33,.91,-.06),Vector3(-.29,1.,-.033)],[.032,.121,.113,.046,.039,.037],13)
	f.pearl(root,Vector3(-.285,1.016,-.025),Vector3(.063,.048,.045),painted)
	f.pearl(root,Vector3(-.292,1.029,.017),Vector3.ONE*.009,f.gold)
	details.rod(Vector3(-.32,1.012,-.018),Vector3(-.427,.988,-.012),.029,.001)
	for i in 6:
		details.rod(Vector3(-.274,1.059,-.02),Vector3(-.257+i*.016,1.158+i*.005,-.036+i*.012),.002,.007)
	for s in [-1,1]:
		var leg:=Vector3(-.085,.024,.064*s)
		dark.rod(leg,leg+UP*.366,.016)
		for i in 3:
			dark.rod(leg,leg+Vector3(-.14,-.014,(i-1)*.067),.011,.003)
		for j in 9:
			var q:=Vector3(-.158,.469-.007*j,s*.085)
			details.sweep([q,q+Vector3(.115,.079,s*.064),q+Vector3(.379,.009*j,s*.097)],[.006,.014,.002],7,5,.4)
	for i in 15:
		var a:float=i/14.0
		var q:=Vector3(.149,.419,.03)
		var e:=Vector3(1.29+.17*cos(a*PI),.236+a*.67,(a-.46)*.61)
		var link:=Vector3(.715,.132+.31*a,(a-.5)*.51)
		dark.sweep([q,link,e, e+Vector3(.129,.13,.02), e+Vector3(.137,.24,.0),e+Vector3(.048,.22,.0),e+Vector3(.084,.169,0)],[.014,.009,.007,.007,.005,.004,.009],7,6)
		details.ring(e+Vector3(.085,.18,0),RT*.068,UP*.073,.004,19)
	dark.commit(root,f.patina)
	details.commit(root,bronze)

func _screen(at:Vector3,park):
	var root:=Node3D.new()
	add_child(root)
	root.position=at
	root.rotation.y=.96
	var w:=Wire.new()
	park.solid(at+UP*.68,Vector3(.51,1.35,.48))
	for side in [-1,1]:
		var n:Vector3=RT*side
		w.sweep([n*.31,n*.19+UP*.16,n*.074+UP*.56,n*.18+UP*1.19,n*.52+UP*1.4,n*.58+UP*1.61,n*.37+UP*1.73,n*.19+UP*1.63,n*.14+UP*1.48,n*.19+UP*1.41,n*.266+UP*1.5],.019)
		w.sweep([n*.28+UP*.04,n*.56+UP*.29,n*.62+UP*.73,n*.41+UP*.935,n*.27+UP*.9,n*.23+UP*.755,n*.33+UP*.729,n*.345+UP*.812],.014)
		for i in 5:
			var scale:=1.+i*.086
			var a:=n*(.24+.089*i)+UP*1.325
			w.sweep([UP*.54,n*.26+UP*.93,a,n*.685*scale+UP*1.77,n*.45*scale+UP*(1.82+i*.05),UP*1.64],.009,7)
			buds.append(Transform3D(Basis.from_euler(Vector3(-.34,.0,i)),at+root.basis*(a+BK*.037)))
	w.commit(root,f.patina)
