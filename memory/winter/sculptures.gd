extends Node3D
const Wire := preload("res://memory/winter/forge.gd")
const UNIT := 1.66/606.0
const UP := Vector3.UP
const RT := Vector3.RIGHT
const BK := Vector3.BACK
var patina := metal(Color("42484e"),.54,.70)
var chrome := metal(Color("c7d0d5"),0.91)
var gold := metal(Color("edba70"),0.76)
var eye: MeshInstance3D
var flake: MeshInstance3D
var tail: MeshInstance3D
var bow: MeshInstance3D
var body: MeshInstance3D
var ball := SphereMesh.new()

func metal(tint:Color,polish:float,frost:=.0) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://memory/winter/metal.gdshader")
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("polish",polish)
	mat.set_shader_parameter("frost",frost)
	mat.set_shader_parameter("patina",preload("res://memory/winter/forge/mottling.jpg"))
	mat.set_shader_parameter("hammered",preload("res://memory/winter/forge/struck_n.jpg"))
	mat.set_shader_parameter("winter",preload("res://memory/winter/forge/winter_sky.jpg"))
	return mat

func piece(parent:Node3D, m: Mesh, p:Vector3,mat: Material) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = m
	item.material_override = mat
	parent.add_child(item)
	item.position = p
	return item

func pearl(parent:Node3D,p:Vector3,rad:Vector3,mat:Material) -> MeshInstance3D:
	var item := piece(parent,ball,p,mat)
	item.scale = rad*2
	return item

func lathe(parent:Node3D,at:Vector3,bottom:float,top:float,h:float,mat:Material,sides:=40):
	var mesh := CylinderMesh.new()
	mesh.radial_segments = sides
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = h
	return piece(parent,mesh,at,mat)

func filament(w, coords:Array, depth:=0.0, smooth:=5):
	var pts := []
	var widths := []
	for i in range(0,coords.size(),3):
		pts.append(Vector3((coords[i]-274)*UNIT,(730-coords[i+1])*UNIT,depth))
		widths.append(coords[i+2]*UNIT*0.52)
	w.sweep(pts,widths,10,smooth)

func build(park):
	ball.radial_segments = 18
	ball.rings = 9
	var w := Wire.new()
	# Front silhouette. Photo landmarks are given in the 600 px wide reference plane.
	filament(w,[277,740,13,276,700,10,285,645,7,277,590,5,253,540,7,228,493,9,220,444,8,228,414,6,222,398,4,201,404,5,198,397,4,208,382,6])
	filament(w,[208,382,9,174,380,8,164,367,7,169,355,6,194,334,5,203,316,5,201,285,5])
	filament(w,[201,285,5,223,318,4,221,311,4,245,280,5],0,1)
	filament(w,[245,280,5,252,311,5,265,335,5,279,357,6,276,376,6,254,403,6,252,423,6,263,438,7,289,437,7,306,410,5,321,393,5,341,391,6,358,413,8,370,442,8,379,479,7])
	filament(w,[203,316,4,203,340,3,211,353,3,223,358,3,226,364,4,215,362,3,207,365,3,207,352,3,214,343,3,222,345,3,226,355,3,224,360,3],0.003)
	filament(w,[221,452,6,230,475,7,248,487,10,267,484,9,284,467,7,304,423,5])
	filament(w,[232,503,5,258,525,5,285,531,4,305,521,5,318,485,6])
	filament(w,[318,478,8,311,514,7,301,542,8,312,591,10,316,626,10,335,656,8])
	filament(w,[345,629,8,334,608,8,335,555,6,327,503,4,336,490,5,352,489,6,366,503,7,365,541,8])
	filament(w,[316,738,11,324,695,12,342,646,14,361,576,13,378,474,9])
	body = w.commit(self,patina)
	var curls := Wire.new()
	filament(curls,[378,478,6,385,421,5,376,347,5,345,276,8,330,225,12,336,172,11,349,151,9,364,151,7,371,161,5,365,171,4,357,169,3,359,164,3])
	filament(curls,[370,441,8,364,382,8,344,298,5,318,244,5,328,202,5])
	filament(curls,[355,352,4,319,296,3,299,257,5,294,194,7,308,148,8,328,129,8,345,127,7,351,138,4,346,145,3,341,141,3])
	curls.commit(self,patina)
	var shadow := StandardMaterial3D.new()
	shadow.albedo_color=Color("41587a86")
	shadow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var torso := w.commit(park.spirit,shadow)
	torso.scale=Vector3(1,.77,.04)
	torso.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tail = curls.commit(park.spirit,shadow)
	tail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tail.scale=Vector3(1.0,0.77,0.04)
	park.spirit.position = UP*0.004
	park.spirit.rotation_degrees=Vector3(90,-27,0)
	park.box(self,Vector3(.14,.69,.018),Vector3(.11,.055,.009),Color("8a867b"))
	_label(self,"КОТ   ·   2001",Vector3(.14,.69,.024),0.00029)
	var glow := StandardMaterial3D.new()
	glow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color=Color("ffbb55")
	eye=pearl(self,Vector3(-.155,1.027,0),Vector3(.016,.017,.007),glow)
	eye.hide()
	_camera(park)
	_violin(park)
	_cup(park)

