# Geometry from e87326c. Only loaded by --review.
extends RefCounted
## Местные выкройки для объёмных зрителей. Высота плеча 1,4 м.
const Shape := preload("res://memory/arena/shape.gd")
const COATS := [Color("252837"),Color("a83511"),Color("352b36"), Color("243249"), Color("1d2232"), Color("c55018")]
const SKINS := [Color("bf8160"), Color("ca9479"), Color("98654a"), Color("b1775b")]
const HAIR := [Color("422f28"), Color("241e22"), Color("7a533a"), Color("221b19")]
const DARK := Color("181c27")
const STRIPE := Color("d54b0f")
const CREAM := Color("d8ba83")

func _clothe(a:Shape, section:int, variant:int) -> ArrayMesh:
	var mesh := a.make()
	var material := ShaderMaterial.new()
	material.shader = preload("res://review/stands/cloth.gdshader")
	material.set_shader_parameter("cut",section)
	material.set_shader_parameter("style",float(variant))
	mesh.surface_set_material(0,material)
	return mesh

func pants(variant: int) -> ArrayMesh:
	var a := Shape.new()
	a.sides = 10
	var denim: Color = [Color("252940"),Color("273649"),Color("34333e"),Color("323646"),Color("4d463e"),Color("20242c")][variant]
	for side: int in [-1,1]:
		var p := Vector3(side*(.091+.007*(variant%4)),0,side*(.018+.006*variant))
		a.loft(p,[
			Vector4(.077,.045,.045,0), Vector4(.103,.078,.073,.017),
			Vector4(.135,.065,.067,0), Vector4(.16,.073,.064,.003),
			Vector4(.183,.066,.059,.013),Vector4(.31,.081,.084,.013),
			Vector4(.423,.072,.077,-.032),Vector4(.462,.079,.086,-.041),
			Vector4(.5,.071,.085,-.037),Vector4(.656,.096,.11,.015),
			Vector4(.737,.081,.087,.013),Vector4(.825,.048,.057,.004),Vector4(.923,.031,.061,.006)
		],denim,.84)
		var shoe: Color = [Color("493329"),Color("21252b"),Color("8c6743"),Color("25242c"),Color("333036"),Color("57382c")][variant]
		var sole := Color("292328") if variant%2 else Color("51473d")
		var upper := shoe.lightened(.07)
		var cord := Color("b79a71") if variant%3 else Color("777a84")
		a.loft(p,[
			Vector4(.003,.071,.132,-.051),Vector4(.017,.076,.139,-.055),
			Vector4(.032,.077,.14,-.055),Vector4(.039,.075,.139,-.054),
			Vector4(.044,.075,.139,-.054),Vector4(.066,.073,.131,-.048),
			Vector4(.081,.071,.108,-.023),Vector4(.121,.07,.084,-.005),
			Vector4(.141,.064,.076,.0),Vector4(.15,.004,.005,0)
		],shoe,.78,Basis.IDENTITY,[DARK,sole,sole,cord,shoe,shoe,upper,upper,shoe,DARK])
		a.sides = 6
		for j in 5:
			var n := Vector3(0,.076+.009*j,-.145+.0115*j)
			for k in [-1,1]:
				var eyelet := p+n+Vector3(.028*k,0,.0)
				var front := p+n+Vector3(-.028*k,.008,.01)
				a.orb(eyelet,Vector3.ONE*.005,sole,3)
				a.rod(eyelet,front+Vector3(0,.005,-.004),.0025,cord)
		for j in 8:
			var mark := p+Vector3(.071*side,.016,-.143+j*.026)
			a.rod(mark,mark+Vector3(0,.007,.009),.004,DARK)
		a.rod(p+Vector3(.073*side,.047,-.079),p+Vector3(.069*side,.103,.015),.006,cord.darkened(.33))
		a.rod(p+Vector3(.075*side,.048,-.043),p+Vector3(.071*side,.093,.033),.004,cord.darkened(.33))
		a.sides = 10
	return _clothe(a,0,variant)

