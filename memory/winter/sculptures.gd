extends Node3D
const Wire := preload("res://memory/winter/forge.gd")
const UNIT := 1.66/606.0
const UP := Vector3.UP
const RT := Vector3.RIGHT
const BK := Vector3.BACK
var patina := metal(Color("384047"),0.51)
var chrome := metal(Color("c7d0d5"),0.91)
var gold := metal(Color("edba70"),0.76)
var eye: MeshInstance3D
var flake: MeshInstance3D
var tail: MeshInstance3D
var bow: MeshInstance3D
var body: MeshInstance3D
var ball := SphereMesh.new()

func metal(tint:Color,polish:float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://memory/winter/metal.gdshader")
	mat.set_shader_parameter("tint",tint)
	mat.set_shader_parameter("polish",polish)
	mat.set_shader_parameter("patina",preload("res://memory/winter/rusty_metal_02_Diffuse.jpg"))
	mat.set_shader_parameter("hammered",preload("res://memory/winter/rusty_metal_02_nor_gl.jpg"))
	mat.set_shader_parameter("grain",preload("res://memory/winter/rusty_metal_02_Rough.jpg"))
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
	ridges.commit(root,patina)
	ticks.commit(root,gold)
	lathe(root,Vector3(.033,.039,0),.012,.012,.007,patina,36)
	lathe(root,Vector3(.033,.043,0),.011,.011,.0014,gold,36)
	lathe(root,Vector3(-.036,.043,0),.006,.006,.003,patina)
	park.box(root,Vector3(.037,.013,.021),Vector3(.026,.017,.007),Color("1e2831")).material_override=gold
	park.box(root,Vector3(.037,.013,.025),Vector3(.023,.014,.003),Color("1e2831"))
	park.box(root,Vector3(.037,.013,.027),Vector3(.017,.010,.001),Color("4a7680"))
	_label(root,"М  /  0 2",Vector3(-.041,.014,.019),.000084)
	for i in 6:
		pearl(root,Vector3(-.048+i*.0024,-.014,.0189),Vector3.ONE*.00084,patina)

	for i in [-1,1]:
		park.box(root,UP*.032*i,Vector3(.114,.009,.039),Color("a78861")).material_override = gold
		for x in [-1,1]:
			pearl(root,Vector3(x*.049,.032*i,.0195),Vector3.ONE*.002,chrome)
	lathe(root,Vector3(-.036,.039,0),.009,.009,.006,chrome)

	for i in 4:
		var rad:float = [.033,.03,.027,.024][i]
		var z:float = [.024,.035,.044,.05][i]
		lathe(root,BK*z,rad,rad,.012,[gold,patina,gold,patina][i]).rotation.x=PI/2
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

func _violin(park):
	var root := Node3D.new()
	add_child(root)
	root.position = park.VIOLIN+RT*.25
	var w := Wire.new()
	for i in range(0,40):
		var a := TAU*i/40
		var n := Vector3(cos(a),0,sin(a))
		var hem := .46+.09*cos(a+.5)+.016*sin(3*a)
		w.sweep([UP*1.04,UP*.951+n*.126,UP*.78+n*.157,UP*.66+n*.225,UP*hem+n*.425],[.008,.014,.012,.008,.006],7,5,.55)
	var bottom := []
	for i in 81:
		var a := TAU*i/80
		bottom.append(Vector3(.425*cos(a),.46+.09*cos(a+.5)+.016*sin(3*a),.425*sin(a)))
	w.sweep(bottom,.005,7,1)
	for side in [-1,1]:
		w.sweep([UP*.91,Vector3(.05*side,.61,-.06*side),Vector3(.14*side,.26,-.12*side),Vector3(.22*side,0,-.18*side)],[.044,.039,.028,.016],9)
	w.sweep([UP*.93,UP*1.14,Vector3(-.08,1.19,.04),Vector3(-.02,1.24,.13),Vector3(.08,1.26,.1),Vector3(.106,1.2,0),Vector3(.04,1.16,-.05),Vector3(-.054,1.26,-.03),Vector3(-.11,1.42,.01),Vector3(-.15,1.53,.022)],.026)
	lathe(root,Vector3(-.15,1.553,.021),.073,.07,.044,patina).rotation.z=.46
	w.sweep([Vector3(-.09,1.39,.022),Vector3(-.082,1.305,.098),Vector3(-.25,1.15,.188),Vector3(-.55,1.234,.067)],.022)
	w.sweep([Vector3(-.08,1.39,-.02),Vector3(-.16,1.27,-.28),Vector3(-.42,1.26,-.22)],.022)
	var instrument := Node3D.new()
	root.add_child(instrument)
	instrument.position=Vector3(-.28,1.325,.048)
	instrument.rotation.z=.33
	for x in [-.085,.06]:
		pearl(instrument,RT*x,Vector3(.095,.032,.087),patina)
	park.box(instrument,RT*-.19,Vector3(.47,.02,.026),Color("232530"))
	for z in [-.012,-.004,.004,.012]:
		w.rod(Vector3(-.14,1.411,.05+z),Vector3(-.72,1.214,.05+z),.0014)
	w.sweep([Vector3(-.43,1.265,.08),Vector3(-.58,1.29,.19),Vector3(-.72,1.24,.14),Vector3(-.73,1.18,.075)],.007)
	for i in 3:
		var a := TAU*i/3
		w.rod(Vector3(-.78,.78,0),Vector3(-.72+cos(a)*.222,0,sin(a)*.24),.012,.019)
	var sheet = park.box(root,Vector3(-.78,.858,0),Vector3(.43,.025,.42),Color("38332f"))
	sheet.rotation.z=-.66
	sheet.material_override=patina
	for i in 12:
		park.box(sheet,Vector3(.023,.016,(i-5.5)*.021),Vector3(.32,.003,.004),Color("a1a5a9"))
	w.commit(root,patina)
	var hair := Wire.new()
	hair.sweep([Vector3(-.4,1.28,-.35),Vector3(-.393,1.36,.04),Vector3(-.483,1.261,.45)],.004)
	hair.rod(Vector3(-.4,1.28,-.35),Vector3(-.483,1.261,.45),.0017)
	bow=hair.commit(root,gold)

func _cup(park):
	var root := Node3D.new()
	add_child(root)
	root.position = park.CUP
	var w := Wire.new()
	for y in [.012,.302,.595]:
		w.ring(UP*y,RT*.253,BK*.253,.012)
	for i in 6:
		var a := TAU*i/6
		var n := BK.rotated(UP,a)
		var right := RT.rotated(UP,a)
		w.rod(n*.25,n*.25+UP*.6,.009)
		for y in [.156,.45]:
			var p:Vector3 = n*.227+UP*y
			w.ring(p,right*.127,UP*.133,.01,24)
			w.ring(p,right*.05,UP*.05,.019,5)
			for j in 5:
				var v := right*cos(j*TAU/5)+UP*sin(j*TAU/5)
				w.rod(p+v*.046,p+v*.126,.008)
	w.commit(root,patina)
	lathe(root,UP*.618,.269,.269,.038,patina)
	lathe(root,UP*.702,.249,.207,.142,chrome)
	lathe(root,UP*.78,.215,.215,.035,chrome)
	lathe(root,UP*.955,.194,.126,.338,chrome)
	lathe(root,UP*1.574,.128,.344,.953,metal(Color("abb2b9"),.72),8).rotation.y=PI/8
	lathe(root,UP*2.051,.345,.345,.009,chrome,8).rotation.y=PI/8
	_label(root,"COUPE   UEFA",Vector3(0,.72,.24),.00059)
	var relief := Wire.new()
	for i in 12:
		var a := PI/6*i
		var n := BK.rotated(UP,a)
		var s := RT.rotated(UP,a)
		pearl(root,n*.155+UP*1.071,Vector3.ONE*.028,chrome)
		relief.sweep([n*.155+UP*1.047,n*.175+UP*.963,n*.19+UP*.923],[.022,.03,.023])
		for side in [-1,1]:
			relief.sweep([n*.161+UP*1.022,n*.16+s*.044*side+UP*1.041,n*.142+s*.04*side+UP*1.114],.012)
			relief.sweep([n*.19+UP*.94,n*.206+s*.034*side+UP*.876,n*.213+s*.04*side+UP*.82],.014)
		relief.rod(n*.138+UP*1.091,n*.199+UP*1.39,.019,.001)
	relief.ring(Vector3(0,1.92,.293),RT*.059,UP*.059+BK*.012,.007)
	relief.ring(Vector3(0,1.92,.295),RT*.04,UP*.04+BK*.009,.004)
	relief.commit(root,chrome)