func _label(parent:Node3D,s:String,at:Vector3,px:float):
	var mark := Label3D.new()
	mark.text=s
	mark.font=preload("res://memory/fonts/GolosText.ttf")
	mark.font_size=46
	mark.outline_size=0
	mark.position=at
	mark.pixel_size=px
	parent.add_child(mark)

func _camera(park):
	var enclosure := metal(Color("384047"),.51)
	var root:Node3D = park.pendant
	root.position = park.lens-BK*.056
	var strap := Wire.new()
	strap.sweep([Vector3(.024,.107,-.007),Vector3(.015,.122,-.031),Vector3(-.004,.126,-.007),Vector3(-.038,.115,.008),Vector3(-.05,.013,.019)],.003)
	strap.sweep([Vector3(.081,.117,-.007),Vector3(.087,.12,-.027),Vector3(.104,.116,-.02),Vector3(.098,.09,0),Vector3(.05,.013,.019)],.003)
	strap.commit(root,metal(Color("854026"),.28))
	var belt:=Wire.new()
	var velvet:=ShaderMaterial.new()
	velvet.shader=preload("res://memory/winter/leather.gdshader")
	velvet.set_shader_parameter("dimples",preload("res://memory/winter/rusty_metal_02_nor_gl.jpg"))
	park.box(root,Vector3.ZERO,Vector3(.111,.073,.037),Color("1a2327")).material_override=velvet
	for side in [-1,1]:
		var start:=Vector3(.051*side,.011,.021)
		belt.ring(start,RT*.004,UP*.0045,.0011)
		belt.rod(start+UP*.002,start+Vector3(.001*side,.009,-.002),.0032)
		for y in [-.025,.024]:
			for i in 4:
				var p:=Vector3((.037+.004*i)*side,y,.0188)
				belt.rod(p,p+RT*.0025*side,.00037)
	belt.commit(root,gold)
	var ridges:=Wire.new()
	var ticks:=Wire.new()
	for i in 104:
		var n:=RT.rotated(BK,TAU*i/104.)
		ridges.rod(n*.030+BK*.031,n*.030+BK*.039,.00056)
		if i%2==0:
			ticks.rod(n*.0241+BK*.051,n*.0241+BK*(.0554 if i%8==0 else .0534),.00031)
		if i%3==0:
			ridges.rod(n*.0088+Vector3(-.035,.037,0),n*.0088+Vector3(-.035,.041,0),.00027)
	for rad in [.0218,.0228,.0243]:
		ticks.ring(BK*.0562,RT*rad,UP*rad,.00031,88)
	for h in [.042,.047,.0495]:
		ridges.ring(BK*h,RT*.0268,UP*.0268,.00038,88)
	ridges.commit(root,enclosure)
	ticks.commit(root,gold)
	lathe(root,Vector3(.033,.039,0),.012,.012,.007,enclosure,36)
	lathe(root,Vector3(.033,.043,0),.011,.011,.0014,gold,36)
	lathe(root,Vector3(-.036,.043,0),.006,.006,.003,enclosure)
	park.box(root,Vector3(.037,.013,.021),Vector3(.026,.017,.007),Color("1e2831")).material_override=gold
	park.box(root,Vector3(.037,.013,.025),Vector3(.023,.014,.003),Color("1e2831"))
	park.box(root,Vector3(.037,.013,.027),Vector3(.017,.010,.001),Color("4a7680"))
	_label(root,"М  /  0 2",Vector3(-.041,.014,.019),.000084)
	for i in 6:
		pearl(root,Vector3(-.048+i*.0024,-.014,.0189),Vector3.ONE*.00084,enclosure)

	for i in [-1,1]:
		park.box(root,UP*.032*i,Vector3(.114,.009,.039),Color("a78861")).material_override = gold
		for x in [-1,1]:
			pearl(root,Vector3(x*.049,.032*i,.0195),Vector3.ONE*.002,chrome)
	lathe(root,Vector3(-.036,.039,0),.009,.009,.006,chrome)

	for i in 4:
		var rad:float = [.033,.03,.027,.024][i]
		var z:float = [.024,.035,.044,.05][i]
		lathe(root,BK*z,rad,rad,.012,[gold,enclosure,gold,enclosure][i]).rotation.x=PI/2
	var glass:=ShaderMaterial.new()
	glass.shader=preload("res://memory/winter/optic.gdshader")
	var convex:=SphereMesh.new()
	convex.radial_segments=72
	convex.rings=36
	piece(root,convex,BK*.055,glass).scale=Vector3(.043,.043,.012)
	var snow := StandardMaterial3D.new()
	snow.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var crystal := Wire.new()
	for i in 6:
		var a := i*TAU/6
		var b := RT.rotated(BK,a)
		crystal.rod(Vector3.ZERO,b*.012,.0008,.00038)
		for j in [-1,1]:
			crystal.rod(b*.006,b*.006+b.rotated(BK,.83*j)*.004,.00057,.00026)
	flake = crystal.commit(root,snow)
	flake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# Раскованные полосы. По ширине сохраняют плоское сечение, по высоте