func coat(variant: int) -> ArrayMesh:
	var a := Shape.new()
	var jacket: Color = COATS[variant]
	var rings := [Vector4(.683,.144,.117,.012), Vector4(.694,.215,.178,.015), Vector4(.759,.228,.177,.015)]
	var colors := [DARK,jacket.darkened(.40),jacket.darkened(.12)]
	for i in 6:
		var y := .8+i*.1
		var x := .224-.027*sin(i*.88)
		var r := .174-.021*sin(i*.94)
		rings.append(Vector4(y,x,r,.017))
		rings.append(Vector4(y+.026,x+.01,r+.01,.015))
		rings.append(Vector4(y+.076,x+.007,r+.009,.012))
		rings.append(Vector4(y+.094,x,r,.015))
		colors.append(jacket.darkened(.31))
		colors.append(jacket)
		colors.append(jacket)
		colors.append(jacket.darkened(.18))
	rings.append_array([Vector4(1.43,.229,.148,.012),Vector4(1.47,.168,.13,.013),Vector4(1.485,.06,.085,.012)])
	colors.append_array([jacket,jacket,DARK])
	a.loft(Vector3.ZERO,rings,jacket,.93,Basis.IDENTITY,colors)
	a.sides = 8
	a.rod(Vector3(0,.757,-.168), Vector3(0,1.42,-.181),.006,DARK)
	for side: int in [-1,1]:
		a.rod(Vector3(.083*side,.824,-.158), Vector3(.142*side,.961,-.115),.007,DARK)
	a.sides = 14
	a.loft(Vector3(0,0,.118),[
		Vector4(1.20,.012,.014,.066),Vector4(1.27,.13,.054,.063),
		Vector4(1.38,.191,.079,.02),Vector4(1.447,.189,.083,.01),
		Vector4(1.508,.138,.07,.005), Vector4(1.488,.08,.048,-.014)
	],jacket.darkened(.18))
	var band := DARK if variant%2 else STRIPE
	var reverse := STRIPE if variant%2 else DARK
	a.loft(Vector3(0,1.396,-.015),[
		Vector4(.001,.08,.09,.015),Vector4(.032,.16,.154,0),
		Vector4(.055,.15,.142,0),Vector4(.08,.154,.139,0),
		Vector4(.102,.157,.13,0),Vector4(.121,.15,.122,-.002),
		Vector4(.143,.132,.11,-.011),Vector4(.149,.074,.071,-.011)
	],band,1.,Basis.IDENTITY,[DARK,band,band,reverse,band,band,band,DARK])
	a.sides = 8
	for side: int in [-1,1]:
		var tail := Vector3(.053*side, 1.06+side*.05, -.20)
		var stripes := []
		var palette := []
		for i in 14:
			stripes.append(Vector4((.356-side*.05)*i/13.,.049,.011,.009*sin(.77*i)))
			palette.append(band if i%5 > 1 else reverse)
		a.loft(tail,stripes,band,.52,Basis.IDENTITY,palette)
		for i in 12:
			var n := tail+Vector3((i-5.5)*.008,0,0)
			a.rod(n,n+Vector3(.003*side,-.053+.008*sin(i*8.),-.015),.0027,band if i%2 else reverse)
	return _clothe(a,1,variant)

func head(variant: int) -> ArrayMesh:
	var a := Shape.new()
	a.sides = 16
	var skin: Color = SKINS[variant%SKINS.size()]
	var hair: Color = HAIR[variant%HAIR.size()]
	var hat := DARK if variant%3 else STRIPE
	var reverse := STRIPE if variant%3 else DARK
	var chin := skin.lerp(hair,.66) if variant in [3,5] else skin.darkened(.1) if variant == 2 else skin
	var cheeks := skin.lerp(Color("bb6455"),.21)
	a.sides = 32
	a.loft(Vector3(0,0,-.021),[
		Vector4(.041,.011,.014,-.072),Vector4(.051,.031,.034,-.064),
		Vector4(.061,.046,.054,-.051),Vector4(.077,.059,.069,-.034),
		Vector4(.094,.067,.081,-.024),Vector4(.114,.071,.089,-.014),
		Vector4(.13,.077,.095,-.009), Vector4(.143,.079,.094,-.008),
		Vector4(.156,.081,.090,-.009),Vector4(.168,.082,.093,-.01),
		Vector4(.178,.082,.095,-.011),Vector4(.207,.083,.1,-.006),
		Vector4(.251,.078,.079,.005),Vector4(.282,.041,.045,.006),
		Vector4(.289,.001,.001,.01)
	],skin,.835,Basis.IDENTITY,[chin,chin,chin,chin,skin,skin,cheeks,cheeks,skin.darkened(.09),skin,skin,skin,hair,hair,hair])
	# Щёки, верх век и середина лба. Глубина у висков уходит к уху.
	for i in a.xyz.size():
		var p := a.xyz[i]
		var side := absf(p.x)
		if p.z<-.06:
			var cheek := exp(-7900.*pow(side-.044,2.0)-5300.*pow(p.y-.127,2.0))
			var socket := exp(-2800.*pow(side-.032,2.0)-8300.*pow(p.y-.155,2.0))
			p.z += .0017*socket-.004*cheek
			a.xyz[i]=p
	a.sides = 14
	a.loft(Vector3(0,0,-.116),[
		Vector4(.114,.004,.009,-.008),Vector4(.121,.014,.011,-.011),
		Vector4(.13,.012,.014,-.013),Vector4(.146,.009,.012,-.008),
		Vector4(.183,.003,.008,.0)
	],skin)
	var calling := variant in [0,2,3]
	var aperture := .007 if calling else .003
	a.orb(Vector3(0,.092,-.124), Vector3(.024,aperture+.003,.004), skin.lerp(Color("993d33"),.73))
	a.orb(Vector3(0,.092,-.126), Vector3(.02,aperture,.003), Color("4a2626"))
	if calling:
		a.orb(Vector3(0,.096,-.128), Vector3(.014,.0016,.0014), Color("d7bda4"))
	a.orb(Vector3(0,.167,.029),Vector3(.089,.107,.079),hair)
	a.sides = 6
	for i in 26:
		var theta := (i-12.5)*.126
		var r := .071+.005*cos(i*24.)
		var lock := Vector3(sin(theta)*r,.128,.024+cos(theta)*r*.966)
		var dy := (.044 if variant in [3,0] else .058)+.009*cos(i*3.55)
		var tilt := Basis(Vector3.RIGHT,.043*cos(theta))*Basis(Vector3.FORWARD,.211*sin(i))
		a.orb(lock,Vector3(.015,dy,.013),hair.lightened(.033+.032*sin(i*32.2)),4,tilt)
	a.sides = 10
	for side: int in [-1,1]:
		a.orb(Vector3(.079*side,.142,-.019),Vector3(.014,.028,.019),skin.darkened(.05))
		a.orb(Vector3(.087*side,.144,-.02),Vector3(.008,.015,.011),skin.darkened(.21),4)
		a.orb(Vector3(.014*side,.12,-.137),Vector3(.005,.003,.004),skin.darkened(.36),4)
		var eyes := Basis(Vector3.UP,-.376*side)
		a.orb(Vector3(.032*side,.155,-.112),Vector3(.016,.006,.003),skin.darkened(.19),4,eyes)
		a.orb(Vector3(.032*side,.155,-.113),Vector3(.013,.004,.003),Color("c4b1a2"),5,eyes)
		a.orb(Vector3(.032*side,.155,-.115),Vector3(.005,.004,.002),hair,5,eyes)
		a.orb(Vector3(.032*side,.155,-.116),Vector3(.002,.003,.0015),DARK,4)
		a.orb(Vector3(.031*side,.156,-.1175),Vector3.ONE*.0008,Color.WHITE,3)
		a.rod(Vector3(.017*side,.169,-.123), Vector3(.042*side,.174,-.116),.0037,hair)
		a.rod(Vector3(.042*side,.174,-.116),Vector3(.055*side,.171,-.105),.0025,hair)
		a.rod(Vector3(.013*side,.093,-.127),Vector3(.024*side,.098,-.122),.0014,Color("633931"))
		a.rod(Vector3(.019*side,.155,-.117),Vector3(.031*side,.159,-.116),.0015,hair)
		a.rod(Vector3(.031*side,.159,-.116),Vector3(.045*side,.155,-.109),.0015,hair)
		a.orb(Vector3(.078*side,.184,-.03), Vector3(.01,.038,.034),hair,4)
		if variant in [1,4]:
			a.orb(Vector3(.074*side,.099,.034),Vector3(.033,.127,.09),hair)
	a.sides = 16
	if variant not in [1,4]:
		a.sides = 28
		a.loft(Vector3(0,0,-.02),[
			Vector4(.177,.083,.094,.008),Vector4(.183,.098,.119,.01),
			Vector4(.19,.099,.12,.01),Vector4(.2,.099,.12,.01),
			Vector4(.214,.1,.121,.011),Vector4(.222,.094,.115,.011),
			Vector4(.233,.097,.116,.014),Vector4(.266,.09,.11,.022),
			Vector4(.297,.067,.081,.03),Vector4(.31,.023,.047,.034),
			Vector4(.314,.003,.003,.039)
		],hat,1.,Basis(Vector3.RIGHT,-.074),[DARK,hat,reverse,reverse,hat,hat,hat,hat,hat,hat,hat])
		a.sides = 6
		if variant==3:
			a.sides = 20
			a.orb(Vector3(0,.188,-.139),Vector3(.088,.006,.061),hat,6,Basis(Vector3.RIGHT,-.124))
			a.sides = 6
		if variant%2 == 0:
			var at := Vector3(0,.322,.009)
			a.orb(at, Vector3(.036,.039,.041),reverse)
			for i in 25:
				var p := Vector3(cos(i),sin(i*14.),sin(i)).normalized()
				a.orb(at+p*.037,Vector3.ONE*.011,reverse.lightened(.04*sin(i*3.3)),4)
	else:
		a.orb(Vector3(0,.239,-.019),Vector3(.098,.072,.12), hair)
	return _clothe(a,2,variant)