# поворачиваются и расходятся к неровной кромке юбки.
func _pleat(st:SurfaceTool,a:float):
	# A bent strip with rolled edges. Arc-length normals run continuously
	# down the front, instead of reflecting a different sky on each quad.
	var out:=Vector3(cos(a),0,sin(a))
	var tangent:=Vector3(-out.z,0,out.x)
	var hem:=.46+.09*cos(a+.5)+.016*sin(3*a)
	var path:=[Vector2(.009,1.04),Vector2(.126,.951),Vector2(.157,.78),Vector2(.225,.66),Vector2(.425,hem)]
	var breadth:=[.009,.012,.014,.013,.008]
	const SECTIONS:=32
	var centers:=PackedVector3Array()
	var widths:=PackedFloat32Array()
	for i in SECTIONS+1:
		var j:=mini(i>>3,3)
		var t:=i/8.-j
		var point:Vector2=path[j].cubic_interpolate(path[j+1],path[maxi(0,j-1)],path[mini(4,j+2)],t)
		var wave:=.0026*sin(i*.36+a*7.)*smoothstep(.72,.99,1.-point.y*.18)
		centers.append(UP*point.y+out*(point.x+wave)+tangent*(.008*sin(i*.23)*cos(a*3.)))
		widths.append(minf(lerpf(breadth[j],breadth[j+1],t),.077*point.x))
	var previous:=PackedVector3Array()
	var prev_normals:=PackedVector3Array()
	for i in centers.size():
		var axis:=(centers[mini(i+1,SECTIONS)]-centers[maxi(i-1,0)]).normalized()
		var lateral:=tangent.slide(axis).normalized().rotated(axis,.11*cos(a*3.+i*.16))
		var face:=axis.cross(lateral).normalized()
		var r:=minf(widths[i]*.32,.00165)
		var section:=PackedVector3Array()
		var normals:=PackedVector3Array()
		for si in [0,1,2,3]:
			var sx:=1. if si in [0,3] else -1.
			var sy:=1. if si<2 else -1.
			var corner:=centers[i]+sx*lateral*(widths[i]-r)+sy*face*(.00355-r)
			for k in 2:
				var v:=lateral*sx if (k+si)%2==0 else face*sy
				section.append(corner+r*v)
				normals.append(v)
		if i>0:
			for k in 8:
				var m:=(k+1)%8
				for idx in [k,m,8+k,8+k,m,8+m]:
					var j:int=idx%8
					st.set_normal(normals[j] if idx>=8 else prev_normals[j])
					st.add_vertex(section[j] if idx>=8 else previous[j])
		prev_normals=normals
		previous=section

func _instrument(root:Node3D):
	var instrument:=Node3D.new()
	root.add_child(instrument)
	instrument.position=Vector3(-.28,1.325,.048)
	instrument.rotation=Vector3(.34,0,.33)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim:=Wire.new()
	var neck:=Wire.new()
	var profile:=[Vector2(-.171,.004),Vector2(-.166,.032),Vector2(-.143,.064),Vector2(-.096,.075),Vector2(-.068,.064),Vector2(-.062,.071),Vector2(-.054,.054),Vector2(-.025,.043),Vector2(-.006,.044),Vector2(.009,.062),Vector2(.012,.077),Vector2(.02,.068),Vector2(.048,.084),Vector2(.087,.091),Vector2(.128,.074),Vector2(.152,.038),Vector2(.16,.003)]
	var outline:=[]
	for side: int in [1,-1]:
		var data:=profile.duplicate()
		if side<0: data.reverse()
		for j in data.size()-1:
			for k in 5:
				var p:Vector2=data[j].cubic_interpolate(data[j+1],data[maxi(0,j-1)],data[mini(data.size()-1,j+2)],k/5.)
				outline.append(Vector3(p.x,0,p.y*side))
	var edge:=UP*.023
	for i in outline.size():
		var p:Vector3=outline[i]
		var q:Vector3=outline[(i+1)%outline.size()]
		_facet(st,p-edge,q-edge,q+edge,p+edge,UP.cross(q-p))
		for s: int in [1,-1]:
			var e:=edge*s
			_facet(st,p+e,q+e,q*.72+e*1.29,p*.72+e*1.29,e*24.+p)
			_facet(st,p*.72+e*1.29,q*.72+e*1.29,q*RT*.72+e*1.33,p*RT*.72+e*1.33,UP*s)
	piece(instrument,st.commit(),Vector3.ZERO,patina)
	for s: int in [-1,1]:
		var path:=[]
		for p in outline:
			path.append(p+edge*s)
		path.append(path.front())
		rim.sweep(path,.0022,6,1)
		# Завитки по обе стороны от подставки.
		var arc:=[]
		for v in [Vector2(-.026,.028),Vector2(-.021,.031),Vector2(-.019,.025),Vector2(-.007,.023),Vector2(.03,.033),Vector2(.046,.032),Vector2(.046,.026),Vector2(.042,.029)]:
			arc.append(Vector3(v.x,.032,v.y*s))
		neck.sweep(arc,.0016,7)
	neck.sweep([RT*.138+UP*.034,RT*.107+UP*.042,RT*.074+UP*.046],[.007,.016,.019],8,3)
	neck.sweep([Vector3(-.07,.041,0),Vector3(-.185,.033,0),Vector3(-.36,.017,0),Vector3(-.419,.004,0),Vector3(-.429,.019,0),Vector3(-.412,.028,0),Vector3(-.405,.018,0)],[.018,.014,.011,.01,.009,.006,.003],8)
	for i in 4:
		var z:=(i-1.5)*.006
		rim.sweep([Vector3(.131,.035,z),Vector3(.008,.055,z),Vector3(-.12,.052,z),Vector3(-.385,.026,z*.63)],.00093,6,1)
		var peg:=Vector3(-.339-i*.018,.014,0)
		var button:=peg+BK*.037*(1 if i%2 else -1)
		neck.rod(peg,button,.0036)
		pearl(instrument,button,Vector3(.007,.009,.005),patina)
	rim.rod(Vector3(.008,.031,-.018),Vector3(.008,.053,-.013),.0025)
	rim.rod(Vector3(.008,.031,.018),Vector3(.008,.053,.013),.0025)
	rim.rod(Vector3(.008,.053,-.013),Vector3(.008,.053,.013),.0025)
	neck.commit(instrument,patina)
	rim.commit(instrument,metal(Color("898c89"),.61))