func sleeve(variant: int, forearm: bool) -> ArrayMesh:
	var a := Shape.new()
	a.sides = 12
	var col: Color = COATS[variant]
	var rim := DARK if forearm else col
	var radius := .885 if forearm else 1.
	if variant in [2,3,5]:
		radius *= .94
	var rings := [
		Vector4(-.161,.018,.018,0), Vector4(-.061,.077,.077,0),
		Vector4(.01,.088,.088,0),Vector4(.184,.088,.088,0),
		Vector4(.22,.082,.083,0), Vector4(.245,.086,.086,0),
		Vector4(.43,.083,.084,0),Vector4(.47,.077,.076,0),
		Vector4(.5,.081,.082,0),Vector4(.71,.079,.078,0),
		Vector4(.76,.071,.074,0),Vector4(.802,.076,.073,0),
		Vector4(.899,.073,.072,0), Vector4(.92,.066,.065,0),
		Vector4(1.,.064,.062,0), Vector4(1.08,.031,.033,0)
	]
	for i in rings.size():
		rings[i] *= Vector4(1.,radius,radius,1.)
	var shadow := col.darkened(.21)
	a.loft(Vector3.ZERO,rings,col,1.,Basis.IDENTITY,[col,col,col,col,shadow,col,col,shadow,col,col,shadow,col,col,rim,rim,DARK])
	if not forearm:
		var accent := col.lightened(.07) if variant%2 else STRIPE.darkened(.25)
		for i in 2:
			var y := .286+i*.096
			a.loft(Vector3.ZERO,[Vector4(y,.090*radius,.091*radius,0),Vector4(y+.018,.091*radius,.092*radius,0),Vector4(y+.058,.089*radius,.092*radius,0)],accent)
	return _clothe(a,3,variant)

func glove(variant: int, grip: bool) -> ArrayMesh:
	var a := Shape.new()
	var col := DARK.lightened(.039) if variant%3 else Color("65483c")
	var trim := STRIPE if variant%3 else Color("282430")
	var edge := col.darkened(.24)
	a.sides = 10
	a.loft(Vector3.ZERO,[
		Vector4(-.022,.042,.04,.019),Vector4(.006,.045,.039,.022),
		Vector4(.013,.046,.039,.025), Vector4(.019,.046,.038,.023),
		Vector4(.041,.045,.026,.031), Vector4(.077,.048,.022,.035),
		Vector4(.096,.026,.019,.03), Vector4(.101,.004,.004,.021)
	],col,.91,Basis.IDENTITY,[edge,col,trim,col,col,col,col,col])
	a.sides = 7
	for i in 4:
		var x := i*.022-.033
		var length := .061-.01*absf(1.-i)
		var base := Vector3(x,.073,.035)
		var end := base+Vector3(x*.25,length,-.038)
		var knuckle := base+Vector3(x*.056,length*.55,-.012)
		if grip:
			knuckle = base+Vector3(.0,.018,-.033)
			end = base+Vector3(.0,-.013,-.064)
		var tint := col.lightened(.013*i)
		a.rod(base,knuckle,.013,tint)
		a.orb(knuckle,Vector3.ONE*.013,tint,4)
		a.rod(knuckle,end,.012,tint)
		a.orb(end,Vector3.ONE*.012,edge,4)
		a.rod(base+Vector3(.0,-.019,.02),base+Vector3(.0,.001,.02),.0014,edge)
	var thumb := Vector3(-.044,.027,-.004)
	var end := Vector3(-.032,.053,-.034)
	a.rod(Vector3(-.029,.009,.023),thumb,.018,col)
	a.orb(thumb,Vector3.ONE*.018,col,4)
	a.rod(thumb,end,.016,col)
	a.orb(end,Vector3.ONE*.016,col,4)
	return _clothe(a,4,variant)