func _violin(park):
	var root:=Node3D.new()
	add_child(root)
	root.position = park.VIOLIN+RT*.25
	var w:=Wire.new()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 40:
		_pleat(st,TAU*i/40.)
	piece(root,st.commit(),Vector3.ZERO,metal(Color("55595d"),.62,.46))
	var bottom:=[]
	for i in 81:
		var a:=TAU*i/80
		bottom.append(Vector3(.425*cos(a),.46+.09*cos(a+.5)+.016*sin(3*a),.425*sin(a)))
	w.sweep(bottom,.005,7,1)
	for side: int in [-1,1]:
		w.sweep([UP*.91,Vector3(.05*side,.61,-.06*side),Vector3(.125*side,.26,-.12*side),Vector3((.22 if side>0 else -.097),0,-.18*side)],[.046,.043,.031,.02],6,6,.71)
	# Петля торса, наклон головы и согнутый локоть по боковому виду.
	w.sweep([UP*.93,UP*1.14,Vector3(-.08,1.19,.04),Vector3(-.02,1.24,.13),Vector3(.08,1.26,.1),Vector3(.106,1.2,0),Vector3(.04,1.16,-.05),Vector3(-.054,1.26,-.03),Vector3(-.11,1.42,.01),Vector3(-.15,1.53,.022)],.026)
	lathe(root,Vector3(-.15,1.553,.021),.073,.07,.044,patina).rotation.z=.46
	var crest:=Wire.new()
	crest.ring(Vector3(-.16,1.573,.021),RT.rotated(BK,.46)*.064,BK*.064,.003)
	crest.commit(root,metal(Color("989e9f"),.74))
	w.sweep([Vector3(-.09,1.39,.022),Vector3(-.082,1.305,.098),Vector3(-.235,1.179,.174),Vector3(-.271,1.168,.181),Vector3(-.55,1.218,.067)],[.024,.028,.024,.021,.017])
	w.sweep([Vector3(-.08,1.39,-.02),Vector3(-.16,1.27,-.28),Vector3(-.42,1.26,-.22)],.022)
	_instrument(root)
	for i in 4:
		var at:=Vector3(-.593+i*.017,1.225+i*.005,.067)
		w.sweep([Vector3(-.55,1.218,.067),at+BK*.015,at+UP*.034+BK*.007,at+UP*.042-BK*.014,at+UP*.033-BK*.032],[.007,.005,.004,.004,.003],7,4)
		var grip:=Vector3(-.417,1.274,-.184-i*.017)
		w.sweep([grip+RT*.02-UP*.011,grip+UP*.022,grip-RT*.013],[.007,.005,.004],6,4)
	w.sweep([Vector3(-.43,1.265,.08),Vector3(-.58,1.29,.19),Vector3(-.72,1.24,.14),Vector3(-.73,1.18,.075)],.005)
	for i in 3:
		var a:=TAU*i/3
		var foot:=Vector3(-.72+cos(a)*.222,0,sin(a)*.24)
		w.rod(Vector3(-.78,.78,0),foot,.014,.017,6)
		w.rod(foot.lerp(Vector3(-.78,.78,0),.46),Vector3(-.745,.36,0),.007)
	w.rod(Vector3(-.745,.36,0),Vector3(-.399,.412,.12),.009)
	var sheet=park.box(root,Vector3(-.78,.858,0),Vector3(.43,.025,.42),Color("38332f"))
	sheet.rotation.z=-.66
	sheet.material_override=patina
	var notes:=Wire.new()
	for side in [-1,1]:
		notes.rod(Vector3(-.212,.019,.202*side),Vector3(.212,.019,.202*side),.005)
		notes.rod(Vector3(.202,.012,.206*side),Vector3(.202,.012,0),.009)
	for page in [-1,1]:
		for row in 4:
			for i in 5:
				var x:=row*.088-.163+i*.007
				notes.rod(Vector3(x,.015,.017*page),Vector3(x,.015,.181*page),.00082)
			for i in 6:
				var x:=row*.088-.163+posmod(page*row+3*i,7)*.0035
				var note:=Vector3(x,.017,(.023+i*.026)*page)
				notes.rod(note-BK*.003,note+BK*.003,.0036)
				notes.rod(note,note-RT*.024,.0008)
	notes.commit(sheet,metal(Color("929797"),.56))
	w.commit(root,patina)
	var hair:=Wire.new()
	hair.sweep([Vector3(-.4,1.28,-.35),Vector3(-.393,1.36,.04),Vector3(-.483,1.261,.45)],.004)
	hair.rod(Vector3(-.4,1.28,-.35),Vector3(-.483,1.261,.45),.0017)
	bow=hair.commit(root,gold)

# Прямоугольные грани с независимыми нормалями сохраняют сгибы листовой стали.
func _facet(surface: SurfaceTool, a: Vector3,b: Vector3,c: Vector3,d: Vector3, n: Vector3,tint:=Color.WHITE) -> void:
	surface.set_normal(n.normalized())
	surface.set_color(tint)
	for p in [a,d,c,c,b,a]:
		surface.add_vertex(p)

func _enamel(root: Node3D):
	# У основания белая эмаль, два ряда маленьких флагов и золотая надпись.
	var enamel := StandardMaterial3D.new()
	enamel.roughness=.39
	enamel.vertex_color_use_as_albedo=true
	enamel.cull_mode=BaseMaterial3D.CULL_DISABLED
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 2:
		var y:=.679+.047*row
		var r:=.258-.31*(y-.619)
		for j in range(-19,20):
			if row and abs(j)<4:
				continue
			var a:=TAU*j/39.
			var n:=BK.rotated(UP,a)
			var dx:=RT.rotated(UP,a)*.015
			var dy:=(UP-n*.31)*.009
			var center:=UP*y+n*r
			var flags:=["rrr","gwr","ryr","bwr","rwb","rwr","wbr","kyr"]
			var colors:={"r":Color("cd202c"),"b":Color("1651ae"),"y":Color("ffd439"),"g":Color("129561"),"k":Color("231e25"),"w":Color("f7f5eb")}
			var index:=posmod(j+row*2,8)
			for k in 3:
				var p:=center+(.001*n)-dx+dy
				var side:=dx*2 if index in [0,2,4,5,6] else dx*2/3.
				var down:=-dy*2/3. if index in [0,2,4,5,6] else -dy*2
				p+=(down if index in [0,2,4,5,6] else side)*k
				_facet(st,p,p+side,p+side+down,p+down,n,colors[flags[index][k]])
			if index==0:
				var p:=center+n*.0018
				for sign_width in [false,true]:
					var u:=dx*(.36 if sign_width else .11)
					var v:=dy*(.15 if sign_width else .72)
					_facet(st,p-u-v,p+u-v,p+u+v,p-u+v,n)
	piece(root,st.commit(),Vector3.ZERO,enamel)
	var line:="COUPE UEFA"
	for i in line.length():
		var a:=(i-4.5)*.084
		var glyph:=Label3D.new()
		glyph.text=line[i]
		glyph.font=preload("res://memory/fonts/GolosText.ttf")
		glyph.font_size=64
		glyph.pixel_size=.00049
		glyph.outline_size=3
		glyph.outline_modulate=Color("805722")
		glyph.modulate=Color("d1a353")
		root.add_child(glyph)
		glyph.position=UP*.729+BK.rotated(UP,a)*.225
		glyph.rotation=Vector3(-.296,a,.0)

func _cup(park):
	var root := Node3D.new()
	add_child(root)
	root.position = park.CUP
	# The real stand is pierced sheet iron, with ten football motifs.
	var stand := preload("res://memory/winter/forge/Gefest.glb").instantiate()
	root.add_child(stand)
	for metalwork in stand.find_children("*","MeshInstance3D",true,false):
		metalwork.material_override = patina
	lathe(root,UP*.618,.269,.269,.038,patina)
	var bone:=StandardMaterial3D.new()
	bone.albedo_color=Color("f7f5e6")
	bone.metallic=.16
	bone.roughness=.32
	lathe(root,UP*.702,.249,.207,.142,bone)
	lathe(root,UP*.65,.251,.245,.023,bone)
	lathe(root,UP*.777,.215,.209,.036,bone)
	_enamel(root)
	var pewter:=metal(Color("89929b"),.78)
	lathe(root,UP*.955,.194,.126,.338,pewter)
	var bowl:=SurfaceTool.new()
	bowl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var relief := Wire.new()
	for i in 8:
		var a:=TAU*i/8
		var left:=BK.rotated(UP,a-PI/8)
		var right:=BK.rotated(UP,a+PI/8)
		var base:=UP*1.107
		var top:=UP*2.051
		var l:=base+left*.128
		var r:=base+right*.128
		var tip:=top+left*.344
		var end:=top+right*.344
		_facet(bowl,l,r,end,tip,BK.rotated(UP,a)-UP*.21)
		relief.rod(tip,end,.0029)
		relief.rod(l,tip,.002)
		# Острые серебряные лучи идут по рёбрам, от воротника до трети высоты.
		var at:=l+left*.003
		var peak:=at.lerp(tip,.312)
		for side: int in [-1,1]:
			var width:=RT.rotated(UP,a-PI/8)*side
			var shoulder:=at+width*.054-UP*.014-left*.014
			relief.sweep([shoulder,at+width*.021+UP*.031,at.lerp(peak,.45)+width*.009,peak],[.013,.018,.012,.001])
		relief.rod(at,peak,.026,.001)
	piece(root,bowl.commit(),Vector3.ZERO,metal(Color("a5adb3"),.67))
	# Сцены борьбы за мяч в барельефе. Ноги и руки проходят в разных плоскостях.
	for i in 12:
		var a:=PI/6*i
		var n:=BK.rotated(UP,a)
		var s:=RT.rotated(UP,a)
		var side:=1. if i%3 else -.58
		s*=side
		pearl(root,n*.143+UP*1.064-s*.009,Vector3(.026,.029,.026),chrome)
		relief.sweep([n*.139+UP*1.081-s*.044,n*.141+UP*1.11,n*.135+UP*1.089+s*.044],.009)
		relief.sweep([n*.141+UP*1.045,n*.158+UP*1.018,n*.172+UP*.952+s*.013,n*.18+UP*.927+s*.008],[.014,.029,.022,.028])
		relief.sweep([n*.149+UP*1.033,n*.163+UP*1.021-s*.033,n*.175+UP*.974-s*.047,n*.184+UP*.948-s*.06],[.019,.017,.013,.008])
		relief.sweep([n*.148+UP*1.028,n*.152+UP*1.02+s*.033,n*.159+UP*.995+s*.062,n*.174+UP*.96+s*.047],[.019,.015,.013,.01])
		relief.sweep([n*.18+UP*.935,n*.193+UP*.872+s*.034,n*.202+UP*.807+s*.03,n*.207+UP*.802+s*.014],[.02,.015,.012,.008])
		relief.sweep([n*.18+UP*.936,n*.191+UP*.89-s*.037,n*.194+UP*.87-s*.064,n*.193+UP*.852-s*.073],[.022,.018,.011,.01])
		if i%3!=0:
			pearl(root,n*.193+UP*.835-s*.025,Vector3.ONE*.027,chrome)
	relief.ring(UP*1.11,RT*.13,BK*.13,.012)
	relief.ring(UP*.796,RT*.2,BK*.2,.005)
	relief.ring(Vector3(0,1.92,.293),RT*.059,UP*.059+BK*.012,.007)
	relief.ring(Vector3(0,1.92,.295),RT*.04,UP*.04+BK*.009,.004)
	relief.commit(root,chrome)
	var plaque=park.box(root,Vector3(0,.596,.276),Vector3(.262,.082,.009),Color("36373e"))
	for x in [-1,1]:
		for y in [-1,1]:
			pearl(plaque,Vector3(x*.123,y*.032,.005),Vector3.ONE*.003,chrome)
	_label(plaque,"Подарок\nДонецку",BK*.0056,.00047)
